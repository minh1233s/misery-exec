"""Compatibility shim for ``misery.gui`` imports.

The desktop window lives in :mod:`misery.ui.app`; this module keeps the
documented ``python -m misery.gui`` entry point and older imports working.
"""

from __future__ import annotations

from .ui.app import MainWindow, Session, run_gui

__all__ = ["MainWindow", "Session", "run_gui"]
