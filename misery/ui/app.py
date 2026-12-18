"""Main application window and the Roblox session/controller glue."""

from __future__ import annotations

from .theme import *
from .editor import *
from .widgets import *
from .animation import *

from ..bridge import Bridge
from ..injector import Injector
from ..memory import Memory, find_process_ids

class Session(QObject):
    """Owns the memory/injector/bridge triple and moves work off the UI thread."""

    status = Signal(str)
    attached = Signal(bool)

    def __init__(self, parent=None):
        super().__init__(parent)
        self.mem = None
        self.injector = None
        self.bridge = None
        self.pid = None
        self.port = None
        self._thread = None

    def attach(self, port: int = 3111):
        if self._thread is not None and self._thread.is_alive():
            return
        self._thread = threading.Thread(
            target=self._attach_worker, args=(port,), daemon=True
        )
        self._thread.start()

    def _attach_worker(self, requested_port: int):
        try:
            self.status.emit("finding Roblox...")
            pids = find_process_ids("RobloxPlayerBeta.exe")
            if not pids:
                self.status.emit("Roblox is not running")
                self.attached.emit(False)
                return
            pid = pids[-1]
            port = _free_port(requested_port)
            self.status.emit(f"attaching to pid {pid}...")
            mem = Memory(pid)
            folder = "misery"
            injector = Injector(mem, pid, folder, port)
            bridge = Bridge(injector, port=port)
            bridge.start()
            self.mem = mem
            self.injector = injector
            self.bridge = bridge
            self.pid = pid
            self.port = port

            self.status.emit(f"injecting on port {port}...")
            if not injector.wait_and_inject(timeout=45.0):
                self.status.emit("injection failed (join a game first)")
                bridge.stop()
                mem.close()
                self.mem = self.injector = self.bridge = None
                self.attached.emit(False)
                return

            self.status.emit(f"attached to pid {pid}  ·  port {port}")
            self.attached.emit(True)
        except Exception as exc:  # noqa: BLE001 - surface the failure in the UI
            self.status.emit(f"attach error: {exc}")
            self.attached.emit(False)

    def execute(self, source: str):
        if not self.bridge or not self.injector or not self.injector.injected:
            return False
        self.bridge.enqueue(source)
        return True

    def shutdown(self):
        injector, bridge, mem = self.injector, self.bridge, self.mem
        self.mem = self.injector = self.bridge = None
        try:
            if injector is not None:
                try:
                    injector.restore_locale()
                except Exception:
                    pass
                time.sleep(0.5)
            if bridge is not None:
                try:
                    if injector is not None and injector.injected:
                        bridge.destroy_folder()
                except Exception:
                    pass
                try:
                    bridge.stop()
                except Exception:
                    pass
        finally:
            if mem is not None:
                try:
                    mem.close()
                except Exception:
                    pass


def _free_port(start: int) -> int:
    for port in range(start, start + 20):
        with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
            try:
                sock.bind(("127.0.0.1", port))
            except OSError:
                continue
            return port
    return start


class MainWindow(QMainWindow):
    def __init__(self, port: int = 3111):
        _load_ui_font()
        super().__init__()
        self._use_grayscale_text()
        self.setWindowTitle("misery")
        self.setWindowIcon(_icon("Misery.ico"))
        self.setWindowFlags(
            Qt.WindowType.FramelessWindowHint | Qt.WindowType.Window
        )
        self.setAttribute(Qt.WidgetAttribute.WA_TranslucentBackground, False)
        self.setFixedSize(980, 600)
        self._dwm_applied = False
        self._port = port
        self._printed = 0
        self._tabs = []
        self._active_index = 0
        self._untitled = 1

        self.session = Session(self)
        self.session.status.connect(self._on_status)
        self.session.attached.connect(self._on_attached)

        root = QWidget()
        root.setObjectName("root")
        root.setStyleSheet(f"""
            QWidget#root {{ background: {BG}; }}
            QScrollBar:vertical {{
                background: transparent; width: 10px; margin: 0;
            }}
            QScrollBar::handle:vertical {{
                background: #3a3a3a; min-height: 24px; border-radius: 5px;
            }}
            QScrollBar::handle:vertical:hover {{ background: #4d4d4d; }}
            QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical {{
                height: 0;
            }}
            QScrollBar::add-page:vertical, QScrollBar::sub-page:vertical {{
                background: transparent;
            }}
            QScrollBar:horizontal {{
                background: transparent; height: 10px; margin: 0;
            }}
            QScrollBar::handle:horizontal {{
                background: #3a3a3a; min-width: 24px; border-radius: 5px;
            }}
            QScrollBar::handle:horizontal:hover {{ background: #4d4d4d; }}
            QScrollBar::add-line:horizontal, QScrollBar::sub-line:horizontal {{
                width: 0;
            }}
            QScrollBar::add-page:horizontal, QScrollBar::sub-page:horizontal {{
                background: transparent;
            }}
        """)
        outer = QVBoxLayout(root)
        outer.setContentsMargins(0, 0, 0, 0)
        outer.setSpacing(0)

        self.titlebar = TopBar(self)
        outer.addWidget(self.titlebar)

        self.editor = CodeEditor()
        self.stack = QStackedWidget()
        self.stack.addWidget(self.editor)
        self._tabs.append(
            {"editor": self.editor, "path": None, "name": "untitled1.lua"}
        )
        self.stack.setCurrentWidget(self.editor)
        self.files_panel = FilesPanel(self)
        self.output_panel = OutputPanel(self)
        self.output = self.output_panel.text

        initial_path = self.files_panel.root / "untitled1.lua"
        if initial_path.exists():
            try:
                self.editor.setPlainText(
                    initial_path.read_text(encoding="utf-8")
                )
            except OSError:
                pass
            else:
                self._tabs[0]["path"] = initial_path
                self._tabs[0]["name"] = initial_path.name

        self.splitter = QSplitter(Qt.Orientation.Vertical)
        self.splitter.addWidget(self.stack)
        self.splitter.addWidget(self.output_panel)
        self.splitter.setChildrenCollapsible(False)
        self.output_panel.setMinimumHeight(90)
        self.splitter.setHandleWidth(2)
        self.splitter.setStyleSheet(
            f"QSplitter::handle {{ background:{CONSOLE}; }}"
            f"QSplitter::handle:hover {{ background:#333333; }}"
        )

        self.main_split = QSplitter(Qt.Orientation.Horizontal)
        self.main_split.addWidget(self.files_panel)
        self.main_split.addWidget(self.splitter)
        self.main_split.setHandleWidth(3)
        self.main_split.setChildrenCollapsible(False)
        self.main_split.setStretchFactor(0, 0)
        self.main_split.setStretchFactor(1, 1)
        self.main_split.setStyleSheet(
            f"QSplitter::handle {{ background:{BORDER}; }}"
            "QSplitter::handle:hover { background:#3a3a3a; }"
        )
        outer.addWidget(self.main_split, 1)
        self.main_split.setSizes([212, 768])
        self.splitter.setSizes([320, 150])
        self.titlebar.set_active("editor")

        self.titlebar.tabs.tab_activated.connect(self.activate_tab)
        self.titlebar.tabs.tab_closed.connect(self.close_tab)
        self._sync_tabs(animate=False)
        self.titlebar.set_file(self._tabs[0]["name"])

        self.setCentralWidget(root)

        for keys, slot in [
            ("F5", self.execute),
            ("Ctrl+Return", self.execute),
            ("Ctrl+S", self.save_file),
            ("Ctrl+O", self.open_file),
            ("Ctrl+N", self.clear),
            ("Ctrl+T", self.new_script),
            ("Ctrl+W", self.close_current_tab),
            ("Ctrl+0", self.reset_zoom),
        ]:
            shortcut = QShortcut(QKeySequence(keys), self)
            shortcut.activated.connect(slot)

        # Attach is explicit: opening the UI never touches Roblox.
        self.titlebar.run.setEnabled(False)
        self.titlebar.inject.setEnabled(True)
        self.output.appendPlainText(
            "[misery] executor loaded!!"
        )

        self.output_timer = QTimer(self)
        self.output_timer.timeout.connect(self._poll_output)
        self.output_timer.start(150)

    @staticmethod
    def _use_grayscale_text():
        """Grayscale antialiasing keeps small UI text free of colour fringes."""
        app = QApplication.instance()
        if app is None:
            return
        font = app.font()
        font.setStyleStrategy(
            font.styleStrategy()
            | QFont.StyleStrategy.PreferAntialias
            | QFont.StyleStrategy.NoSubpixelAntialias
        )
        app.setFont(font)

    # window chrome ---------------------------------------------------------
    def showEvent(self, event):
        super().showEvent(event)
        if not self._dwm_applied:
            self._apply_dwm()
            self._dwm_applied = True

    def _apply_dwm(self):
        """Ask Windows 11 for native rounded corners (safe no-op elsewhere)."""
        if sys.platform != "win32":
            return
        try:
            hwnd = int(self.winId())
            corner = ctypes.c_int(2)  # DWMWCP_ROUND
            ctypes.windll.dwmapi.DwmSetWindowAttribute(
                hwnd, 33, ctypes.byref(corner), ctypes.sizeof(corner)
            )
            dark = ctypes.c_int(1)
            ctypes.windll.dwmapi.DwmSetWindowAttribute(
                hwnd, 20, ctypes.byref(dark), ctypes.sizeof(dark)
            )
        except Exception:
            pass

    # wiring ----------------------------------------------------------------
    def _set_status_dot(self, color: str):
        self.titlebar.status_dot.setVisible(True)
        self.titlebar.status_dot.setStyleSheet(
            f"color:{color}; background:transparent; font-size:9px;"
        )

    def _on_status(self, text: str):
        self.titlebar.status_label.setText(text)
        self.titlebar.status_label.setToolTip(text)
        self.titlebar.status_label.setVisible(True)
        self.output.appendPlainText(f"[misery] {text}")
        lowered = text.lower()
        if "error" in lowered or "failed" in lowered or "not running" in lowered:
            self._set_status_dot(RED)
        elif "attached" in lowered:
            self._set_status_dot(GREEN)
        elif "inject" in lowered or "attach" in lowered or "finding" in lowered:
            self._set_status_dot(AMBER)

    def _on_attached(self, ok: bool):
        self.titlebar.run.setEnabled(ok)
        self.titlebar.set_injected(ok)
        if ok:
            self._set_status_dot(GREEN)

    def _poll_output(self):
        bridge = self.session.bridge
        if bridge is None:
            return
        lines = bridge.last_output
        if len(lines) < self._printed:
            self._printed = 0
            self.output.clear()
        if self._printed < len(lines):
            pending = lines[self._printed:]
            self._printed = len(lines)
            # One append instead of one layout pass per line.
            self.output.appendPlainText("\n".join(pending))

    # tabs ------------------------------------------------------------------
    @property
    def current_path(self):
        if not self._tabs:
            return None
        return self._tabs[self._active_index]["path"]

    @current_path.setter
    def current_path(self, value):
        if getattr(self, "_tabs", None):
            self._tabs[self._active_index]["path"] = value

    def _sync_tabs(self, animate: bool = True):
        self.titlebar.tabs.set_tabs(
            [record["name"] for record in self._tabs],
            self._active_index,
            animate=animate,
        )

    def activate_tab(self, index: int):
        if not (0 <= index < len(self._tabs)):
            return
        self._active_index = index
        record = self._tabs[index]
        self.stack.setCurrentWidget(record["editor"])
        self.editor = record["editor"]
        self.titlebar.tabs.set_active(index)
        self.titlebar.set_file(record["name"])
        self.titlebar.tabs.animate_tab(index)
        self.editor.setFocus()

    def close_tab(self, index: int):
        if not (0 <= index < len(self._tabs)):
            return
        record = self._tabs.pop(index)
        self.stack.removeWidget(record["editor"])
        record["editor"].deleteLater()
        if not self._tabs:
            self._untitled += 1
            editor = CodeEditor()
            self.stack.addWidget(editor)
            self._tabs.append(
                {
                    "editor": editor,
                    "path": None,
                    "name": f"untitled{self._untitled}.lua",
                }
            )
            self._active_index = 0
        elif index < self._active_index:
            self._active_index -= 1
        elif index == self._active_index:
            self._active_index = min(index, len(self._tabs) - 1)
        record = self._tabs[self._active_index]
        self.stack.setCurrentWidget(record["editor"])
        self.editor = record["editor"]
        self._sync_tabs()
        self.titlebar.set_file(record["name"])
        self.editor.setFocus()

    def close_current_tab(self):
        self.close_tab(self._active_index)

    def reset_zoom(self):
        self.editor.reset_zoom()

    def repath(self, target: Path, destination: Path):
        changed = False
        for record in self._tabs:
            if record["path"] == target:
                record["path"] = destination
                record["name"] = destination.name
                changed = True
        if changed:
            self._sync_tabs()
            self.titlebar.set_file(self._tabs[self._active_index]["name"])

    def forget_path(self, target: Path):
        for record in self._tabs:
            if record["path"] == target:
                record["path"] = None

    # actions ---------------------------------------------------------------
    def _ensure_output(self):
        self.show_output(True)

    def editor_mode(self):
        self.titlebar.set_active("editor")
        self.editor.setFocus()

    def show_output(self, show=True):
        # The console stays docked; hiding it is not supported.
        self.output_panel.setVisible(True)
        available = max(self.splitter.height(), 240)
        height = min(180, max(90, available // 3))
        self.splitter.setSizes([available - height, height])

    def toggle_output(self, force=None):
        self.show_output(True)

    def new_script(self):
        root = self.files_panel.root
        while True:
            self._untitled += 1
            name = f"untitled{self._untitled}.lua"
            path = root / name
            if not path.exists():
                break
        try:
            root.mkdir(parents=True, exist_ok=True)
            path.write_text("", encoding="utf-8")
        except OSError:
            path = None
        editor = CodeEditor()
        self.stack.addWidget(editor)
        self._tabs.append({"editor": editor, "path": path, "name": name})
        self._active_index = len(self._tabs) - 1
        self.stack.setCurrentWidget(editor)
        self.editor = editor
        self._sync_tabs()
        self.titlebar.set_file(name)
        if path is not None:
            self.files_panel.show_workspace()
            self.files_panel.refresh()
        self.editor_mode()

    def clear_output(self):
        self.output.clear()

    def execute(self):
        source = self.editor.toPlainText()
        if not source.strip():
            return
        if self.session.execute(source):
            self._ensure_output()
            self.output.appendPlainText(
                f"[misery] queued {len(source)} bytes"
            )
        else:
            self._ensure_output()
            self.output.appendPlainText(
                "[misery] not attached - click Attach and join a game first"
            )

    def clear(self):
        self.editor.clear()
        self.editor.setFocus()

    def load_path(self, path: Path):
        record = self._tabs[self._active_index]
        editor = record["editor"]
        try:
            text = path.read_text(encoding="utf-8")
        except OSError as exc:
            QMessageBox.warning(self, "Open failed", str(exc))
            return
        editor.setPlainText(text)
        record["path"] = path
        record["name"] = path.name
        self.editor = editor
        self.titlebar.set_file(path.name)
        self.files_panel.refresh()

    def open_file(self):
        path, _ = QFileDialog.getOpenFileName(
            self,
            "Open Lua script",
            "",
            "Lua files (*.lua);;Text files (*.txt);;All files (*)",
        )
        if path:
            self.load_path(Path(path))

    def save_file(self):
        record = self._tabs[self._active_index]
        path = record["path"]
        if path is None:
            chosen, _ = QFileDialog.getSaveFileName(
                self,
                "Save Lua script",
                record["name"],
                "Lua files (*.lua);;Text files (*.txt);;All files (*)",
            )
            if not chosen:
                return
            path = Path(chosen)
        try:
            path.write_text(
                record["editor"].toPlainText(), encoding="utf-8"
            )
        except Exception as exc:
            QMessageBox.warning(self, "Save failed", str(exc))
            return
        record["path"] = path
        record["name"] = path.name
        self.titlebar.set_file(record["name"])
        self.files_panel.refresh()

    def inject(self):
        if self.session.injector is not None and self.session.injector.injected:
            self._on_status("already attached")
            return
        self._ensure_output()
        self.titlebar.inject.setEnabled(False)
        self.titlebar.status_label.setText("attaching...")
        self.titlebar.status_label.setVisible(True)
        self._set_status_dot(AMBER)
        self.session.attach(self._port)

    def closeEvent(self, event):
        self.output_timer.stop()
        self.session.shutdown()
        super().closeEvent(event)


def run_gui(port: int = 3111) -> int:
    app = QApplication(sys.argv)
    app.setStyle("Fusion")
    window = MainWindow(port=port)
    window.show()
    return app.exec()

__all__ = [name for name in globals() if not name.startswith("__")]

if __name__ == "__main__":
    raise SystemExit(run_gui())
