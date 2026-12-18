"""External Konstant decompiler client for live Roblox scripts.

The decompiler does not run inside the game.  It reads the compressed bytecode
buffer straight out of the Roblox process, decodes the RSB1 container, and posts
the signed Luau bytecode to the decompile/disassemble endpoints.  That mirrors
the C++ flow in ``message.txt`` without loading any native module in the
client.
"""

from __future__ import annotations

import os
import urllib.error
import urllib.request
from typing import Literal, Union

from . import bytecode, offsets
from .instance import Instance

DECOMPILE_URL = os.environ.get(
    "MISERY_DECOMPILE_URL",
    "http://api.plusgiant5.com/konstant/decompile",
)
DISASSEMBLE_URL = os.environ.get(
    "MISERY_DISASSEMBLE_URL",
    "http://api.plusgiant5.com/konstant/disassemble",
)
TIMEOUT = float(os.environ.get("MISERY_DECOMPILE_TIMEOUT", "60"))
USER_AGENT = os.environ.get("MISERY_DECOMPILE_AGENT", "KonstantClient/1.0")
MAX_SCRIPT_BYTES = 0x4000000
MAX_RESPONSE_BYTES = 32 * 1024 * 1024

ScriptType = Union[Literal[0, 1], str, Instance, None]


class DecompilerError(RuntimeError):
    """Raised when the decompile endpoint cannot be reached."""


class Decompiler:
    """Read script bytecode externally and post it to Konstant."""

    LOCAL = 0
    MODULE = 1

    def __init__(
        self,
        injector,
        decompile_url: str = DECOMPILE_URL,
        disassemble_url: str = DISASSEMBLE_URL,
        timeout: float = TIMEOUT,
        user_agent: str = USER_AGENT,
    ) -> None:
        self.injector = injector
        self.mem = injector.mem
        self.decompile_url = decompile_url
        self.disassemble_url = disassemble_url
        self.timeout = timeout
        self.user_agent = user_agent

    @classmethod
    def _normalize_type(cls, script_type: ScriptType, script: Instance) -> int:
        if script_type is None:
            name = script.class_name()
            return cls.MODULE if name == "ModuleScript" else cls.LOCAL
        if isinstance(script_type, int):
            return cls.MODULE if script_type else cls.LOCAL
        text = str(script_type).strip().lower()
        if text in ("1", "module", "modulescript", "module_script"):
            return cls.MODULE
        if text in ("0", "local", "localscript", "local_script", "script"):
            return cls.LOCAL
        raise ValueError(f"unknown script type: {script_type}")

    @staticmethod
    def _as_instance(script: ScriptType) -> Instance:
        if isinstance(script, Instance):
            return script
        if isinstance(script, str):
            return Instance(None, int(script, 0))
        return Instance(None, int(script))

    def read_bytecode(self, script: ScriptType, script_type: ScriptType = None) -> bytes:
        """Return signed Luau bytecode from a live LocalScript/ModuleScript."""
        offsets.ensure_loaded()
        inst = self._as_instance(script)
        if not inst.address:
            return b""
        inst.mem = self.mem

        kind = self._normalize_type(script_type, inst)
        script_offset = (
            offsets.script.localscript.pointer
            if kind == self.LOCAL
            else offsets.script.modulescript.pointer
        )
        ptr = self.mem.read_u64(inst.address + script_offset)
        if not ptr:
            return b""
        buf = self.mem.read_u64(ptr + offsets.script.pointer)
        size = self.mem.read_u64(ptr + offsets.script.size)
        if not buf or not size or size > MAX_SCRIPT_BYTES:
            return b""
        compressed = self.mem.read(buf, size)
        if not compressed:
            return b""
        try:
            return bytecode.unpack_rsb1(compressed)
        except Exception:
            return b""

    def call_api(self, endpoint: str, payload: bytes) -> str:
        """POST raw bytecode as text/plain and return the response body."""
        if not payload:
            return ""
        request = urllib.request.Request(
            endpoint,
            data=payload,
            headers={
                "Content-Type": "text/plain",
                "User-Agent": self.user_agent,
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(request, timeout=self.timeout) as response:
                body = response.read(MAX_RESPONSE_BYTES + 1)
        except urllib.error.HTTPError as exc:
            try:
                body = exc.read(MAX_RESPONSE_BYTES + 1)
            except Exception:
                body = b""
        except Exception as exc:
            raise DecompilerError(
                f"{type(exc).__name__}: {exc}"
            ) from exc
        if len(body) > MAX_RESPONSE_BYTES:
            raise DecompilerError("decompiler response too large")
        return body.decode("utf-8", "replace")

    def decompile_script(self, script: ScriptType, script_type: ScriptType = None) -> str:
        payload = self.read_bytecode(script, script_type)
        if not payload:
            return ""
        return self.call_api(self.decompile_url, payload)

    def disassemble_script(
        self, script: ScriptType, script_type: ScriptType = None
    ) -> str:
        payload = self.read_bytecode(script, script_type)
        if not payload:
            return ""
        return self.call_api(self.disassemble_url, payload)

    DecompileScript = decompile_script
    DisassembleScript = disassemble_script


__all__ = (
    "DECOMPILE_URL",
    "DISASSEMBLE_URL",
    "MAX_SCRIPT_BYTES",
    "Decompiler",
    "DecompilerError",
)
