"""Local HTTP bridge between the external executor and the in-game client.

Two protocols share one port:

* the ``init.lua`` environment poller (``/ls``, ``/loadstring``, ``/execute``,
  ``/send`` with a plain body), whose console output arrives as ``/send?c=rc``
  batches and whose helpers (files, crypt, http, script bytecode, ...) call
  ``/send?c=<command>``.
"""

from __future__ import annotations

import base64
import hashlib
import json
import os
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

from . import bytecode, offsets
from . import window as win
from .decompiler import Decompiler
from .instance import Instance

_WORKSPACE = (
    Path(os.environ.get("LOCALAPPDATA") or Path.home()) / "misery" / "workspace"
)
_BLOCKED_SENTINEL = _WORKSPACE / "__blocked__"


class Bridge:
    def __init__(self, injector, host="127.0.0.1", port=3111):
        self.injector = injector
        self.decompiler = Decompiler(injector)
        self.host = host
        self.port = port
        self.pending = []
        self.lock = threading.Lock()
        self.cond = threading.Condition(self.lock)
        # last script handed to a poller; kept so a failed in-game module load
        # can put it back at the front of the queue instead of losing it
        self._inflight = None
        self._inflight_ts = 0.0
        self._inflight_tries = 0
        self._saw_poller = False
        self.httpd = None
        self.thread = None
        self.last_output = []
        self.stats = {"ls": 0, "loadstring": 0, "send": 0, "execute": 0, "errors": 0}
        self.last_error = ""
        self.qtp = ""
        self.saved_scripts = {}
        self._game = None
        self._game_ts = 0.0

    # -- queue -------------------------------------------------------------
    def enqueue(self, source: str):
        with self.cond:
            self.pending.append(source)
            # wake a long-polling /ls immediately so execution starts without
            # waiting for the next poll interval
            self.cond.notify_all()

    def wait_pending(self, timeout: float) -> bool:
        """Block until something is queued (or timeout) for long-polled /ls."""
        with self.cond:
            if not self.pending:
                self.cond.wait(timeout)
            return bool(self.pending)

    def pop_pending(self):
        with self.lock:
            if not self.pending:
                return None
            return self.pending.pop(0)

    def requeue(self, source: str | None = None, reason: str = ""):
        """Put a failed script back at the front so the next poll retries it."""
        with self.cond:
            if source is None:
                source = self._inflight
                self._inflight = None
            if source is None:
                return False
            self._inflight_tries += 1
            if self._inflight_tries > 4:
                self._inflight_tries = 0
                self.emit(
                    "[misery] script did not start after 5 attempts"
                    + (f": {reason}" if reason else "")
                )
                return False
            if reason:
                self.emit(
                    f"[misery] retrying script ({self._inflight_tries}/5): {reason}"
                )
            self.pending.insert(0, source)
            self.cond.notify_all()
            return True

    def has_pending(self) -> bool:
        with self.lock:
            return bool(self.pending)

    def queue_size(self) -> int:
        with self.lock:
            return len(self.pending)

    # -- datamodel cache ---------------------------------------------------
    def game(self, timeout: float = 1.5, ttl: float = 0.5):
        """Return the live DataModel, reusing a recent lookup.

        Every pointer resolution used to walk the instance tree from scratch,
        which costs milliseconds per script command.
        """
        now = time.time()
        if self._game and now - self._game_ts < ttl:
            return self._game
        game = self.injector.current_game(timeout=timeout)
        if game:
            self._game = game
            self._game_ts = now
        return game

    # -- output ------------------------------------------------------------
    def emit(self, text: str) -> None:
        """Record a line and print it without ever dying on console encoding."""
        self.last_output.append(text)
        if len(self.last_output) > 500:
            del self.last_output[:250]
        try:
            print(text, flush=True)
        except UnicodeEncodeError:
            enc = getattr(sys.stdout, "encoding", None) or "ascii"
            try:
                print(text.encode(enc, "replace").decode(enc, "replace"), flush=True)
            except Exception:
                pass

    # -- filesystem --------------------------------------------------------
    def _resolve_path(self, raw: str) -> tuple[Path, bool]:
        """Return (workspace path, blocked). Blocked = escape attempt."""
        text = (raw or "").replace("\\", "/")
        p = Path(text)
        if p.is_absolute() or text.startswith("/"):
            return _BLOCKED_SENTINEL, True
        candidate = (_WORKSPACE / p).resolve()
        try:
            candidate.relative_to(_WORKSPACE.resolve())
        except ValueError:
            return _BLOCKED_SENTINEL, True
        return candidate, False

    def _path_for(self, raw: str) -> Path:
        return self._resolve_path(raw)[0]

    # -- pointer objects (init.lua's ObjectValue pool) ---------------------
    def _resolve_pointer(self, guid: str):
        if not guid:
            return None
        game = self.game(timeout=1.5)
        if not game:
            return None
        core = game.find_first_child("CoreGui")
        if not core:
            core = game.find_first_child_of_class("CoreGui")
        if not core:
            return None
        folder = core.find_first_child(self.injector.folder)
        if not folder:
            return None
        pointers = folder.find_first_child("Pointer")
        if not pointers:
            return None
        obj = pointers.find_first_child(guid)
        if not obj:
            return None
        value = obj.value()
        return value if value and value.address else None

    @staticmethod
    def _read_script(inst: Instance) -> bytes:
        try:
            ptr = inst.mem.read_u64(inst.address + inst.script_pointer_offset())
            if not ptr:
                return b""
            buf = inst.mem.read_u64(ptr + offsets.script.pointer)
            size = inst.mem.read_u64(ptr + offsets.script.size)
            if not buf or not size or size > 0x4000000:
                return b""
            return inst.mem.read(buf, size) or b""
        except Exception:
            return b""

    # -- crypto / system ---------------------------------------------------
    @staticmethod
    def _aes(direction: str, key_b64: str, iv_b64: str, body: bytes, cipher_mode: str = "CBC"):
        try:
            from cryptography.hazmat.primitives import padding
            from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes

            key = base64.b64decode(key_b64)
            iv = base64.b64decode(iv_b64)
            data = base64.b64decode(body)
            if not key:
                key = b"\0" * 16
            if len(key) not in (16, 24, 32):
                key = (key + b"\0" * 32)[:32]
            iv = (iv + b"\0" * 16)[:16]
            mode_name = (cipher_mode or "CBC").upper()
            if mode_name == "CTR":
                cipher = Cipher(algorithms.AES(key), modes.CTR(iv))
                if str(direction) == "0":
                    enc = cipher.encryptor()
                    out = enc.update(data) + enc.finalize()
                else:
                    dec = cipher.decryptor()
                    out = dec.update(data) + dec.finalize()
            else:
                cipher = Cipher(algorithms.AES(key), modes.CBC(iv))
                if str(direction) == "0":
                    padder = padding.PKCS7(128).padder()
                    data = padder.update(data) + padder.finalize()
                    enc = cipher.encryptor()
                    out = enc.update(data) + enc.finalize()
                else:
                    dec = cipher.decryptor()
                    out = dec.update(data) + dec.finalize()
                    unpadder = padding.PKCS7(128).unpadder()
                    out = unpadder.update(out) + unpadder.finalize()
            return 200, base64.b64encode(out)
        except Exception as exc:
            return 500, f"{type(exc).__name__}: {exc}".encode()

    @staticmethod
    def _hwid() -> str:
        try:
            import winreg

            with winreg.OpenKey(
                winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Cryptography"
            ) as key:
                return str(winreg.QueryValueEx(key, "MachineGuid")[0])
        except Exception:
            return "misery"

    @staticmethod
    def _set_clipboard(text: str) -> bool:
        try:
            import ctypes
            from ctypes import wintypes

            CF_UNICODETEXT = 13
            GMEM_MOVEABLE = 0x0002
            k32 = ctypes.windll.kernel32
            u32 = ctypes.windll.user32
            k32.GlobalAlloc.restype = ctypes.c_void_p
            k32.GlobalAlloc.argtypes = [wintypes.UINT, ctypes.c_size_t]
            k32.GlobalLock.restype = ctypes.c_void_p
            k32.GlobalLock.argtypes = [ctypes.c_void_p]
            k32.GlobalUnlock.argtypes = [ctypes.c_void_p]
            k32.GlobalFree.argtypes = [ctypes.c_void_p]
            u32.SetClipboardData.restype = ctypes.c_void_p
            u32.SetClipboardData.argtypes = [wintypes.UINT, ctypes.c_void_p]
            data = (text + "\0").encode("utf-16-le")
            handle = k32.GlobalAlloc(GMEM_MOVEABLE, len(data))
            if not handle:
                return False
            locked = k32.GlobalLock(handle)
            if not locked:
                k32.GlobalFree(handle)
                return False
            ctypes.memmove(locked, data, len(data))
            k32.GlobalUnlock(handle)
            if not u32.OpenClipboard(None):
                k32.GlobalFree(handle)
                return False
            try:
                u32.EmptyClipboard()
                u32.SetClipboardData(CF_UNICODETEXT, handle)
            finally:
                u32.CloseClipboard()
            return True
        except Exception:
            return False

    @staticmethod
    def _get_clipboard() -> str:
        try:
            import ctypes
            from ctypes import wintypes

            CF_UNICODETEXT = 13
            k32 = ctypes.windll.kernel32
            u32 = ctypes.windll.user32
            k32.GlobalLock.restype = ctypes.c_void_p
            k32.GlobalLock.argtypes = [ctypes.c_void_p]
            k32.GlobalUnlock.argtypes = [ctypes.c_void_p]
            u32.GetClipboardData.restype = ctypes.c_void_p
            u32.GetClipboardData.argtypes = [wintypes.UINT]
            if not u32.OpenClipboard(None):
                return ""
            try:
                handle = u32.GetClipboardData(CF_UNICODETEXT)
                if not handle:
                    return ""
                locked = k32.GlobalLock(handle)
                if not locked:
                    return ""
                try:
                    return ctypes.wstring_at(locked)
                finally:
                    k32.GlobalUnlock(handle)
            finally:
                u32.CloseClipboard()
        except Exception:
            return ""

    @staticmethod
    def _input(kind: str, a: str = "", b: str = "") -> bool:
        """Synthesize keyboard/mouse input through the Win32 input queue."""
        try:
            import ctypes

            user32 = ctypes.windll.user32
            KEYEVENTF_KEYUP = 0x0002
            MOUSEEVENTF_MOVE = 0x0001
            MOUSEEVENTF_LEFTDOWN = 0x0002
            MOUSEEVENTF_LEFTUP = 0x0004
            MOUSEEVENTF_RIGHTDOWN = 0x0008
            MOUSEEVENTF_RIGHTUP = 0x0010
            MOUSEEVENTF_MIDDLEDOWN = 0x0020
            MOUSEEVENTF_MIDDLEUP = 0x0040
            MOUSEEVENTF_WHEEL = 0x0800

            def number(value, default=0):
                try:
                    return int(float(value))
                except (TypeError, ValueError):
                    return default

            def key(vk, up=False):
                scan = user32.MapVirtualKeyW(vk, 0)
                user32.keybd_event(vk, scan, KEYEVENTF_KEYUP if up else 0, 0)

            if kind in ("keypress", "keyrelease", "keyclick"):
                vk = number(a)
                if vk <= 0:
                    return False
                pressed = kind in ("keypress", "keyclick")
                released = kind in ("keyrelease", "keyclick")
                if pressed:
                    key(vk, False)
                if kind == "keyclick":
                    time.sleep(0.02)
                if released:
                    key(vk, True)
                return True
            if kind in ("mouse1click", "mouse1press", "mouse1release",
                        "mouse2click", "mouse2press", "mouse2release",
                        "mouse3click", "mouse3press", "mouse3release"):
                if kind.startswith("mouse1"):
                    down, up = MOUSEEVENTF_LEFTDOWN, MOUSEEVENTF_LEFTUP
                elif kind.startswith("mouse2"):
                    down, up = MOUSEEVENTF_RIGHTDOWN, MOUSEEVENTF_RIGHTUP
                else:
                    down, up = MOUSEEVENTF_MIDDLEDOWN, MOUSEEVENTF_MIDDLEUP
                pressed = "click" in kind or "press" in kind
                released = "click" in kind or "release" in kind
                if pressed:
                    user32.mouse_event(down, 0, 0, 0, 0)
                if "click" in kind:
                    time.sleep(0.02)
                if released:
                    user32.mouse_event(up, 0, 0, 0, 0)
                return True
            if kind == "mousemoveabs":
                user32.SetCursorPos(number(a), number(b))
                return True
            if kind == "mousemoverel":
                user32.mouse_event(MOUSEEVENTF_MOVE, number(a), number(b), 0, 0)
                return True
            if kind == "mousescroll":
                amount = number(a)
                delta = 120 if amount > 0 else -120
                user32.mouse_event(MOUSEEVENTF_WHEEL, 0, 0, delta, 0)
                return True
            return False
        except Exception:
            return False

    @staticmethod
    def _http_request(q, body: bytes):
        import urllib.error
        import urllib.request

        def one(name, default=""):
            values = q.get(name)
            return values[0] if values else default

        url = one("l")
        method = one("m", "GET").upper()
        headers = {}
        for line in one("h").split("\n"):
            if ":" in line:
                key, _, value = line.partition(":")
                headers[key.strip()] = value.strip()
        # Some hosts (Cloudflare error 1010) reject urllib's default
        # "Python-urllib/x.y" signature.  Use a browser-like default when the
        # caller did not set a User-Agent; explicit headers always win.
        if not any(key.lower() == "user-agent" for key in headers):
            headers["User-Agent"] = (
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
                "AppleWebKit/537.36 (KHTML, like Gecko) "
                "Chrome/120.0.0.0 Safari/537.36"
            )
        if not any("fingerprint" in key.lower() or key.lower() == "x-hwid" for key in headers):
            headers["X-Fingerprint"] = Bridge._hwid()
        data = body if method not in ("GET", "HEAD") else None
        try:
            req = urllib.request.Request(
                url, data=data or None, headers=headers, method=method
            )
            with urllib.request.urlopen(req, timeout=30) as resp:
                raw = resp.read()
                encoding = (resp.headers.get("Content-Encoding") or "").lower()
                if "gzip" in encoding or raw[:2] == b"\x1f\x8b":
                    try:
                        import gzip

                        raw = gzip.decompress(raw)
                    except Exception:
                        pass
                meta = {
                    "c": resp.status,
                    "r": resp.reason,
                    "h": dict(resp.headers),
                }
        except urllib.error.HTTPError as exc:
            raw = exc.read() if exc.fp else b""
            meta = {
                "c": exc.code,
                "r": exc.reason,
                "h": dict(exc.headers or {}),
            }
        except Exception as exc:
            return 200, (json.dumps({"c": 0, "r": str(exc), "h": {}}) + "\n").encode()
        return 200, json.dumps(meta).encode() + b"\n" + raw

    # -- init.lua command protocol ----------------------------------------
    def command(self, q, body: bytes):
        def one(name, default=""):
            values = q.get(name)
            return values[0] if values else default

        cmd = one("c")
        try:
            if cmd == "rc":
                text = body.decode("utf-8", "replace")
                kind = one("t", "prt")
                if kind == "batch":
                    for line in text.split("\n"):
                        if not line:
                            continue
                        _, _, message = line.partition("\t")
                        self.emit(message.replace("\t", " "))
                elif kind != "cls":
                    self.emit(text)
                return 200, b"ok"

            if cmd == "hash":
                algo = one("a", "sha256").lower().replace("-", "_")
                try:
                    digest = hashlib.new(algo)
                    digest.update(body)
                    return 200, digest.hexdigest().encode()
                except Exception:
                    return 400, b"unknown algorithm"

            if cmd == "rand":
                try:
                    count = max(1, min(int(one("n", "16")), 1 << 20))
                except ValueError:
                    count = 16
                return 200, os.urandom(count)

            if cmd == "lzc":
                try:
                    import lz4.block

                    return 200, lz4.block.compress(body, store_size=False)
                except Exception as exc:
                    return 500, str(exc).encode()

            if cmd == "lzd":
                try:
                    import lz4.block

                    size = int(one("n", "0"))
                    data = lz4.block.decompress(body, uncompressed_size=size)
                    return 200, data
                except Exception as exc:
                    return 500, str(exc).encode()

            if cmd == "rxe":
                import re

                return 200, re.escape(body.decode("utf-8", "replace")).encode()

            if cmd in ("rxm", "rxr", "rxc"):
                import re

                pattern = body.decode("utf-8", "replace")
                try:
                    compiled = re.compile(pattern)
                except re.error as exc:
                    return 400, str(exc).encode()
                if cmd == "rxc":
                    return 200, b"ok"

                text = one("t", "")
                if cmd == "rxm":
                    match = compiled.search(text)
                    if match is None:
                        return 200, b""
                    groups = [match.group(0)]
                    groups.extend(g if g is not None else "" for g in match.groups())
                    return 200, json.dumps(groups).encode()

                replacement = one("r", "")
                return 200, compiled.sub(lambda _m: replacement, text).encode()

            if cmd == "rxt":
                return 200, b"ok"

            if cmd == "aes":
                return self._aes(
                    one("d", "0"), one("k"), one("v"), body, one("m", "CBC")
                )

            if cmd == "rf":
                path, blocked = self._resolve_path(one("p"))
                if blocked:
                    return 404, b""
                try:
                    data = path.read_bytes()
                except OSError:
                    return 404, b""
                if one("b64"):
                    return 200, base64.b64encode(data)
                return 200, data

            if cmd == "wf":
                path, blocked = self._resolve_path(one("p"))
                # an escape attempt must fail loudly: a silent redirect makes
                # writefile report success for a path that never landed
                if blocked:
                    return 403, b"path escapes the workspace"
                if one("b64"):
                    try:
                        body = base64.b64decode(body, validate=False)
                    except Exception as exc:
                        return 400, f"bad base64: {exc}".encode()
                try:
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_bytes(body)
                    return 200, b"ok"
                except OSError as exc:
                    return 500, str(exc).encode()

            if cmd == "lf":
                try:
                    base = self._path_for(one("p")).resolve()
                    recursive = one("r").lower() in ("1", "true", "yes")
                    root = _WORKSPACE.resolve()
                    entries = []
                    iterator = base.rglob("*") if recursive else base.iterdir()
                    for entry in iterator:
                        try:
                            entries.append(entry.relative_to(root).as_posix())
                        except ValueError:
                            continue
                except OSError:
                    entries = []
                return 200, json.dumps(entries).encode()

            if cmd == "sz":
                try:
                    return 200, str(self._path_for(one("p")).stat().st_size).encode()
                except OSError:
                    return 404, b""

            if cmd == "if":
                path = self._path_for(one("p"))
                if path.is_file():
                    return 200, b"file"
                if path.is_dir():
                    return 200, b"dir"
                return 200, b"none"

            if cmd == "mf":
                path, blocked = self._resolve_path(one("p"))
                if blocked:
                    return 403, b"path escapes the workspace"
                try:
                    path.mkdir(parents=True, exist_ok=True)
                    return 200, b"ok"
                except OSError as exc:
                    return 500, str(exc).encode()

            if cmd in ("df", "dfl"):
                path, blocked = self._resolve_path(one("p"))
                if blocked:
                    return 403, b"path escapes the workspace"
                try:
                    resolved = path.resolve()
                    root = _WORKSPACE.resolve()
                    if resolved == root:
                        return 200, b"ok"
                    if cmd == "df":
                        if not resolved.is_dir():
                            path.unlink()
                    else:
                        import shutil

                        shutil.rmtree(path, ignore_errors=True)
                except OSError:
                    pass
                return 200, b"ok"

            if cmd == "cas":
                src = self._path_for(one("p"))
                name = src.name or "asset"
                target_name = "misery_" + name
                try:
                    exe = getattr(self.injector, "_exe_path", "") or ""
                    if not exe:
                        exe = self.injector.mem.process_image_path(self.injector.pid) or ""
                    if exe and src.is_file():
                        content = Path(exe).parent / "content"
                        if content.is_dir():
                            import shutil

                            shutil.copyfile(src, content / target_name)
                except Exception:
                    pass
                return 200, ("rbxasset://" + target_name).encode()

            if cmd == "hwid":
                return 200, self._hwid().encode()

            if cmd == "fg":
                # isrbxactive: the host knows which window really has focus
                hwnd = getattr(self.injector, "hwnd", None)
                try:
                    active = bool(hwnd) and win.is_foreground(hwnd)
                except Exception:
                    active = False
                return 200, (b"1" if active else b"0")

            if cmd == "clip":
                ok = self._set_clipboard(body.decode("utf-8", "replace"))
                return (200, b"ok") if ok else (500, b"")

            if cmd == "clipget":
                return 200, (Bridge._get_clipboard() or "").encode("utf-8", "replace")

            if cmd == "qtp":
                if one("t", "s") == "s":
                    self.qtp = body.decode("utf-8", "replace")
                    return 200, b"ok"
                return 200, self.qtp.encode()

            if cmd == "gsb":
                inst = self._resolve_pointer(one("g"))
                if not inst:
                    return 404, b""
                return 200, self._read_script(inst)

            if cmd in ("dc", "da"):
                inst = self._resolve_pointer(one("g"))
                if not inst:
                    return 404, b""
                try:
                    if cmd == "dc":
                        text = self.decompiler.decompile_script(inst)
                    else:
                        text = self.decompiler.disassemble_script(inst)
                except Exception as exc:
                    return 500, f"{type(exc).__name__}: {exc}".encode()
                return 200, text.encode("utf-8", "replace")

            if cmd == "gia":
                inst = self._resolve_pointer(one("g"))
                if not inst:
                    return 404, b""
                return 200, str(inst.address).encode()

            if cmd == "ssb":
                inst = self._resolve_pointer(one("g"))
                if not inst:
                    return 404, b""
                try:
                    source = body.decode("utf-8", "replace")
                    if one("m") == "1":
                        # Raw module chunk (evaluates to the module's return
                        # value) instead of the loadstring function wrapper.
                        payload = bytecode.prepare_module_source(source)
                    else:
                        payload = bytecode.prepare_function(source)
                except Exception as exc:
                    return 400, f"{type(exc).__name__}: {exc}".encode()
                inst.set_module_state(0)
                inst.set_core_script_bits(0x3)
                revert = inst.set_bytecode(payload)
                if revert is None:
                    return 500, b"write failed"
                self.saved_scripts[inst.address] = revert
                return 200, b"ok"

            if cmd == "rsb":
                inst = self._resolve_pointer(one("g"))
                if not inst:
                    return 404, b""
                revert = self.saved_scripts.pop(inst.address, None)
                if revert:
                    revert()
                return 200, b"ok"

            if cmd == "rq":
                return self._http_request(q, body)

            if cmd == "comp":
                try:
                    return 200, bytecode.prepare_module_source(
                        body.decode("utf-8", "replace")
                    )
                except Exception as exc:
                    return 400, f"{type(exc).__name__}: {exc}".encode()

            if cmd == "strings":
                return 200, b""

            if cmd == "requeue":
                # init.lua failed to run the last module (bad clone / stale
                # template); retry it instead of leaving the editor waiting
                # forever on a script that vanished from the queue.
                self.requeue(reason=body.decode("utf-8", "replace") or one("e"))
                return 200, b"ok"

            if cmd == "console":
                kind = one("t", "create")
                try:
                    import ctypes

                    k32 = ctypes.windll.kernel32
                    u32 = ctypes.windll.user32
                    hwnd = k32.GetConsoleWindow()
                    if kind == "create":
                        if not hwnd:
                            k32.AllocConsole()
                            hwnd = k32.GetConsoleWindow()
                        if hwnd:
                            u32.ShowWindow(hwnd, 5)
                            u32.SetForegroundWindow(hwnd)
                    elif kind == "destroy":
                        if hwnd:
                            u32.ShowWindow(hwnd, 0)
                    elif kind == "show":
                        if hwnd:
                            u32.ShowWindow(hwnd, 5)
                            u32.SetForegroundWindow(hwnd)
                    elif kind == "hide":
                        if hwnd:
                            u32.ShowWindow(hwnd, 0)
                except Exception as exc:
                    return 500, str(exc).encode()
                return 200, b"ok"

            if cmd == "input":
                hwnd = getattr(self.injector, "hwnd", 0)
                if hwnd:
                    try:
                        win.restore_if_minimized(hwnd)
                        ctypes = __import__("ctypes")
                        ctypes.windll.user32.SetForegroundWindow(hwnd)
                    except Exception:
                        pass
                ok = self._input(one("t"), one("a"), one("b"))
                return (200, b"ok") if ok else (500, b"")

            if cmd in ("um", "lm", "mrst", "lmflag", "mem"):
                return 200, b"ok"

            return 404, b"unknown command"
        except Exception as exc:
            return 500, f"{type(exc).__name__}: {exc}".encode()

    # -- module write ------------------------------------------------------
    def _find_module(self, name: str, timeout: float = 3.0) -> Instance:
        deadline = time.time() + timeout
        while time.time() < deadline:
            game = self.game(timeout=1.0, ttl=0.2)
            if game:
                core_gui = game.find_first_child("CoreGui")
                if not core_gui:
                    core_gui = game.find_first_child_of_class("CoreGui")
                if core_gui:
                    for folder in core_gui.get_children():
                        if folder.name() != self.injector.folder:
                            continue
                        mod = folder.find_first_child(name)
                        if not mod:
                            ls = folder.find_first_child("Loadstring")
                            if ls:
                                mod = ls.find_first_child(name)
                        if mod:
                            return mod
            time.sleep(0.03)
        return Instance(self.injector.mem, 0)

    def set_module_script(self, name: str, source: str):
        mod = self._find_module(name)
        if not mod:
            return "module not found"

        payload = bytecode.prepare_function(source)
        mod.set_module_state(0)
        mod.set_core_script_bits(0x3)
        revert = mod.set_bytecode(payload)
        if revert is None:
            return "bytecode write failed"

        # Verify through the exact struct/layout set_bytecode resolved, not the
        # static offsets table: the live module may use a different layout and
        # the old check read a zero at the wrong field, reporting a false
        # "size mismatch" and reverting a perfectly good write.
        ptr = getattr(revert, "ptr", 0)
        size_offset = getattr(revert, "size_offset", offsets.script.size)
        written = self.injector.mem.read_u64(ptr + size_offset) if ptr else 0
        if written != len(payload):
            revert()
            return f"bytecode size mismatch ({written} != {len(payload)})"
        return None

    # -- server ------------------------------------------------------------
    def start(self):
        bridge = self

        class Handler(BaseHTTPRequestHandler):
            protocol_version = "HTTP/1.1"

            def log_message(self, fmt, *args):
                return

            def _send(self, code: int, body: bytes = b"", ctype="text/plain"):
                self.send_response(code)
                self.send_header("Content-Type", ctype)
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                if body:
                    self.wfile.write(body)

            def _query(self):
                parsed = urlparse(self.path)
                return parse_qs(parsed.query, keep_blank_values=True)

            def _body(self):
                try:
                    n = int(self.headers.get("Content-Length") or 0)
                except ValueError:
                    n = 0
                return self.rfile.read(n) if n else b""

            def do_GET(self):
                if urlparse(self.path).path == "/status":
                    data = json.dumps({
                        "attached": bridge.injector.injected,
                        "queue": bridge.queue_size(),
                        "folder": bridge.injector.folder,
                        "pid": bridge.injector.pid,
                    }).encode()
                    self._send(200, data, "application/json")
                    return
                self._send(404, b"not found")

            def do_POST(self):
                parsed = urlparse(self.path)
                path = parsed.path
                q = parse_qs(parsed.query, keep_blank_values=True)
                body = self._body()

                # A bridge left behind by an earlier session can still be
                # polling (the menu re-requires the injected chunk when the
                # locale is restored).  Never let it consume work meant for
                # this session: every request carries the session folder as
                # `pid` (or `p` for the bare /ls poll), so drop mismatches
                # immediately.  Note that `/send` commands use `p` for a file
                # path, so never treat that as the caller.
                caller = (q.get("pid") or [""])[0]
                if not caller and path == "/ls":
                    caller = (q.get("p") or [""])[0]
                if caller and caller != bridge.injector.folder:
                    if path == "/ls":
                        bridge.stats["ls"] += 1
                    self._send(204, b"")
                    return

                if path == "/ls":
                    bridge.stats["ls"] += 1
                    if not bridge._saw_poller:
                        bridge._saw_poller = True
                        bridge.emit("[misery] in-game poller connected")
                    # Long-poll: hold the request until a script is queued.
                    # The client used to call this every frame (~200 req/s);
                    # capping it at a few polls per second keeps the Python
                    # server and the game thread idle while still starting a
                    # queued script immediately.
                    try:
                        wait = float((q.get("wait") or ["0.25"])[0])
                    except ValueError:
                        wait = 0.25
                    wait = max(0.0, min(wait, 2.0))
                    if bridge.wait_pending(wait):
                        self._send(200, b"pending")
                    else:
                        self._send(204, b"")
                    return

                if path == "/loadstring":
                    bridge.stats["loadstring"] += 1
                    n = (q.get("n") or [""])[0]
                    if not n:
                        self._send(400, b"missing n")
                        bridge.stats["errors"] += 1
                        bridge.last_error = "missing n"
                        return
                    source = body.decode("utf-8", "replace")
                    if not source:
                        source = bridge.pop_pending()
                    if not source:
                        self._send(400, b"nothing pending")
                        bridge.stats["errors"] += 1
                        bridge.last_error = "nothing pending"
                        return
                    bridge._inflight = source
                    bridge._inflight_ts = time.time()
                    try:
                        err = bridge.set_module_script(n, source)
                    except Exception as exc:
                        err = f"{type(exc).__name__}: {exc}"
                    if err:
                        bridge.stats["errors"] += 1
                        bridge.last_error = err
                        status = 404 if "not found" in err else 400
                        # a transient miss (folder/module not visible yet, or a
                        # bytecode write that did not land) must not eat the
                        # script; compile errors are final and are dropped
                        if ("not found" in err or "write failed" in err
                                or "size mismatch" in err):
                            bridge.requeue(reason=err)
                        else:
                            bridge._inflight = None
                            bridge.emit(f"[misery] compile error: {err}")
                        self._send(status, err.encode())
                    else:
                        self._send(200, b"ok")
                    return

                if path == "/execute":
                    bridge.stats["execute"] += 1
                    source = body.decode("utf-8", "replace")
                    if not source:
                        source = (q.get("script") or [""])[0]
                    if not source:
                        self._send(400, b"empty script")
                        return
                    if not bridge._saw_poller:
                        bridge.emit(
                            "[misery] warning: in-game poller has not connected yet"
                        )
                    bridge.enqueue(source)
                    self._send(200, b"queued")
                    return

                if path == "/send":
                    if "c" in q:
                        status, out = bridge.command(q, body)
                        self._send(status, out)
                        return
                    bridge.stats["send"] += 1
                    text = body.decode("utf-8", "replace")
                    if text:
                        bridge.emit(text)
                    self._send(200, b"ok")
                    return

                self._send(404, b"not found")

        self.httpd = ThreadingHTTPServer((self.host, self.port), Handler)
        self.httpd.daemon_threads = True
        self.thread = threading.Thread(target=self.httpd.serve_forever, daemon=True)
        self.thread.start()
        return self.httpd

    # -- shutdown ----------------------------------------------------------
    def destroy_folder(self, timeout: float = 6.0) -> bool:
        """Run a small in-game script that removes the bridge folder.

        The poller lives in a spawned task, so restoring the locale alone does
        not stop it.  Destroying its parent folder makes the loop exit; this
        must run while the HTTP server is still accepting requests.
        """
        folder = self.injector.folder
        self.enqueue(
            "local g = shared or getfenv(0)\n"
            "g.__misery_shutdown = g.__misery_generation\n"
            "local core = game:GetService(\"CoreGui\")\n"
            f"local container = core:FindFirstChild({json.dumps(folder)})\n"
            "if container then container:Destroy() end\n"
            "for _, child in ipairs(core:GetChildren()) do\n"
            "    if child:IsA(\"Folder\") and child:FindFirstChild(\"DO NOT DELETE: BELONGS TO MISERY\") then\n"
            "        child:Destroy()\n"
            "    end\n"
            "end\n"
        )
        deadline = time.time() + timeout
        while time.time() < deadline:
            game = self.game(timeout=0.5, ttl=0.2)
            if game:
                core = (game.find_first_child("CoreGui")
                        or game.find_first_child_of_class("CoreGui"))
                if core and not core.find_first_child(folder):
                    return True
            time.sleep(0.1)
        return False

    def stop(self):
        if self.httpd:
            self.httpd.shutdown()
            self.httpd.server_close()
            self.httpd = None
