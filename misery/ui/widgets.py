"""Reusable chrome widgets: title bars, tabs, action bars, explorer, console."""

from __future__ import annotations

from .theme import *
from .animation import *

from PySide6.QtWidgets import QStyle


class DragBar(QFrame):
    """Shared window-drag behaviour for the top bars."""

    def __init__(self, window):
        super().__init__()
        self.window = window
        self._drag_pos = None

    def mousePressEvent(self, event):
        if event.button() == Qt.MouseButton.LeftButton:
            self._drag_pos = (
                event.globalPosition().toPoint()
                - self.window.frameGeometry().topLeft()
            )

    def mouseMoveEvent(self, event):
        if self._drag_pos is not None and event.buttons() & Qt.MouseButton.LeftButton:
            self.window.move(event.globalPosition().toPoint() - self._drag_pos)

    def mouseReleaseEvent(self, event):
        self._drag_pos = None


class NavButton(QToolButton):
    """Top navigation tab with an icon and always-visible label."""

    def __init__(self, label, kind, callback):
        super().__init__()
        self.label = label
        self._icons = {
            False: _glyph_icon(kind, "#9a9a9a"),
            True: _glyph_icon(kind, ACCENT),
        }
        self.setIcon(self._icons[False])
        self.setIconSize(QSize(16, 16))
        self.setText(label)
        self.setToolButtonStyle(Qt.ToolButtonStyle.ToolButtonTextBesideIcon)
        self.setToolTip(label)
        self.setCursor(Qt.CursorShape.PointingHandCursor)
        self.setFixedHeight(32)
        self.setSizePolicy(
            QSizePolicy.Policy.Fixed, QSizePolicy.Policy.Fixed
        )
        self.set_active(False)
        self.clicked.connect(lambda _=False: callback())

    def set_active(self, active: bool):
        self._active = active
        self.setIcon(self._icons[active])
        if active:
            self.setStyleSheet(f"""
                QToolButton {{
                    color:#ffffff; background:#2b2b2b;
                    border:1px solid #3a3a3a; border-radius:6px;
                    padding:0 12px;
                    font-family:'Montserrat'; font-size:11px; font-weight:600;
                }}
                QToolButton:hover {{ background:#333333; }}
            """)
        else:
            self.setStyleSheet(f"""
                QToolButton {{
                    color:{MUTED}; background:transparent;
                    border:1px solid transparent; border-radius:6px;
                    padding:0 12px;
                    font-family:'Montserrat'; font-size:11px;
                }}
                QToolButton:hover {{ color:{TEXT}; background:#242424; }}
                QToolButton:pressed {{ background:#2b2b2b; }}
            """)


class NavBar(DragBar):
    """Top strip: brand on the left, navigation tabs, window controls."""

    def __init__(self, window):
        super().__init__(window)
        self.setObjectName("nav")
        self.setFixedHeight(54)
        self.setStyleSheet(
            f"QFrame#nav {{ background:{PANEL};"
            f"border-bottom:1px solid {BORDER}; }}"
        )

        row = QHBoxLayout(self)
        row.setContentsMargins(14, 0, 8, 0)
        row.setSpacing(10)

        logo = QLabel()
        logo.setPixmap(_logo_pixmap(34))
        logo.setFixedSize(34, 34)
        logo.setScaledContents(False)
        logo.setAlignment(Qt.AlignmentFlag.AlignCenter)
        logo.setStyleSheet("background:transparent;")
        row.addWidget(logo)

        divider = QFrame()
        divider.setFixedSize(1, 26)
        divider.setStyleSheet("background:#bdbdbd; border:0;")
        row.addWidget(divider)

        self.buttons = {}
        for label, kind, callback in (
            ("Editor", "code", window.editor_mode),
        ):
            button = NavButton(label, kind, callback)
            self.buttons[label.lower()] = button
            row.addWidget(button)

        row.addStretch(1)
        row.addWidget(_window_button("—", window.showMinimized))
        row.addWidget(_window_button("×", window.close, danger=True))

    def set_active(self, mode: str):
        for key, button in self.buttons.items():
            button.set_active(key == mode)


class EditorTab(QFrame):
    """One document tab in the strip."""

    activated = Signal(int)
    closed = Signal(int)

    def __init__(self, index: int, name: str):
        super().__init__()
        self._index = index
        self.setObjectName("editorTab")
        self.setFixedHeight(31)
        self.setCursor(Qt.CursorShape.PointingHandCursor)
        self.setProperty("active", False)
        self.setSizePolicy(
            QSizePolicy.Policy.Maximum, QSizePolicy.Policy.Fixed
        )

        row = QHBoxLayout(self)
        row.setContentsMargins(14, 0, 6, 0)
        row.setSpacing(8)

        self.label = QLabel(name)
        self.label.setToolTip(name)
        self.label.setStyleSheet(
            f"color:{TEXT}; background:transparent; border:0;"
            "font-family:'Montserrat'; font-size:11px;"
        )
        row.addWidget(self.label)

        self.close_button = QToolButton()
        self.close_button.setText("×")
        self.close_button.setToolTip("Close tab")
        self.close_button.setCursor(Qt.CursorShape.PointingHandCursor)
        self.close_button.setFixedSize(20, 20)
        self.close_button.setStyleSheet(f"""
            QToolButton {{
                color:{FAINT}; background:transparent; border:0;
                border-radius:3px; font-family:'Montserrat'; font-size:12px;
            }}
            QToolButton:hover {{ color:#ffffff; background:#303030; }}
        """)
        self.close_button.clicked.connect(
            lambda _=False: self.closed.emit(self._index)
        )
        row.addWidget(self.close_button)

    def set_index(self, index: int):
        self._index = index

    def set_name(self, name: str):
        self.label.setText(name)
        self.label.setToolTip(name)

    def name(self) -> str:
        return self.label.text()

    def animate_in(self):
        """Fade a tab into place when it is added or activated."""
        self._anim = restart(
            self,
            "_anim",
            lambda: fade_in(self, start=0.35, duration=180),
        )

    def set_active(self, active: bool):
        self.setProperty("active", bool(active))
        self.style().unpolish(self)
        self.style().polish(self)
        color = "#ffffff" if active else "#a8a8a8"
        self.label.setStyleSheet(
            f"color:{color}; background:transparent; border:0;"
            "font-family:'Montserrat'; font-size:11px;"
        )

    def mousePressEvent(self, event):
        if event.button() == Qt.MouseButton.LeftButton:
            self.activated.emit(self._index)
        super().mousePressEvent(event)


class TabStrip(DragBar):
    """Document tab row with dynamic tabs and a new-tab action."""

    tab_activated = Signal(int)
    tab_closed = Signal(int)

    def __init__(self, window):
        super().__init__(window)
        self.setObjectName("tabs")
        self.setFixedHeight(38)
        self.setStyleSheet(
            f"QFrame#tabs {{ background:#141414;"
            f"border-bottom:1px solid {BORDER}; }}"
            f"QFrame#editorTab {{ background:transparent;"
            "border:1px solid transparent; border-bottom:0;"
            "border-top-left-radius:6px; border-top-right-radius:6px; }"
            "QFrame#editorTab[active=\"true\"] { background:#1e1e1e;"
            "border-color:#2b2b2b; }"
            "QFrame#editorTab:hover { background:#1a1a1a; }"
            f"QToolButton {{ color:{MUTED}; background:transparent;"
            "border:0; border-radius:4px;"
            "font-family:'Montserrat'; }"
            f"QToolButton:hover {{ color:{TEXT}; background:#242424; }}"
        )

        row = QHBoxLayout(self)
        row.setContentsMargins(12, 0, 12, 0)
        row.setSpacing(4)

        self.tab_layout = QHBoxLayout()
        self.tab_layout.setContentsMargins(0, 0, 0, 0)
        self.tab_layout.setSpacing(4)
        self.tab_layout.setAlignment(
            Qt.AlignmentFlag.AlignLeft | Qt.AlignmentFlag.AlignBottom
        )
        row.addLayout(self.tab_layout)

        self.plus = QToolButton()
        self.plus.setText("+")
        self.plus.setToolTip("New script")
        self.plus.setCursor(Qt.CursorShape.PointingHandCursor)
        self.plus.setFixedSize(28, 28)
        self.plus.setStyleSheet(
            f"QToolButton {{ color:{MUTED}; background:transparent;"
            "border:0; border-radius:4px;"
            "font-family:'Montserrat'; font-size:15px; }"
        )
        self.plus.clicked.connect(lambda _=False: window.new_script())
        row.addWidget(self.plus, 0, Qt.AlignmentFlag.AlignBottom)
        row.addStretch(1)

        # Kept for compatibility with callers that read the active name.
        self.file_label = QLabel("untitled1.lua")
        self.file_label.setVisible(False)
        self._tabs = []
        self.file_label.setText("untitled1.lua")

    def set_tabs(self, names, active_index: int = 0, animate: bool = True):
        while self.tab_layout.count():
            item = self.tab_layout.takeAt(0)
            widget = item.widget()
            if widget is not None:
                widget.hide()
                widget.setParent(None)
                widget.deleteLater()
        self._tabs = []
        for index, name in enumerate(names):
            tab = EditorTab(index, name)
            tab.activated.connect(self.tab_activated.emit)
            tab.closed.connect(self.tab_closed.emit)
            tab.set_active(index == active_index)
            self.tab_layout.addWidget(
                tab, 0, Qt.AlignmentFlag.AlignBottom
            )
            self._tabs.append(tab)
        if 0 <= active_index < len(names):
            self.file_label.setText(names[active_index])
            if animate:
                self._tabs[active_index].animate_in()

    def animate_tab(self, index: int):
        if 0 <= index < len(self._tabs):
            self._tabs[index].animate_in()

    def set_active(self, index: int):
        for i, tab in enumerate(self._tabs):
            tab.set_active(i == index)
        if 0 <= index < len(self._tabs):
            self.file_label.setText(self._tabs[index].name())

    def set_file(self, name: str):
        self.file_label.setText(name)
        for tab in self._tabs:
            if tab.property("active"):
                tab.set_name(name)
                break


def _action_button(label, kind, color, callback, icon=None) -> QToolButton:
    button = QToolButton()
    button.setText(label)
    if icon is not None and not icon.isNull():
        button.setIcon(icon)
    else:
        button.setIcon(_glyph_icon(kind, color))
    button.setIconSize(QSize(16, 16))
    button.setToolButtonStyle(Qt.ToolButtonStyle.ToolButtonTextBesideIcon)
    button.setCursor(Qt.CursorShape.PointingHandCursor)
    button.setFixedHeight(32)
    button.setStyleSheet(f"""
        QToolButton {{
            color:#c8c8c8; background:transparent; border:0;
            border-radius:5px; padding:0 12px 0 10px;
            font-family:'Montserrat'; font-size:11px;
        }}
        QToolButton:hover {{ color:#ffffff; background:#2a2a2a; }}
        QToolButton:pressed {{ background:#333333; }}
        QToolButton:disabled {{ color:#555555; }}
    """)
    button.clicked.connect(callback)
    return button


class ActionBar(DragBar):
    """Script actions on the left, attach control on the right."""

    def __init__(self, window):
        super().__init__(window)
        self.setObjectName("actions")
        self.setFixedHeight(44)
        self.setStyleSheet(
            f"QFrame#actions {{ background:{BG};"
            "border-bottom:1px solid #252525; }"
        )

        row = QHBoxLayout(self)
        row.setContentsMargins(10, 0, 14, 0)
        row.setSpacing(4)

        self.run = _action_button(
            "Execute",
            "play",
            ACCENT,
            window.execute,
            icon=_png_icon("execute.png"),
        )
        row.addWidget(self.run)
        self.clear_button = _action_button(
            "Clear",
            "trash",
            MUTED,
            window.clear,
            icon=_png_icon("clear.png"),
        )
        row.addWidget(self.clear_button)
        self.open = _action_button(
            "Open",
            "folder",
            MUTED,
            window.open_file,
            icon=_png_icon("open.png"),
        )
        row.addWidget(self.open)
        self.save = _action_button(
            "Save",
            "save",
            MUTED,
            window.save_file,
            icon=_png_icon("save.png"),
        )
        row.addWidget(self.save)
        row.addStretch(1)

        self.status_dot = QLabel("●")
        self.status_dot.setStyleSheet(
            f"color:{FAINT}; background:transparent; font-size:9px;"
        )
        self.status_dot.setVisible(False)
        row.addWidget(self.status_dot)

        self.status_label = QLabel("ready")
        self.status_label.setMaximumWidth(220)
        self.status_label.setStyleSheet(
            f"color:{FAINT}; background:transparent;"
            "font-family:'Montserrat'; font-size:11px;"
        )
        self.status_label.setVisible(False)
        row.addWidget(self.status_label)
        row.addSpacing(10)

        self.inject = QToolButton()
        self.inject.setText("Attach")
        self.inject.setIcon(_png_icon("attach.png"))
        self.inject.setIconSize(QSize(16, 16))
        self.inject.setToolButtonStyle(Qt.ToolButtonStyle.ToolButtonTextBesideIcon)
        self.inject.setCursor(Qt.CursorShape.PointingHandCursor)
        self.inject.setFixedHeight(32)
        self.inject.setStyleSheet(f"""
            QToolButton {{
                color:#f0f0f0; background:#262626;
                border:1px solid #3a3a3a;
                border-radius:6px; padding:0 14px 0 12px;
                font-family:'Montserrat'; font-size:11px; font-weight:600;
            }}
            QToolButton:hover {{ background:#303030; }}
            QToolButton:pressed {{ background:#383838; }}
        """)
        self.inject.clicked.connect(window.inject)
        row.addWidget(self.inject)

    def set_injected(self, ok: bool):
        self.inject.setEnabled(not ok)
        self.inject.setText("Attached" if ok else "Attach")
        if ok:
            self.inject.setStyleSheet(f"""
                QToolButton {{
                    color:{MUTED}; background:#1f1f1f;
                    border:1px solid {BORDER};
                    border-radius:6px; padding:0 14px 0 12px;
                    font-family:'Montserrat'; font-size:11px;
                }}
            """)
        else:
            self.inject.setStyleSheet(f"""
                QToolButton {{
                    color:#f0f0f0; background:#262626;
                    border:1px solid #3a3a3a;
                    border-radius:6px; padding:0 14px 0 12px;
                    font-family:'Montserrat'; font-size:11px; font-weight:600;
                }}
                QToolButton:hover {{ background:#303030; }}
                QToolButton:pressed {{ background:#383838; }}
            """)


class TopBar(QFrame):
    def __init__(self, window):
        super().__init__()
        self.setStyleSheet("background: transparent;")
        column = QVBoxLayout(self)
        column.setContentsMargins(0, 0, 0, 0)
        column.setSpacing(0)

        self.nav = NavBar(window)
        self.tabs = TabStrip(window)
        self.actions = ActionBar(window)
        column.addWidget(self.nav)
        column.addWidget(self.tabs)
        column.addWidget(self.actions)

        self.file_label = self.tabs.file_label
        self.run = self.actions.run
        self.open = self.actions.open
        self.save = self.actions.save
        self.inject = self.actions.inject
        self.status_dot = self.actions.status_dot
        self.status_label = self.actions.status_label

    def set_injected(self, ok: bool):
        self.actions.set_injected(ok)

    def set_active(self, mode: str):
        self.nav.set_active(mode)

    def set_file(self, name: str):
        self.tabs.set_file(name)


class OutputPanel(QFrame):
    """Persistent console that mirrors script output."""

    def __init__(self, window):
        super().__init__()
        self.window = window
        self.setStyleSheet(
            f"QFrame {{ background:{CONSOLE}; border:0;"
            f"border-top:1px solid {BORDER}; }}"
        )
        column = QVBoxLayout(self)
        column.setContentsMargins(0, 0, 0, 0)
        column.setSpacing(0)

        header = QWidget()
        header.setFixedHeight(30)
        header.setStyleSheet("background: transparent;")
        row = QHBoxLayout(header)
        row.setContentsMargins(14, 0, 10, 0)
        row.setSpacing(4)

        label = QLabel("OUTPUT")
        label.setStyleSheet(
            f"color:{MUTED}; background:transparent; border:0;"
            "font-family:'Montserrat'; font-size:10px; font-weight:600;"
            "letter-spacing:1px;"
        )
        row.addWidget(label)
        row.addStretch(1)

        clear = QToolButton()
        clear.setText("Clear")
        clear.setCursor(Qt.CursorShape.PointingHandCursor)
        clear.setStyleSheet(f"""
            QToolButton {{
                color:{MUTED}; background:transparent; border:0;
                font-family:'Montserrat'; font-size:10px; padding:2px 6px;
                border-radius:4px;
            }}
            QToolButton:hover {{ color:{TEXT}; background:#242424; }}
        """)
        clear.clicked.connect(window.clear_output)
        row.addWidget(clear)

        column.addWidget(header)

        self.text = QPlainTextEdit()
        self.text.setReadOnly(True)
        self.text.setMaximumBlockCount(2000)
        font = QFont(_mono_family())
        font.setPointSizeF(9.5)
        self.text.setFont(font)
        self.text.setStyleSheet(f"""
            QPlainTextEdit {{
                background: {CONSOLE};
                color: #9a9a9a;
                border: none;
                padding: 4px 14px 8px 16px;
                selection-background-color: #3a3a3a;
            }}
        """)
        column.addWidget(self.text, 1)


class ExplorerTree(QTreeWidget):
    """Tree that only paints branch controls for expandable items.

    Qt draws its branch/selection indicator in the branch column of every row,
    which shows up as a blue bar on a selected leaf file.  Leaves cannot
    expand, so skip their branch entirely; folders keep the chevron.
    """

    def drawBranches(self, painter, rect, index):
        model = index.model()
        if model is not None and model.hasChildren(index):
            super().drawBranches(painter, rect, index)

    def drawRow(self, painter, option, index):
        # Never paint the native focus rectangle (blue accent box) around a row.
        option.state &= ~QStyle.StateFlag.State_HasFocus
        super().drawRow(painter, option, index)


class _ExplorerSection(QWidget):
    """Clickable EXPLORER workspace header row."""

    clicked = Signal()

    def mouseReleaseEvent(self, event):
        if event.button() == Qt.MouseButton.LeftButton:
            self.clicked.emit()
        super().mouseReleaseEvent(event)


class FilesPanel(QFrame):
    """Workspace explorer shown on the left by default."""

    def __init__(self, window):
        super().__init__()
        self.window = window
        self.root = _workspace_root()
        self._ensure_workspace()
        self.setObjectName("files")
        self.setMinimumWidth(150)
        self.setMaximumWidth(460)
        self.setSizePolicy(
            QSizePolicy.Policy.Preferred, QSizePolicy.Policy.Expanding
        )
        self.setStyleSheet(
            f"QFrame#files {{ background:#1a1a1a;"
            f"border-right:1px solid {BORDER}; }}"
        )
        column = QVBoxLayout(self)
        column.setContentsMargins(0, 0, 0, 0)
        column.setSpacing(0)

        header = QLabel("EXPLORER")
        header.setFixedHeight(36)
        header.setStyleSheet(
            f"color:{MUTED}; background:transparent; border:0;"
            "font-family:'Montserrat'; font-size:10px; font-weight:600;"
            "padding-left:18px; letter-spacing:1px;"
        )
        column.addWidget(header)

        section = _ExplorerSection()
        section.setFixedHeight(28)
        section.setCursor(Qt.CursorShape.PointingHandCursor)
        section.setStyleSheet("background:transparent;")
        section_row = QHBoxLayout(section)
        section_row.setContentsMargins(6, 0, 10, 0)
        section_row.setSpacing(0)

        chevron = QLabel()
        chevron_path = _icon_path("chevron_down.png")
        chevron_right_path = _icon_path("chevron_right.png")
        self._chevron_down = (
            QPixmap(str(chevron_path)) if chevron_path is not None else QPixmap()
        )
        self._chevron_right = (
            QPixmap(str(chevron_right_path))
            if chevron_right_path is not None
            else QPixmap()
        )
        if not self._chevron_down.isNull():
            chevron.setPixmap(self._chevron_down)
        chevron.setFixedSize(12, 12)
        chevron.setAlignment(Qt.AlignmentFlag.AlignCenter)
        chevron.setStyleSheet("background:transparent;")
        chevron.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents, True)
        self.chevron = chevron
        section_row.addWidget(chevron)
        section_row.addSpacing(6)

        globe = QLabel()
        globe.setPixmap(_png_icon("workspace.png", 16).pixmap(QSize(16, 16)))
        globe.setFixedSize(16, 16)
        globe.setStyleSheet("background:transparent;")
        globe.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents, True)
        section_row.addWidget(globe)
        section_row.addSpacing(8)

        workspace_label = QLabel("WORKSPACE")
        workspace_label.setStyleSheet(
            f"color:{FAINT}; background:transparent; border:0;"
            "font-family:'Montserrat'; font-size:10px; font-weight:600;"
            "letter-spacing:1px;"
        )
        workspace_label.setAttribute(
            Qt.WidgetAttribute.WA_TransparentForMouseEvents, True
        )
        section_row.addWidget(workspace_label)
        workspace_label.setToolTip(str(self.root))
        section_row.addStretch(1)
        section.clicked.connect(self._toggle_workspace)
        self.section = section
        self._workspace_open = True
        column.addWidget(section)

        self.files = ExplorerTree()
        self.files.setHeaderHidden(True)
        self.files.setRootIsDecorated(True)
        self.files.setIndentation(16)
        self.files.setIconSize(QSize(16, 16))
        self.files.setUniformRowHeights(True)
        self.files.setAnimated(False)
        self.files.setFrameShape(QFrame.Shape.NoFrame)
        arrow_right_path = _icon_path("chevron_right.png")
        arrow_down_path = _icon_path("chevron_down.png")
        arrow_right = arrow_right_path.as_posix() if arrow_right_path else ""
        arrow_down = arrow_down_path.as_posix() if arrow_down_path else ""
        self.files.setStyleSheet(f"""
            QTreeWidget {{
                background:transparent; border:0; outline:0;
                color:#c4c4c4; font-family:'Montserrat'; font-size:11px;
                padding:2px 8px 4px 6px;
            }}
            QTreeWidget::item {{
                height:26px; border-radius:5px; padding-left:2px;
            }}
            QTreeWidget::item:hover {{ background:#232323; }}
            QTreeWidget::item:selected {{ background:#2b2b2b; color:#ffffff; }}
            QTreeWidget::branch {{ background:transparent; }}
            QTreeWidget::branch:has-children:closed {{
                image: url({arrow_right});
                image-position: center center;
            }}
            QTreeWidget::branch:has-children:open {{
                image: url({arrow_down});
                image-position: center center;
            }}
        """)
        self.files.itemClicked.connect(self._clicked)
        self.files.setContextMenuPolicy(
            Qt.ContextMenuPolicy.CustomContextMenu
        )
        self.files.customContextMenuRequested.connect(self._context_menu)
        column.addWidget(self.files, 1)

        # Keeps the header at the top when the tree is collapsed instead of
        # letting QVBoxLayout spread the fixed rows over the empty space.
        self._collapse_spacer = QWidget()
        self._collapse_spacer.setStyleSheet("background:transparent;")
        self._collapse_spacer.setSizePolicy(
            QSizePolicy.Policy.Preferred, QSizePolicy.Policy.Expanding
        )
        self._collapse_spacer.setVisible(False)
        column.addWidget(self._collapse_spacer, 1)

        self.footer = QLabel("")
        self.footer.setFixedHeight(28)
        self.footer.setStyleSheet(
            f"color:{FAINT}; background:transparent; border:0;"
            "font-family:'Montserrat'; font-size:10px; padding-left:16px;"
        )
        column.addWidget(self.footer)
        self.refresh()

    def _ensure_workspace(self):
        """Create %APPDATA%/misery with a starter script on first launch."""
        try:
            if self.root.exists():
                return
            self.root.mkdir(parents=True, exist_ok=True)
            (self.root / "untitled1.lua").write_text("", encoding="utf-8")
        except OSError:
            self.root = Path.cwd()

    def _toggle_workspace(self):
        """Collapse or expand the workspace tree (the header chevron)."""
        visible = not self._workspace_open
        self._workspace_open = visible
        self.files.setVisible(visible)
        self.footer.setVisible(visible)
        self._collapse_spacer.setVisible(not visible)
        pixmap = self._chevron_down if visible else self._chevron_right
        if not pixmap.isNull():
            self.chevron.setPixmap(pixmap)
        self.chevron.setToolTip(
            "Collapse workspace" if visible else "Expand workspace"
        )

    def show_workspace(self):
        """Make sure the workspace tree is expanded."""
        if not self._workspace_open:
            self._toggle_workspace()

    def refresh(self):
        expanded = set()
        for index in range(self.files.topLevelItemCount()):
            item = self.files.topLevelItem(index)
            if item.isExpanded():
                expanded.add(item.data(0, Qt.ItemDataRole.UserRole))
        self.files.clear()
        root = self.root
        folder_icon = _png_icon("folder.png", 16)
        file_icon = _glyph_icon("file", "#9a9a9a")
        try:
            entries = list(root.iterdir())
        except OSError:
            entries = []
        dirs = sorted(
            (p for p in entries if p.is_dir() and not p.name.startswith(".")),
            key=lambda p: p.name.lower(),
        )
        files = sorted(
            (
                p
                for p in entries
                if p.is_file()
                and p.suffix.lower() in (".lua", ".md", ".txt")
            ),
            key=lambda p: p.name.lower(),
        )
        extra = int(Qt.ItemDataRole.UserRole) + 1
        current = getattr(self.window, "current_path", None)
        for directory in dirs:
            was_expanded = str(directory) in expanded
            top = QTreeWidgetItem([directory.name])
            top.setIcon(0, folder_icon)
            top.setData(0, Qt.ItemDataRole.UserRole, str(directory))
            top.setData(0, extra, "dir")
            top.setToolTip(0, str(directory))
            try:
                children = sorted(
                    directory.glob("*.lua"), key=lambda p: p.name.lower()
                )[:80]
            except OSError:
                children = []
            select_node = None
            for child in children:
                node = QTreeWidgetItem([child.name])
                node.setIcon(0, file_icon)
                node.setData(0, Qt.ItemDataRole.UserRole, str(child))
                node.setData(0, extra, "file")
                node.setToolTip(0, str(child))
                top.addChild(node)
                if current is not None and child == current:
                    select_node = node
            self.files.addTopLevelItem(top)
            if select_node is not None:
                was_expanded = True
                self.files.setCurrentItem(select_node)
            top.setExpanded(was_expanded)
        for path in files:
            node = QTreeWidgetItem([path.name])
            node.setIcon(0, file_icon)
            node.setData(0, Qt.ItemDataRole.UserRole, str(path))
            node.setData(0, extra, "file")
            node.setToolTip(0, str(path))
            self.files.addTopLevelItem(node)
            if current is not None and path == current:
                self.files.setCurrentItem(node)
        self._update_footer(len(files), len(dirs))

    def _update_footer(self, files=None, folders=None):
        if files is None or folders is None:
            root = self.root
            try:
                entries = list(root.iterdir())
            except OSError:
                entries = []
            files = sum(
                1
                for p in entries
                if p.is_file()
                and p.suffix.lower() in (".lua", ".md", ".txt")
            )
            folders = sum(
                1
                for p in entries
                if p.is_dir() and not p.name.startswith(".")
            )
        self.footer.setText(f"{files} files · {folders} folders")

    def _clicked(self, item, column):
        extra = int(Qt.ItemDataRole.UserRole) + 1
        kind = item.data(0, extra)
        if kind == "dir":
            item.setExpanded(not item.isExpanded())
            return
        path = item.data(0, Qt.ItemDataRole.UserRole)
        if path:
            self.window.load_path(Path(path))

    # context menu -----------------------------------------------------
    def _context_menu(self, position):
        item = self.files.itemAt(position)
        if item is not None:
            self.files.setCurrentItem(item)
        menu = self._build_menu(item)
        menu.exec(self.files.viewport().mapToGlobal(position))

    def _build_menu(self, item):
        extra = int(Qt.ItemDataRole.UserRole) + 1
        kind = item.data(0, extra) if item is not None else "dir"
        target = (
            Path(item.data(0, Qt.ItemDataRole.UserRole))
            if item is not None
            else self.root
        )
        menu = _themed_menu(self)

        if kind == "file":
            _menu_action(menu, "file", "Open", lambda: self.window.load_path(target))
            menu.addSeparator()
            _menu_action(menu, "pencil", "Rename…", lambda: self._rename(target))
            _menu_action(menu, "trash", "Delete", lambda: self._delete(target))
            menu.addSeparator()
            _menu_action(
                menu, "plus", "New File…", lambda: self._new_file(target.parent)
            )
            _menu_action(
                menu,
                "folder",
                "New Folder…",
                lambda: self._new_folder(target.parent),
            )
            menu.addSeparator()
            _menu_action(menu, "copy", "Copy Path", lambda: self._copy_path(target))
            _menu_action(
                menu,
                "folder",
                "Reveal in Explorer",
                lambda: self._reveal(target),
            )
            menu.addSeparator()
            _menu_action(menu, "refresh", "Refresh", self.refresh)
        else:
            _menu_action(menu, "plus", "New File…", lambda: self._new_file(target))
            _menu_action(
                menu,
                "folder",
                "New Folder…",
                lambda: self._new_folder(target),
            )
            if item is not None:
                menu.addSeparator()
                _menu_action(
                    menu, "pencil", "Rename…", lambda: self._rename(target)
                )
                _menu_action(
                    menu, "trash", "Delete", lambda: self._delete(target)
                )
            menu.addSeparator()
            _menu_action(menu, "refresh", "Refresh", self.refresh)
            _menu_action(
                menu,
                "folder",
                "Reveal in Explorer",
                lambda: self._reveal(target),
            )

        return menu

    def _ask_text(self, title, label, value=""):
        dialog = QInputDialog(self)
        dialog.setWindowTitle(title)
        dialog.setLabelText(label)
        dialog.setTextValue(value)
        dialog.setStyleSheet(DIALOG_STYLE)
        dialog.resize(360, 130)
        if dialog.exec() != QInputDialog.DialogCode.Accepted:
            return None
        return dialog.textValue().strip()

    def _warn(self, title, message):
        box = QMessageBox(self)
        box.setWindowTitle(title)
        box.setIcon(QMessageBox.Icon.Warning)
        box.setText(message)
        box.setStyleSheet(DIALOG_STYLE)
        box.exec()

    def _confirm(self, title, message):
        box = QMessageBox(self)
        box.setWindowTitle(title)
        box.setIcon(QMessageBox.Icon.Warning)
        box.setText(message)
        box.setStandardButtons(
            QMessageBox.StandardButton.Yes | QMessageBox.StandardButton.No
        )
        box.setDefaultButton(QMessageBox.StandardButton.No)
        box.setStyleSheet(DIALOG_STYLE)
        return box.exec() == QMessageBox.StandardButton.Yes

    def _new_file(self, folder: Path):
        name = self._ask_text("New File", "File name:", "untitled.lua")
        if not name:
            return
        if not Path(name).suffix:
            name += ".lua"
        path = folder / name
        if path.exists():
            self._warn("New File", f"'{path.name}' already exists.")
            return
        try:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("", encoding="utf-8")
        except OSError as exc:
            self._warn("New File", str(exc))
            return
        self.refresh()
        self.window.load_path(path)

    def _new_folder(self, folder: Path):
        name = self._ask_text("New Folder", "Folder name:", "new-folder")
        if not name:
            return
        path = folder / name
        if path.exists():
            self._warn("New Folder", f"'{path.name}' already exists.")
            return
        try:
            path.mkdir(parents=True, exist_ok=True)
        except OSError as exc:
            self._warn("New Folder", str(exc))
            return
        self.refresh()

    def _rename(self, target: Path):
        name = self._ask_text(
            "Rename", f"Rename '{target.name}' to:", target.name
        )
        if not name or name == target.name:
            return
        destination = target.with_name(name)
        if destination.exists():
            self._warn("Rename", f"'{name}' already exists.")
            return
        try:
            target.rename(destination)
        except OSError as exc:
            self._warn("Rename failed", str(exc))
            return
        if hasattr(self.window, "repath"):
            self.window.repath(target, destination)
        self.refresh()

    def _delete(self, target: Path):
        if target.is_dir():
            message = f"Delete folder '{target.name}' and everything inside it?"
        else:
            message = f"Delete '{target.name}'?"
        if not self._confirm("Delete", message):
            return
        try:
            if target.is_dir():
                shutil.rmtree(target)
            else:
                target.unlink()
        except OSError as exc:
            self._warn("Delete failed", str(exc))
            return
        if hasattr(self.window, "forget_path"):
            self.window.forget_path(target)
        self.refresh()

    def _copy_path(self, target: Path):
        QApplication.clipboard().setText(str(target))
        self.footer.setText("path copied")
        QTimer.singleShot(1600, self._update_footer)

    def _reveal(self, target: Path):
        if sys.platform != "win32":
            return
        try:
            if target.is_dir():
                subprocess.Popen(["explorer", str(target)])
            else:
                subprocess.Popen(["explorer", "/select,", str(target)])
        except OSError as exc:
            self._warn("Reveal failed", str(exc))


__all__ = [name for name in globals() if not name.startswith("__")]
