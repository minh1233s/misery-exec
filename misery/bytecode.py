"""
RSB1 container packing + the executor's compile entry points.

The payload is:
    "RSB1" | u32(uncompressed_size) | zstd(signed_bytecode)
then XOR-obfuscated with a key derived from the container's XXH32.

The client requires the 24-byte signature trailer that :mod:`misery.signer`
appends; bytecode without it is rejected as "bytecode corrupted".
"""

from __future__ import annotations

import hashlib
import os
import struct
import sys
from collections import OrderedDict
from pathlib import Path

import zstandard as zstd
import xxhash

from . import luau_compiler, protectors, signer

_MAGIC = b"RSB1"
_PAD_CHARSET = (
    "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+-"
)

# Compiled payloads are deterministic, so cache them by content.  The cache key
# also folds in the compiler/signer sources and signer tables, which makes a
# stale cache impossible after a code or table update.
_CACHE_FORMAT = 1
_CACHE_DIR = (
    Path(os.environ.get("LOCALAPPDATA") or Path.home()) / "misery" / "cache"
)
_DISK_CACHE = os.environ.get("MISERY_NO_CACHE", "").lower() not in (
    "1", "true", "yes",
)
_MEM_CACHE: "OrderedDict[str, bytes]" = OrderedDict()
_MEM_CACHE_LIMIT = 256
_FINGERPRINT: str | None = None
_FINGERPRINT_PROFILE: str | None = None


def _module_source(module) -> bytes:
    """Best-effort source bytes for cache invalidation (absent in frozen builds)."""
    path = getattr(module, "__file__", None)
    if not path:
        return b""
    try:
        return Path(path).read_bytes()
    except OSError:
        return b""


def _cache_fingerprint() -> str:
    global _FINGERPRINT, _FINGERPRINT_PROFILE
    profile = signer.active_signer_profile()
    profile_key = f"{profile.identity}|{signer.tables_sha256(profile)}"
    if _FINGERPRINT is None or _FINGERPRINT_PROFILE != profile_key:
        digest = hashlib.sha256()
        digest.update(f"misery-payload-v{_CACHE_FORMAT}".encode())
        digest.update(profile.identity.encode())
        digest.update(_module_source(sys.modules[__name__]))
        digest.update(_module_source(luau_compiler))
        digest.update(_module_source(protectors))
        digest.update(_module_source(signer))
        digest.update(signer.tables_sha256(profile).encode())
        # Frozen builds have no source files; tie the cache to the executable.
        try:
            stat = Path(sys.executable).stat()
            digest.update(f"{stat.st_size}:{stat.st_mtime_ns}".encode())
        except OSError:
            pass
        _FINGERPRINT = digest.hexdigest()
        _FINGERPRINT_PROFILE = profile_key
    return _FINGERPRINT


def _cache_key(kind: str, source: str) -> str:
    digest = hashlib.sha256()
    digest.update(_cache_fingerprint().encode("ascii"))
    digest.update(b"\0")
    digest.update(kind.encode("ascii"))
    digest.update(b"\0")
    digest.update(source.encode("utf-8"))
    return digest.hexdigest()


def _remember(key: str, payload: bytes) -> None:
    _MEM_CACHE[key] = payload
    _MEM_CACHE.move_to_end(key)
    while len(_MEM_CACHE) > _MEM_CACHE_LIMIT:
        _MEM_CACHE.popitem(last=False)


def _lookup_payload(kind: str, source: str):
    key = _cache_key(kind, source)
    payload = _MEM_CACHE.get(key)
    if payload is not None:
        _MEM_CACHE.move_to_end(key)
        return key, payload
    if not _DISK_CACHE:
        return key, None

    path = _CACHE_DIR / (key + ".rsb")
    try:
        raw = path.read_bytes()
    except OSError:
        return key, None
    if len(raw) >= 32:
        payload = raw[32:]
        if hashlib.sha256(payload).digest() == raw[:32]:
            _remember(key, payload)
            return key, payload
    try:
        path.unlink()
    except OSError:
        pass
    return key, None


def _store_payload(key: str, payload: bytes) -> None:
    _remember(key, payload)
    if not _DISK_CACHE:
        return
    tmp = None
    try:
        _CACHE_DIR.mkdir(parents=True, exist_ok=True)
        tmp = _CACHE_DIR / f".{key}.{os.getpid()}.tmp"
        tmp.write_bytes(hashlib.sha256(payload).digest() + payload)
        os.replace(tmp, _CACHE_DIR / (key + ".rsb"))
    except OSError:
        if tmp is not None:
            try:
                tmp.unlink()
            except OSError:
                pass



def _make_pad(n: int = 384) -> str:
    # deterministic, poorly compressible, keeps the payload above the client's
    # ~128-byte minimum (below that it silently corrupts the string table)
    x = 0x9E3779B9
    out = []
    for _ in range(n):
        x ^= (x << 13) & 0xFFFFFFFF
        x ^= x >> 17
        x ^= (x << 5) & 0xFFFFFFFF
        out.append(_PAD_CHARSET[x % len(_PAD_CHARSET)])
    return "".join(out)


_PAD = _make_pad()


def pack_rsb1(bytecode: bytes, level: int = 1) -> bytes:
    """Package raw Luau bytecode into the encrypted RSB1 container."""
    if not bytecode:
        raise ValueError("empty bytecode")
    if bytecode[0] == 0:
        raise ValueError("bytecode is a compiler error chunk")
    container = bytearray(_MAGIC)
    container += struct.pack("<I", len(bytecode))
    container += zstd.ZstdCompressor(level=level).compress(bytecode)
    key = xxhash.xxh32(bytes(container), seed=42).intdigest()
    key_bytes = key.to_bytes(4, "little")
    for i in range(len(container)):
        container[i] ^= (key_bytes[i & 3] + (i * 41)) & 0xFF
    return bytes(container)


def unpack_rsb1(raw: bytes) -> bytes:
    if len(raw) < 8:
        raise ValueError("container too small")
    key = [(raw[i] ^ _MAGIC[i]) - ((i * 41) & 0xFF) & 0xFF for i in range(4)]
    out = bytearray(raw)
    for i in range(len(out)):
        out[i] ^= (key[i & 3] + (i * 41)) & 0xFF
    if bytes(out[:4]) != _MAGIC:
        raise ValueError("bad RSB1 magic")
    if xxhash.xxh32(bytes(out), seed=42).intdigest() != int.from_bytes(
        bytes(key), "little"
    ):
        raise ValueError("bad RSB1 checksum")
    size = struct.unpack_from("<I", out, 4)[0]
    if size == 0 or size > 64 * 1024 * 1024:
        raise ValueError("invalid RSB1 payload size")
    result = zstd.ZstdDecompressor().decompress(
        bytes(out[8:]), max_output_size=size
    )
    if len(result) != size:
        raise ValueError("RSB1 payload size mismatch")
    return result


def _pad_source(source: str) -> str:
    return 'local __misery_pad = {"' + _PAD + '"}\n' + source


def prepare(source: str) -> bytes:
    """Compile a bootstrap chunk and return the RSB1 payload the client loads."""
    key, cached = _lookup_payload("chunk", source)
    if cached is not None:
        return cached
    bc = signer.sign(luau_compiler.compile_source(_pad_source(source)))
    payload = pack_rsb1(bc)
    _store_payload(key, payload)
    return payload


_PRINT_SHIM = """local __real_print = print
local __send = __misery_send
local print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[#parts + 1] = tostring((select(i, ...)))
    end
    if __send then
        __send(table.concat(parts, " "))
    end
    __real_print(...)
end
"""


# Debug introspection in the pure-Python compiler is implemented by
# instrumenting the function being inspected (stack snapshots, return
# interception, constant/upvalue registries).  That is expensive, so only
# enable it for chunks that actually ask for one of those functions.  Large
# obfuscated scripts (for example the full SUNc VM) contain none of these
# literals in their outer chunk and would otherwise spend most of Roblox's
# script budget inside the instrumentation helpers.
_DEBUG_MARKERS = (
    "debug.getupvalue", "debug.getupvalues",
    "debug.setupvalue", "debug.setupvalues",
    "debug.getstack", "debug.setstack",
    "debug.getconstant", "debug.getconstants", "debug.setconstant",
    "hookfunction",
)


def _needs_instrumentation(source: str) -> bool:
    # Small chunks are cheap to instrument and many executor scripts call the
    # debug helpers on closures they create with loadstring, where the marker
    # text lives in the outer script rather than the loaded chunk.
    return len(source) < 50000 or any(marker in source for marker in _DEBUG_MARKERS)


def prepare_function(source: str) -> bytes:
    """Compile `source` as a vararg function and return a module payload.

    The module chunk evaluates to `function(...) <source> end`, which is what
    the in-game bridge's `debug.loadmodule` path expects.  A local `print`
    shim routes script output through the bootstrap's HTTP sink.
    """
    # Do NOT inject a local `print` shim: the executor environment already
    # routes print/warn through the console queue, and a local shim shadows the
    # real global, making `print` look like a Lua closure to UNC probes
    # (iscclosure/islclosure/isexecutorclosure).
    #
    # The wrapper binds the executor env to the inner closure.  Older clients
    # honour setfenv on closures handed back by debug.loadmodule; newer ones can
    # silently ignore it, which leaves the body running in the client's module
    # env where every executor global is nil.  When setfenv does not stick, the
    # wrapper copies the executor keys into the module env instead, so the body
    # resolves them either way.  init.lua publishes the env on `shared`.
    wrapped = (
        "local __misery_env = (shared or {}).__misery_env\n"
        "local __misery_inner = function(...)\n"
        + protectors.apply(source)
        + "\nend\n"
        "if __misery_env then\n"
        "    pcall(setfenv, __misery_inner, __misery_env)\n"
        "    if getfenv(__misery_inner) ~= __misery_env then\n"
        "        pcall(function()\n"
        "            local __misery_menv = getfenv(0)\n"
        "            if type(__misery_menv) == \"table\" then\n"
        "                -- keys the module env already defines would shadow the\n"
        "                -- executor's proxies (game:HttpGet, task.spawn guard,\n"
        "                -- console print), so those are force-overridden and the\n"
        "                -- rest of the env only fills gaps\n"
        "                local __misery_force = {\n"
        "                    \"game\", \"task\", \"print\", \"warn\", \"require\",\n"
        "                    \"Instance\", \"typeof\", \"debug\", \"table\", \"getfenv\",\n"
        "                }\n"
        "                for __i = 1, #__misery_force do\n"
        "                    local __fk = __misery_force[__i]\n"
        "                    local __fv = __misery_env[__fk]\n"
        "                    if __fv ~= nil then\n"
        "                        __misery_menv[__fk] = __fv\n"
        "                    end\n"
        "                end\n"
        "                for __misery_k, __misery_v in pairs(__misery_env) do\n"
        "                    if __misery_menv[__misery_k] == nil then\n"
        "                        __misery_menv[__misery_k] = __misery_v\n"
        "                    end\n"
        "                end\n"
        "            end\n"
        "        end)\n"
        "    end\n"
        "end\n"
        "return __misery_inner"
    )
    key, cached = _lookup_payload("function", wrapped)
    if cached is not None:
        return cached
    bc = signer.sign(
        luau_compiler.compile_source(
            _pad_source(wrapped),
            instrument=_needs_instrumentation(source),
        )
    )
    payload = pack_rsb1(bc)
    _store_payload(key, payload)
    return payload


def prepare_module_source(source: str) -> bytes:
    """Compile a ModuleScript chunk, applying protected-script preludes."""
    return prepare(protectors.apply(source))
