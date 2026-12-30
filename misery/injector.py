"""Attach/injection flow: find the live game, swap en-us bytecode, trigger."""

from __future__ import annotations

import json
import os
import re
import time
from pathlib import Path
from typing import Optional

from . import bytecode, offsets, signer
from .instance import Instance
from .memory import Memory
from . import window as win
from .resources import read_text


def _dump_offsets_on_attach(injector: "Injector") -> None:
    """Dump current offsets to a JSON file upon successful attachment."""
    try:
        offsets.ensure_loaded()
        out_dir = Path(os.environ.get("LOCALAPPDATA", "")) / "misery" / "dumps"
        out_dir.mkdir(parents=True, exist_ok=True)
        timestamp = time.strftime("%Y%m%d-%H%M%S")
        client_ver = offsets.CLIENT_VERSION or "unknown"
        safe_ver = re.sub(r"[^a-zA-Z0-9._-]", "_", client_ver)
        out_file = out_dir / f"offsets_{safe_ver}_{timestamp}.json"
        out_file.write_text(offsets.dump_json(), encoding="utf-8")
        # Also dump minh format
        minh_file = out_dir / f"Update_{safe_ver}_{timestamp}.h"
        minh_file.write_text(offsets.dump_minh_format(), encoding="utf-8")
        print(f"[misery] dumped offsets to {out_file} and {minh_file}")
    except Exception as exc:
        print(f"[misery] failed to dump offsets: {exc}")


def _read_resource(name: str) -> str:
    return read_text("resources/" + name)


def _game_datamodel_from_log() -> int:
    local = os.environ.get("LOCALAPPDATA", "")
    if not local:
        return 0
    log_dir = Path(local) / "Roblox" / "logs"
    if not log_dir.is_dir():
        return 0
    try:
        logs = sorted(log_dir.glob("*.log"), key=lambda p: p.stat().st_mtime, reverse=True)
    except OSError:
        return 0
    for path in logs[:3]:
        try:
            with path.open("r", encoding="utf-8", errors="ignore") as fh:
                found = 0
                for line in fh:
                    m = re.search(r"initialized dm 0x([0-9a-fA-F]+)", line)
                    if m:
                        found = int(m.group(1), 16)
                if found:
                    return found
        except OSError:
            continue
    return 0


class Injector:
    def __init__(self, mem: Memory, pid: int, folder: str, port: int):
        self.mem = mem
        self.pid = pid
        self.folder = folder
        self.port = port
        # Monotonic session id baked into the payload.  The client caches
        # compiled module closures, so an old injected chunk can replay after a
        # locale restore and would otherwise rebuild its stale container (and
        # even tear down the container of a newer session).  The newest
        # generation always wins and older replays become no-ops.
        self.generation = int(time.time() * 1000)
        self.game_address = 0
        self.enus_address = 0
        self.hwnd = 0
        self.injected = False
        self._version_warned = False
        self._exe_path = ""
        try:
            self._sync_live_version()
        except Exception:
            pass

    def _sync_live_version(self) -> str:
        """Read the running exe's version folder and point the feeds at it."""
        try:
            exe = self.mem.process_image_path(self.pid) or ""
        except Exception:
            exe = ""
        if exe:
            self._exe_path = exe
            offsets.set_live_version_id(offsets.client_version_id(exe))
        return exe

    # -- datamodel ---------------------------------------------------------
    def _datamodel_candidates(self) -> list[int]:
        candidates: list[int] = []
        base = self.mem.base_addr

        def add(addr: int) -> None:
            if addr and addr > 0x10000 and addr not in candidates:
                candidates.append(addr)

        fake = self.mem.read_u64(base + offsets.datamodel.pointer)
        # some builds keep the DataModel at the fake pointer itself
        add(fake)
        add(self.mem.read_u64(fake + offsets.datamodel.real) if fake else 0)

        direct = getattr(offsets.datamodel, "direct_pointer", 0)
        if direct:
            add(self.mem.read_u64(base + direct))

        visual = self.mem.read_u64(base + offsets.visualengine.pointer)
        if visual:
            fake2 = self.mem.read_u64(
                visual + offsets.visualengine.fake_data_model)
            if fake2:
                add(fake2)
                add(self.mem.read_u64(fake2 + offsets.datamodel.real))

        add(_game_datamodel_from_log())
        add(self.game_address)
        return candidates

    def _probe_reason(self, addr: int) -> str:
        inst = Instance(self.mem, addr)
        cls = inst.class_name()
        game_id = self.mem.read_u64(addr + offsets.datamodel.game_id)
        place_id = self.mem.read_u64(addr + offsets.datamodel.place_id)
        kids = [c.name() for c in inst.get_children()[:12]]
        return (f"class={cls!r} game_id={game_id:#x} place_id={place_id:#x} "
                f"kids={kids}")

    def _is_game_datamodel(self, addr: int) -> bool:
        if not addr or addr <= 0x10000:
            return False
        inst = Instance(self.mem, addr)
        game_id = self.mem.read_u64(addr + offsets.datamodel.game_id)
        place_id = self.mem.read_u64(addr + offsets.datamodel.place_id)
        if inst.class_name() == "DataModel" and game_id and place_id:
            return True

        # menu state: place not joined yet, but the DataModel is live and has
        # the services injection needs (CoreGui is where the payload lands)
        kids = {c.name() for c in inst.get_children()[:32]}
        if inst.class_name() == "DataModel" and (
                "CoreGui" in kids or "Workspace" in kids
                or "Players" in kids or "Lighting" in kids):
            return True

        players = inst.find_first_child("Players")
        if not players:
            players = inst.find_first_child_of_class("Players")
        if not players:
            return False
        # A live game has at least one player (the local player) shortly after
        # the Players service appears.
        return len(players.get_children()) > 0

    def current_game(self, timeout: float = 3.0) -> Instance:
        offsets.ensure_loaded()
        if self.game_address and self._is_game_datamodel(self.game_address):
            return Instance(self.mem, self.game_address)

        deadline = time.time() + timeout
        while time.time() < deadline:
            for addr in self._datamodel_candidates():
                if self._is_game_datamodel(addr):
                    self.game_address = addr
                    return Instance(self.mem, addr)
            time.sleep(0.05)
        return Instance(self.mem, 0)

    # -- fflag -------------------------------------------------------------
    def enable_load_module(self) -> bool:
        offsets.ensure_loaded()
        addr = self.mem.base_addr + offsets.fflag.enable_load_module
        return self.mem.write_u8(addr, 1)

    # -- resources ---------------------------------------------------------
    def build_chunk(self) -> str:
        # The full environment shim.  Its in-game folder name is CLIENT_PID, so
        # reuse the injector folder there to keep wait_folder / module lookup
        # consistent.  init.lua hardcodes port 3110; point it at our bridge.
        init = _read_resource("init.lua")
        init = (init
                .replace("%client_pid%", self.folder)
                .replace("%generation%", str(self.generation))
                .replace("127.0.0.1:3110", f"127.0.0.1:{self.port}"))
        locale = _read_resource("en_us.lua")
        # task.spawn isolates client errors and lets the module keep returning
        # its locale table (the en-us module is re-required by core scripts).
        return "task.spawn(function()\n" + init + "\nend)\n" + locale

    def prepare_payload(self) -> bytes:
        signer.set_client_context(self, offsets.CLIENT_VERSION)
        chunk = self.build_chunk()
        return bytecode.prepare(chunk)

    # -- injection ---------------------------------------------------------
    def find_enus(self, game: Instance, timeout: float = 20.0) -> Instance:
        deadline = time.time() + timeout
        path = ["CoreGui", "RobloxGui", "Modules", "Common", "Locales", "en-us"]
        while time.time() < deadline:
            mod = game.find(path)
            if mod:
                self.enus_address = mod.address
                return mod
            time.sleep(0.05)
        return Instance(self.mem, 0)

    def wait_folder(self, game: Instance, timeout: float = 8.0) -> Instance:
        deadline = time.time() + timeout
        while time.time() < deadline:
            core_gui = game.find_first_child("CoreGui")
            if not core_gui:
                core_gui = game.find_first_child_of_class("CoreGui")
            if core_gui:
                folder = core_gui.find_first_child(self.folder)
                if folder:
                    return folder
            time.sleep(0.05)
        return Instance(self.mem, 0)

    def _warn_version_mismatch(self) -> None:
        """One loud warning when the feed's offsets do not match the live exe."""
        if getattr(self, "_version_warned", False):
            return
        self._version_warned = True
        try:
            exe = self._exe_path or self.mem.process_image_path(self.pid)
        except Exception:
            return
        exe_version = offsets.exe_file_version(exe) if exe else ""
        feed_version = offsets.CLIENT_VERSION
        if exe_version and offsets.version_mismatch(exe_version, feed_version, exe):
            live_id = offsets.client_version_id(exe)
            print(
                "[misery] OFFSETS MISMATCH: "
                f"running client is {live_id or exe_version} "
                f"({exe_version}) "
                f"but offsets were fetched for {feed_version}. "
                "Every offset from the feed is wrong for this client; "
                "injection will fail until a matching offsets header exists. "
                "Sources are checked at startup — see MISERY_OFFSETS_URL."
            )

    def inject_once(self, payload: Optional[bytes] = None, verbose=True) -> bool:
        self._sync_live_version()
        game = self.current_game()
        if not game:
            if verbose:
                cands = self._datamodel_candidates()[:4]
                for addr in cands:
                    print(f"[misery] probe {addr:#x} -> {self._probe_reason(addr)}")
                print(
                    "[misery] no live game datamodel yet "
                    f"(client={offsets.CLIENT_VERSION or '?'}, "
                    f"source={offsets.LAST_SOURCE or 'fallback'}, "
                    f"probes={','.join(hex(a) for a in cands) or 'none'})"
                )
            return False

        self._warn_version_mismatch()

        self.enable_load_module()

        mod = self.find_enus(game)
        if not mod:
            if verbose:
                print("[misery] en-us locale module not found")
            return False

        if payload is None:
            payload = self.prepare_payload()
        if verbose:
            print(f"[misery] payload {len(payload)} bytes; swapping en-us module")

        # Write the new bytecode *before* marking the module unloaded.  If the
        # client happens to rebuild its UI in between, it must never be able to
        # cache the old chunk and ignore the payload.
        revert = mod.set_bytecode(payload)
        if revert is None:
            if verbose:
                print(f"[misery] bytecode write failed: "
                      f"{getattr(mod, 'last_write_error', 'unknown')}")
            return False

        # verify through the struct set_bytecode used, BEFORE the module is
        # marked unloaded — unloading frees the script struct in the client.
        written = self.mem.read_u64(
            revert.ptr + getattr(revert, "size_offset", offsets.script.size))
        if written != len(payload):
            if verbose:
                print(f"[misery] bytecode write did not land ({written} != {len(payload)})")
            revert()
            return False

        mod.set_module_state(0)

        hwnd = win.find_main_window(self.pid)
        if not hwnd:
            if verbose:
                print("[misery] no Roblox window found")
            revert()
            return False
        self.hwnd = hwnd
        win.restore_if_minimized(hwnd)

        # The client caches compiled module closures and may spend a while
        # replaying the previous chunk (or retrying a failed locale load)
        # before it compiles the freshly written bytecode. Pulse the window in
        # rounds, re-installing the payload each round, until the bridge folder
        # appears.
        folder = Instance(self.mem, 0)
        latest_revert = revert
        for attempt in range(2):
            if attempt:
                # Drop the previous buffer first so retries cannot leak it,
                # then install a fresh copy of the payload.
                if latest_revert is not None:
                    latest_revert()
                    latest_revert = None
                new_revert = mod.set_bytecode(payload)
                if new_revert is None:
                    if verbose:
                        print(f"[misery] bytecode rewrite failed: "
                              f"{getattr(mod, 'last_write_error', 'unknown')}")
                    break
                latest_revert = new_revert
                mod.set_module_state(0)
            time.sleep(0.05)
            win.refresh_window(hwnd)
            time.sleep(0.4)
            win.refresh_window(hwnd)

            deadline = time.time() + 12.0
            last_pulse = time.time()
            while time.time() < deadline:
                folder = self.wait_folder(game, timeout=0.3)
                if folder:
                    break
                now = time.time()
                if now - last_pulse >= 1.0:
                    win.refresh_window(hwnd)
                    last_pulse = now
            if folder:
                self.injected = True
                if verbose:
                    print(f"[misery] bridge alive: CoreGui/{self.folder}")
                # The injected chunk has been compiled and is running; restore
                # the pristine locale bytecode now.  Leaving our allocated
                # buffer wired into the CoreGui module makes the client read
                # freed memory when it tears the DataModel down on leave,
                # which is the leave-game crash.
                if latest_revert is not None:
                    try:
                        latest_revert()
                    except Exception:
                        pass
                    latest_revert = None
                self._locale_clean = True
                _dump_offsets_on_attach(self)
                return True

        if latest_revert is not None:
            latest_revert()

        # failed: put the pristine locale back so the menu keeps working
        if verbose:
            print("[misery] injection did not take; restored locale")
        return False

    def wait_and_inject(self, timeout: float = 120.0) -> bool:
        deadline = time.time() + timeout
        payload = None
        while time.time() < deadline:
            try:
                if payload is None:
                    payload = self.prepare_payload()
                if self.inject_once(payload):
                    return True
            except Exception as exc:  # keep retrying through game transitions
                print(f"[misery] inject error: {exc}")
            time.sleep(2.0)
        return False

    def restore_locale(self, verbose: bool = True) -> bool:
        """Put the pristine en-us locale back and nudge the client to reload it.

        Leaving the bridge chunk installed keeps a background poller hammering a
        server that is no longer running, so this is called on shutdown.  All
        failures are non-fatal: the game may already be closing.
        """
        if getattr(self, "_locale_clean", False):
            if verbose:
                print("[misery] pristine en-us locale already restored")
            return True
        try:
            game = self.current_game(timeout=2.0)
            if not game:
                return False
            mod = self.find_enus(game, timeout=3.0)
            if not mod:
                return False
            payload = bytecode.prepare(_read_resource("en_us.lua"))
            revert = mod.set_bytecode(payload)
            if revert is None:
                return False
            written = self.mem.read_u64(
                revert.ptr + getattr(revert, "size_offset", offsets.script.size))
            if written != len(payload):
                revert()
                return False
            mod.set_module_state(0)
            hwnd = win.find_main_window(self.pid)
            if hwnd:
                win.refresh_window(hwnd)
                time.sleep(0.4)
                win.refresh_window(hwnd)
            if verbose:
                print("[misery] restored pristine en-us locale")
            return True
        except Exception as exc:
            if verbose:
                print(f"[misery] locale restore skipped: {exc}")
            return False

