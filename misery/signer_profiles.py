"""Runtime signer profiles for arbitrary Roblox client versions.

A signature is bound to four things: the client's signing tables, key, marker,
and trailer layout.  Those values are version specific, so the signer no longer
owns one hardcoded set.  A profile supplies them and may be bundled, installed
beside the executable, supplied through a manifest, or downloaded on demand.
"""

from __future__ import annotations

import hashlib
import json
import os
import threading
import urllib.request
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Iterable, Mapping

from .resources import directory_path, external_directory, external_path, package_path

TABLE_FILES = (
    "signature-constant.bin",
    "signature-linear-a.bin",
    "signature-linear-b.bin",
    "signature-quadratic.bin",
)
TABLE_COUNTS = (1, 4096, 4096, 245760)
EXPECTED_TABLE_SIZE = 4063248

LEGACY_VERSION = "0.742.0.7421053"
LEGACY_KEY = 0x74171870
LEGACY_MARKER = bytes((0x32, 0xC4, 0x6A, 0x01))
LEGACY_NATIVE = {
    "verify_rva": 0x4239AE0,
    "destroy_string_rva": 0x722920,
    "key_rva": 0x6454ADC,
    "load_entry": bytes((
        0x40, 0x53, 0x56, 0x57, 0x41, 0x54, 0x41, 0x55,
        0x41, 0x56, 0x41, 0x57, 0x48, 0x81, 0xEC, 0x40,
        0x01, 0x00,
    )),
}

PROFILE_ENV = "MISERY_SIGNER_PROFILE"
VERSION_ENV = "MISERY_SIGNER_CLIENT_VERSION"
MANIFEST_ENV = "MISERY_SIGNER_MANIFEST_URL"
PROFILES_DIR_ENV = "MISERY_SIGNER_PROFILES_DIR"
TABLES_ENV = "MISERY_SIGNER_TABLES"
KEY_ENV = "MISERY_SIGNER_KEY"
MARKER_ENV = "MISERY_SIGNER_MARKER"
DOWNLOAD_TIMEOUT_ENV = "MISERY_SIGNER_DOWNLOAD_TIMEOUT"

_TABLE_CACHE: dict[str, bytes] = {}
_REGISTRY_LOCK = threading.RLock()
_PROFILES: tuple["SignerProfile", ...] = ()
_ACTIVE: "SignerProfile | None" = None
_PINNED = False
_CLIENT_HINT = ""
_CLIENT_CONTEXT: Any = None


class SignerProfileError(RuntimeError):
    """Raised when no usable signer profile can be resolved."""


def _int(value: Any, default: int | None = None) -> int:
    if value is None:
        if default is None:
            raise ValueError("missing integer value")
        return default
    if isinstance(value, bool):
        return int(value)
    if isinstance(value, int):
        return value
    return int(str(value).strip(), 0)


def _bytes_value(value: Any) -> bytes:
    if isinstance(value, (bytes, bytearray)):
        return bytes(value)
    if isinstance(value, (list, tuple)):
        return bytes(_int(part) & 0xFF for part in value)
    text = str(value).strip().lower().replace("0x", "")
    text = text.replace("-", "").replace("_", "").replace(" ", "")
    return bytes.fromhex(text)


def _marker(value: Any) -> bytes:
    if isinstance(value, (bytes, bytearray)):
        return bytes(value)
    if isinstance(value, (list, tuple)):
        return bytes(_int(part) & 0xFF for part in value)
    text = str(value).strip().lower().replace("0x", "")
    text = text.replace("-", "").replace("_", "").replace(" ", "")
    if len(text) != 8:
        raise ValueError("signer marker must be four bytes")
    return bytes.fromhex(text)


def _normal_version(value: Any) -> str:
    text = str(value or "").strip().lower()
    return text.replace(" ", "").replace("_", "")


def _clean_relative(value: Any) -> str:
    return str(value or "").strip().replace("\\", "/").lstrip("/")


def _cache_dir() -> Path:
    root = os.environ.get("LOCALAPPDATA") or str(Path.home())
    return Path(root) / "misery" / "signer" / "profiles"


def _safe_name(value: str) -> str:
    allowed = [ch if ch.isalnum() or ch in "._-" else "_" for ch in value]
    name = "".join(allowed).strip("._") or "profile"
    return name[:96]


@dataclass(frozen=True)
class SignerProfile:
    """Everything needed to sign one Roblox client build."""

    name: str
    version: str
    key: int
    marker: bytes
    tables_path: Path | None = None
    tables: bytes | None = None
    table_urls: tuple[str, ...] = ()
    minimum_payload: int = 1024
    maximum_payload: int = 64 * 1024 * 1024
    trailer_size: int = 24
    aliases: tuple[str, ...] = ()
    native: Mapping[str, Any] = field(default_factory=dict)
    source: str = ""
    sha256: str = ""
    priority: int = 0

    @property
    def identity(self) -> str:
        return f"{_normal_version(self.version)}|{self.key:08x}|{self.marker.hex()}"

    def matches(self, token: Any) -> bool:
        wanted = _normal_version(token)
        if not wanted:
            return False
        values = (self.name, self.version, self.identity, *self.aliases)
        return any(_normal_version(value) == wanted for value in values)

    def native_value(self, name: str, default: Any = None) -> Any:
        return self.native.get(name, default)


def _profile_from_mapping(
    item: Mapping[str, Any],
    base_dir: Path | None = None,
    source: str = "",
) -> SignerProfile:
    key = _int(item.get("key"), LEGACY_KEY)
    marker = _marker(item.get("marker", LEGACY_MARKER.hex()))
    version = str(item.get("version") or item.get("client_version") or LEGACY_VERSION)
    name = str(item.get("name") or version)

    tables_value = item.get("tables")
    tables_path: Path | None = None
    table_urls: tuple[str, ...] = ()
    if isinstance(tables_value, Mapping):
        raw_path = tables_value.get("path")
        raw_urls = tables_value.get("urls") or tables_value.get("url")
        base_url = tables_value.get("base_url")
    else:
        raw_path = tables_value
        raw_urls = None
        base_url = item.get("base_url")

    if raw_path:
        candidate = Path(str(raw_path)).expanduser()
        if not candidate.is_absolute() and base_dir is not None:
            candidate = base_dir / candidate
        tables_path = candidate
    elif base_dir is not None:
        # A profile that lives beside its four signature tables needs no
        # "tables" field in the manifest; the sibling files are the source.
        if all((base_dir / name).is_file() for name in TABLE_FILES):
            tables_path = base_dir

    if base_url:
        table_urls = tuple(
            str(base_url).rstrip("/") + "/" + name for name in TABLE_FILES
        )
    elif isinstance(raw_urls, str):
        table_urls = (raw_urls,)
    elif raw_urls:
        table_urls = tuple(str(url) for url in raw_urls)
    elif item.get("table_urls"):
        table_urls = tuple(str(url) for url in item["table_urls"])

    native: dict[str, Any] = {}
    for raw_key, raw_value in (item.get("native") or {}).items():
        if raw_key in ("key", "verify", "destroy_string", "key_rva",
                       "verify_rva", "destroy_string_rva", "load_rva"):
            native[str(raw_key)] = _int(raw_value)
        elif raw_key in ("load_entry", "entry"):
            native["load_entry"] = _bytes_value(raw_value)
        else:
            native[str(raw_key)] = raw_value

    aliases = item.get("aliases") or ()
    if isinstance(aliases, str):
        aliases = (aliases,)

    return SignerProfile(
        name=name,
        version=version,
        key=key,
        marker=marker,
        tables_path=tables_path,
        table_urls=table_urls,
        minimum_payload=_int(item.get("minimum_payload"), 1024),
        maximum_payload=_int(item.get("maximum_payload"), 64 * 1024 * 1024),
        trailer_size=_int(item.get("trailer_size"), 24),
        aliases=tuple(str(alias) for alias in aliases),
        native=native,
        source=str(item.get("source") or source),
        sha256=str(item.get("sha256") or ""),
        priority=_int(item.get("priority"), 0),
    )


def _profiles_from_manifest(
    data: Any,
    base_dir: Path | None = None,
    source: str = "manifest",
) -> list[SignerProfile]:
    if isinstance(data, Mapping):
        items = data.get("profiles")
        if items is None and ("key" in data or "marker" in data):
            items = [data]
        elif items is None:
            items = []
    elif isinstance(data, list):
        items = data
    else:
        items = []

    result: list[SignerProfile] = []
    for item in items:
        if not isinstance(item, Mapping):
            continue
        try:
            result.append(_profile_from_mapping(item, base_dir, source))
        except (ValueError, TypeError):
            continue
    return result


def _load_manifest_file(path: Path) -> list[SignerProfile]:
    try:
        data = json.loads(path.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        return []
    return _profiles_from_manifest(data, path.parent, f"file:{path}")


def _load_manifest_url(url: str) -> list[SignerProfile]:
    timeout = float(os.environ.get(DOWNLOAD_TIMEOUT_ENV, "15"))
    try:
        with urllib.request.urlopen(url, timeout=timeout) as response:
            data = json.loads(response.read(1 << 20).decode("utf-8-sig"))
    except Exception:
        return []
    return _profiles_from_manifest(data, None, f"url:{url}")


def _bundled_legacy_profile() -> SignerProfile | None:
    path = package_path("tables/signer_tables.bin")
    if path is None:
        tables_dir = directory_path("tables")
        if tables_dir is not None:
            candidate = tables_dir / "signer_tables.bin"
            if candidate.is_file():
                path = candidate
    if path is None or not path.is_file():
        external = external_path("tables/signer_tables.bin")
        path = external if external and external.is_file() else path
    if path is None or not path.is_file():
        directory = path.parent if path else None
        if directory is None:
            return None
        if not all((directory / name).is_file() for name in TABLE_FILES):
            return None

    return SignerProfile(
        name=LEGACY_VERSION,
        version=LEGACY_VERSION,
        key=LEGACY_KEY,
        marker=LEGACY_MARKER,
        tables_path=path,
        native=LEGACY_NATIVE,
        source="bundled",
        priority=100,
    )


def _local_profiles() -> list[SignerProfile]:
    result: list[SignerProfile] = []
    manifest_names = ("tables/signer_profiles.json", "tables/profiles.json")
    for name in manifest_names:
        path = package_path(name) or external_path(name)
        if path and path.is_file():
            result.extend(_load_manifest_file(path))

    roots: list[Path] = []
    configured = os.environ.get(PROFILES_DIR_ENV)
    if configured:
        roots.append(Path(configured).expanduser())
    tables_root = directory_path("tables")
    if tables_root and tables_root.is_dir():
        roots.extend((tables_root / "profiles", tables_root / "signer_profiles"))
    external_root = external_directory("tables")
    if external_root and external_root.is_dir():
        roots.extend((external_root / "profiles", external_root / "signer_profiles"))

    for root in roots:
        if not root.is_dir():
            continue
        for manifest in sorted(root.glob("*/profile.json")):
            result.extend(_load_manifest_file(manifest))
        for manifest in sorted(root.glob("*.json")):
            result.extend(_load_manifest_file(manifest))
    return result


def _env_profile() -> SignerProfile | None:
    tables = os.environ.get(TABLES_ENV)
    key = os.environ.get(KEY_ENV)
    marker = os.environ.get(MARKER_ENV)
    if not (tables or key or marker):
        return None
    try:
        return _profile_from_mapping(
            {
                "name": os.environ.get(PROFILE_ENV) or "environment",
                "version": os.environ.get(VERSION_ENV) or LEGACY_VERSION,
                "key": key or LEGACY_KEY,
                "marker": marker or LEGACY_MARKER.hex(),
                "tables": tables or None,
            },
            source="environment",
        )
    except (ValueError, TypeError):
        return None


def dedupe(profiles: Iterable[SignerProfile]) -> tuple[SignerProfile, ...]:
    seen: dict[str, SignerProfile] = {}
    for profile in profiles:
        previous = seen.get(profile.identity)
        if previous is None or profile.priority > previous.priority or (
            profile.priority == previous.priority and profile.tables_path and not previous.tables_path
        ):
            seen[profile.identity] = profile
    return tuple(sorted(seen.values(), key=lambda p: (-p.priority, p.name)))


def discover_profiles(include_remote: bool = True) -> tuple[SignerProfile, ...]:
    """Load bundled, local, environment, and optional remote signer profiles."""
    found: list[SignerProfile] = []
    legacy = _bundled_legacy_profile()
    if legacy is not None:
        found.append(legacy)
    found.extend(_local_profiles())
    env = _env_profile()
    if env is not None:
        found.append(env)

    if include_remote:
        urls = os.environ.get(MANIFEST_ENV, "")
        for url in (part.strip() for part in urls.split(",")):
            if url:
                found.extend(_load_manifest_url(url))

    return dedupe(found)


def refresh_profiles(include_remote: bool = True) -> tuple[SignerProfile, ...]:
    global _PROFILES, _ACTIVE
    with _REGISTRY_LOCK:
        _PROFILES = discover_profiles(include_remote)
        if _ACTIVE is not None and not any(
            profile.identity == _ACTIVE.identity for profile in _PROFILES
        ):
            _ACTIVE = None
        return _PROFILES


def profiles() -> tuple[SignerProfile, ...]:
    if not _PROFILES:
        refresh_profiles()
    return _PROFILES


def _resolve_token(token: Any) -> SignerProfile:
    if isinstance(token, SignerProfile):
        return token
    text = str(token).strip()
    candidate = Path(text).expanduser()
    if candidate.is_file():
        if candidate.suffix.lower() == ".json":
            loaded = _load_manifest_file(candidate)
            if loaded:
                return loaded[0]
        return _profile_from_mapping(
            {"name": candidate.stem, "version": LEGACY_VERSION,
             "tables": candidate},
            source="explicit",
        )
    if candidate.is_dir():
        loaded = _load_manifest_file(candidate / "profile.json")
        if loaded:
            return loaded[0]
    for profile in profiles():
        if profile.matches(text):
            return profile
    raise SignerProfileError(f"unknown signer profile: {token}")


def set_active_profile(profile: Any) -> SignerProfile:
    global _ACTIVE, _PINNED
    resolved = _resolve_token(profile)
    with _REGISTRY_LOCK:
        _ACTIVE = resolved
        _PINNED = True
    return resolved


def clear_active_profile() -> None:
    global _ACTIVE, _PINNED
    with _REGISTRY_LOCK:
        _ACTIVE = None
        _PINNED = False


def hint_for_process(process: Any) -> str:
    for name in ("client_version", "version", "build_version"):
        value = getattr(process, name, None)
        if value:
            return str(value)
    return os.environ.get(VERSION_ENV, "")


def probe_process(profile: SignerProfile, process: Any) -> bool:
    """Check the attached client's native signing key against a profile."""
    mem = getattr(process, "mem", None)
    base = getattr(mem, "base_addr", 0)
    if not mem or not base:
        return False
    key_rva = profile.native_value("key_rva", profile.native_value("key"))
    if key_rva:
        try:
            if mem.read_u32(base + _int(key_rva)) != profile.key:
                return False
        except Exception:
            return False

    entry = profile.native_value("load_entry")
    entry_rva = profile.native_value("load_rva", profile.native_value("luavmload_rva"))
    if entry and entry_rva:
        try:
            actual = mem.read(base + _int(entry_rva), len(entry))
            if actual != bytes(entry):
                return False
        except Exception:
            return False
    return bool(key_rva)


def select_for_process(
    process: Any = None,
    candidates: Iterable[SignerProfile] | None = None,
) -> SignerProfile | None:
    pool = tuple(candidates) if candidates is not None else profiles()
    if process is None:
        process = _CLIENT_CONTEXT
    if process is not None:
        for profile in pool:
            if profile.native and probe_process(profile, process):
                return profile

    version = hint_for_process(process) or _CLIENT_HINT
    if version:
        for profile in pool:
            if profile.matches(version):
                return profile
    return None


def set_client_context(process: Any = None, version: Any = None) -> SignerProfile | None:
    """Give profile selection the attached client's identity."""
    global _CLIENT_CONTEXT, _CLIENT_HINT, _ACTIVE
    with _REGISTRY_LOCK:
        if process is not None:
            _CLIENT_CONTEXT = process
        found_version = version or hint_for_process(process)
        if found_version:
            _CLIENT_HINT = str(found_version)
        elif not _CLIENT_HINT:
            try:
                from . import offsets
                _CLIENT_HINT = str(offsets.CLIENT_VERSION or "")
            except Exception:
                _CLIENT_HINT = ""
        if _PINNED:
            return _ACTIVE
        selected = select_for_process(_CLIENT_CONTEXT)
        if selected is not None:
            _ACTIVE = selected
        return _ACTIVE


def clear_client_context() -> None:
    global _CLIENT_CONTEXT, _CLIENT_HINT, _ACTIVE
    with _REGISTRY_LOCK:
        _CLIENT_CONTEXT = None
        _CLIENT_HINT = ""
        if not _PINNED:
            _ACTIVE = None


def active_profile() -> SignerProfile:
    """Resolve the profile used by ``signer.sign``."""
    global _ACTIVE
    if _ACTIVE is not None:
        return _ACTIVE
    with _REGISTRY_LOCK:
        pinned = os.environ.get(PROFILE_ENV)
        if pinned:
            return set_active_profile(pinned)

        pool = profiles()
        if not pool:
            raise SignerProfileError("no signer profiles are available")

        selected = select_for_process(_CLIENT_CONTEXT)
        if selected is not None:
            _ACTIVE = selected
            return selected

        if len(pool) == 1:
            return pool[0]
        for profile in pool:
            if profile.priority >= 100 and profile.matches(LEGACY_VERSION):
                return profile

        version = _CLIENT_HINT or os.environ.get(VERSION_ENV, "")
        detail = f" client={version}" if version else ""
        raise SignerProfileError(
            f"multiple signer profiles installed; set {PROFILE_ENV} or attach a client "
            f"whose version matches a profile{detail}"
        )


def _table_cache_key(profile: SignerProfile) -> str:
    source = str(profile.tables_path or "")
    urls = ",".join(profile.table_urls)
    inline = hashlib.sha256(profile.tables).hexdigest() if profile.tables else ""
    return "|".join((profile.identity, source, urls, inline))


def table_bytes(profile: SignerProfile | None = None) -> bytes:
    """Return validated concatenated signing tables for a profile."""
    profile = profile or active_profile()
    cache_key = _table_cache_key(profile)
    cached = _TABLE_CACHE.get(cache_key)
    if cached is not None:
        return cached

    if profile.tables is not None:
        data = bytes(profile.tables)
    elif profile.tables_path is not None:
        path = profile.tables_path
        if path.is_dir():
            paths = [path / name for name in TABLE_FILES]
            if not all(item.is_file() for item in paths):
                raise FileNotFoundError(f"signer tables missing under {path}")
            data = b"".join(item.read_bytes() for item in paths)
        elif path.is_file():
            data = path.read_bytes()
        else:
            raise FileNotFoundError(f"signer tables missing: {path}")
    elif profile.table_urls:
        data = _download_tables(profile)
    else:
        raise SignerProfileError(f"profile {profile.name} has no signing tables")

    if len(data) != EXPECTED_TABLE_SIZE:
        raise ValueError(f"signer table blob is truncated for {profile.name}")
    if profile.sha256:
        digest = hashlib.sha256(data).hexdigest()
        if digest.lower() != profile.sha256.lower():
            raise ValueError(f"signer table checksum mismatch for {profile.name}")
    _TABLE_CACHE[cache_key] = data
    return data


def _download_tables(profile: SignerProfile) -> bytes:
    root = _cache_dir() / _safe_name(profile.name) / "tables"
    root.mkdir(parents=True, exist_ok=True)
    paths = [root / name for name in TABLE_FILES]
    if not all(path.is_file() and path.stat().st_size == count * 16
               for path, count in zip(paths, TABLE_COUNTS)):
        if len(profile.table_urls) != len(TABLE_FILES):
            raise SignerProfileError(
                f"profile {profile.name} needs four table URLs"
            )
        timeout = float(os.environ.get(DOWNLOAD_TIMEOUT_ENV, "15"))
        for url, path, count in zip(profile.table_urls, paths, TABLE_COUNTS):
            with urllib.request.urlopen(url, timeout=timeout) as response:
                chunk = response.read(count * 16 + 1)
            if len(chunk) != count * 16:
                raise ValueError(f"invalid downloaded signer table: {url}")
            tmp = path.with_suffix(".tmp")
            tmp.write_bytes(chunk)
            os.replace(tmp, path)
    return b"".join(path.read_bytes() for path in paths)


def tables_sha256(profile: SignerProfile | None = None) -> str:
    return hashlib.sha256(table_bytes(profile)).hexdigest()


__all__ = (
    "EXPECTED_TABLE_SIZE",
    "LEGACY_KEY",
    "LEGACY_MARKER",
    "LEGACY_VERSION",
    "SignerProfile",
    "SignerProfileError",
    "TABLE_FILES",
    "active_profile",
    "clear_active_profile",
    "clear_client_context",
    "dedupe",
    "discover_profiles",
    "probe_process",
    "profiles",
    "refresh_profiles",
    "select_for_process",
    "set_active_profile",
    "set_client_context",
    "table_bytes",
    "tables_sha256",
)
