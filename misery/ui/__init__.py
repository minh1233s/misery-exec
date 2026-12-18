"""Native PySide6 user interface for the misery executor.

The package is split by responsibility:

* :mod:`misery.ui.theme`     – palette, icons, fonts, menu helpers
* :mod:`misery.ui.editor`    – syntax highlighter, gutter, minimap, editor
* :mod:`misery.ui.widgets`   – title bars, tabs, explorer, console, action bars
* :mod:`misery.ui.animation` – reusable fade/pulse property animations
* :mod:`misery.ui.app`       – the main window and session controller
"""

from __future__ import annotations

from .app import MainWindow, Session, run_gui
from .editor import CodeEditor, LineNumberArea, LuaHighlighter, Minimap
from .widgets import (
    ActionBar,
    DragBar,
    EditorTab,
    FilesPanel,
    NavBar,
    NavButton,
    OutputPanel,
    TabStrip,
    TopBar,
)

__all__ = [
    "ActionBar",
    "CodeEditor",
    "DragBar",
    "EditorTab",
    "FilesPanel",
    "LineNumberArea",
    "LuaHighlighter",
    "MainWindow",
    "Minimap",
    "NavBar",
    "NavButton",
    "OutputPanel",
    "Session",
    "TabStrip",
    "TopBar",
    "run_gui",
]
