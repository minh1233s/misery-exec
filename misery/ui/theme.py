"""misery desktop UI theme: palette, icons, fonts, and menu helpers."""

from __future__ import annotations

import ctypes
import math
import os
import re
import shutil
import socket
import subprocess
import sys
import threading
import time
from ctypes import wintypes
from importlib import resources as _importlib_resources
from pathlib import Path

# Grayscale text rendering (no ClearType fringes) for a cleaner dark UI.
if sys.platform == "win32":
    os.environ.setdefault("QT_QPA_PLATFORM", "windows:fontengine=freetype")

from PySide6.QtCore import (
    Property,
    QEasingCurve,
    QObject,
    QPointF,
    QPropertyAnimation,
    QRect,
    QRectF,
    QSize,
    Qt,
    QTimer,
    Signal,
)
from PySide6.QtGui import (
    QColor,
    QCursor,
    QFont,
    QFontDatabase,
    QFontMetricsF,
    QIcon,
    QImage,
    QKeySequence,
    QPainter,
    QPainterPath,
    QPen,
    QPixmap,
    QShortcut,
    QSyntaxHighlighter,
    QTextCharFormat,
    QTextFormat,
)
from PySide6.QtWidgets import (
    QApplication,
    QFileDialog,
    QFrame,
    QGraphicsOpacityEffect,
    QHBoxLayout,
    QInputDialog,
    QLabel,
    QListWidget,
    QListWidgetItem,
    QMainWindow,
    QMenu,
    QMessageBox,
    QPlainTextEdit,
    QPushButton,
    QSizeGrip,
    QSizePolicy,
    QSplitter,
    QStackedWidget,
    QTextEdit,
    QToolButton,
    QTreeWidget,
    QTreeWidgetItem,
    QVBoxLayout,
    QWidget,
)


# Palette --------------------------------------------------------------------
BG = "#1e1e1e"
PANEL = "#171717"
CONSOLE = "#181818"
TEXT = "#d4d4d4"
MUTED = "#9a9a9a"
FAINT = "#6b6b6b"
BORDER = "#2b2b2b"
ACCENT = "#e6e6e6"
GREEN = "#5ad46a"
AMBER = "#e2b93b"
RED = "#e05252"

# Icon/font resources live in ``misery/icon``.  They are resolved through the
# package (``importlib.resources``) instead of a hard-coded directory so the
# same code works from a source checkout, an installed wheel, and a frozen
# build (Nuitka: ``--include-package-data=misery``; PyInstaller: add the
# ``misery/icon`` folder to datas).  A filesystem fallback covers layouts where
# the package data sits next to the executable.
_RESOURCE_KEEPALIVE = []
_ICON_CACHE = {}

WM_NCHITTEST = 0x0084
HTLEFT, HTRIGHT = 10, 11
HTTOP, HTTOPLEFT, HTTOPRIGHT = 12, 13, 14
HTBOTTOM, HTBOTTOMLEFT, HTBOTTOMRIGHT = 15, 16, 17


def _resource_icon_dir():
    """Return the bundled ``icon`` directory as a Traversable, or ``None``."""
    try:
        return _importlib_resources.files("misery") / "icon"
    except Exception:
        return None


def _fallback_icon_dirs():
    """Filesystem locations to try when package data is not importable."""
    here = Path(__file__).resolve()
    dirs = [here.parent.parent / "icon"]  # source checkout: misery/icon
    exe = Path(sys.executable).resolve()
    dirs.append(exe.parent / "misery" / "icon")
    dirs.append(exe.parent / "icon")
    meipass = getattr(sys, "_MEIPASS", None)
    if meipass:
        dirs.append(Path(meipass) / "misery" / "icon")
        dirs.append(Path(meipass) / "icon")
    return dirs


def _icon_path(name: str):
    """Resolve a bundled icon/font to a real filesystem path, or ``None``.

    Resolution is package-relative so a Nuitka/PyInstaller build only has to
    ship ``misery/icon`` as package data.
    """
    cached = _ICON_CACHE.get(name)
    if cached is not None:
        return cached
    directory = _resource_icon_dir()
    if directory is not None:
        try:
            node = directory / name
            if node.is_file():
                context = _importlib_resources.as_file(node)
                path = Path(context.__enter__())
                # Keep the extraction context alive for the process lifetime
                # (onefile builds unpack resources to a temporary directory).
                _RESOURCE_KEEPALIVE.append(context)
                _ICON_CACHE[name] = path
                return path
        except Exception:
            pass
    for root in _fallback_icon_dirs():
        candidate = root / name
        if candidate.is_file():
            _ICON_CACHE[name] = candidate
            return candidate
    return None


def _icon(name: str) -> QIcon:
    path = _icon_path(name)
    return QIcon(str(path)) if path is not None else QIcon()


def _sharpen_alpha(pixmap: QPixmap, gamma: float = 1.55) -> QPixmap:
    """Tighten icon edges so downscaled artwork stays crisp."""
    image = pixmap.toImage().convertToFormat(QImage.Format.Format_ARGB32)
    for y in range(image.height()):
        for x in range(image.width()):
            color = image.pixelColor(x, y)
            alpha = color.alpha()
            if 0 < alpha < 255:
                color.setAlpha(int(255 * (alpha / 255.0) ** gamma))
                image.setPixelColor(x, y, color)
    result = QPixmap.fromImage(image)
    result.setDevicePixelRatio(pixmap.devicePixelRatio())
    return result


def _png_icon(name: str, logical: int = 16) -> QIcon:
    """Load a large PNG and pre-scale it for crisp small icon sizes."""
    path = _icon_path(name)
    if path is None:
        return QIcon()
    source = QPixmap(str(path))
    if source.isNull():
        return QIcon()
    icon = QIcon()
    for scale in (1, 2):
        target = int(round(logical * scale))
        image = source
        while image.width() > target * 1.5:
            half = max(target, image.width() // 2)
            image = image.scaled(
                half,
                half,
                Qt.AspectRatioMode.KeepAspectRatio,
                Qt.TransformationMode.SmoothTransformation,
            )
        pixmap = image.scaled(
            target,
            target,
            Qt.AspectRatioMode.KeepAspectRatio,
            Qt.TransformationMode.SmoothTransformation,
        )
        pixmap.setDevicePixelRatio(float(scale))
        icon.addPixmap(_sharpen_alpha(pixmap))
    return icon


def _logo_pixmap(logical: int = 34) -> QPixmap:
    """Render the app mark from the largest ICO frame, supersampled."""
    icon = _icon("Misery.ico")
    if icon.isNull():
        return QPixmap()
    sizes = icon.availableSizes()
    if sizes:
        best = max(sizes, key=lambda size: size.width())
        base = icon.pixmap(best)
    else:
        base = icon.pixmap(QSize(logical * 4, logical * 4))
    if base.isNull():
        return base
    scale = 2.0
    target = int(round(logical * scale))
    scaled = base.scaled(
        target,
        target,
        Qt.AspectRatioMode.KeepAspectRatio,
        Qt.TransformationMode.SmoothTransformation,
    )
    scaled.setDevicePixelRatio(scale)
    return scaled


def _mono_family() -> str:
    available = set(QFontDatabase.families())
    for name in ("Cascadia Code", "JetBrains Mono", "Fira Code", "Consolas"):
        if name in available:
            return name
    return "Consolas"


_UI_FONT_LOADED = False
UI_FAMILY = "Montserrat"


def _workspace_root() -> Path:
    """Per-user script workspace under %APPDATA%/misery."""
    appdata = os.environ.get("APPDATA")
    base = Path(appdata) if appdata else Path.home() / "AppData" / "Roaming"
    return base / "misery"


def _load_ui_font() -> str:
    """Register and apply the bundled Montserrat Bold font for UI chrome."""
    global _UI_FONT_LOADED, UI_FAMILY
    if _UI_FONT_LOADED:
        return UI_FAMILY
    path = _icon_path("montserrat.bold.ttf")
    if path is not None:
        font_id = QFontDatabase.addApplicationFont(str(path))
        if font_id >= 0:
            families = QFontDatabase.applicationFontFamilies(font_id)
            if families:
                UI_FAMILY = families[0]
    app = QApplication.instance()
    if app is not None:
        font = QFont(UI_FAMILY)
        font.setWeight(QFont.Weight.Bold)
        font.setPointSizeF(9.5)
        font.setStyleStrategy(
            QFont.StyleStrategy.PreferAntialias
            | QFont.StyleStrategy.NoSubpixelAntialias
        )
        app.setFont(font)
    _UI_FONT_LOADED = True
    return UI_FAMILY


def _glyph_icon(kind: str, color: str) -> QIcon:
    """Draw the small line icons used by the navigation bar."""
    size = 18.0
    pixmap = QPixmap(int(size * 2), int(size * 2))
    pixmap.fill(Qt.GlobalColor.transparent)
    painter = QPainter(pixmap)
    painter.setRenderHint(QPainter.RenderHint.Antialiasing, True)
    painter.scale(2.0, 2.0)
    pen = QPen(
        QColor(color),
        1.5,
        Qt.PenStyle.SolidLine,
        Qt.PenCapStyle.RoundCap,
        Qt.PenJoinStyle.RoundJoin,
    )
    painter.setPen(pen)
    painter.setBrush(Qt.BrushStyle.NoBrush)

    if kind == "code":
        painter.drawLine(QPointF(6.4, 5.2), QPointF(3.1, 9.0))
        painter.drawLine(QPointF(3.1, 9.0), QPointF(6.4, 12.8))
        painter.drawLine(QPointF(11.6, 5.2), QPointF(14.9, 9.0))
        painter.drawLine(QPointF(14.9, 9.0), QPointF(11.6, 12.8))
        painter.drawLine(QPointF(10.2, 4.2), QPointF(7.8, 13.8))
    elif kind == "folder":
        path = QPainterPath()
        path.moveTo(2.0, 5.4)
        path.lineTo(7.0, 5.4)
        path.lineTo(8.5, 3.9)
        path.lineTo(16.0, 3.9)
        path.lineTo(16.0, 14.4)
        path.lineTo(2.0, 14.4)
        path.closeSubpath()
        painter.drawPath(path)
    elif kind == "terminal":
        painter.drawRoundedRect(QRectF(2.0, 3.7, 14.0, 10.6), 2.0, 2.0)
        painter.drawLine(QPointF(5.2, 7.0), QPointF(7.4, 9.0))
        painter.drawLine(QPointF(7.4, 9.0), QPointF(5.2, 11.0))
        painter.drawLine(QPointF(9.6, 11.0), QPointF(13.0, 11.0))
    elif kind == "sliders":
        for y, knob in ((4.8, 6.4), (9.0, 11.4), (13.2, 7.6)):
            painter.drawLine(QPointF(2.4, y), QPointF(15.6, y))
            painter.setBrush(QColor(color))
            painter.drawEllipse(QPointF(knob, y), 1.5, 1.5)
            painter.setBrush(Qt.BrushStyle.NoBrush)
    elif kind == "gear":
        painter.drawEllipse(QPointF(9.0, 9.0), 3.0, 3.0)
        for index in range(8):
            angle = index * math.pi / 4
            painter.drawLine(
                QPointF(9 + 4.4 * math.cos(angle), 9 + 4.4 * math.sin(angle)),
                QPointF(9 + 6.4 * math.cos(angle), 9 + 6.4 * math.sin(angle)),
            )
    elif kind == "star":
        points = []
        for index in range(10):
            angle = -math.pi / 2 + index * math.pi / 5
            radius = 6.2 if index % 2 == 0 else 2.8
            points.append(
                QPointF(9 + radius * math.cos(angle), 9 + radius * math.sin(angle))
            )
        for index in range(10):
            painter.drawLine(points[index], points[(index + 1) % 10])
    elif kind == "user":
        painter.drawEllipse(QPointF(9.0, 6.2), 3.1, 3.1)
        path = QPainterPath()
        path.moveTo(3.6, 15.0)
        path.cubicTo(4.6, 10.8, 13.4, 10.8, 14.4, 15.0)
        painter.drawPath(path)
    elif kind == "play":
        path = QPainterPath()
        path.moveTo(6.0, 4.2)
        path.lineTo(13.8, 9.0)
        path.lineTo(6.0, 13.8)
        path.closeSubpath()
        painter.drawPath(path)
    elif kind == "trash":
        painter.drawLine(QPointF(3.6, 5.0), QPointF(14.4, 5.0))
        painter.drawRect(QRectF(7.0, 2.8, 4.0, 2.2))
        path = QPainterPath()
        path.moveTo(4.8, 5.2)
        path.lineTo(5.8, 15.0)
        path.lineTo(12.2, 15.0)
        path.lineTo(13.2, 5.2)
        painter.drawPath(path)
        painter.drawLine(QPointF(7.6, 7.6), QPointF(7.9, 12.6))
        painter.drawLine(QPointF(10.4, 7.6), QPointF(10.1, 12.6))
    elif kind == "save":
        painter.drawRoundedRect(QRectF(2.8, 2.8, 12.4, 12.4), 1.6, 1.6)
        painter.drawRect(QRectF(6.0, 2.8, 6.0, 4.2))
        painter.drawRect(QRectF(5.4, 9.8, 7.2, 5.4))
    elif kind == "file":
        path = QPainterPath()
        path.moveTo(4.2, 2.4)
        path.lineTo(10.8, 2.4)
        path.lineTo(14.6, 6.2)
        path.lineTo(14.6, 15.6)
        path.lineTo(4.2, 15.6)
        path.closeSubpath()
        painter.drawPath(path)
        painter.drawLine(QPointF(10.8, 2.4), QPointF(10.8, 6.2))
        painter.drawLine(QPointF(10.8, 6.2), QPointF(14.6, 6.2))
    elif kind == "key":
        painter.drawEllipse(QPointF(5.8, 9.0), 2.9, 2.9)
        painter.drawLine(QPointF(8.7, 9.0), QPointF(15.2, 9.0))
        painter.drawLine(QPointF(12.2, 9.0), QPointF(12.2, 12.0))
        painter.drawLine(QPointF(14.4, 9.0), QPointF(14.4, 11.4))
    elif kind == "pencil":
        path = QPainterPath()
        path.moveTo(4.0, 14.0)
        path.lineTo(5.2, 10.4)
        path.lineTo(12.6, 3.0)
        path.lineTo(15.0, 5.4)
        path.lineTo(7.6, 12.8)
        path.closeSubpath()
        painter.drawPath(path)
        painter.drawLine(QPointF(10.4, 5.2), QPointF(12.8, 7.6))
    elif kind == "refresh":
        painter.drawArc(QRectF(3.2, 3.2, 11.6, 11.6), 40 * 16, 280 * 16)
        painter.drawLine(QPointF(13.4, 2.8), QPointF(13.4, 6.4))
        painter.drawLine(QPointF(13.4, 6.4), QPointF(9.8, 6.4))
    elif kind == "plus":
        painter.drawLine(QPointF(9.0, 4.0), QPointF(9.0, 14.0))
        painter.drawLine(QPointF(4.0, 9.0), QPointF(14.0, 9.0))
    elif kind == "copy":
        painter.drawRoundedRect(QRectF(3.0, 3.0, 8.6, 8.6), 1.4, 1.4)
        path = QPainterPath()
        path.moveTo(13.0, 6.6)
        path.lineTo(13.0, 15.0)
        path.lineTo(6.4, 15.0)
        painter.drawPath(path)

    painter.end()
    pixmap.setDevicePixelRatio(2.0)
    return QIcon(pixmap)


def _window_button(symbol, callback, danger=False) -> QPushButton:
    button = QPushButton(symbol)
    button.setFixedSize(34, 27)
    button.setCursor(Qt.CursorShape.ArrowCursor)
    hover = "#c42b1c" if danger else "#2c2c2c"
    button.setStyleSheet(f"""
        QPushButton {{
            color:#d8d8d8; background:transparent; border:0;
            border-radius:4px; font-family:'Montserrat'; font-size:14px;
        }}
        QPushButton:hover {{ background:{hover}; }}
    """)
    button.clicked.connect(callback)
    return button


DIALOG_STYLE = """
    QDialog, QMessageBox, QInputDialog {
        background: #1f1f1f; color: #d6d6d6;
    }
    QLabel {
        color: #d6d6d6; background: transparent;
        font-family: 'Montserrat'; font-size: 11px;
    }
    QLineEdit, QPlainTextEdit {
        background: #141414; color: #f0f0f0;
        border: 1px solid #3a3a3a; border-radius: 4px;
        padding: 5px 8px; font-family: 'Montserrat'; font-size: 11px;
        selection-background-color: #3a3a3a;
    }
    QPushButton {
        background: #262626; color: #e6e6e6;
        border: 1px solid #3a3a3a; border-radius: 4px;
        padding: 5px 16px; min-width: 54px;
        font-family: 'Montserrat'; font-size: 11px;
    }
    QPushButton:hover { background: #303030; }
    QPushButton:pressed { background: #383838; }
"""


def _themed_menu(parent=None) -> QMenu:
    menu = QMenu(parent)
    menu.setStyleSheet("""
        QMenu {
            background: #1f1f1f; color: #d6d6d6;
            border: 1px solid #333333; padding: 5px;
            font-family: 'Montserrat'; font-size: 11px;
        }
        QMenu::item {
            padding: 6px 30px 6px 8px; margin: 1px 2px;
            border-radius: 4px;
        }
        QMenu::item:selected { background: #2a2a2a; color: #ffffff; }
        QMenu::item:disabled { color: #6b6b6b; }
        QMenu::separator { height: 1px; background: #333333; margin: 4px 10px; }
        QMenu::icon { padding-left: 8px; }
    """)
    return menu


def _menu_action(menu, kind, text, callback, enabled=True):
    action = menu.addAction(_glyph_icon(kind, "#9a9a9a"), text, callback)
    action.setEnabled(enabled)
    return action

# Everything defined above (Qt classes, palette constants, private helpers) is
# intentionally re-exported so the other UI modules can stay small and focused.
__all__ = [name for name in globals() if not name.startswith("__")]
