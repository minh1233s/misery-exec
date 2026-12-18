"""Roblox client offsets, refreshed from the published headers.

Fallback values below are the last known-good snapshot.  The injection path
calls :func:`ensure_loaded`, which fetches, in order:

    https://nexus-auth.nexusunderground.workers.dev/offsets/latest/offsets.hpp
    https://heliynn.github.io/offsets.hpp
    https://getvexor.fyi/offsets.hpp
    https://nexus-auth.nexusunderground.workers.dev/offsets/latest/fflags.hpp

The first header that supplies a field wins.  Later headers fill gaps only, so
a stale mirror cannot overwrite a fresh value.  A failed fetch is non-fatal:
the embedded snapshot keeps the executor usable offline.

Environment overrides:
    MISERY_OFFSETS_URL      comma-separated replacement header list
    MISERY_FFLAGS_URL       replacement fflags header
    MISERY_OFFSETS_TIMEOUT  request timeout in seconds (default 8)
    MISERY_OFFSETS_OFFLINE  set to 1/true/yes to skip the fetch
"""

from __future__ import annotations

import os
import re
import threading
import urllib.request


class datamodel:
    pointer = 0x940D250
    real = 0x1F8
    direct_pointer = 0x8B039D8
    creator_id = 0x198
    script_context = 0x440
    require_bypass = 0xBC4
    game_loaded = 0x480
    job_id = 0x108
    place_id = 0x1A8
    place_version = 0x1C4
    primitive_count = 0x460
    server_ip = 0x5D0
    to_render_view1 = 0x1E0
    to_render_view2 = 0x8
    to_render_view3 = 0x28
    game_id = 0x1A0
    workspace = 0x168


class instance:
    vtable = 0x0
    self_ptr = 0x8
    control_block = 0x10
    class_desc = 0x18
    class_name = 0x8
    engine_context = 0x50
    parent = 0x60
    name = 0x68
    name_str = 0x0
    children_start = 0x70
    children_end = 0x8
    child_stride = 0x10
    children_control = 0x78
    value_base = 0xA0


class script:
    class localscript:
        pointer = 0x178

    class modulescript:
        module_state = 0x138
        pointer = 0x120
        core_script = 0x130
        detection = 0x138

    script_pointer = 0x178
    pointer = 0x18
    size = 0x28
    capacity = 0x30
    cache_key = 0x0


class player:
    local_player = 0x118


class fflag:
    enable_load_module = 0x86BF358


class visualengine:
    pointer = 0x8E87778
    fake_data_model = 0xAF0


PRIMARY_OFFSETS_URL = (
    "https://nexus-auth.nexusunderground.workers.dev/offsets/latest/offsets.hpp"
)
SECONDARY_OFFSETS_URLS = (
    "https://heliynn.github.io/offsets.hpp",
    "https://getvexor.fyi/offsets.hpp",
)
FFLAGS_URL = (
    "https://nexus-auth.nexusunderground.workers.dev/offsets/latest/fflags.hpp"
)

OFFSETS_URL = os.environ.get("MISERY_OFFSETS_URL", PRIMARY_OFFSETS_URL)
OFFSETS_TIMEOUT = float(os.environ.get("MISERY_OFFSETS_TIMEOUT", "8"))
OFFLINE = os.environ.get("MISERY_OFFSETS_OFFLINE", "").lower() in (
    "1",
    "true",
    "yes",
)

_COMMENT = re.compile(r"/\*.*?\*/|//[^\n]*", re.S)
_TOKEN = re.compile(
    r"namespace\s+(?P<ns>[A-Za-z_]\w*)\s*\{"
    r"|(?P<close>\})"
    r"|(?:(?:inline|static)\s+)*constexpr\s+uintptr_t\s+"
    r"(?P<name>[A-Za-z_]\w*)\s*=\s*"
    r"(?P<value>0x[0-9a-fA-F]+|\d+)\s*;"
)
_CLIENT_VERSION = re.compile(r'ClientVersion\s*=\s*"([^"]+)"')
_UINT64 = (1 << 64) - 1

_LOCK = threading.Lock()
_ATTEMPTED = False
_LOADED = False
_APPLIED: set[str] = set()
CLIENT_VERSION = ""
LAST_SOURCE = ""


_FIELD_MAP: dict[tuple[str, str], tuple] = {
    ("datamodel", "creatorid"): (datamodel, "creator_id"),
    ("datamodel", "gameid"): (datamodel, "game_id"),
    ("datamodel", "gameloaded"): (datamodel, "game_loaded"),
    ("datamodel", "jobid"): (datamodel, "job_id"),
    ("datamodel", "placeid"): (datamodel, "place_id"),
    ("datamodel", "placeversion"): (datamodel, "place_version"),
    ("datamodel", "primitivecount"): (datamodel, "primitive_count"),
    ("datamodel", "serverip"): (datamodel, "server_ip"),
    ("datamodel", "torenderview1"): (datamodel, "to_render_view1"),
    ("datamodel", "torenderview2"): (datamodel, "to_render_view2"),
    ("datamodel", "torenderview3"): (datamodel, "to_render_view3"),
    ("datamodel", "workspace"): (datamodel, "workspace"),
    ("datamodel", "pointer"): (datamodel, "direct_pointer"),
    ("fakedatamodel", "pointer"): (datamodel, "pointer"),
    ("fakedatamodel", "realdatamodel"): (datamodel, "real"),
    ("instance", "this"): (instance, "self_ptr"),
    ("instance", "ctrl"): (instance, "control_block"),
    ("instance", "classdescriptor"): (instance, "class_desc"),
    ("instance", "classname"): (instance, "class_name"),
    ("instance", "parent"): (instance, "parent"),
    ("instance", "namecontainer"): (instance, "name"),
    ("instance", "name"): (instance, "name_str"),
    ("instance", "childrenstart"): (instance, "children_start"),
    ("instance", "childrenend"): (instance, "children_end"),
    ("instance", "childrenstride"): (instance, "child_stride"),
    ("instance", "childstride"): (instance, "child_stride"),
    ("script", "bytecode"): (script, "script_pointer"),
    ("localscript", "bytecode"): (script, "localscript", "pointer"),
    ("modulescript", "bytecode"): (script, "modulescript", "pointer"),
    ("bytecode", "pointer"): (script, "pointer"),
    ("bytecode", "size"): (script, "size"),
    ("bytecode", "capacity"): (script, "capacity"),
    ("player", "localplayer"): (player, "local_player"),
    ("visualengine", "pointer"): (visualengine, "pointer"),
    ("visualengine", "fakedatamodel"): (visualengine, "fake_data_model"),
    ("scriptcontext", "requirebypass"): (datamodel, "require_bypass"),
    ("fflags", "enableloadmodule"): (fflag, "enable_load_module"),
    ("fflags", "fflagenableloadmodule"): (fflag, "enable_load_module"),
}


def parse_header(text: str) -> dict[str, dict[str, int]]:
    """Parse ``namespace/name = value`` entries from an offsets header."""
    values: dict[str, dict[str, int]] = {}
    stack: list[str] = []
    for match in _TOKEN.finditer(_COMMENT.sub("", text)):
        if match.group("ns"):
            stack.append(match.group("ns").lower())
            continue
        if match.group("close"):
            if stack:
                stack.pop()
            continue
        path = [part for part in stack if part != "offsets"]
        namespace = ".".join(path) if path else "global"
        value = int(match.group("value"), 0)
        if 0 <= value <= _UINT64:
            values.setdefault(namespace, {})[match.group("name")] = value
    return values


def parse_client_version(text: str) -> str:
    match = _CLIENT_VERSION.search(text)
    return match.group(1) if match else ""


def _assign(path: tuple, value: int) -> None:
    target = path[0]
    for attr in path[1:-1]:
        target = getattr(target, attr)
    setattr(target, path[-1], value)


def _apply(values: dict[str, dict[str, int]], fill_only: bool = False) -> int:
    applied = 0
    for namespace, fields in values.items():
        for name, value in fields.items():
            key = (namespace, name.lower())
            path = _FIELD_MAP.get(key)
            if path is None:
                continue
            applied_key = f"{namespace}.{name.lower()}"
            if fill_only and applied_key in _APPLIED:
                continue
            _assign(path, value)
            _APPLIED.add(applied_key)
            applied += 1
    return applied


def _source_urls() -> list[str]:
    raw = os.environ.get("MISERY_OFFSETS_URL", "").strip()
    if raw:
        urls = [part.strip() for part in re.split(r"[,\s]+", raw) if part.strip()]
    else:
        urls = [PRIMARY_OFFSETS_URL, *SECONDARY_OFFSETS_URLS]

    fflags = os.environ.get("MISERY_FFLAGS_URL", FFLAGS_URL).strip()
    if fflags and fflags not in urls:
        urls.append(fflags)
    return urls


def _fetch(url: str, timeout: float) -> str:
    request = urllib.request.Request(url, headers={"User-Agent": "misery/0.1"})
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return response.read().decode("utf-8", "replace")


def refresh(url: str | None = None, timeout: float | None = None) -> bool:
    """Fetch the header chain and apply it. Returns True if anything landed."""
    global _LOADED, CLIENT_VERSION, LAST_SOURCE
    if OFFLINE:
        return False

    urls = [url] if url else _source_urls()
    timeout = OFFSETS_TIMEOUT if timeout is None else timeout
    applied = 0
    loaded: list[str] = []

    with _LOCK:
        _APPLIED.clear()
        CLIENT_VERSION = ""
        LAST_SOURCE = ""
        for index, source in enumerate(urls):
            try:
                text = _fetch(source, timeout)
            except Exception:
                continue
            version = parse_client_version(text)
            if version:
                CLIENT_VERSION = version
            count = _apply(parse_header(text), fill_only=(index > 0))
            if count:
                applied += count
                loaded.append(source.rsplit("/", 1)[-1] or source)
        LAST_SOURCE = ", ".join(loaded)
        _LOADED = applied > 0
        return _LOADED


def ensure_loaded(force: bool = False) -> bool:
    """Fetch the header chain once per process (or again with ``force``)."""
    global _ATTEMPTED
    if OFFLINE:
        return False
    if _LOADED and not force:
        return True
    if _ATTEMPTED and not force:
        return _LOADED
    _ATTEMPTED = True
    return refresh()
