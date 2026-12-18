"""Editor widgets: Luau syntax highlighting, gutter, minimap, code editor."""

from __future__ import annotations

import re
import time

from .theme import *
from .animation import *

class LuaHighlighter(QSyntaxHighlighter):
    """Line-oriented Luau highlighter using VS Code Dark+ colours."""

    KEYWORDS = (
        "and break continue do else elseif end false for function goto if in "
        "local nil not or repeat return then true until while type export"
    ).split()
    BUILTINS = (
        "assert error ipairs next pairs pcall print rawequal rawget rawlen "
        "rawset require select setmetatable getmetatable tonumber tostring "
        "type typeof unpack xpcall warn"
    ).split()
    GLOBALS = "game workspace script shared plugin _G _ENV".split()
    TYPES = (
        "CFrame Vector3 Vector2 Color3 BrickColor UDim UDim2 Ray Region3 Rect "
        "TweenInfo NumberSequence ColorSequence NumberRange Random DateTime "
        "Instance Enum task math string table os debug coroutine utf8 bit32 "
        "buffer vector"
    ).split()

    def __init__(self, document, editor=None):
        super().__init__(document)
        self.editor = editor

    def highlightBlock(self, text):
        # Only colour blocks near the viewport.  A 44k-line document would
        # otherwise spend seconds formatting every off-screen line on load.
        editor = self.editor
        if editor is not None:
            first, last = editor.highlight_range()
            number = self.currentBlock().blockNumber()
            if number < first or number > last:
                self.setCurrentBlockState(0)
                return

        # Long comments / long strings are tracked across blocks with the
        # block state so a multi-line [[...]] body stays coloured.
        state = self.previousBlockState()
        offset = 0

        if state == 1:
            end = text.find("]]")
            if end < 0:
                self.setFormat(0, len(text), _HL_FORMATS["comment"])
                self.setCurrentBlockState(1)
                return
            self.setFormat(0, end + 2, _HL_FORMATS["comment"])
            offset = end + 2
        elif state == 2:
            end = text.find("]]")
            if end < 0:
                self.setFormat(0, len(text), _HL_FORMATS["string"])
                self.setCurrentBlockState(2)
                return
            self.setFormat(0, end + 2, _HL_FORMATS["string"])
            offset = end + 2

        body = text[offset:]
        if not body:
            self.setCurrentBlockState(0)
            return

        open_comment = body.find("--[[")
        open_string = body.find("[[")
        if open_comment >= 0 and (open_string < 0 or open_comment <= open_string):
            if body.find("]]", open_comment + 4) < 0:
                self.setFormat(
                    offset + open_comment,
                    len(body) - open_comment,
                    _HL_FORMATS["comment"],
                )
                self.setCurrentBlockState(1)
                return
        elif open_string >= 0 and body.find("]]", open_string + 2) < 0:
            self.setFormat(
                offset + open_string,
                len(body) - open_string,
                _HL_FORMATS["string"],
            )
            self.setCurrentBlockState(2)
            return

        # Minified one-liners can be megabytes long; colour the visible head
        # and leave the rest untouched instead of freezing the highlighter.
        if len(body) > _HL_MAX_BLOCK:
            body = body[:_HL_MAX_BLOCK]

        for match in _TOKEN_RE.finditer(body):
            group = match.lastgroup
            if group == "word":
                group = _WORD_KIND.get(match.group())
                if group is None:
                    continue
            self.setFormat(
                offset + match.start(),
                match.end() - match.start(),
                _HL_FORMATS[group],
            )

        self.setCurrentBlockState(0)


def _build_word_kind():
    """Map every Luau identifier to its palette group (later groups win)."""
    kinds = {}
    for group, words in (
        ("keyword", LuaHighlighter.KEYWORDS),
        ("global", LuaHighlighter.GLOBALS),
        ("type", LuaHighlighter.TYPES),
        ("builtin", LuaHighlighter.BUILTINS),
    ):
        for word in words:
            kinds[word] = group
    return kinds


_WORD_KIND = _build_word_kind()

_HL_FORMATS = {}
for _group, _color in (
    ("comment", "#6a9955"),
    ("string", "#ce9178"),
    ("number", "#b5cea8"),
    ("keyword", "#569cd6"),
    ("global", "#4fc1ff"),
    ("type", "#4ec9b0"),
    ("builtin", "#dcdcaa"),
):
    _format = QTextCharFormat()
    _format.setForeground(QColor(_color))
    _HL_FORMATS[_group] = _format

# One tokenizer pass per block.  Words are classified with a dict lookup
# instead of a ~100-branch regex alternation, which is dramatically faster on
# large documents.
_TOKEN_RE = re.compile(
    r"(?P<comment>--[^\n]*)"
    r"|(?P<string>'[^'\\]*(?:\\.[^'\\]*)*'"
    r'|"[^"\\]*(?:\\.[^"\\]*)*"'
    r"|`[^`\\]*(?:\\.[^`\\]*)*`)"
    r"|(?P<number>\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b)"
    r"|(?P<word>[A-Za-z_]\w*)"
)
_HL_MAX_BLOCK = 4000

_MINIMAP_COLORS = {
    "comment": QColor("#6a9955"),
    "string": QColor("#ce9178"),
    "number": QColor("#b5cea8"),
    "keyword": QColor("#569cd6"),
    "builtin": QColor("#dcdcaa"),
    "global": QColor("#4fc1ff"),
    "type": QColor("#4ec9b0"),
}
_MINIMAP_DEFAULT = QColor("#b8b8b8")
_MINIMAP_BG = QColor("#1a1a1a")
_MINIMAP_EDGE = QColor("#262626")
_MINIMAP_BOX_PEN = QPen(QColor("#3f3f3f"), 1)
_MINIMAP_BOX_BRUSH = QColor(255, 255, 255, 8)

_EDITOR_BG = QColor(BG)
_CURRENT_LINE = QColor("#232323")
_CURRENT_LINE_HOT = QColor("#323232")
_GUTTER_CURRENT = QColor("#d0d0d0")
_GUTTER_HOT = QColor("#ffffff")
_GUTTER_NORMAL = QColor("#5a5a5a")


class Minimap(QWidget):
    """Small, syntax-coloured overview of the document."""

    PAD_TOP = 4.0
    PAD_BOTTOM = 4.0
    PAD_LEFT = 2.0
    LINE_STEP = 3.0
    GLYPH_PX = 3

    def __init__(self, editor):
        super().__init__(editor)
        self.editor = editor
        self.setObjectName("minimap")
        self.setFixedWidth(96)
        self.setCursor(Qt.CursorShape.ArrowCursor)
        self.setMouseTracking(True)
        self._dragging = False
        self._glyph_family = None
        self._glyph_font = None
        self._glyph_metrics = None
        # The minimap is rendered into a pixmap and only the exposed strip is
        # redrawn on scroll.  Typing just schedules one refresh, so keystrokes
        # never pay the full render cost.
        self._cache = None
        self._cache_first = -1
        self._pending_render = True
        self._render_timer = QTimer(self)
        self._render_timer.setSingleShot(True)
        self._render_timer.setInterval(120)
        self._render_timer.timeout.connect(self._flush)
        editor.textChanged.connect(self._invalidate)

    def _invalidate(self):
        """Coalesce text-driven redraws while the user is typing."""
        self._render_timer.start()

    def _flush(self):
        self._pending_render = True
        self.update()

    def refresh(self):
        """Force a full minimap render (file load, clear, font change)."""
        self._pending_render = True
        self.update()

    def _glyph_fonts(self):
        """Build the tiny minimap font once instead of on every paint."""
        family = self.editor.font().family()
        if family != self._glyph_family:
            font = QFont(family)
            font.setPixelSize(self.GLYPH_PX)
            font.setStyleStrategy(QFont.StyleStrategy.PreferAntialias)
            self._glyph_font = font
            self._glyph_metrics = QFontMetricsF(font)
            self._glyph_family = family
        return self._glyph_font, self._glyph_metrics

    # geometry ---------------------------------------------------------
    def _line_step(self) -> float:
        return self.LINE_STEP

    def _available(self) -> float:
        return max(1.0, self.height() - self.PAD_TOP - self.PAD_BOTTOM)

    def _first_line(self) -> int:
        document = self.editor.document()
        count = document.blockCount()
        step = self._line_step()
        total = count * step
        available = self._available()
        if total <= available:
            return 0
        visible = int(available // step)
        max_first = max(0, count - visible)
        bar = self.editor.verticalScrollBar()
        fraction = 0.0
        if bar.maximum() > 0:
            fraction = max(0.0, min(1.0, bar.value() / bar.maximum()))
        return int(round(fraction * max_first))

    def _viewport_box(self, first: int) -> QRectF:
        document = self.editor.document()
        count = document.blockCount()
        step = self._line_step()
        available = self._available()
        total = count * step

        line_height = self.editor.fontMetrics().height()
        if line_height <= 0:
            line_height = 19.0
        view_lines = max(1.0, self.editor.viewport().height() / line_height)
        box_height = min(available, max(6.0, view_lines * step))
        if total <= available:
            box_height = max(6.0, min(available, max(box_height, total)))

        first_visible = self.editor.firstVisibleBlock().blockNumber()
        offset = max(0.0, (first_visible - first) * step)
        top = self.PAD_TOP + min(offset, max(0.0, available - box_height))
        return QRectF(2.0, top, self.width() - 4.0, box_height)

    # painting ---------------------------------------------------------
    def paintEvent(self, event):
        first = self._first_line()
        if (
            self._cache is None
            or self._cache.size() != self.size()
            or self._pending_render
        ):
            self._render_cache(first, full=True)
            self._pending_render = False
        elif first != self._cache_first:
            self._render_cache(first, full=False)

        painter = QPainter(self)
        painter.drawPixmap(0, 0, self._cache)

        box = self._viewport_box(first)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing, True)
        painter.setPen(_MINIMAP_BOX_PEN)
        painter.setBrush(_MINIMAP_BOX_BRUSH)
        painter.drawRoundedRect(box, 2.5, 2.5)

    def _render_cache(self, first: int, full: bool):
        size = self.size()
        if size.isEmpty():
            return
        old = self._cache
        old_first = self._cache_first
        step = self._line_step()
        visible = int(self._available() // step) + 1
        delta = 0 if full or old is None else first - old_first

        cache = QPixmap(size)
        cache.fill(_MINIMAP_BG)
        painter = QPainter(cache)
        painter.fillRect(QRect(0, 0, 1, size.height()), _MINIMAP_EDGE)

        if (
            not full
            and old is not None
            and old.size() == size
            and abs(delta) < visible
        ):
            # Shift the previous frame and draw only the newly exposed lines.
            painter.drawPixmap(0, int(-delta * step), old)
            if delta > 0:
                self._draw_lines(
                    painter, first, first + visible - delta, first + visible
                )
            elif delta < 0:
                self._draw_lines(painter, first, first, first - delta)
        else:
            self._draw_lines(painter, first, first, first + visible)

        painter.end()
        self._cache = cache
        self._cache_first = first

    def _draw_lines(self, painter: QPainter, first: int, start: int, end: int):
        document = self.editor.document()
        step = self._line_step()
        font, metrics = self._glyph_fonts()
        char_width = max(1.0, metrics.horizontalAdvance("M"))
        max_chars = max(1, int((self.width() - self.PAD_LEFT - 2) / char_width))
        block = document.findBlockByNumber(start)
        index = start
        y = self.PAD_TOP + metrics.ascent() + (start - first) * step
        painter.save()
        painter.setFont(font)
        painter.setRenderHint(QPainter.RenderHint.TextAntialiasing, True)
        painter.setClipRect(QRect(1, 0, self.width() - 1, self.height()))
        while block.isValid() and index < end:
            text = block.text()
            if text:
                if len(text) > max_chars:
                    text = text[:max_chars]
                position = 0
                for match in _TOKEN_RE.finditer(text):
                    if match.start() > position:
                        painter.setPen(_MINIMAP_DEFAULT)
                        painter.drawText(
                            QPointF(self.PAD_LEFT + position * char_width, y),
                            text[position:match.start()],
                        )
                    group = match.lastgroup
                    if group == "word":
                        group = _WORD_KIND.get(match.group())
                    painter.setPen(
                        _MINIMAP_COLORS.get(group, _MINIMAP_DEFAULT)
                    )
                    painter.drawText(
                        QPointF(self.PAD_LEFT + match.start() * char_width, y),
                        match.group(0),
                    )
                    position = match.end()
                if position < len(text):
                    painter.setPen(_MINIMAP_DEFAULT)
                    painter.drawText(
                        QPointF(self.PAD_LEFT + position * char_width, y),
                        text[position:],
                    )
            block = block.next()
            index += 1
            y += step
        painter.restore()

    # interaction ------------------------------------------------------
    def _scroll_to(self, y: float):
        bar = self.editor.verticalScrollBar()
        if bar.maximum() <= 0:
            return
        available = self._available()
        fraction = (y - self.PAD_TOP) / available
        fraction = min(1.0, max(0.0, fraction))
        bar.setValue(int(round(fraction * bar.maximum())))
        self.update()

    def mousePressEvent(self, event):
        if event.button() == Qt.MouseButton.LeftButton:
            self._dragging = True
            self._scroll_to(event.position().y())

    def mouseMoveEvent(self, event):
        if self._dragging:
            self._scroll_to(event.position().y())

    def mouseReleaseEvent(self, event):
        self._dragging = False

    def wheelEvent(self, event):
        if event.modifiers() & Qt.KeyboardModifier.ControlModifier:
            self.editor.zoom_by(event.angleDelta().y())
            event.accept()
            return
        bar = self.editor.verticalScrollBar()
        bar.setValue(bar.value() - int(event.angleDelta().y() / 120) * 3)
        event.accept()


class LineNumberArea(QWidget):
    def __init__(self, editor):
        super().__init__(editor)
        self.editor = editor

    def sizeHint(self):
        return QSize(self.editor.line_number_width(), 0)

    def paintEvent(self, event):
        self.editor.paint_line_numbers(event)


class CodeEditor(QPlainTextEdit):
    def __init__(self):
        super().__init__()
        self.setObjectName("editor")
        self._font_size = 11.0
        self._typing_glow = 0.0
        self._last_pulse = 0.0
        self._hl_first = 0
        self._hl_last = 200
        self._number_font = QFont(self.font())
        self._number_font.setPointSizeF(10.5)
        self._line_selection = QTextEdit.ExtraSelection()
        self._line_selection.format.setProperty(
            QTextFormat.Property.FullWidthSelection, True
        )
        self.setVerticalScrollBarPolicy(
            Qt.ScrollBarPolicy.ScrollBarAlwaysOn
        )
        self.gutter = LineNumberArea(self)
        self.minimap = Minimap(self)
        self._last_hl = 0.0
        self._hl_timer = QTimer(self)
        self._hl_timer.setSingleShot(True)
        self._hl_timer.setInterval(30)
        self._hl_timer.timeout.connect(self._flush_highlight)
        self.blockCountChanged.connect(self.update_gutter_width)
        self.updateRequest.connect(self.update_gutter)
        self.cursorPositionChanged.connect(self.highlight_current_line)
        self.verticalScrollBar().valueChanged.connect(self._on_scroll)
        self.update_gutter_width(0)
        self._apply_font(self._font_size)

        self.setLineWrapMode(QPlainTextEdit.LineWrapMode.NoWrap)
        self.setCursorWidth(2)
        self.setFrameShape(QFrame.Shape.NoFrame)
        self.setStyleSheet(f"""
            QPlainTextEdit#editor {{
                background: {BG};
                color: {TEXT};
                border: none;
                selection-background-color: #3a3a3a;
            }}
        """)
        self.setPlainText(
            '-- misery luau ide\n'
            'local Players = game:GetService("Players")\n'
            'local LocalPlayer = Players.LocalPlayer\n'
            '\n'
            'print("hello", LocalPlayer.Name)'
        )
        self.document().setDocumentMargin(10)
        self.highlighter = LuaHighlighter(self.document(), self)
        self._typing_anim = None
        self.textChanged.connect(self._pulse_typing)
        self.highlight_current_line()

    def setPlainText(self, text):
        super().setPlainText(text)
        minimap = getattr(self, "minimap", None)
        if minimap is not None:
            minimap.refresh()

    def clear(self):
        super().clear()
        minimap = getattr(self, "minimap", None)
        if minimap is not None:
            minimap.refresh()

    def highlight_range(self):
        """Block window currently allowed to be syntax-coloured."""
        return self._hl_first, self._hl_last

    def _rehighlight(self, first: int, last: int):
        highlighter = getattr(self, "highlighter", None)
        if highlighter is None:
            return
        document = self.document()
        end = min(last, document.blockCount() - 1)
        block = document.findBlockByNumber(max(0, first))
        while block.isValid() and block.blockNumber() <= end:
            highlighter.rehighlightBlock(block)
            block = block.next()

    def _refresh_visible_highlight(self):
        """Extend the coloured window as the viewport moves."""
        if getattr(self, "highlighter", None) is None:
            return
        first = self.firstVisibleBlock().blockNumber()
        line_height = max(1, self.fontMetrics().height())
        visible = self.viewport().height() // line_height + 1
        margin = 8
        new_first = max(0, first - margin)
        new_last = first + visible + margin
        old_first = getattr(self, "_hl_first", 0)
        old_last = getattr(self, "_hl_last", 200)
        if new_first >= old_first and new_last <= old_last:
            return
        self._hl_first = new_first
        self._hl_last = new_last
        if new_first > old_last or new_last < old_first:
            self._rehighlight(new_first, new_last)
            return
        if new_first < old_first:
            self._rehighlight(new_first, old_first - 1)
        if new_last > old_last:
            self._rehighlight(old_last + 1, new_last)

    def _flush_highlight(self):
        self._last_hl = time.monotonic()
        self._refresh_visible_highlight()

    def _on_scroll(self, _value: int):
        # Repaint immediately, but cap highlighter work to ~33 Hz while the
        # scrollbar is being dragged; a trailing timer catches the final stop.
        now = time.monotonic()
        if now - self._last_hl >= 0.03:
            self._flush_highlight()
        else:
            self._hl_timer.start()
        self.minimap.update()

    def showEvent(self, event):
        super().showEvent(event)
        self._refresh_visible_highlight()

    def _get_typing_glow(self):
        return self._typing_glow

    def _set_typing_glow(self, value):
        # The glow only affects the gutter.  Repainting the whole viewport on
        # every animation frame is what made large documents feel sluggish.
        self._typing_glow = max(0.0, min(1.0, float(value)))
        self.gutter.update()

    typingGlow = Property(
        float, _get_typing_glow, _set_typing_glow
    )

    def _pulse_typing(self):
        """Briefly warm the active line so keystrokes feel responsive."""
        now = time.monotonic()
        if now - self._last_pulse < 0.08:
            return
        self._last_pulse = now
        self._typing_anim = restart(
            self,
            "_typing_anim",
            lambda: pulse(self, b"typingGlow", 1.0, 0.0, 280),
        )

    def _apply_font(self, size: float):
        size = max(6.0, min(42.0, size))
        if (
            abs(size - self._font_size) < 0.01
            and abs(self.font().pointSizeF() - size) < 0.01
        ):
            return
        self._font_size = size
        font = QFont(_mono_family())
        font.setPointSizeF(size)
        font.setStyleStrategy(QFont.StyleStrategy.PreferAntialias)
        self.setFont(font)
        self.document().setDefaultFont(font)
        self._number_font = QFont(font)
        self._number_font.setPointSizeF(10.5)
        self.setTabStopDistance(4 * self.fontMetrics().horizontalAdvance(" "))
        self.update_gutter_width(0)
        self.minimap.update()

    def zoom_by(self, delta: int):
        if delta:
            self._apply_font(self._font_size + (1.0 if delta > 0 else -1.0))

    def reset_zoom(self):
        self._apply_font(11.0)

    def wheelEvent(self, event):
        if event.modifiers() & Qt.KeyboardModifier.ControlModifier:
            self.zoom_by(event.angleDelta().y())
            event.accept()
            return
        super().wheelEvent(event)

    def line_number_width(self):
        digits = len(str(max(1, self.blockCount())))
        return 30 + self.fontMetrics().horizontalAdvance("9") * digits

    def update_gutter_width(self, _):
        self.setViewportMargins(
            self.line_number_width(), 0, self.minimap.width(), 0
        )

    def update_gutter(self, rect, dy):
        if dy:
            self.gutter.scroll(0, dy)
        else:
            self.gutter.update(0, rect.y(), self.gutter.width(), rect.height())
        if rect.contains(self.viewport().rect()):
            self.update_gutter_width(0)

    def resizeEvent(self, event):
        super().resizeEvent(event)
        cr = self.contentsRect()
        self.gutter.setGeometry(
            QRect(cr.left(), cr.top(), self.line_number_width(), cr.height())
        )
        map_width = self.minimap.width()
        scroll_width = self.verticalScrollBar().width()
        self.minimap.setGeometry(
            QRect(
                cr.right() - scroll_width - map_width + 1,
                cr.top(),
                map_width,
                cr.height(),
            )
        )
        self.minimap.raise_()
        self._refresh_visible_highlight()

    def paint_line_numbers(self, event):
        painter = QPainter(self.gutter)
        painter.fillRect(event.rect(), _EDITOR_BG)
        block = self.firstVisibleBlock()
        number = block.blockNumber()
        current = self.textCursor().blockNumber()
        top = int(
            self.blockBoundingGeometry(block).translated(self.contentOffset()).top()
        )
        bottom = top + int(self.blockBoundingRect(block).height())
        painter.setFont(self._number_font)

        current_color = _GUTTER_CURRENT
        if self._typing_glow > 0.0:
            glow = self._typing_glow
            current_color = QColor(
                int(_GUTTER_CURRENT.red()
                    + (_GUTTER_HOT.red() - _GUTTER_CURRENT.red()) * glow),
                int(_GUTTER_CURRENT.green()
                    + (_GUTTER_HOT.green() - _GUTTER_CURRENT.green()) * glow),
                int(_GUTTER_CURRENT.blue()
                    + (_GUTTER_HOT.blue() - _GUTTER_CURRENT.blue()) * glow),
            )
        line_height = self.fontMetrics().height()

        while block.isValid() and top <= event.rect().bottom():
            if block.isVisible() and bottom >= event.rect().top():
                painter.setPen(
                    current_color if number == current else _GUTTER_NORMAL
                )
                painter.drawText(
                    0,
                    top,
                    self.gutter.width() - 12,
                    line_height,
                    Qt.AlignmentFlag.AlignRight | Qt.AlignmentFlag.AlignVCenter,
                    str(number + 1),
                )
            block = block.next()
            top = bottom
            bottom = top + int(self.blockBoundingRect(block).height())
            number += 1

    def highlight_current_line(self):
        if self.isReadOnly():
            self.setExtraSelections([])
            return
        selection = self._line_selection
        base = _CURRENT_LINE
        if self._typing_glow > 0.0:
            glow = self._typing_glow
            base = QColor(
                int(_CURRENT_LINE.red()
                    + (_CURRENT_LINE_HOT.red() - _CURRENT_LINE.red()) * glow),
                int(_CURRENT_LINE.green()
                    + (_CURRENT_LINE_HOT.green() - _CURRENT_LINE.green()) * glow),
                int(_CURRENT_LINE.blue()
                    + (_CURRENT_LINE_HOT.blue() - _CURRENT_LINE.blue()) * glow),
            )
        selection.format.setBackground(base)
        selection.cursor = self.textCursor()
        selection.cursor.clearSelection()
        self.setExtraSelections([selection])

__all__ = [name for name in globals() if not name.startswith("__")]
