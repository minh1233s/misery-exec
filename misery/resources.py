"""Resolve bundled data files from source, an install, or a frozen build.

Nuitka (standalone and onefile) and PyInstaller do not keep ``__file__`` next
to the data in the same way a source checkout does.  Every runtime file is
therefore looked up through ``importlib.resources`` first, then through the
usual executable-relative locations.
"""

from __future__ import annotations

import sys
from importlib import resources as _resources
from pathlib import Path

_KEEPALIVE = []


def package_path(relative: str) -> Path | None:
    """Return a real path for a file inside the ``misery`` package."""
    parts = relative.replace("\\", "/").strip("/").split("/")
    try:
        node = _resources.files("misery")
        for part in parts:
            node = node / part
        if node.is_file():
            context = _resources.as_file(node)
            path = Path(context.__enter__())
            # Keep onefile extractions alive for the process lifetime.
            _KEEPALIVE.append(context)
            return path
    except Exception:
        pass
    return None


def directory_path(relative: str) -> Path | None:
    """Return a real path for a directory inside the ``misery`` package."""
    parts = relative.replace("\\", "/").strip("/").split("/")
    try:
        node = _resources.files("misery")
        for part in parts:
            node = node / part
        if node.is_dir():
            context = _resources.as_file(node)
            path = Path(context.__enter__())
            # Keep onefile extractions alive for the process lifetime.
            _KEEPALIVE.append(context)
            return path
    except Exception:
        pass
    return None


def external_path(relative: str) -> Path | None:
    """Return a real path for data shipped next to the executable/project."""
    relative = relative.replace("\\", "/").strip("/")
    here = Path(__file__).resolve().parent
    exe_dir = Path(sys.executable).resolve().parent
    candidates = [
        here / relative,                              # misery/<data>
        here.parent / relative,                       # source checkout root
        exe_dir / "misery" / relative,
        exe_dir / relative,
    ]
    meipass = getattr(sys, "_MEIPASS", None)
    if meipass:
        candidates.append(Path(meipass) / "misery" / relative)
        candidates.append(Path(meipass) / relative)
    argv0 = getattr(sys, "argv", [""])[0]
    if argv0:
        argv_dir = Path(argv0).resolve().parent
        candidates.append(argv_dir / "misery" / relative)
        candidates.append(argv_dir / relative)
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    return None


def external_directory(relative: str) -> Path | None:
    """Return a directory shipped next to the executable/project."""
    relative = relative.replace("\\", "/").strip("/")
    here = Path(__file__).resolve().parent
    exe_dir = Path(sys.executable).resolve().parent
    candidates = [
        here / relative,
        here.parent / relative,
        exe_dir / "misery" / relative,
        exe_dir / relative,
    ]
    meipass = getattr(sys, "_MEIPASS", None)
    if meipass:
        candidates.append(Path(meipass) / "misery" / relative)
        candidates.append(Path(meipass) / relative)
    argv0 = getattr(sys, "argv", [""])[0]
    if argv0:
        argv_dir = Path(argv0).resolve().parent
        candidates.append(argv_dir / "misery" / relative)
        candidates.append(argv_dir / relative)
    for candidate in candidates:
        if candidate.is_dir():
            return candidate
    return None


def data_path(relative: str) -> Path | None:
    """Resolve package data first, then external data."""
    return package_path(relative) or external_path(relative)


def read_text(relative: str, encoding: str = "utf-8") -> str:
    """Read a bundled text file, stripping a UTF-8 BOM if present."""
    path = data_path(relative)
    if path is None:
        raise FileNotFoundError(relative)
    text = path.read_text(encoding=encoding)
    if text.startswith("\ufeff"):
        text = text[1:]
    return text
