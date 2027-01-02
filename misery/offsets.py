"""Roblox client offsets, refreshed from the published headers.

Fallback values below are the last known-good snapshot.  The injection path
calls :func:`ensure_loaded`, which fetches, in order:

    https://getvexor.fyi/offsets.hpp
    https://nexus-auth.nexusunderground.workers.dev/offsets/latest/offsets.hpp
    https://heliynn.github.io/offsets.hpp
    https://nexus-auth.nexusunderground.workers.dev/offsets/latest/fflags.hpp

Headers that name the live client version are preferred over stale mirrors.
When several headers match, every mapped field is decided by majority vote
(source order breaks ties), so a single outlier header cannot poison a value.
Every header's bytecode layout is kept in :data:`SCRIPT_LAYOUTS` so the
injector can validate candidates against the live module before writing.
A failed fetch is non-fatal: the embedded snapshot keeps the executor usable.

Environment overrides:
    MISERY_OFFSETS_URL      comma-separated replacement header list
    MISERY_FFLAGS_URL       replacement fflags header
    MISERY_OFFSETS_TIMEOUT  request timeout in seconds (default 8)
    MISERY_OFFSETS_OFFLINE  set to 1/true/yes to skip the fetch
"""

from __future__ import annotations

import ctypes
import os
import re
import struct
import threading
import urllib.request


class datamodel:
    pointer = 0x940D350
    real = 0x1F8
    creator_id = 0x198
    game_id = 0x1A0
    game_loaded = 0x480
    job_id = 0x108
    place_id = 0x1A8
    place_version = 0x1C4
    primitive_count = 0x460
    server_ip = 0x5D0
    to_render_view1 = 0x1E0
    to_render_view2 = 0x8
    to_render_view3 = 0x28
    workspace = 0x168
    script_context = 0x440
    require_bypass = 0xBC4
    game_id_alt = 0x1A0


class instance:
    vtable = 0x0
    self_ptr = 0x8
    control_block = 0x10
    class_desc = 0x18
    class_base = 0x1B8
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
    attribute_count = 0x10
    attribute_extensions = 0x38
    attribute_slots = 0x8
    attribute_to_next = 0x58
    attribute_to_type = 0x8
    attribute_to_value = 0x18
    attribute_type_name = 0x8


class script:
    class localscript:
        pointer = 0x178
        guid = 0xB8
        hash = 0x188

    class modulescript:
        module_state = 0x138
        pointer = 0x120
        core_script = 0x130
        detection = 0x138
        guid = 0xB8

    script_pointer = 0x178
    pointer = 0x18
    size = 0x28
    capacity = 0x30
    cache_key = 0x0


class player:
    local_player = 0x118
    account_age = 0x394
    camera_mode = 0x3A8
    display_name = 0x120
    health_display_distance = 0x3D0
    locale_id = 0x790
    max_zoom_distance = 0x3A0
    min_zoom_distance = 0x3A4
    model_instance = 0x2D0
    mouse = 0x1390
    name_display_distance = 0x3E0
    team = 0x310
    team_color = 0x3EC
    user_id = 0xB8


class fflag:
    enable_load_module = 0x86BF358


class visualengine:
    pointer = 0x8E87878
    fake_data_model = 0xAF0
    dimensions = 0xB10
    render_view = 0xC50
    view_matrix = 0x1B0


class scriptcontext:
    lua_threads = 0x3B0
    lua_vm_stride = 0x320


# Credoxy auto-updated dumps are the primary source.  The key is sent as
# X-API-Key on every request to the Credoxy host; separate headers carry
# different halves of the offset set (world/instance vs external models).
CREDOXY_BASE = os.environ.get(
    "MISERY_CREDOXY_URL", "https://offsets.credosdev.lol"
).rstrip("/")
CREDOXY_KEY = os.environ.get(
    "MISERY_CREDOXY_KEY", "credoxy_c387e4b43b6cab17603b"
)
PRIMARY_OFFSETS_URL = f"{CREDOXY_BASE}/api/preview/latest/offsets.hpp"
SECONDARY_OFFSETS_URLS = (
    f"{CREDOXY_BASE}/api/preview/latest/external.hpp",
)
FFLAGS_URL = f"{CREDOXY_BASE}/api/preview/latest/fflags.hpp"

OFFSETS_URL = os.environ.get("MISERY_OFFSETS_URL", PRIMARY_OFFSETS_URL)
OFFSETS_TIMEOUT = float(os.environ.get("MISERY_OFFSETS_TIMEOUT", "12"))
OFFLINE = os.environ.get("MISERY_OFFSETS_OFFLINE", "").lower() in (
    "1",
    "true",
    "yes",
)


def exe_file_version(path: str) -> str:
    """FileVersion string of an executable, '' if unreadable (no GUI, ctypes only)."""
    import ctypes.wintypes as wt

    version = ctypes.WinDLL("version", use_last_error=True)
    size = version.GetFileVersionInfoSizeW(path, None)
    if not size:
        return ""
    data = ctypes.create_string_buffer(size)
    if not version.GetFileVersionInfoW(path, 0, size, data):
        return ""
    value = ctypes.c_void_p()
    vlen = wt.UINT()
    # \VarFileInfo\Translation -> (langid, codepage); the matching
    # StringFileInfo subblock is named with both, lowercase hex.
    if not version.VerQueryValueW(
            data, "\\VarFileInfo\\Translation", ctypes.byref(value),
            ctypes.byref(vlen)) or vlen.value < 4:
        return ""
    langid, codepage = struct.unpack_from(
        "<HH", data.raw, value.value - ctypes.addressof(data))
    sub = f"\\StringFileInfo\\{langid:04x}{codepage:04x}\\FileVersion"
    if not version.VerQueryValueW(
            data, sub, ctypes.byref(value), ctypes.byref(vlen)):
        return ""
    off = value.value - ctypes.addressof(data)
    return ctypes.wstring_at(ctypes.addressof(data) + off, vlen.value - 1)


def version_mismatch(exe_version: str, feed_version: str,
                     exe_path: str = "") -> bool:
    """True when the running client differs from the offsets header's version.

    Headers publish either a numeric FileVersion ("0.742.0.7421053") or the
    install folder identifier ("version-c1f9d027352b4852").  Numeric versions
    compare against the exe's FileVersion; folder identifiers compare against
    the image path.
    """

    feed = (feed_version or "").strip().lower()
    if feed.startswith("version-"):
        live_id = client_version_id(exe_path)
        return bool(live_id and live_id != feed)

    def nums(text: str) -> tuple:
        parts = re.findall(r"\d+", text or "")
        return tuple(int(p) for p in parts[:4]) if len(parts) >= 4 else ()

    a, b = nums(exe_version), nums(feed_version)
    return bool(a and b and a != b)

_COMMENT = re.compile(r"/\*.*?\*/|//[^\n]*", re.S)
_TOKEN = re.compile(
    r"namespace\s+(?P<ns>[A-Za-z_]\w*)\s*\{"
    r"|(?P<close>\})"
    r"|(?:(?:inline|static)\s+)*(?:constexpr|const)\s+uintptr_t\s+"
    r"(?P<name>[A-Za-z_]\w*)\s*=\s*"
    r"(?:REBASE\s*\(\s*)?"
    r"(?P<value>0x[0-9a-fA-F]+|\d+)\s*\)?\s*;"
)
_CLIENT_VERSION = re.compile(r'ClientVersion\s*=\s*"([^"]+)"')
_VERSION_ID = re.compile(r"version-[0-9a-fA-F]+")
_UINT64 = (1 << 64) - 1

_LOCK = threading.Lock()
_ATTEMPTED = False
_LOADED = False
_APPLIED: set[str] = set()
_SOURCE_HEADERS: list[tuple[str, str, dict[str, dict[str, int]]]] = []
_LIVE_VERSION_ID = ""
CLIENT_VERSION = ""
LAST_SOURCE = ""
# Bytecode struct layouts seen across the fetched headers, best-supported
# first.  Each entry: module_bytecode, pointer, size, capacity, cache_key,
# source, version, votes.
SCRIPT_LAYOUTS: list[dict] = []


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
    ("datamodel", "scriptcontext"): (datamodel, "script_context"),
    ("datamodel", "requirebypass"): (datamodel, "require_bypass"),
    ("datamodel", "gameid_alt"): (datamodel, "game_id_alt"),
    ("datamodel", "fakedm"): (datamodel, "pointer"),
    ("datamodel", "datamodel"): (datamodel, "real"),
    ("datamodel", "localplayer"): (player, "local_player"),
    ("bytecode", "localscriptbytecode"): (script.localscript, "pointer"),
    ("bytecode", "modulescriptbytecode"): (script.modulescript, "pointer"),
    ("extraspace", "requirebypass"): (datamodel, "require_bypass"),
    ("extraspace", "iscorescript"): (script.modulescript, "core_script"),
    ("extraspace", "corestate"): (script.modulescript, "module_state"),
    ("fakedatamodel", "pointer"): (datamodel, "pointer"),
    ("fakedatamodel", "realdatamodel"): (datamodel, "real"),
    ("instance", "this"): (instance, "self_ptr"),
    ("instance", "ctrl"): (instance, "control_block"),
    ("instance", "classdescriptor"): (instance, "class_desc"),
    ("instance", "classbase"): (instance, "class_base"),
    ("instance", "classname"): (instance, "class_name"),
    ("instance", "enginecontext"): (instance, "engine_context"),
    ("instance", "parent"): (instance, "parent"),
    ("instance", "namecontainer"): (instance, "name"),
    ("instance", "name"): (instance, "name_str"),
    ("instance", "childrenstart"): (instance, "children_start"),
    ("instance", "childrenend"): (instance, "children_end"),
    ("instance", "childrenstride"): (instance, "child_stride"),
    ("instance", "childstride"): (instance, "child_stride"),
    ("instance", "childrencontrol"): (instance, "children_control"),
    ("instance", "valuebase"): (instance, "value_base"),
    ("instance", "attributecount"): (instance, "attribute_count"),
    ("instance", "attributeextensions"): (instance, "attribute_extensions"),
    ("instance", "attributeslots"): (instance, "attribute_slots"),
    ("instance", "attributetonext"): (instance, "attribute_to_next"),
    ("instance", "attributetotype"): (instance, "attribute_to_type"),
    ("instance", "attributetovalue"): (instance, "attribute_to_value"),
    ("instance", "attributetypename"): (instance, "attribute_type_name"),
    ("script", "bytecode"): (script, "script_pointer"),
    ("localscript", "bytecode"): (script.localscript, "pointer"),
    ("localscript", "guid"): (script.localscript, "guid"),
    ("localscript", "hash"): (script.localscript, "hash"),
    ("modulescript", "bytecode"): (script.modulescript, "pointer"),
    ("modulescript", "modulestate"): (script.modulescript, "module_state"),
    ("modulescript", "corescript"): (script.modulescript, "core_script"),
    ("modulescript", "detection"): (script.modulescript, "detection"),
    ("modulescript", "guid"): (script.modulescript, "guid"),
    ("bytecode", "pointer"): (script, "pointer"),
    ("bytecode", "size"): (script, "size"),
    ("bytecode", "capacity"): (script, "capacity"),
    ("bytecode", "cachekey"): (script, "cache_key"),
    ("player", "localplayer"): (player, "local_player"),
    ("player", "accountage"): (player, "account_age"),
    ("player", "cameramode"): (player, "camera_mode"),
    ("player", "displayname"): (player, "display_name"),
    ("player", "healthdisplaydistance"): (player, "health_display_distance"),
    ("player", "localeid"): (player, "locale_id"),
    ("player", "maxzoomdistance"): (player, "max_zoom_distance"),
    ("player", "minzoomdistance"): (player, "min_zoom_distance"),
    ("player", "modelinstance"): (player, "model_instance"),
    ("player", "mouse"): (player, "mouse"),
    ("player", "namedisplaydistance"): (player, "name_display_distance"),
    ("player", "team"): (player, "team"),
    ("player", "teamcolor"): (player, "team_color"),
    ("player", "userid"): (player, "user_id"),
    ("visualengine", "pointer"): (visualengine, "pointer"),
    ("visualengine", "fakedatamodel"): (visualengine, "fake_data_model"),
    ("visualengine", "dimensions"): (visualengine, "dimensions"),
    ("visualengine", "renderview"): (visualengine, "render_view"),
    ("visualengine", "viewmatrix"): (visualengine, "view_matrix"),
    ("scriptcontext", "luathreads"): (scriptcontext, "lua_threads"),
    ("scriptcontext", "luavmstride"): (scriptcontext, "lua_vm_stride"),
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
        # Credoxy headers wrap everything in `namespace Credoxy`; older feeds
        # use `namespace offsets`.  Either wrapper is dropped so field names
        # land in the same flat namespace keys the map expects.
        path = [part for part in stack if part not in ("offsets", "credoxy")]
        namespace = ".".join(path) if path else "global"
        value = int(match.group("value"), 0)
        # 0 means "not dumped" in Credoxy headers; never overwrite a good
        # default with a missing value.
        if 0 < value <= _UINT64:
            values.setdefault(namespace, {})[match.group("name")] = value
    return values


def parse_client_version(text: str) -> str:
    match = _CLIENT_VERSION.search(text)
    if match:
        return match.group(1)
    # Credoxy headers carry `// version-<hash>` in the banner
    version_id = _VERSION_ID.search(text)
    return version_id.group(0) if version_id else ""


def client_version_id(path: str) -> str:
    """Install-folder version id ("version-c1f9...") from an executable path."""
    match = _VERSION_ID.search(path or "")
    return match.group(0).lower() if match else ""


def set_live_version_id(version_id: str) -> None:
    """Tell the offset pipeline which client version is actually running.

    Re-applies the already-fetched headers with the matching version first and
    rebuilds the bytecode layout candidates.  No network traffic.
    """
    global _LIVE_VERSION_ID, _LOADED
    version_id = (version_id or "").strip().lower()
    if not version_id or version_id == _LIVE_VERSION_ID:
        return
    _LIVE_VERSION_ID = version_id
    with _LOCK:
        if _SOURCE_HEADERS:
            applied = _apply_entries(_ordered_entries())
            _LOADED = applied > 0


def live_version_id() -> str:
    return _LIVE_VERSION_ID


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


def _is_credoxy(url: str) -> bool:
    return url.startswith(CREDOXY_BASE + "/") or "credosdev.lol" in url


def _fetch(url: str, timeout: float) -> str:
    headers = {"User-Agent": "misery/0.1"}
    if _is_credoxy(url) and CREDOXY_KEY:
        headers["X-API-Key"] = CREDOXY_KEY
    request = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return response.read().decode("utf-8", "replace")


def _source_name(url: str) -> str:
    rest = url.split("://", 1)[-1]
    host = rest.split("/", 1)[0]
    name = rest.rsplit("/", 1)[-1]
    return f"{host}/{name}" if host and name and host != name else (name or url)


def _header_layout(values: dict[str, dict[str, int]], source: str,
                   version: str):
    """Bytecode struct layout described by one header, None if incomplete."""
    mod = {k.lower(): v for k, v in values.get("modulescript", {}).items()}
    bc = {k.lower(): v for k, v in values.get("bytecode", {}).items()}
    # Credoxy puts the script bytecode fields under `Bytecode.*`
    # (ModuleScriptByteCode / LocalScriptByteCode); older feeds use a
    # ModuleScript namespace.  Accept either shape.
    module_bytecode = mod.get("bytecode") or bc.get("modulescriptbytecode")
    pointer = bc.get("pointer")
    size = bc.get("size")
    if not module_bytecode or not pointer or not size:
        return None
    return {
        "module_bytecode": module_bytecode,
        "pointer": pointer,
        "size": size,
        "capacity": bc.get("capacity"),
        "cache_key": bc.get("cachekey"),
        "source": source,
        "version": version,
    }


def _ordered_entries(entries=None):
    """Headers matching the live client version first, then the rest."""
    entries = list(_SOURCE_HEADERS if entries is None else entries)
    if not _LIVE_VERSION_ID:
        return entries
    matched = [e for e in entries if (e[1] or "").lower() == _LIVE_VERSION_ID]
    if not matched:
        return entries
    rest = [e for e in entries if (e[1] or "").lower() != _LIVE_VERSION_ID]
    return matched + rest


def _rebuild_layouts(entries) -> None:
    layouts: list[dict] = []
    index: dict[tuple, int] = {}
    for url, version, values in entries:
        layout = _header_layout(values, _source_name(url), version)
        if layout is None:
            continue
        key = (layout["module_bytecode"], layout["pointer"], layout["size"],
               layout["capacity"], layout["cache_key"])
        if key in index:
            layouts[index[key]]["votes"] += 1
            continue
        layout["votes"] = 1
        index[key] = len(layouts)
        layouts.append(layout)
    layouts.sort(key=lambda item: -item["votes"])
    SCRIPT_LAYOUTS[:] = layouts


def _apply_entries(entries) -> int:
    """Apply majority-voted values from the ordered headers."""
    global CLIENT_VERSION, LAST_SOURCE
    _APPLIED.clear()
    client_version = ""
    loaded: list[str] = []
    votes: dict[tuple[str, str], dict[int, list[int]]] = {}
    for order, (url, version, values) in enumerate(entries):
        if not client_version and version:
            client_version = version
        loaded.append(_source_name(url))
        for namespace, fields in values.items():
            for name, value in fields.items():
                key = (namespace, name.lower())
                if key not in _FIELD_MAP:
                    continue
                bucket = votes.setdefault(key, {})
                slot = bucket.setdefault(value, [0, order])
                slot[0] += 1
                slot[1] = min(slot[1], order)

    applied = 0
    for key, bucket in votes.items():
        value = max(bucket.items(), key=lambda kv: (kv[1][0], -kv[1][1]))[0]
        _assign(_FIELD_MAP[key], value)
        _APPLIED.add(f"{key[0]}.{key[1]}")
        applied += 1

    _rebuild_layouts(entries)
    CLIENT_VERSION = client_version
    LAST_SOURCE = ", ".join(loaded)
    return applied


def refresh(url: str | None = None, timeout: float | None = None) -> bool:
    """Fetch the header chain and apply it. Returns True if anything landed."""
    global _LOADED
    if OFFLINE:
        return False

    urls = [url] if url else _source_urls()
    timeout = OFFSETS_TIMEOUT if timeout is None else timeout
    results: list = [None] * len(urls)

    def fetch_one(index: int, source: str) -> None:
        try:
            text = _fetch(source, timeout)
        except Exception:
            return
        results[index] = (source, parse_client_version(text), parse_header(text))

    if len(urls) > 1:
        from concurrent.futures import ThreadPoolExecutor
        with ThreadPoolExecutor(max_workers=min(4, len(urls))) as pool:
            list(pool.map(lambda pair: fetch_one(*pair), enumerate(urls)))
    else:
        for pair in enumerate(urls):
            fetch_one(*pair)

    entries = [item for item in results if item is not None]
    with _LOCK:
        _SOURCE_HEADERS[:] = entries
        applied = _apply_entries(_ordered_entries(entries))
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


def dump_offsets() -> dict:
    """Return the current offsets as a nested dict."""
    return {
        "datamodel": {
            "pointer": datamodel.pointer,
            "real": datamodel.real,
            "creator_id": datamodel.creator_id,
            "game_id": datamodel.game_id,
            "game_loaded": datamodel.game_loaded,
            "job_id": datamodel.job_id,
            "place_id": datamodel.place_id,
            "place_version": datamodel.place_version,
            "primitive_count": datamodel.primitive_count,
            "server_ip": datamodel.server_ip,
            "to_render_view1": datamodel.to_render_view1,
            "to_render_view2": datamodel.to_render_view2,
            "to_render_view3": datamodel.to_render_view3,
            "workspace": datamodel.workspace,
            "script_context": datamodel.script_context,
            "require_bypass": datamodel.require_bypass,
        },
        "instance": {
            "vtable": instance.vtable,
            "self_ptr": instance.self_ptr,
            "control_block": instance.control_block,
            "class_desc": instance.class_desc,
            "class_base": instance.class_base,
            "class_name": instance.class_name,
            "engine_context": instance.engine_context,
            "parent": instance.parent,
            "name": instance.name,
            "name_str": instance.name_str,
            "children_start": instance.children_start,
            "children_end": instance.children_end,
            "child_stride": instance.child_stride,
            "children_control": instance.children_control,
            "value_base": instance.value_base,
            "attribute_count": instance.attribute_count,
            "attribute_extensions": instance.attribute_extensions,
            "attribute_slots": instance.attribute_slots,
            "attribute_to_next": instance.attribute_to_next,
            "attribute_to_type": instance.attribute_to_type,
            "attribute_to_value": instance.attribute_to_value,
            "attribute_type_name": instance.attribute_type_name,
        },
        "script": {
            "script_pointer": script.script_pointer,
            "pointer": script.pointer,
            "size": script.size,
            "capacity": script.capacity,
            "cache_key": script.cache_key,
            "localscript": {
                "pointer": script.localscript.pointer,
                "guid": script.localscript.guid,
                "hash": script.localscript.hash,
            },
            "modulescript": {
                "pointer": script.modulescript.pointer,
                "module_state": script.modulescript.module_state,
                "core_script": script.modulescript.core_script,
                "detection": script.modulescript.detection,
                "guid": script.modulescript.guid,
            },
        },
        "player": {
            "local_player": player.local_player,
            "account_age": player.account_age,
            "camera_mode": player.camera_mode,
            "display_name": player.display_name,
            "health_display_distance": player.health_display_distance,
            "locale_id": player.locale_id,
            "max_zoom_distance": player.max_zoom_distance,
            "min_zoom_distance": player.min_zoom_distance,
            "model_instance": player.model_instance,
            "mouse": player.mouse,
            "name_display_distance": player.name_display_distance,
            "team": player.team,
            "team_color": player.team_color,
            "user_id": player.user_id,
        },
        "fflag": {"enable_load_module": fflag.enable_load_module},
        "visualengine": {
            "pointer": visualengine.pointer,
            "fake_data_model": visualengine.fake_data_model,
            "dimensions": visualengine.dimensions,
            "render_view": visualengine.render_view,
            "view_matrix": visualengine.view_matrix,
        },
        "scriptcontext": {
            "lua_threads": scriptcontext.lua_threads,
            "lua_vm_stride": scriptcontext.lua_vm_stride,
        },
        "client_version": CLIENT_VERSION,
        "last_source": LAST_SOURCE,
    }


def dump_json() -> str:
    """Return the current offsets as pretty-printed JSON."""
    import json
    return json.dumps(dump_offsets(), indent=2)


def dump_minh_format() -> str:
    """Return the current offsets as a C++ header in minh dumper format (Update.h)."""
    import time
    
    # Build the namespace map matching minh dumper structure
    local_map = {}
    
    # FakeDataModel
    fdm_fields = {}
    if datamodel.pointer:
        fdm_fields["Pointer"] = datamodel.pointer
    if datamodel.real:
        fdm_fields["RealDataModel"] = datamodel.real
    if fdm_fields:
        local_map[("FakeDataModel",)] = fdm_fields
    
    # DataModel
    dm_fields = {}
    if datamodel.creator_id:
        dm_fields["CreatorId"] = datamodel.creator_id
    if datamodel.game_id:
        dm_fields["GameId"] = datamodel.game_id
    if datamodel.game_loaded:
        dm_fields["GameLoaded"] = datamodel.game_loaded
    if datamodel.job_id:
        dm_fields["JobId"] = datamodel.job_id
    if datamodel.place_id:
        dm_fields["PlaceId"] = datamodel.place_id
    if datamodel.place_version:
        dm_fields["PlaceVersion"] = datamodel.place_version
    if datamodel.primitive_count:
        dm_fields["PrimitiveCount"] = datamodel.primitive_count
    if datamodel.server_ip:
        dm_fields["ServerIP"] = datamodel.server_ip
    if datamodel.to_render_view1:
        dm_fields["ToRenderView1"] = datamodel.to_render_view1
    if datamodel.to_render_view2:
        dm_fields["ToRenderView2"] = datamodel.to_render_view2
    if datamodel.to_render_view3:
        dm_fields["ToRenderView3"] = datamodel.to_render_view3
    if datamodel.workspace:
        dm_fields["Workspace"] = datamodel.workspace
    if dm_fields:
        local_map[("DataModel",)] = dm_fields
    
    # Instance
    inst_fields = {}
    if instance.self_ptr:
        inst_fields["This"] = instance.self_ptr
    if instance.class_desc:
        inst_fields["ClassDescriptor"] = instance.class_desc
    if instance.class_name:
        inst_fields["ClassName"] = instance.class_name
    if instance.parent:
        inst_fields["Parent"] = instance.parent
    if instance.name:
        inst_fields["NameContainer"] = instance.name
    if instance.children_start:
        inst_fields["ChildrenStart"] = instance.children_start
    if instance.children_end:
        inst_fields["ChildrenEnd"] = instance.children_end
    if inst_fields:
        local_map[("Instance",)] = inst_fields
    
    # Script / Bytecode
    script_fields = {}
    if script.script_pointer:
        script_fields["ByteCode"] = script.script_pointer
    if script.pointer:
        script_fields["Pointer"] = script.pointer
    if script.size:
        script_fields["Size"] = script.size
    if script.capacity:
        script_fields["Capacity"] = script.capacity
    if script.cache_key:
        script_fields["CacheKey"] = script.cache_key
    if script.localscript.pointer:
        script_fields["LocalScriptByteCode"] = script.localscript.pointer
    if script.modulescript.pointer:
        script_fields["ModuleScriptByteCode"] = script.modulescript.pointer
    if script_fields:
        local_map[("Script",)] = script_fields
    
    # Player
    if player.local_player:
        local_map[("Player",)] = {"LocalPlayer": player.local_player}
    
    # FFlags
    if fflag.enable_load_module:
        local_map[("FFlags",)] = {"EnableLoadModule": fflag.enable_load_module}
    
    # VisualEngine
    ve_fields = {}
    if visualengine.pointer:
        ve_fields["Pointer"] = visualengine.pointer
    if visualengine.fake_data_model:
        ve_fields["FakeDataModel"] = visualengine.fake_data_model
    if ve_fields:
        local_map[("VisualEngine",)] = ve_fields
    
    # Build the header using minh dumper's template format
    version = CLIENT_VERSION or "unknown"
    elapsed_ms = 0
    
    # The template matches minh dumper's Update.h format
    template = """#pragma once
#include <cstdint>
#include <memory>

#ifndef NOMINMAX
#define NOMINMAX
#endif

#include "Encryptions.h"
#include <Windows.h>

#define volt( Address ) ( Address + reinterpret_cast<uintptr_t>( GetModuleHandleA( nullptr ) ) )

struct lua_State;

namespace RBX
{
	struct Identity;
	struct SecurityContext;
	struct Variant;
}

namespace Update
{

	namespace LuaU
	{

		const uintptr_t LuaO_nilobject = volt( {LuaO_NilObject} );
		const uintptr_t LuaH_dummynode = volt( {LuaH_dummynode} );
		const uintptr_t LuaVMLoad = volt( {LuaVMLoad} );
		const uintptr_t OpCodeLookupTable = volt( {OpCodeLookupTable} );
		const uintptr_t LuauExecute = volt( {Luau_Execute} );
		const uintptr_t SCResume = volt( {SC_Resume} );
	}

	namespace Roblox
	{

		const uintptr_t Print = volt( {Print} );
		const uintptr_t LuaDThrow = volt( {LuaD_Throw} );
		constexpr uintptr_t SC2Resume = 0x8f0;
		constexpr uintptr_t RequireBypass = 0x975;

		const uintptr_t ChildrenStart = {ChildrenStart};
		const uintptr_t GameLoaded = {GameLoaded};

		namespace DataModel
		{

			inline const uintptr_t FakeDataModel = volt( {FakeDataModel_Pointer} );
			inline constexpr uintptr_t RealDataModel = {RealDataModel};
			inline constexpr uintptr_t ScriptContext = 0x440;
		}

		namespace Security
		{

			inline const uintptr_t CurrentContext = volt( {CurrentContext} );

			inline const uintptr_t IdentityCapabilities = volt( {IdentityCapabilities} );
		}

		namespace Network
		{

			inline constexpr uint32_t TimeStamp = 0xb43cfb4c;
			inline const uintptr_t SerializePing = volt( {SerializePing} );
			inline const uintptr_t SendRaw = volt( {SendRaw} );
			inline const uintptr_t SendStream = volt( {SendStream} );
			inline const uintptr_t SendShared = volt( {SendShared} );
			inline constexpr uint8_t SerializeEntry[] = {{ 0x48, 0x89, 0x54, 0x24, 0x10, 0x48, 0x89, 0x4c, 0x24, 0x08, 0x55, 0x53, 0x56, 0x57 }};
			inline constexpr uint8_t RawEntry[] = {{ 0x40, 0x53, 0x55, 0x57, 0x41, 0x54, 0x41, 0x56, 0x41, 0x57, 0x48, 0x81, 0xec, 0xa8, 0, 0, 0 }};
			inline constexpr uint8_t StreamEntry[] = {{ 0x40, 0x53, 0x41, 0x54, 0x41, 0x55, 0x41, 0x56, 0x41, 0x57, 0x48, 0x81, 0xec, 0xb0, 0, 0, 0 }};
			inline constexpr uint8_t SharedEntry[] = {{ 0x40, 0x53, 0x56, 0x41, 0x54, 0x41, 0x55, 0x41, 0x56, 0x41, 0x57, 0x48, 0x81, 0xec, 0xa8, 0, 0, 0 }};

			namespace Stream
			{
				inline constexpr uintptr_t Data = 0x10;
				inline constexpr uintptr_t Size = 0x30;
				inline constexpr uintptr_t Capacity = 0x34;
				inline constexpr uintptr_t Unaligned = 0x3c;
			}

			namespace AbstractStream
			{
				inline constexpr uintptr_t Data = 0x08;
				inline constexpr uintptr_t Size = 0x10;
			}
		}

		namespace Flags
		{

			inline const uintptr_t UseRbxTransportClient = volt( {UseRbxTransportClient} );
			inline const uintptr_t TransportRegistration = volt( {TransportRegistration} );
		}

		namespace Instance
		{

			inline constexpr uintptr_t ClassDescriptor = {ClassDescriptor};

			inline const uintptr_t PushInstance = volt( {PushInstance} );

			inline const uintptr_t Cache = volt( {InstanceCache} );
		}

		namespace Reflection
		{

			inline constexpr uintptr_t Members = 0x1d8;

			namespace Property
			{

				inline constexpr uintptr_t Type = 0x70;
				inline constexpr uintptr_t Flags = 0x94;
				inline constexpr uintptr_t TypeId = 0x30;

				inline constexpr uintptr_t Get = 0x80;
				inline constexpr uintptr_t Set = 0x90;
			}

			namespace Variant
			{

				inline const uintptr_t Push = volt( {VariantPush} );

				inline const uintptr_t Read = volt( {VariantRead} );
			}

			namespace Enum
			{

				inline constexpr uintptr_t Get = 0x110;
				inline constexpr uintptr_t Set = 0x118;
				inline constexpr uintptr_t SetValue = 0x108;
				inline constexpr uintptr_t SetName = 0xc8;
				inline const uintptr_t Push = volt( {EnumPush} );
			}

			namespace SharedString
			{

				inline const uintptr_t Create = volt( {SharedStringCreate} );

				inline const uintptr_t Assign = volt( {SharedStringAssign} );
				inline const uintptr_t Destroy = volt( {SharedStringDestroy} );

				inline constexpr uintptr_t Data = 0x18;
			}

			namespace Callback
			{

				inline constexpr uintptr_t Asynchronous = 0x80;
				inline constexpr uintptr_t Storage = 0x88;

				inline const uintptr_t LuaAsync = volt( {LuaAsync} );
				inline const uintptr_t LuaSync = volt( {LuaSync} );
			}
		}

		namespace Actors
		{

			inline constexpr uintptr_t VmOwner = 0x1b0;
			inline constexpr uintptr_t Pool = 0x558;
			inline constexpr uintptr_t PoolStride = 0x60;
			inline constexpr uintptr_t Guard = 0x618;
			inline constexpr uintptr_t VmState = 0x1f8;
			inline constexpr uintptr_t ActorVm = 0x230;
			inline constexpr uintptr_t Execution = 0x108;
			inline constexpr uintptr_t Parallel = 0x545;
			inline constexpr uintptr_t Queue = 0xcc0;
			inline constexpr uintptr_t LiveThread = 0x28;
			inline constexpr uintptr_t Parent = 0x68;
			inline constexpr uintptr_t ParentLocked = 0x9a;
			inline constexpr uint8_t ParentLockedMask = 1;
			inline const uintptr_t CreateThreadRef = volt( {CreateThreadRef} );
			inline const uintptr_t LockThreadRef = volt( {LockThreadRef} );
			inline const uintptr_t DestroyThreadRef = volt( {DestroyThreadRef} );
			inline const uintptr_t QueueParallel = volt( {QueueParallel} );
			inline const uintptr_t GetVm = volt( {GetVm} );
		}

		namespace Signals
		{

			inline const uintptr_t Tag = volt( {SignalTag} );

			inline const uintptr_t Disconnect = volt( {SignalDisconnect} );
			inline const uintptr_t IsConnected = volt( {SignalIsConnected} );

			inline const uintptr_t Begin = volt( {SignalBegin} );
			inline const uintptr_t End = volt( {SignalEnd} );
			inline const uintptr_t ReleaseNode = volt( {SignalReleaseNode} );
			inline const uintptr_t ReleaseGraph = volt( {SignalReleaseGraph} );

			inline const uintptr_t FreeNode = volt( {SignalFreeNode} );
			inline const uintptr_t FreeGraph = volt( {SignalFreeGraph} );

			inline const uintptr_t Insert = volt( {SignalInsert} );
			inline const uintptr_t Guard = volt( {SignalGuard} );
			inline const uintptr_t Lock = volt( {SignalLock} );
			inline const uintptr_t Unlock = volt( {SignalUnlock} );

			inline const uintptr_t DestroyLua = volt( {SignalDestroyLua} );
			inline const uintptr_t LuaSlot = volt( {SignalLuaSlot} );
			inline const uintptr_t LuaSlotProtected = volt( {SignalLuaSlotProtected} );
			namespace Touch
			{

				inline const uintptr_t Destroy = volt( {TouchDestroy} );

				inline const uintptr_t VectorCallback = volt( {TouchVectorCallback} );
				inline const uintptr_t SpanCallback = volt( {TouchSpanCallback} );
			}

			inline const uintptr_t WaitSlot = volt( {SignalWaitSlot} );
			inline constexpr uintptr_t WaitingThread = 0x38;
			inline constexpr uintptr_t Callback = 0x68;
			inline constexpr uintptr_t CallbackKind = 0x50.

			inline constexpr uintptr_t CachedThread = 0x90.

			inline constexpr uintptr_t Cancelled = 0x20.
			inline constexpr uintptr_t Once = 0xa5.
			inline constexpr uintptr_t Consumed = 0xa6.

			inline constexpr uintptr_t Parameters = 0x50.
			inline constexpr uintptr_t Publish = 0x18.
		}

		namespace ClickDetector
		{

			inline const uintptr_t MouseClick = volt( {MouseClick} );
			inline const uintptr_t RightMouseClick = volt( {RightMouseClick} ).

			inline const uintptr_t MouseHoverEnter = volt( {MouseHoverEnter} ).
			inline const uintptr_t MouseHoverLeave = volt( {MouseHoverLeave} ).
		}

		namespace ProximityPrompt
		{

			inline const uintptr_t Trigger = volt( {ProximityPromptTrigger} ).
		}

		namespace BasePart
		{

			inline const uintptr_t TouchPair = volt( {BasePartTouchPair} ).
		}

		namespace Bytecode
		{

			inline const uintptr_t Hash = volt( {BytecodeHash} ).
			inline const uintptr_t Decompress = volt( {BytecodeDecompress} ).
		}

		namespace Scripts
		{

			inline constexpr uintptr_t ByteCodeString = 0x18.

			namespace LocalScript
			{{
				inline constexpr uintptr_t ByteCode = {LocalScriptByteCode}.
				inline constexpr uintptr_t GUID = 0xc0.
				inline constexpr uintptr_t Hash = 0x190.
			}}

			namespace ModuleScript
			{{
				inline constexpr uintptr_t GlobalState = 0x158.
				inline constexpr uintptr_t State = 0x160.
				inline constexpr uintptr_t SharedStates = 0x188.
				inline constexpr uintptr_t ByteCode = {ModuleScriptByteCode}.
				inline constexpr uintptr_t GUID = 0xc0.
				inline constexpr uintptr_t Hash = 0x350.
				inline constexpr uintptr_t IsCoreScript = 0x0.
			}}

			namespace Script
			{{
				inline constexpr uintptr_t ByteCode = {ScriptByteCode}.
				inline constexpr uintptr_t GUID = 0xc0.
				inline constexpr uintptr_t Hash = 0x190.
			}}
		}}

		namespace ScriptContext
		{{

			inline constexpr uintptr_t Modules = 0x9e8.
		}}

		namespace TaskScheduler
		{{

			const uintptr_t Pointer = volt( {TaskSchedulerPointer} ).
			constexpr uintptr_t JobsStart = 0xc8.
			constexpr uintptr_t JobsEnd = 0xd0.
			constexpr uintptr_t JobTypeName = {JobTypeName}.
			constexpr uintptr_t ScriptContext = 0x1c0.
		}}

		namespace Functions
		{{

			inline auto SignalDisconnect = reinterpret_cast<void ( * )( uintptr_t* )>( Signals::Disconnect ).
			inline auto SignalConnected = reinterpret_cast<bool ( * )( uintptr_t* )>( Signals::IsConnected ).
			inline auto SignalBegin = reinterpret_cast<void ( * )( uintptr_t, void* )>( Signals::Begin ).
			inline auto SignalEnd = reinterpret_cast<void ( * )( void* )>( Signals::End ).
			inline auto ReleaseSignalNode = reinterpret_cast<void ( * )( uintptr_t* )>( Signals::ReleaseNode ).
			inline auto ReleaseSignalGraph = reinterpret_cast<void ( * )( uintptr_t* )>( Signals::ReleaseGraph ).
			inline auto FreeSignalNode = reinterpret_cast<void ( * )( uintptr_t )>( Signals::FreeNode ).
			inline auto FreeSignalGraph = reinterpret_cast<void ( * )( uintptr_t )>( Signals::FreeGraph ).
			inline auto InsertSignalNode = reinterpret_cast<void ( * )( uintptr_t, uintptr_t )>( Signals::Insert ).
			inline auto SignalGuard = reinterpret_cast<uintptr_t ( * )( )>( Signals::Guard ).
			inline auto LockSignal = reinterpret_cast<void ( * )( uintptr_t )>( Signals::Lock ).
			inline auto UnlockSignal = reinterpret_cast<void ( * )( uintptr_t )>( Signals::Unlock ).
			inline auto PushVariant = reinterpret_cast<int ( __fastcall* )( const RBX::Variant*, lua_State* )>( Reflection::Variant::Push ).
			inline auto ReadVariant = reinterpret_cast<bool ( __fastcall* )( lua_State*, int, RBX::Variant*, bool )>( Reflection::Variant::Read ).
			inline auto PushEnum = reinterpret_cast<void ( __fastcall* )( lua_State*, uintptr_t )>( Reflection::Enum::Push ).
			inline auto CreateSharedString = reinterpret_cast<void* ( __fastcall* )( void*, void* )>( Reflection::SharedString::Create ).
			inline auto AssignSharedString = reinterpret_cast<void* ( __fastcall* )( void*, void* )>( Reflection::SharedString::Assign ).
			inline auto DestroySharedString = reinterpret_cast<void ( __fastcall* )( void* )>( Reflection::SharedString::Destroy ).
			inline auto CurrentSecurityContext = reinterpret_cast<RBX::SecurityContext* ( __fastcall* )( lua_State* )>( Security::CurrentContext ).
			inline auto IdentityCapabilities = reinterpret_cast<uint64_t ( __fastcall* )( const RBX::Identity* )>( Security::IdentityCapabilities ).
			inline auto MouseClick = reinterpret_cast<void( __fastcall* )( uintptr_t, float, uintptr_t )>( ClickDetector::MouseClick ).
			inline auto RightMouseClick = reinterpret_cast<void( __fastcall* )( uintptr_t, float, uintptr_t )>( ClickDetector::RightMouseClick ).
			inline auto MouseHoverEnter = reinterpret_cast<void( __fastcall* )( uintptr_t, uintptr_t )>( ClickDetector::MouseHoverEnter ).
			inline auto MouseHoverLeave = reinterpret_cast<void( __fastcall* )( uintptr_t, uintptr_t )>( ClickDetector::MouseHoverLeave ).
			inline auto TriggerPrompt = reinterpret_cast<void( __fastcall* )( uintptr_t )>( ProximityPrompt::Trigger ).
			inline auto TouchPair = reinterpret_cast<void( __fastcall* )( const std::shared_ptr<uintptr_t>*, const std::shared_ptr<uintptr_t>*, bool )>( BasePart::TouchPair ).
			inline auto PushInstance = reinterpret_cast<uintptr_t( __fastcall* )( lua_State*, const std::shared_ptr<uintptr_t>* )>( Instance::PushInstance ).
			inline auto BytecodeHash = reinterpret_cast<uint32_t( __fastcall* )( const void*, int, uint32_t )>( Bytecode::Hash ).
			inline auto BytecodeDecompress = reinterpret_cast<size_t( __fastcall* )( void*, size_t, const void*, size_t )>( Bytecode::Decompress ).
			inline auto Print = ( uintptr_t ( * )( int, const char*, ... ) ) Roblox::Print.
			inline auto Luau_Execute = ( void( __fastcall* )( lua_State* ) ) LuaU::LuauExecute.
		}}
	}}
}}
"""

    # Resolve values from local_map
    def resolve(namespace_tuple, field, fallback="0x0"):
        ns = local_map.get(namespace_tuple, {})
        return "0x%x" % ns.get(field, int(fallback, 0))

    # Build replacements
    replacements = {
        "LuaO_NilObject": resolve(("Hyperion",), "LuaO_NilObject", "0x6504708"),
        "LuaH_dummynode": resolve(("Luau",), "luaH_dummynode", "0x6500e48"),
        "LuaVMLoad": resolve(("Luau",), "LuaVMLoad", "0x4188af0"),
        "OpCodeLookupTable": resolve(("Hyperion",), "OpcodeLookupTable", "0x6f7fc40"),
        "Luau_Execute": resolve(("Hyperion",), "Luau_Execute", "0x25cb0d0"),
        "SC_Resume": resolve(("Misc",), "ScriptContextResume", "0x423c6f0"),
        "Print": resolve(("Misc",), "Print", "0x1c65a30"),
        "LuaD_Throw": resolve(("Luau",), "luaD_Throw", "0x259b470"),
        "ChildrenStart": resolve(("Instance",), "ChildrenStart", "0x78"),
        "GameLoaded": resolve(("DataModel",), "GameLoaded", "0x5d0"),
        "FakeDataModel_Pointer": resolve(("FakeDataModel",), "Pointer", "0x8f59810"),
        "RealDataModel": resolve(("FakeDataModel",), "RealDataModel", "0x1f8"),
        "JobTypeName": resolve(("TaskScheduler",), "JobName", "0x18"),
        "IdentityCapabilities": resolve(("Hyperion",), "GetCapabilities", "0x1ca23e0"),
        "SendRaw": resolve(("Hyperion",), "SendRaw", "0x27b0310"),
        "SendStream": resolve(("Hyperion",), "SendStream", "0x27b05b0"),
        "SendShared": resolve(("Hyperion",), "SendShared", "0x27b0800"),
        "PushInstance": resolve(("Hyperion",), "Push", "0x7a3390"),
        "MouseClick": resolve(("Hyperion",), "FireLeftMouseClick", "0x3bc8c60"),
        "RightMouseClick": resolve(("Hyperion",), "FireRightMouseClick", "0x3bc8e00"),
        "MouseHoverEnter": resolve(("Hyperion",), "FireMouseHoverEnter", "0x3bca250"),
        "MouseHoverLeave": resolve(("Hyperion",), "FireMouseHoverLeave", "0x3bca3f0"),
        "ProximityPromptTrigger": resolve(("Hyperion",), "FireProximityPrompt", "0x30e9d90"),
        "BasePartTouchPair": resolve(("Hyperion",), "FireTouchInterest", "0x33fe930"),
        "TaskSchedulerPointer": resolve(("TaskScheduler",), "Pointer", "0x8b79128"),
        "CurrentContext": "0x4185e60",
        "SerializePing": "0x4815630",
        "UseRbxTransportClient": "0x8694e30",
        "TransportRegistration": "0x3a6baab",
        "ClassDescriptor": resolve(("Instance",), "ClassDescriptor", "0x18"),
        "InstanceCache": "0x417a040",
        "VariantPush": "0x40f4e00",
        "VariantRead": "0x40ed300",
        "EnumPush": "0x935350",
        "SharedStringCreate": "0x4977d80",
        "SharedStringAssign": "0x9a2790",
        "SharedStringDestroy": "0x997fc0",
        "LuaAsync": "0x6dd7c28",
        "LuaSync": "0x6dd7cb0",
        "CreateThreadRef": "0x414d940",
        "LockThreadRef": "0xc8fe50",
        "DestroyThreadRef": "0x7fcc00",
        "QueueParallel": "0x42b1ec0",
        "GetVm": "0x41921c0",
        "SignalTag": "0x8bb8000",
        "SignalDisconnect": "0x496cdc0",
        "SignalIsConnected": "0x496cf50",
        "SignalBegin": "0x496d640",
        "SignalEnd": "0x732bb0",
        "SignalReleaseNode": "0x7200e0",
        "SignalReleaseGraph": "0x720050",
        "SignalFreeNode": "0x496e030",
        "SignalFreeGraph": "0x496db20",
        "SignalInsert": "0x496d450",
        "SignalGuard": "0x496cd10",
        "SignalLock": "0x89f0",
        "SignalUnlock": "0x8b30",
        "SignalDestroyLua": "0x7b3150",
        "SignalLuaSlot": "0x6dd7a00",
        "SignalLuaSlotProtected": "0x6dd78a0",
        "TouchDestroy": "0xe00970",
        "TouchVectorCallback": "0x6c60d98",
        "TouchSpanCallback": "0x6c60cb0",
        "SignalWaitSlot": "0x6dd7660",
        "BytecodeHash": "0x2f34e60",
        "BytecodeDecompress": "0x21cc420",
        "LocalScriptByteCode": resolve(("Script",), "LocalScriptByteCode", "0x180"),
        "ModuleScriptByteCode": resolve(("Script",), "ModuleScriptByteCode", "0x128"),
        "ScriptByteCode": resolve(("Script",), "ScriptByteCode", "0x180"),
        "TaskSchedulerPointer": resolve(("TaskScheduler",), "Pointer", "0x8b79128"),
        "JobTypeName": resolve(("TaskScheduler",), "JobName", "0x18"),
    }

    # Apply replacements
    result = template
    for key, value in replacements.items():
        result = result.replace("{" + key + "}", value)

    return result




__all__ = (
    "datamodel",
    "instance",
    "script",
    "player",
    "fflag",
    "visualengine",
    "CLIENT_VERSION",
    "LAST_SOURCE",
    "SCRIPT_LAYOUTS",
    "client_version_id",
    "set_live_version_id",
    "live_version_id",
    "ensure_loaded",
    "refresh",
    "dump_offsets",
    "dump_json",
    "dump_minh_format",
)

