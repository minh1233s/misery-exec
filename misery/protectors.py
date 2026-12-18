"""Detection and compatibility preludes for protected Roblox scripts.

Luarmor loaders and Luraph virtual machines are ordinary Luau source, but both
families probe the executor environment before running user code.  This module
marks a script as protected and enables the matching executor profile in the
in-game shim.  Detection is deliberately explicit: a URL/host marker or a
``-- misery:protector=<name>`` directive is required, so ordinary scripts never
get an executor identity they did not ask for.

Supported directives, anywhere in the source::

    -- misery:protector=luarmor
    -- misery:protector=luraph
    -- misery:profile=Synapse X
"""

from __future__ import annotations

import os
import re

LUARMOR = "luarmor"
LURAPH = "luraph"

_DIRECTIVE = re.compile(
    r"^\s*--\s*misery\s*:\s*(protector|profile)\s*=\s*(.+?)\s*$",
    re.IGNORECASE | re.MULTILINE,
)

_LUARMOR_MARKERS = (
    re.compile(r"luarmor\.net", re.IGNORECASE),
    re.compile(r"api\.luarmor\.net", re.IGNORECASE),
    re.compile(r"sdkapi-public\.luarmor\.net", re.IGNORECASE),
    re.compile(r"\bscript_key\s*=", re.IGNORECASE),
)

_LURAPH_MARKERS = (
    re.compile(r"\bluraph\b", re.IGNORECASE),
    re.compile(r"luraph(?:dev|net)?\.(?:com|dev|net)", re.IGNORECASE),
    re.compile(r"__luraph", re.IGNORECASE),
    re.compile(r"luraph[_ -]?vm", re.IGNORECASE),
)

_DEFAULT_PROFILES = {
    LUARMOR: "Synapse X",
    LURAPH: "Synapse X",
}


def _lua_string(value: str) -> str:
    value = (
        value.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\n", "\\n")
        .replace("\r", "\\r")
        .replace("\0", "\\0")
    )
    return '"' + value + '"'


def _directives(source: str) -> tuple[str, str]:
    kind = ""
    profile = ""
    for match in _DIRECTIVE.finditer(source):
        name = match.group(1).lower()
        value = match.group(2).strip()
        if name == "protector":
            candidate = value.lower()
            if candidate in (LUARMOR, "luarmor.net", "luarmor loader"):
                kind = LUARMOR
            elif candidate in (
                LURAPH,
                "luraph.net",
                "luraph obfuscator",
                "luraph vm",
                "luraphvm",
            ):
                kind = LURAPH
        elif name == "profile":
            profile = value
    return kind, profile


def detect(source: str) -> str:
    """Return ``'luarmor'``, ``'luraph'``, or an empty string."""
    kind, _ = _directives(source)
    if kind:
        return kind
    if any(pattern.search(source) for pattern in _LUARMOR_MARKERS):
        return LUARMOR
    if any(pattern.search(source) for pattern in _LURAPH_MARKERS):
        return LURAPH
    return ""


def profile_for(kind: str, source: str) -> str:
    """Return the executor name a protected script should observe."""
    _, profile = _directives(source)
    if profile:
        return profile[:64]
    env_name = f"MISERY_{kind.upper()}_EXECUTOR"
    value = os.environ.get(env_name, "").strip()
    if value:
        return value[:64]
    return _DEFAULT_PROFILES.get(kind, "misery")


def apply(source: str) -> str:
    """Prepend the compatibility prelude when the source is protected."""
    kind = detect(source)
    if not kind:
        return source

    profile = profile_for(kind, source)
    return (
        "local __misery_protection = getgenv().__misery_protection or {}\n"
        "getgenv().__misery_protection = __misery_protection\n"
        "__misery_protection.kind = " + _lua_string(kind) + "\n"
        "__misery_protection.profile = " + _lua_string(profile) + "\n"
        "local __misery_set_profile = getgenv().__misery_set_profile\n"
        "if type(__misery_set_profile) == 'function' then\n"
        "    pcall(__misery_set_profile, __misery_protection.profile)\n"
        "end\n" + source
    )
