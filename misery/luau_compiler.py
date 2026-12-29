"""
Pure-Python Luau bytecode compiler (v14 / types v3).

This is a from-scratch lexer, recursive-descent parser, and register-based
code generator that emits the serialized Luau bytecode blob the Roblox client
loads.  No native code, no external compiler.

The emitted bytecode targets LBC_VERSION_TARGET=14 and
LBC_TYPE_VERSION_TARGET=3 (Roblox 0.748+), with the client's opcode scaling
(opcode * 227 mod 256) and its RSB1 container applied by misery.bytecode.

Supported language subset (enough for executor scripts):
  * locals, globals, assignments, compound assignment
  * if/elseif/else, while, repeat, numeric for, generic for, do, break, continue
  * functions (closures + upvalues), varargs, method calls
  * tables, arithmetic, comparisons, and/or, concat, length
  * long/short strings, decimal/hex/binary numbers, comments
"""

from __future__ import annotations

import re
import struct
from dataclasses import dataclass, field
from typing import List, Optional, Tuple

# ---------------------------------------------------------------------------
# opcodes (order must match LuauOpcode in Bytecode.h)
# ---------------------------------------------------------------------------

OP_NAMES = """
NOP BREAK LOADNIL LOADB LOADN LOADK MOVE GETGLOBAL SETGLOBAL GETUPVAL SETUPVAL
CLOSEUPVALS GETIMPORT GETTABLE SETTABLE GETTABLEKS SETTABLEKS GETTABLEN SETTABLEN
NEWCLOSURE NAMECALL CALL RETURN JUMP JUMPBACK JUMPIF JUMPIFNOT JUMPIFEQ JUMPIFLE
JUMPIFLT JUMPIFNOTEQ JUMPIFNOTLE JUMPIFNOTLT ADD SUB MUL DIV MOD POW ADDK SUBK
MULK DIVK MODK POWK AND OR ANDK ORK CONCAT NOT MINUS LENGTH NEWTABLE DUPTABLE
SETLIST FORNPREP FORNLOOP FORGLOOP FORGPREP_INEXT FASTCALL3 FORGPREP_NEXT
NATIVECALL GETVARARGS DUPCLOSURE PREPVARARGS LOADKX JUMPX FASTCALL COVERAGE
CAPTURE SUBRK DIVRK FASTCALL1 FASTCALL2 FASTCALL2K FORGPREP JUMPXEQKNIL JUMPXEQKB
JUMPXEQKN JUMPXEQKS IDIV IDIVK GETUDATAKS SETUDATAKS NAMECALLUDATA NEWCLASSMEMBER
CALLFB CMPPROTO FASTPCALL NEWCLASS CONSTRUCT FINCONSTRUCT GETPRIVATEFIELD
SETPRIVATEFIELD
""".split()

OP = {name: i for i, name in enumerate(OP_NAMES)}

# constants
C_NIL = 0
C_BOOL = 1
C_NUM = 2
C_STR = 3
C_IMPORT = 4
C_TABLE = 5
C_CLOSURE = 6
C_VECTOR = 7
C_TABLE_K = 8

OPCODE_SCALE = 227
# Pre-scaled opcode byte for every instruction (opcode * 227 mod 256); the
# client unscales on load.  Precomputing avoids a multiply + mask on every emit.
OPC = {name: (index * OPCODE_SCALE) & 0xFF for name, index in OP.items()}
_UNARY_OP = {"-": "MINUS", "not": "NOT", "#": "LENGTH"}


class CompileError(Exception):
    pass


# ---------------------------------------------------------------------------
# lexer
# ---------------------------------------------------------------------------

KEYWORDS = {
    "and", "break", "do", "else", "elseif", "end", "false", "for", "function",
    "if", "in", "local", "nil", "not", "or", "repeat", "return", "then",
    "true", "until", "while", "continue",
}

LONG_OPEN = "="

_NAME_RE = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
_STRING_BODY = {
    '"': re.compile(r'[^"\\\n]+'),
    "'": re.compile(r"[^'\\\n]+"),
}
_SIMPLE_ESCAPES = {
    "a": "\a", "b": "\b", "f": "\f", "n": "\n",
    "r": "\r", "t": "\t", "v": "\v", "\\": "\\",
    '"': '"', "'": "'",
}
_OPERATORS = tuple(dict.fromkeys((
    "...", "..=", "//=", "<<=", ">>=", "==", "~=", "<=", ">=",
    "//", "::", "->", "+=", "-=", "*=", "/=", "%=", "^=", "..",
    "<<", ">>", "+", "-", "*", "/", "%", "^", "#", "=",
    "<", ">", "(", ")", "{", "}", "[", "]", ";", ":", ",", ".",
    "?", "|", "&", "@",
)))
_OPS_BY_CHAR: dict[str, tuple[str, ...]] = {}
for _op in _OPERATORS:
    _OPS_BY_CHAR.setdefault(_op[0], []).append(_op)
for _key in _OPS_BY_CHAR:
    _OPS_BY_CHAR[_key] = tuple(
        sorted(_OPS_BY_CHAR[_key], key=len, reverse=True)
    )


@dataclass(slots=True)
class Tok:
    kind: str          # name | number | string | keyword | op | eof
    value: object
    line: int
    col: int


ASSIGN_OPS = {"=", "+=", "-=", "*=", "/=", "%=", "^=", "..=", "//=", "<<=", ">>="}


def _is_op(tok, *values) -> bool:
    """True when ``tok`` is an operator token with one of ``values``.

    Token *values* overlap with string literals (``'.'``, ``'('``, ``'='``),
    so every grammar decision must look at the token kind as well.
    """
    return tok.kind == "op" and tok.value in values


def _is_name_start(c):
    return c == "_" or "a" <= c <= "z" or "A" <= c <= "Z"


def _is_name_char(c):
    return c == "_" or "0" <= c <= "9" or "a" <= c <= "z" or "A" <= c <= "Z"


class Lexer:
    def __init__(self, src: str):
        self.src = src
        self.n = len(src)
        self.i = 0
        self.line = 1
        self.line_start = 0
        self.toks: List[Tok] = []
        self._run()
        self.pos = 0

    def _long_bracket_level(self, at: int):
        # src[at] == '['; returns (level, content_start) or None
        j = at + 1
        level = 0
        while j < self.n and self.src[j] == "=":
            level += 1
            j += 1
        if j < self.n and self.src[j] == "[":
            return level, j + 1
        return None

    def _read_long(self, content_start: int, level: int):
        close = "]" + "=" * level + "]"
        end = self.src.find(close, content_start)
        if end < 0:
            raise CompileError(f"unfinished long string at line {self.line}")
        text = self.src[content_start:end]
        # advance position/line
        segment = self.src[self.i:end + len(close)]
        self.line += segment.count("\n")
        self.i = end + len(close)
        return text

    def _read_string(self, quote: str):
        start_line = self.line
        s = self.src
        pattern = _STRING_BODY[quote]
        i = self.i + 1
        out = []
        while i < self.n:
            match = pattern.match(s, i)
            if match is not None:
                out.append(match.group())
                i = match.end()
            if i >= self.n:
                break
            c = s[i]
            if c == quote:
                i += 1
                self.i = i
                return "".join(out)
            if c == "\n":
                raise CompileError(f"unfinished string at line {start_line}")
            # c == "\\"
            i += 1
            if i >= self.n:
                break
            e = s[i]
            if e in _SIMPLE_ESCAPES:
                out.append(_SIMPLE_ESCAPES[e]); i += 1
            elif e == "\n":
                out.append("\n"); self.line += 1; i += 1
            elif e == "x":
                hx = self.src[i + 1:i + 3]
                if len(hx) < 2 or any(ch not in "0123456789abcdefABCDEF" for ch in hx):
                    raise CompileError("bad \\x escape")
                value = int(hx, 16)
                out.append(chr(value) if value < 0x80 else chr(0xE000 + value))
                i += 3
            elif e == "z":
                i += 1
                while i < self.n and self.src[i] in " \t\r\n":
                    if self.src[i] == "\n":
                        self.line += 1
                    i += 1
            elif e == "u":
                if i + 1 < self.n and self.src[i + 1] == "{":
                    j = i + 2
                    while j < self.n and self.src[j] != "}":
                        j += 1
                    try:
                        out.append(chr(int(self.src[i + 2:j], 16)))
                    except ValueError:
                        raise CompileError("bad \\u escape")
                    i = j + 1
                else:
                    raise CompileError("bad \\u escape")
            elif e.isdigit():
                j = i
                while j < self.n and j < i + 3 and self.src[j].isdigit():
                    j += 1
                value = int(self.src[i:j]) & 0xFF
                out.append(chr(value) if value < 0x80 else chr(0xE000 + value))
                i = j
            else:
                out.append(e); i += 1
        raise CompileError(f"unfinished string at line {start_line}")

    def _integer_suffix(self, i: int) -> int:
        """Consume Luwu's `123i` / `0xffi` integer suffix.

        The Roblox VM has no distinct integer type, so the suffix is accepted
        as syntax and the literal is emitted as a number.
        """
        s = self.src
        if (i < self.n and s[i] == "i"
                and (i + 1 >= self.n or not _is_name_char(s[i + 1]))):
            return i + 1
        return i

    def _read_number(self):
        i = self.i
        s = self.src
        if s[i] == "0" and i + 1 < self.n and s[i + 1] in "xX":
            i += 2
            while i < self.n and (s[i].isdigit() or s[i] in "abcdefABCDEF_"):
                i += 1
            text = s[self.i:i].replace("_", "")
            i = self._integer_suffix(i)
            self.i = i
            return int(text, 16)
        if s[i] == "0" and i + 1 < self.n and s[i + 1] in "bB":
            i += 2
            while i < self.n and s[i] in "01_":
                i += 1
            text = s[self.i:i].replace("_", "")[2:]
            i = self._integer_suffix(i)
            self.i = i
            return int(text, 2)
        # decimal / float
        while i < self.n and (s[i].isdigit() or s[i] == "_"):
            i += 1
        if i < self.n and s[i] == ".":
            i += 1
            while i < self.n and (s[i].isdigit() or s[i] == "_"):
                i += 1
        if i < self.n and s[i] in "eE":
            i += 1
            if i < self.n and s[i] in "+-":
                i += 1
            while i < self.n and s[i].isdigit():
                i += 1
        text = s[self.i:i].replace("_", "")
        i = self._integer_suffix(i)
        self.i = i
        try:
            return float(text)
        except ValueError:
            raise CompileError(f"bad number {text!r}")

    # -- interpolated strings (Luau `...{expr}...`) ------------------------
    def _read_interp(self, start: int, line: int):
        """Read a backtick string starting at `start`; return (parts, end, line).

        `parts` is a list of ("str", text) / ("expr", source) tuples.  The
        expression source is parsed later by the main parser, which is what
        makes nested tables, calls and even nested backtick strings work.
        """
        s = self.src
        n = self.n
        i = start + 1
        parts = []
        lit = []
        while i < n:
            c = s[i]
            if c == "`":
                if lit:
                    parts.append(("str", "".join(lit)))
                return parts, i + 1, line
            if c == "\\":
                i += 1
                if i >= n:
                    break
                e = s[i]
                if e == "`":
                    lit.append("`"); i += 1
                elif e == "{":
                    lit.append("{"); i += 1
                elif e == "}":
                    lit.append("}"); i += 1
                elif e == "n":
                    lit.append("\n"); i += 1
                elif e == "t":
                    lit.append("\t"); i += 1
                elif e == "r":
                    lit.append("\r"); i += 1
                elif e == "\\":
                    lit.append("\\"); i += 1
                elif e == "\n":
                    lit.append("\n"); line += 1; i += 1
                elif e == "x":
                    hx = s[i + 1:i + 3]
                    if len(hx) == 2 and all(
                        ch in "0123456789abcdefABCDEF" for ch in hx
                    ):
                        lit.append(chr(int(hx, 16))); i += 3
                    else:
                        lit.append(e); i += 1
                elif e == "u" and i + 1 < n and s[i + 1] == "{":
                    j = s.find("}", i + 2)
                    if j >= 0:
                        try:
                            lit.append(chr(int(s[i + 2:j], 16)))
                        except ValueError:
                            pass
                        i = j + 1
                    else:
                        lit.append(e); i += 1
                else:
                    lit.append(e); i += 1
                continue
            if c == "{":
                if lit:
                    parts.append(("str", "".join(lit)))
                    lit = []
                expr, i, line = self._scan_interp_expr(i + 1, line)
                parts.append(("expr", expr))
                continue
            if c == "\n":
                line += 1
            lit.append(c)
            i += 1
        raise CompileError(f"unfinished interpolated string at line {line}")

    def _scan_interp_expr(self, start: int, line: int):
        """Extract the source of a `{...}` interpolation expression."""
        s = self.src
        n = self.n
        i = start
        depth = 1
        while i < n:
            c = s[i]
            if c in "\"'":
                i, line = self._skip_quoted(i, c, line)
                continue
            if c == "`":
                _, i, line = self._read_interp(i, line)
                continue
            if c == "-" and i + 1 < n and s[i + 1] == "-":
                if i + 2 < n and s[i + 2] == "[":
                    lb = self._long_bracket_level(i + 2)
                    if lb:
                        level, content = lb
                        close = "]" + "=" * level + "]"
                        end = s.find(close, content)
                        if end < 0:
                            raise CompileError(
                                "unfinished long comment in interpolation"
                            )
                        line += s[i:end + len(close)].count("\n")
                        i = end + len(close)
                        continue
                nl = s.find("\n", i)
                i = n if nl < 0 else nl
                continue
            if c == "[":
                lb = self._long_bracket_level(i)
                if lb:
                    level, content = lb
                    close = "]" + "=" * level + "]"
                    end = s.find(close, content)
                    if end < 0:
                        raise CompileError(
                            "unfinished long string in interpolation"
                        )
                    line += s[i:end + len(close)].count("\n")
                    i = end + len(close)
                    continue
                i += 1
                continue
            if c == "{":
                depth += 1
                i += 1
                continue
            if c == "}":
                depth -= 1
                if depth == 0:
                    return s[start:i], i + 1, line
                i += 1
                continue
            if c == "\n":
                line += 1
            i += 1
        raise CompileError(f"unfinished interpolation expression at line {line}")

    def _skip_quoted(self, i: int, quote: str, line: int):
        s = self.src
        n = self.n
        i += 1
        while i < n:
            c = s[i]
            if c == "\\":
                if i + 1 < n and s[i + 1] == "\n":
                    line += 1
                i += 2
                continue
            if c == quote:
                return i + 1, line
            if c == "\n":
                line += 1
            i += 1
        raise CompileError(f"unfinished string in interpolation at line {line}")

    def _run(self):
        s = self.src
        n = self.n
        i = self.i
        line = self.line
        line_start = self.line_start
        append = self.toks.append
        Tok_ = Tok
        name_match = _NAME_RE.match
        ops_by_char = _OPS_BY_CHAR
        while i < n:
            c = s[i]
            if c in " \t\r\f\v":
                i += 1
                while i < n and s[i] in " \t\r\f\v":
                    i += 1
            elif c == "\n":
                i += 1
                line += 1
                line_start = i
            elif c == "-" and i + 1 < n and s[i + 1] == "-":
                i += 2
                if i < n and s[i] == "[":
                    self.i = i
                    self.line = line
                    self.line_start = line_start
                    lb = self._long_bracket_level(i)
                    if lb:
                        level, content = lb
                        self.i = content
                        self._read_long(content, level)
                        i = self.i
                        line = self.line
                    else:
                        nl = s.find("\n", i)
                        i = n if nl < 0 else nl
                else:
                    nl = s.find("\n", i)
                    i = n if nl < 0 else nl
            elif c in "\"'":
                self.i = i
                self.line = line
                self.line_start = line_start
                val = self._read_string(c)
                i = self.i
                line = self.line
                append(Tok_("string", val, line, i - line_start))
            elif c == "`":
                col = i - line_start
                parts, end_i, end_line = self._read_interp(i, line)
                line = end_line
                last_nl = s.rfind("\n", i, end_i)
                if last_nl >= 0:
                    line_start = last_nl + 1
                append(Tok_("interp", parts, line, col))
                i = end_i
            elif c == "[":
                lb = self._long_bracket_level(i)
                if lb:
                    level, content = lb
                    self.i = content
                    self.line = line
                    self.line_start = line_start
                    text = self._read_long(content, level)
                    i = self.i
                    line = self.line
                    append(Tok_("string", text, line, i - line_start))
                else:
                    col = i - line_start
                    for op in ops_by_char.get(c, ()):
                        if s.startswith(op, i):
                            append(Tok_("op", op, line, col))
                            i += len(op)
                            break
                    else:
                        raise CompileError(f"unexpected character {c!r} at line {line}")
            elif ("0" <= c <= "9") or (c == "." and i + 1 < n and s[i + 1].isdigit()):
                col = i - line_start
                self.i = i
                self.line = line
                self.line_start = line_start
                val = self._read_number()
                i = self.i
                line = self.line
                append(Tok_("number", val, line, col))
            elif c == "_" or "a" <= c <= "z" or "A" <= c <= "Z":
                j = name_match(s, i).end()
                word = s[i:j]
                kind = "keyword" if word in KEYWORDS else "name"
                append(Tok_(kind, word, line, i - line_start))
                i = j
            else:
                col = i - line_start
                for op in ops_by_char.get(c, ()):
                    if s.startswith(op, i):
                        append(Tok_("op", op, line, col))
                        i += len(op)
                        break
                else:
                    raise CompileError(f"unexpected character {c!r} at line {line}")
        self.i = i
        self.line = line
        self.line_start = line_start
        append(Tok_("eof", "", line, 0))

    def peek(self, k=0):
        try:
            return self.toks[self.pos + k]
        except IndexError:
            return self.toks[-1]

    def next(self):
        t = self.toks[self.pos]
        self.pos += 1
        return t

    def accept(self, value):
        t = self.peek()
        if t.value == value and t.kind in ("op", "keyword"):
            self.pos += 1
            return True
        return False

    def expect(self, value):
        t = self.next()
        if t.value != value:
            raise CompileError(f"expected {value!r} near {t.value!r} (line {t.line})")
        return t

    def expect_name(self):
        t = self.next()
        if t.kind != "name":
            raise CompileError(f"expected name near {t.value!r} (line {t.line})")
        return t.value


# ---------------------------------------------------------------------------
# AST
# ---------------------------------------------------------------------------

class Node:
    __slots__ = ("line",)


@dataclass(slots=True)
class Block(Node):
    stmts: list


@dataclass(slots=True)
class LocalDecl(Node):
    names: List[str]
    exprs: List[Node]


@dataclass(slots=True)
class Assign(Node):
    targets: List[Node]
    exprs: List[Node]


@dataclass(slots=True)
class CallStmt(Node):
    call: Node


@dataclass(slots=True)
class Do(Node):
    body: Block


@dataclass(slots=True)
class While(Node):
    cond: Node
    body: Block


@dataclass(slots=True)
class Repeat(Node):
    body: Block
    cond: Node


@dataclass(slots=True)
class If(Node):
    branches: List[Tuple[Node, Block]]
    orelse: Optional[Block]


@dataclass(slots=True)
class NumFor(Node):
    var: str
    start: Node
    stop: Node
    step: Optional[Node]
    body: Block


@dataclass(slots=True)
class GenFor(Node):
    names: List[str]
    exprs: List[Node]
    body: Block


@dataclass(slots=True)
class FuncDecl(Node):
    target: Node
    func: Node


@dataclass(slots=True)
class Return(Node):
    exprs: List[Node]


@dataclass(slots=True)
class Break(Node):
    pass


@dataclass(slots=True)
class Continue(Node):
    pass


@dataclass(slots=True)
class IfLocal(Node):
    """`if local x = expr then ...` (also `if const`).

    Each branch carries an optional binding name; a plain condition has
    ``None`` and behaves exactly like a normal ``if`` branch.
    """

    branches: list          # [(name|None, condition, Block), ...]
    orelse: Optional[Block]


@dataclass(slots=True)
class WhileLocal(Node):
    """`while local x = expr do ... end` (also `while const`)."""

    name: str
    cond: Node
    body: Block


@dataclass(slots=True)
class ClassField(Node):
    name: str
    access: str = "public"
    static: bool = False
    readonly: bool = False
    default: Optional[Node] = None


@dataclass(slots=True)
class ClassMethod(Node):
    name: str
    func: Node
    access: str = "public"
    static: bool = False


@dataclass(slots=True)
class ClassDecl(Node):
    name: str
    base: Optional[Node]
    members: list
    is_local: bool = False
    is_export: bool = False
    is_open: bool = False


@dataclass(slots=True)
class Nil(Node):
    pass


@dataclass(slots=True)
class Bool(Node):
    value: bool


@dataclass(slots=True)
class Number(Node):
    value: float


@dataclass(slots=True)
class String(Node):
    value: str


@dataclass(slots=True)
class Vararg(Node):
    pass


@dataclass(slots=True)
class Name(Node):
    name: str


@dataclass(slots=True)
class Index(Node):
    obj: Node
    key: Node


@dataclass(slots=True)
class Call(Node):
    func: Node
    args: List[Node]
    method: Optional[str] = None


@dataclass(slots=True)
class Function(Node):
    params: List[str]
    is_vararg: bool
    body: Block


@dataclass(slots=True)
class Table(Node):
    # fields: list of (key_node_or_None, value_node)
    fields: list


@dataclass(slots=True)
class Unary(Node):
    op: str
    expr: Node


@dataclass(slots=True)
class Binary(Node):
    op: str
    left: Node
    right: Node


@dataclass(slots=True)
class Paren(Node):
    expr: Node


@dataclass(slots=True)
class IfExpr(Node):
    branches: List[Tuple[Node, Node]]
    orelse: Optional[Node]


@dataclass(slots=True)
class IfLocalExpr(Node):
    branches: list          # [(name|None, condition, value), ...]
    orelse: Optional[Node]


# ---------------------------------------------------------------------------
# parser
# ---------------------------------------------------------------------------

BIN_PRI = {
    "or": (1, 1), "and": (2, 2),
    "<": (3, 3), ">": (3, 3), "<=": (3, 3), ">=": (3, 3),
    "~=": (3, 3), "==": (3, 3),
    "..": (5, 4),  # right assoc
    "+": (6, 6), "-": (6, 6),
    "*": (7, 7), "/": (7, 7), "//": (7, 7), "%": (7, 7),
    "^": (10, 9),  # right assoc, above unary
}
UNARY_PRI = 8


class Parser:
    def __init__(self, src: str):
        self.lx = Lexer(src)
        self.uses_class = False

    def parse(self) -> Block:
        body = self.block()
        if self.lx.peek().kind != "eof":
            t = self.lx.peek()
            raise CompileError(f"unexpected {t.value!r} (line {t.line})")
        return body

    def block(self) -> Block:
        stmts = []
        lx = self.lx
        peek = lx.peek
        while True:
            t = peek()
            if t.kind == "eof" or (t.kind == "keyword" and t.value in ("end", "else", "elseif", "until")):
                break
            if _is_op(t, ";"):
                lx.next(); continue
            stmts.append(self.statement())
        return Block(stmts)

    def statement(self) -> Node:
        start_line = self.lx.peek().line
        node = self._statement_inner()
        try:
            node.line = start_line
        except AttributeError:
            pass
        return node

    def _statement_inner(self) -> Node:
        t = self.lx.peek()
        v = t.value
        # Attributes (`@native`, `@checked`, ...) decorate the next statement.
        if _is_op(t, "@"):
            self.parse_attributes()
            return self.statement()
        # Class declarations can carry `local`, `export`, and `open` modifiers.
        class_prefix = self._class_prefix()
        if class_prefix is not None:
            skip, is_local, is_export, is_open = class_prefix
            for _ in range(skip):
                self.lx.next()
            return self.parse_class(is_local, is_export, is_open)
        # `type function name(...) ... end` (user-defined type functions) is
        # compile-time only. Parse the body for syntax coverage, emit nothing.
        k = 1 if (t.kind == "name" and v == "export") else 0
        if (self.lx.peek(k).kind == "name"
                and self.lx.peek(k).value == "type"
                and self.lx.peek(k + 1).value == "function"):
            for _ in range(k + 2):
                self.lx.next()
            self.lx.expect_name()
            self.funcbody()
            return Do(Block([]))
        # Luwu's contextual `export` keyword.
        if t.kind == "name" and v == "export":
            n1 = self.lx.peek(1)
            if n1.kind == "keyword" and n1.value in ("local", "function"):
                self.lx.next()
                return self.statement()
            if n1.kind == "name" and n1.value == "const":
                self.lx.next()
                return self.parse_const()
            if n1.kind == "name" and n1.value == "type":
                self.lx.next()
                return self.parse_type_alias()
            if n1.kind == "name" and n1.value in ("class", "open"):
                self.lx.next()
                return self.statement()
            if not (n1.kind == "op" and (
                n1.value in ("(", ".", "[", ":", ",") or n1.value in ASSIGN_OPS
            )):
                # `export <expression>`: module metadata, discard at runtime.
                self.lx.next()
                self.exprlist()
                return Do(Block([]))
        # Luau `type X = ...` aliases are compile-time only; consume them.
        if t.kind == "name" and v == "type":
            n1 = self.lx.peek(1)
            n2 = self.lx.peek(2)
            if n1.kind == "name" and _is_op(n2, "=", "<"):
                return self.parse_type_alias()
        if t.kind == "name" and v == "export" and self.lx.peek(1).value == "type":
            self.lx.next()
            return self.parse_type_alias()
        # Luau `const` / `const function` declarations behave like locals.
        if t.kind == "name" and v == "const":
            n1 = self.lx.peek(1)
            if n1.kind == "name" or n1.value == "function":
                return self.parse_const()
        if t.kind == "keyword":
            if v == "if":
                return self.parse_if()
            if v == "while":
                if self._local_condition_start(1):
                    return self.parse_while_local()
                self.lx.next()
                cond = self.expr()
                self.lx.expect("do")
                body = self.block()
                self.lx.expect("end")
                return While(cond, body)
            if v == "repeat":
                self.lx.next()
                body = self.block()
                self.lx.expect("until")
                cond = self.expr()
                return Repeat(body, cond)
            if v == "for":
                return self.parse_for()
            if v == "do":
                self.lx.next()
                body = self.block()
                self.lx.expect("end")
                return Do(body)
            if v == "function":
                return self.parse_function_decl()
            if v == "local":
                return self.parse_local()
            if v == "return":
                self.lx.next()
                exprs = []
                # `return;` is a valid empty return in Luau; only parse an
                # expression list when the next token can start one.
                if not self._block_end() and self.lx.peek().value != ";":
                    exprs = self.exprlist()
                self.lx.accept(";")
                return Return(exprs)
            if v == "break":
                self.lx.next(); return Break()
            if v == "continue":
                self.lx.next(); return Continue()
        return self.parse_expr_statement()

    def _block_end(self):
        t = self.lx.peek()
        return t.kind == "eof" or (t.kind == "keyword" and t.value in
                                   ("end", "else", "elseif", "until"))

    # -- extended statement forms ----------------------------------------
    def _local_condition_start(self, offset: int = 0) -> bool:
        t = self.lx.peek(offset)
        if t.kind == "keyword" and t.value == "local":
            return True
        if t.kind == "name" and t.value == "const":
            # `const` is still a valid identifier: only treat it as the
            # declaration keyword when a name (and then `=`/`:`) follows.
            nxt = self.lx.peek(offset + 1)
            return nxt.kind == "name" and (
                _is_op(self.lx.peek(offset + 2), "=", ":")
            )
        return False

    def _class_prefix(self):
        """Return ``(tokens_to_skip, local, export, open)`` for a class."""
        k = 0
        is_local = is_export = is_open = False
        while True:
            t = self.lx.peek(k)
            if t.kind == "keyword" and t.value == "local":
                is_local = True
            elif t.kind == "name" and t.value == "export":
                is_export = True
            elif t.kind == "name" and t.value == "open":
                is_open = True
            else:
                break
            k += 1
        t = self.lx.peek(k)
        if (t.kind == "name" and t.value == "class"
                and self.lx.peek(k + 1).kind == "name"):
            return k, is_local, is_export, is_open
        return None

    def parse_attributes(self):
        """Consume `@name` / `@name("...")` attribute lists."""
        lx = self.lx
        while _is_op(lx.peek(), "@"):
            lx.next()
            lx.expect_name()
            if _is_op(lx.peek(), "("):
                self._skip_balanced("(", ")")

    def parse_if_local(self):
        lx = self.lx
        lx.expect("if")
        branches = []
        while True:
            name = None
            if self._local_condition_start():
                lx.next()  # local / const
                name = lx.expect_name()
                self._skip_annotation()
                lx.expect("=")
            cond = self.expr()
            lx.expect("then")
            branches.append((name, cond, self.block()))
            if not lx.accept("elseif"):
                break
        orelse = None
        if lx.accept("else"):
            orelse = self.block()
        lx.expect("end")
        return IfLocal(branches, orelse)

    def parse_while_local(self):
        lx = self.lx
        lx.expect("while")
        lx.next()  # local / const
        name = lx.expect_name()
        self._skip_annotation()
        lx.expect("=")
        cond = self.expr()
        lx.expect("do")
        body = self.block()
        lx.expect("end")
        return WhileLocal(name, cond, body)

    def class_ref(self):
        node: Node = Name(self.lx.expect_name())
        while _is_op(self.lx.peek(), "."):
            self.lx.next()
            node = Index(node, String(self.lx.expect_name()))
        return node

    def parse_class(self, is_local=False, is_export=False, is_open=False):
        lx = self.lx
        self.uses_class = True
        lx.expect("class")
        name = lx.expect_name()
        self._skip_generics()
        base = None
        if lx.peek().kind == "name" and lx.peek().value == "extends":
            lx.next()
            base = self.class_ref()
        members = []
        while True:
            t = lx.peek()
            if t.kind == "eof":
                raise CompileError(f"unfinished class {name!r}")
            if t.kind == "keyword" and t.value == "end":
                lx.next()
                break
            if _is_op(t, "@"):
                self.parse_attributes()
                continue
            if _is_op(t, ";"):
                lx.next()
                continue

            access = "public"
            static = False
            readonly = False
            while True:
                t = lx.peek()
                if t.kind == "name" and t.value in ("public", "private",
                                                    "static", "readonly"):
                    if t.value in ("public", "private"):
                        access = t.value
                    elif t.value == "static":
                        static = True
                    else:
                        readonly = True
                    lx.next()
                    continue
                break

            t = lx.peek()
            if t.kind == "keyword" and t.value == "function":
                lx.next()
                mname = lx.expect_name()
                members.append(ClassMethod(
                    mname, self.funcbody(method=False), access, static
                ))
                continue
            if t.kind == "name" and t.value == "constructor":
                lx.next()
                members.append(ClassMethod(
                    "__init", self.funcbody(method=True), access, static
                ))
                continue
            if t.kind == "name" and t.value == "class":
                # Nested classes are parsed for syntax compatibility; the
                # nested declaration is emitted as a static field by codegen.
                members.append(self.parse_class(False, False, False))
                continue
            if t.kind == "name":
                fname = lx.next().value
                self._skip_annotation()
                default = None
                if lx.accept("="):
                    default = self.expr()
                members.append(ClassField(
                    fname, access, static, readonly, default
                ))
                continue
            raise CompileError(
                f"unexpected token in class {name!r}: {t.value!r} "
                f"(line {t.line})"
            )
        return ClassDecl(name, base, members, is_local, is_export, is_open)

    def _try_type_instantiation(self) -> bool:
        """Consume `<<T>>` when it is an explicit type instantiation.

        `<<` is also the bitwise-shift operator, so only treat it as a type
        argument list when a call follows the closing `>>`.
        """
        lx = self.lx
        if not _is_op(lx.peek(), "<<"):
            return False
        save = lx.pos
        lx.next()
        depth = 1
        while True:
            t = lx.peek()
            if t.kind == "eof":
                lx.pos = save
                return False
            if _is_op(t, "<<"):
                depth += 1
            elif _is_op(t, ">>"):
                depth -= 1
                if depth == 0:
                    lx.next()
                    nt = lx.peek()
                    if (_is_op(nt, "(", "{") or nt.kind in ("string", "interp")):
                        return True
                    lx.pos = save
                    return False
            lx.next()

    # -- Luau compile-time syntax ----------------------------------------
    def parse_type_alias(self):
        """Consume `type Name<T> = <type>`; produces no runtime code."""
        self.lx.expect("type")
        self.lx.expect_name()
        self._skip_generics()
        self.lx.expect("=")
        self._skip_type()
        self.lx.accept(";")
        return Do(Block([]))

    def parse_const(self):
        """`const` declarations act like `local` at runtime."""
        self.lx.expect("const")
        if self.lx.accept("function"):
            name = self.lx.expect_name()
            func = self.funcbody(method=False)
            return LocalDecl([name], [func])
        names = [self.lx.expect_name()]
        self._skip_annotation()
        while self.lx.accept(","):
            names.append(self.lx.expect_name())
            self._skip_annotation()
        exprs = []
        if self.lx.accept("="):
            exprs = self.exprlist()
        return LocalDecl(names, exprs)

    def _skip_generics(self):
        lx = self.lx
        if lx.peek().kind == "op" and lx.peek().value == "<":
            self._skip_balanced("<", ">")

    def _skip_annotation(self):
        lx = self.lx
        if lx.peek().kind == "op" and lx.peek().value == ":":
            lx.next()
            self._skip_type()

    def _skip_balanced(self, open_s, close_s):
        lx = self.lx
        depth = 0
        angle = open_s == "<" and close_s == ">"
        while True:
            t = lx.next()
            if t.kind == "eof":
                raise CompileError(
                    f"unfinished {open_s!r} group in type (line {t.line})"
                )
            if t.kind == "op":
                if t.value == open_s:
                    depth += 1
                elif t.value == close_s:
                    depth -= 1
                elif angle and t.value == "<<":
                    depth += 2
                elif angle and t.value == ">>":
                    depth -= 2
            if depth <= 0:
                return

    _TYPE_PRIMITIVE_KW = ("nil", "true", "false")

    def _type_starts(self, t):
        if t.kind in ("string", "number", "interp", "name"):
            return True
        if t.kind == "keyword" and t.value in self._TYPE_PRIMITIVE_KW:
            return True
        return t.kind == "op" and t.value in ("{", "(", "...", "<")

    def _skip_type(self):
        self._type_union()

    def _type_union(self):
        lx = self.lx
        self._type_intersection()
        while lx.peek().kind == "op" and lx.peek().value == "|":
            lx.next()
            self._type_intersection()

    def _type_intersection(self):
        lx = self.lx
        self._type_primary()
        while lx.peek().kind == "op" and lx.peek().value == "&":
            lx.next()
            self._type_primary()

    def _type_primary(self):
        lx = self.lx
        t = lx.peek()
        if t.kind == "keyword" and t.value in self._TYPE_PRIMITIVE_KW:
            lx.next()
        elif t.kind in ("string", "number", "interp"):
            lx.next()
        elif t.kind == "name" and t.value == "typeof":
            lx.next()
            if _is_op(lx.peek(), "("):
                self._skip_balanced("(", ")")
        elif t.kind == "op" and t.value == "{":
            self._skip_balanced("{", "}")
        elif t.kind == "op" and t.value == "(":
            self._skip_balanced("(", ")")
            if lx.peek().kind == "op" and lx.peek().value == "->":
                lx.next()
                self._type_union()
        elif t.kind == "op" and t.value == "<":
            self._skip_balanced("<", ">")
            if _is_op(lx.peek(), "("):
                self._skip_balanced("(", ")")
                if _is_op(lx.peek(), "->"):
                    lx.next()
                    self._type_union()
        elif t.kind == "op" and t.value == "...":
            lx.next()
            if self._type_starts(lx.peek()):
                self._type_primary()
        elif t.kind == "name":
            lx.next()
            # type pack: `T...`
            if _is_op(lx.peek(), "..."):
                lx.next()
                return
            # qualified name: Foo.Bar.Baz
            while lx.peek().kind == "op" and lx.peek().value == ".":
                lx.next()
                lx.expect_name()
            if lx.peek().kind == "op" and lx.peek().value == "<":
                self._skip_balanced("<", ">")
            # generic function type: Name<T>(A) -> B
            if lx.peek().kind == "op" and lx.peek().value == "(":
                self._skip_balanced("(", ")")
                if lx.peek().kind == "op" and lx.peek().value == "->":
                    lx.next()
                    self._type_union()
        elif t.kind == "keyword" and t.value == "function":
            lx.next()
        else:
            return
        # trailing type suffixes: .Field, [Type], and optional `?`
        while True:
            nt = lx.peek()
            if nt.kind == "op" and nt.value == ".":
                lx.next()
                lx.expect_name()
            elif nt.kind == "op" and nt.value == "[":
                self._skip_balanced("[", "]")
            else:
                break
        while lx.peek().kind == "op" and lx.peek().value == "?":
            lx.next()

    def parse_if(self):
        self.lx.expect("if")
        branches = []
        any_local = False

        def branch_head():
            nonlocal any_local
            name = None
            # `if const x = expr then` / `elseif const x = expr then`
            if self._local_condition_start():
                self.lx.next()  # local / const
                name = self.lx.expect_name()
                self._skip_annotation()
                self.lx.expect("=")
                any_local = True
            cond = self.expr()
            self.lx.expect("then")
            return name, cond, self.block()

        branches.append(branch_head())
        orelse = None
        while True:
            if self.lx.accept("elseif"):
                branches.append(branch_head())
            elif self.lx.accept("else"):
                orelse = self.block()
                self.lx.expect("end")
                break
            else:
                self.lx.expect("end")
                break
        if any_local:
            return IfLocal(branches, orelse)
        return If([(c, b) for _n, c, b in branches], orelse)

    def parse_for(self):
        self.lx.expect("for")
        names = [self.lx.expect_name()]
        self._skip_annotation()
        if self.lx.accept("="):
            start = self.expr()
            self.lx.expect(",")
            stop = self.expr()
            step = None
            if self.lx.accept(","):
                step = self.expr()
            self.lx.expect("do")
            body = self.block()
            self.lx.expect("end")
            return NumFor(names[0], start, stop, step, body)
        while self.lx.accept(","):
            names.append(self.lx.expect_name())
            self._skip_annotation()
        self.lx.expect("in")
        exprs = self.exprlist()
        self.lx.expect("do")
        body = self.block()
        self.lx.expect("end")
        return GenFor(names, exprs, body)

    def parse_function_decl(self):
        self.lx.expect("function")
        target: Node = Name(self.lx.expect_name())
        while True:
            if self.lx.accept("."):
                target = Index(target, String(self.lx.expect_name()))
            elif self.lx.accept(":"):
                target = Index(target, String(self.lx.expect_name()))
                func = self.funcbody(method=True)
                return FuncDecl(target, func)
            else:
                break
        func = self.funcbody(method=False)
        return FuncDecl(target, func)

    def parse_local(self):
        self.lx.expect("local")
        if self.lx.accept("function"):
            name = self.lx.expect_name()
            func = self.funcbody(method=False)
            return LocalDecl([name], [func])
        names = [self.lx.expect_name()]
        self._skip_annotation()
        while self.lx.accept(","):
            names.append(self.lx.expect_name())
            self._skip_annotation()
        exprs = []
        if self.lx.accept("="):
            exprs = self.exprlist()
        return LocalDecl(names, exprs)

    def funcbody(self, method=False):
        self._skip_generics()
        self.lx.expect("(")
        params = []
        is_vararg = False
        if not self.lx.accept(")"):
            while True:
                if self.lx.accept("..."):
                    is_vararg = True
                    self._skip_annotation()
                    break
                params.append(self.lx.expect_name())
                self._skip_annotation()
                if not self.lx.accept(","):
                    break
            self.lx.expect(")")
        if method:
            params = ["self"] + params
        self._skip_annotation()
        body = self.block()
        self.lx.expect("end")
        return Function(params, is_vararg, body)

    def parse_expr_statement(self):
        first = self.prefix_expr()
        t = self.lx.peek()
        if not (_is_op(t, ",") or _is_op(t, *ASSIGN_OPS)):
            if isinstance(first, Call):
                return CallStmt(first)
            raise CompileError(f"statement is not a call or assignment near {t.value!r} (line {t.line})")
        targets = [first]
        while self.lx.accept(","):
            targets.append(self.prefix_expr())
        t = self.lx.peek()
        if _is_op(t, *ASSIGN_OPS):
            op = self.lx.next().value
            exprs = self.exprlist()
            if op != "=":
                binop = op[:-1]
                new_exprs = []
                for i, tgt in enumerate(targets):
                    rhs = exprs[i] if i < len(exprs) else Nil()
                    new_exprs.append(Binary(binop, _clone_node(tgt), rhs))
                exprs = new_exprs
            return Assign(targets, exprs)
        if isinstance(first, Call):
            return CallStmt(first)
        raise CompileError(f"statement is not a call or assignment near {t.value!r}")

    def exprlist(self):
        out = [self.expr()]
        accept = self.lx.accept
        while accept(","):
            out.append(self.expr())
        return out

    def expr(self, limit=0):
        lx = self.lx
        peek = lx.peek
        t = peek()
        if (t.kind == "keyword" and t.value == "not") or (t.kind == "op" and t.value in ("-", "#")):
            op = lx.next().value
            operand = self.expr(UNARY_PRI)
            left = Unary(op, operand)
        else:
            left = self.simple_expr()
        while True:
            t = peek()
            op = t.value
            if t.kind == "op" and op == "::":
                # `expr :: Type` is a compile-time assertion; drop the type.
                lx.next()
                self._skip_type()
                continue
            if t.kind not in ("op", "keyword") or op not in BIN_PRI:
                break
            lpri, rpri = BIN_PRI[op]
            if lpri <= limit:
                break
            lx.next()
            right = self.expr(rpri)
            # desugar comparisons that need swapping
            left = Binary(op, left, right)
        return left

    def simple_expr(self) -> Node:
        lx = self.lx
        peek = lx.peek
        t = peek()
        if t.kind == "number":
            lx.next(); return Number(t.value)
        if t.kind == "string":
            lx.next(); return String(t.value)
        if t.kind == "interp":
            lx.next(); return self._interp(t.value)
        if t.kind == "keyword":
            if t.value == "nil":
                lx.next(); return Nil()
            if t.value == "true":
                lx.next(); return Bool(True)
            if t.value == "false":
                lx.next(); return Bool(False)
            if t.value == "function":
                lx.next(); return self.funcbody()
            if t.value == "if":
                return self.parse_if_expr()
        if _is_op(t, "..."):
            lx.next(); return Vararg()
        if _is_op(t, "{"):
            return self.table()
        return self.prefix_expr()

    def primary_expr(self):
        t = self.lx.next()
        if _is_op(t, "("):
            e = self.expr()
            self.lx.expect(")")
            return Paren(e)
        if t.kind == "name":
            return Name(t.value)
        raise CompileError(f"unexpected {t.value!r} (line {t.line})")

    def prefix_expr(self):
        lx = self.lx
        peek = lx.peek
        e = self.primary_expr()
        while True:
            t = peek()
            if _is_op(t, "."):
                lx.next()
                e = Index(e, String(lx.expect_name()))
            elif _is_op(t, "["):
                lx.next()
                k = self.expr()
                lx.expect("]")
                e = Index(e, k)
            elif _is_op(t, ":"):
                lx.next()
                name = lx.expect_name()
                self._try_type_instantiation()
                args = self.call_args()
                e = Call(e, args, method=name)
                e.line = t.line
            elif _is_op(t, "<<"):
                if self._try_type_instantiation():
                    # The instantiation is compile-time only; the loop then
                    # sees the call arguments that follow the closing `>>`.
                    continue
                break
            elif _is_op(t, "(", "{") or t.kind in ("string", "interp"):
                args = self.call_args()
                e = Call(e, args)
                e.line = t.line
            else:
                break
        return e

    def parse_if_expr(self):
        lx = self.lx
        lx.expect("if")
        branches = []
        has_local = False
        while True:
            name = None
            if self._local_condition_start():
                lx.next()
                name = lx.expect_name()
                self._skip_annotation()
                lx.expect("=")
                has_local = True
            cond = self.expr()
            lx.expect("then")
            val = self.expr()
            branches.append((name, cond, val))
            if not lx.accept("elseif"):
                break
        orelse = None
        if lx.accept("else"):
            orelse = self.expr()
        if has_local:
            return IfLocalExpr(branches, orelse)
        return IfExpr([(cond, val) for _, cond, val in branches], orelse)

    def call_args(self):
        lx = self.lx
        peek = lx.peek
        t = peek()
        if _is_op(t, "("):
            lx.next()
            args = []
            if not lx.accept(")"):
                args = self.exprlist()
                lx.expect(")")
            return args
        if _is_op(t, "{"):
            return [self.table()]
        if t.kind == "string":
            lx.next()
            return [String(t.value)]
        if t.kind == "interp":
            lx.next()
            return [self._interp(t.value)]
        raise CompileError(f"expected call arguments near {t.value!r}")

    def _interp(self, parts):
        """Desugar a Luau interpolated string into `tostring` concatenation."""
        nodes = []
        for kind, text in parts:
            if kind == "str":
                nodes.append(String(text))
            else:
                sub = Parser(text)
                e = sub.expr()
                if sub.lx.peek().kind != "eof":
                    raise CompileError(
                        f"unexpected {sub.lx.peek().value!r} in interpolation"
                    )
                nodes.append(Call(Name("tostring"), [e]))
        if not nodes:
            return String("")
        if not isinstance(nodes[0], String):
            nodes.insert(0, String(""))
        e = nodes[0]
        for n in nodes[1:]:
            e = Binary("..", e, n)
        return e

    def table(self):
        lx = self.lx
        peek = lx.peek
        accept = lx.accept
        lx.expect("{")
        fields = []
        while not accept("}"):
            if accept("["):
                key = self.expr()
                lx.expect("]")
                lx.expect("=")
                val = self.expr()
                fields.append((key, val))
            elif peek().kind == "name" and _is_op(peek(1), "="):
                key = String(lx.next().value)
                lx.expect("=")
                val = self.expr()
                fields.append((key, val))
            else:
                fields.append((None, self.expr()))
            if not (accept(",") or accept(";")):
                lx.expect("}")
                break
        return Table(fields)


def _clone_node(n: Node) -> Node:
    # shallow structural clone for compound assignment desugaring
    if isinstance(n, Name):
        return Name(n.name)
    if isinstance(n, Index):
        return Index(n.obj, n.key)
    if isinstance(n, String):
        return String(n.value)
    if isinstance(n, Number):
        return Number(n.value)
    if isinstance(n, Paren):
        return Paren(n.expr)
    return n


# ---------------------------------------------------------------------------
# code generation
# ---------------------------------------------------------------------------

@dataclass(slots=True)
class Local:
    name: str
    reg: int
    captured: bool = False


@dataclass(slots=True)
class Upval:
    name: str
    kind: str      # 'local' | 'upval'
    ref: int       # register in parent (local) or upval index (upval)


@dataclass(slots=True)
class Const:
    kind: int
    value: object


class StringPool:
    def __init__(self):
        self.ids = {}
        self.items = []

    def add(self, s: str) -> int:
        if s in self.ids:
            return self.ids[s]
        self.items.append(s)
        sid = len(self.items)  # 1-based
        self.ids[s] = sid
        return sid


class FuncState:
    def __init__(self, compiler: "Compiler", parent: Optional["FuncState"],
                 params: List[str], is_vararg: bool):
        self.c = compiler
        self.parent = parent
        self.params = params
        self.is_vararg = is_vararg
        self.code: List[int] = []
        self.consts: List[Const] = []
        self.const_map = {}
        self.children: List[int] = []
        self.upvals: List[Upval] = []
        self.upval_map = {}
        self.locals: List[Local] = []
        self.freereg = 0
        self.maxstack = 2
        self.loops = []            # list of LoopCtx
        self.pending_jumps = []    # list of (idx, label)
        self.d_jumps = []          # list of (idx, target_pc) for patch_d jumps
        self.labels = []
        self.block_captures = []   # stack of lists of captured regs
        self.stmt_start_freereg = 0
        self.global_consts = set()  # const indices that name a global
        self.internal_consts = set()  # const indices added by instrumentation
        self.instrument = False     # emit debug helper calls in this function
        self._in_tracked_rewrite = False
        self.lines: List[int] = []  # source line per code word
        self.current_line = 1
        self.linedefined = 1
        self.user_defined = False  # true for functions written in source
        self.user_proto_count = 0

    # ---- registers ----
    def alloc_reg(self) -> int:
        r = self.freereg
        if r > 254:
            raise CompileError(
                "function uses more than 255 registers; split it up "
                f"(line {self.current_line})"
            )
        self.freereg = r + 1
        self.maxstack = max(self.maxstack, self.freereg)
        return r

    def free_reg(self, r: int):
        if r != self.freereg - 1:
            # tolerate non-LIFO frees by just lowering the watermark; callers
            # compile in a disciplined order so this is only a safety net
            if r < self.freereg:
                self.freereg = r
            return
        self.freereg = r

    def free_to(self, r: int):
        if r < self.freereg:
            self.freereg = r

    # ---- emit ----
    def emit_word(self, word: int) -> int:
        idx = len(self.code)
        self.code.append(word & 0xFFFFFFFF)
        self.lines.append(self.current_line)
        return idx

    def emit_abc(self, op: str, a=0, b=0, c=0) -> int:
        opc = OPC[op]
        return self.emit_word(opc | ((a & 0xFF) << 8) | ((b & 0xFF) << 16) | ((c & 0xFF) << 24))

    def emit_ad(self, op: str, a=0, d=0) -> int:
        opc = OPC[op]
        return self.emit_word(opc | ((a & 0xFF) << 8) | ((d & 0xFFFF) << 16))

    def emit_aux(self, value: int):
        self.emit_word(value & 0xFFFFFFFF)

    def emit_cond(self, op: str, a: int, breg: int) -> int:
        idx = self.emit_ad(op, a, 0)
        self.emit_aux(breg)
        return idx

    def patch_d(self, idx: int, target_pc: int):
        # Offsets are applied after all code is emitted: a function can be
        # larger than a 16-bit jump offset, and the finalizer needs to know
        # every jump before it can insert long-jump trampolines.
        self.d_jumps.append((idx, target_pc))

    def new_label(self):
        lab = [None]
        self.labels.append(lab)
        return lab

    def bind(self, lab):
        lab[0] = len(self.code)

    def emit_jump(self, op: str, a: int, lab) -> int:
        idx = self.emit_ad(op, a, 0)
        self.pending_jumps.append((idx, lab))
        return idx

    # A D-field jump can reach +/-32767 words.  Anything farther needs the
    # Luau long-jump trampoline:
    #
    #     JUMP +1          skip the trampoline on the fall-through path
    #     JUMPX offset    24-bit unconditional jump
    #     <op> -2          original jump, sent back to the JUMPX
    #
    # The reference compiler starts expanding at 32767/3 so one pass is enough
    # even though trampolines themselves grow the code (worst case 3x).
    _JUMP_MAX = 32767
    _JUMP_CONSERVATIVE = 32767 // 3

    def resolve_pending(self):
        jumps = []
        for idx, lab in self.pending_jumps:
            if lab[0] is None:
                raise CompileError("unbound label")
            jumps.append((idx, lab[0]))
        self.pending_jumps.clear()
        jumps.extend(self.d_jumps)
        self.d_jumps.clear()
        self._finalize_jumps(jumps)

    def _finalize_jumps(self, jumps):
        if not jumps:
            return

        code = self.code
        tramps = set()
        for src, target in jumps:
            if abs(target - (src + 1)) >= self._JUMP_CONSERVATIVE:
                tramps.add(src)

        # Inserting trampolines can push a previously-short jump over the
        # limit, so verify the exact offsets and expand again if necessary.
        while True:
            remap = [0] * (len(code) + 1)
            out = 0
            for i in range(len(code)):
                if i in tramps:
                    out += 2
                remap[i] = out
                out += 1
            remap[len(code)] = out

            bad = set()
            for src, target in jumps:
                if src in tramps:
                    continue
                off = remap[target] - (remap[src] + 1)
                if off < -self._JUMP_MAX - 1 or off > self._JUMP_MAX:
                    bad.add(src)
            if not bad:
                break
            tramps |= bad

        new_code = []
        new_lines = []
        for i in range(len(code)):
            if i in tramps:
                # JUMP +1: fall through into the original instruction
                new_code.append(OPC["JUMP"] | (1 << 16))
                new_lines.append(self.lines[i] if i < len(self.lines) else self.current_line)
                new_code.append(OPC["JUMPX"])
                new_lines.append(self.lines[i] if i < len(self.lines) else self.current_line)
            new_code.append(code[i])
            new_lines.append(self.lines[i] if i < len(self.lines) else self.current_line)

        for src, target in jumps:
            ns = remap[src]
            nt = remap[target]
            if src in tramps:
                # Original jump goes back to the JUMPX right before it.
                word = new_code[ns]
                new_code[ns] = (word & 0x0000FFFF) | ((-2 & 0xFFFF) << 16)
                offset = nt - ns
                if offset < -(1 << 23) or offset >= (1 << 23):
                    raise CompileError("jump distance too large")
                new_code[ns - 1] = OPC["JUMPX"] | ((offset & 0xFFFFFF) << 8)
            else:
                offset = nt - (ns + 1)
                if offset < -self._JUMP_MAX - 1 or offset > self._JUMP_MAX:
                    raise CompileError("jump distance too large")
                word = new_code[ns]
                new_code[ns] = (word & 0x0000FFFF) | ((offset & 0xFFFF) << 16)

        self.code = new_code
        self.lines = new_lines

    # ---- constants ----
    def add_const(self, c: Const) -> int:
        key = (c.kind, c.value)
        if c.kind == C_NUM:
            key = (c.kind, struct.pack("<d", float(c.value)))
        if key in self.const_map:
            return self.const_map[key]
        self.consts.append(c)
        idx = len(self.consts) - 1
        # LOADK only carries a 16-bit index; bigger tables use LOADKX + AUX
        # (32-bit index), same as the reference Luau compiler.
        if idx > 0x7FFFFF:
            raise CompileError("too many constants")
        self.const_map[key] = idx
        return idx

    def emit_loadk(self, target: int, k: int):
        if k <= 0xFFFF:
            self.emit_ad("LOADK", target, k)
        else:
            self.emit_ad("LOADKX", target, 0)
            self.emit_aux(k)

    def str_const(self, s: str) -> int:
        self.c.strings.add(s)
        return self.add_const(Const(C_STR, s))

    def num_const(self, v) -> int:
        return self.add_const(Const(C_NUM, float(v)))

    # ---- scopes ----
    def push_block(self):
        self.block_captures.append([])

    def pop_block(self, saved_freereg: int, saved_locals: int):
        caps = self.block_captures.pop() if self.block_captures else []
        if caps:
            self.emit_abc("CLOSEUPVALS", min(caps))
        del self.locals[saved_locals:]
        self.freereg = saved_freereg
        self.maxstack = max(self.maxstack, self.freereg)

    def add_local(self, name: str) -> Local:
        loc = Local(name, self.alloc_reg())
        self.locals.append(loc)
        return loc

    def find_local(self, name: str) -> Optional[Local]:
        for loc in reversed(self.locals):
            if loc.name == name:
                return loc
        return None

    def find_upval(self, name: str) -> Optional[int]:
        return self.upval_map.get(name)

    def add_upval(self, name: str, kind: str, ref: int) -> int:
        if name in self.upval_map:
            return self.upval_map[name]
        self.upvals.append(Upval(name, kind, ref))
        idx = len(self.upvals) - 1
        self.upval_map[name] = idx
        return idx

    def resolve_upval(self, name: str) -> Optional[int]:
        if name in self.upval_map:
            return self.upval_map[name]
        if self.parent is None:
            return None
        ploc = self.parent.find_local(name)
        if ploc is not None:
            ploc.captured = True
            if self.block_captures:
                self.block_captures[-1].append(ploc.reg)
            # record capture in parent's current block for CLOSEUPVALS
            self.parent._mark_captured(ploc.reg)
            return self.add_upval(name, "local", ploc.reg)
        pidx = self.parent.resolve_upval(name)
        if pidx is not None:
            return self.add_upval(name, "upval", pidx)
        return None

    def _mark_captured(self, reg: int):
        if self.block_captures:
            self.block_captures[-1].append(reg)
        else:
            self.block_captures.append([reg])

    # ---- expressions ----
    def compile_expr(self, node: Node) -> int:
        r = self.alloc_reg()
        self.compile_expr_into(node, r)
        return r

    def compile_expr_into(self, node: Node, target: int):
        cls = node.__class__
        if cls is Paren:
            self.compile_expr_into(node.expr, target)
            return
        if cls is Nil:
            self.emit_abc("LOADNIL", target); return
        if cls is Bool:
            self.emit_abc("LOADB", target, 1 if node.value else 0); return
        if cls is Number:
            v = node.value
            if type(v) is float and v.is_integer() and -32768 <= v <= 32767:
                self.emit_ad("LOADN", target, int(v))
            else:
                k = self.num_const(v)
                self.emit_loadk(target, k)
            return
        if cls is String:
            k = self.str_const(node.value)
            self.emit_loadk(target, k)
            return
        if cls is Vararg:
            self.emit_abc("GETVARARGS", target, 2); return
        if cls is Name:
            loc = self.find_local(node.name)
            if loc is not None:
                self.emit_abc("MOVE", target, loc.reg); return
            uv = self.resolve_upval(node.name)
            if uv is not None:
                self.emit_abc("GETUPVAL", target, uv); return
            k = self.str_const(node.name)
            self.global_consts.add(k)
            self.emit_abc("GETGLOBAL", target, 0, 0)
            self.emit_aux(k)
            return
        if cls is Index:
            # Compile the object straight into the target register: Luau's
            # GETTABLE* instructions allow A and B to alias, and this keeps
            # deeply nested table accesses from burning a register per level.
            base = target
            self.compile_expr_into(node.obj, base)
            kcls = node.key.__class__
            if kcls is String:
                k = self.str_const(node.key.value)
                self.emit_abc("GETTABLEKS", target, base, 0)
                self.emit_aux(k)
            elif kcls is Number and float(node.key.value).is_integer() and 1 <= node.key.value <= 256:
                self.emit_abc("GETTABLEN", target, base, int(node.key.value) - 1)
            else:
                key = self.compile_expr(node.key)
                self.emit_abc("GETTABLE", target, base, key)
                self.free_reg(key)
            return
        if cls is Unary:
            x = self.compile_expr(node.expr)
            op = _UNARY_OP[node.op]
            self.emit_abc(op, target, x, 0)
            self.free_reg(x)
            return
        if cls is Binary:
            self.compile_binary(node, target); return
        if cls is IfLocalExpr:
            self.compile_if_local_expr(node, target); return
        if cls is IfExpr:
            end = self.new_label()
            for cond, val in node.branches:
                nxt = self.new_label()
                cr = self.compile_expr(cond)
                self.emit_jump("JUMPIFNOT", cr, nxt)
                self.free_reg(cr)
                self.compile_expr_into(val, target)
                self.emit_jump("JUMP", 0, end)
                self.bind(nxt)
            if node.orelse is not None:
                self.compile_expr_into(node.orelse, target)
            else:
                self.emit_abc("LOADNIL", target)
            self.bind(end)
            return
        if cls is Table:
            self.compile_table(node, target); return
        if cls is Function:
            self.compile_function(node, target); return
        if cls is Call:
            r = self.compile_call(node, nresults=1)
            if r != target:
                self.emit_abc("MOVE", target, r)
                self.free_reg(r)
            return
        raise CompileError(f"cannot compile expression {type(node).__name__}")

    def compile_binary(self, node: Binary, target: int):
        op = node.op
        if op in ("and", "or"):
            self.compile_expr_into(node.left, target)
            end = self.new_label()
            if op == "and":
                self.emit_jump("JUMPIFNOT", target, end)
            else:
                self.emit_jump("JUMPIF", target, end)
            self.compile_expr_into(node.right, target)
            self.bind(end)
            return
        cmp_map = {
            "==": ("JUMPIFEQ", False), "~=": ("JUMPIFNOTEQ", False),
            "<": ("JUMPIFLT", False), "<=": ("JUMPIFLE", False),
            ">": ("JUMPIFLT", True), ">=": ("JUMPIFLE", True),
        }
        if op in cmp_map:
            jop, swap = cmp_map[op]
            lreg = self.compile_expr(node.left)
            rreg = self.compile_expr(node.right)
            if swap:
                lreg, rreg = rreg, lreg
            true_lab = self.new_label()
            end_lab = self.new_label()
            idx = self.emit_cond(jop, lreg, rreg)
            self.pending_jumps.append((idx, true_lab))
            self.emit_abc("LOADB", target, 0)
            self.emit_jump("JUMP", 0, end_lab)
            self.bind(true_lab)
            self.emit_abc("LOADB", target, 1)
            self.bind(end_lab)
            self.free_reg(rreg)
            self.free_reg(lreg)
            return
        arith = {"+": "ADD", "-": "SUB", "*": "MUL", "/": "DIV",
                 "%": "MOD", "^": "POW", "//": "IDIV"}
        if op in arith:
            lreg = self.compile_expr(node.left)
            rreg = self.compile_expr(node.right)
            self.emit_abc(arith[op], target, lreg, rreg)
            self.free_reg(rreg)
            self.free_reg(lreg)
            return
        if op == "..":
            lreg = self.compile_expr(node.left)
            rreg = self.compile_expr(node.right)
            if rreg != lreg + 1:
                # CONCAT needs a contiguous range; move left down if needed
                t = self.alloc_reg()
                self.emit_abc("MOVE", t, lreg)
                self.free_reg(lreg)
                lreg = t
            self.emit_abc("CONCAT", target, lreg, rreg)
            self.free_reg(rreg)
            self.free_reg(lreg)
            return
        raise CompileError(f"unsupported operator {op!r}")

    def compile_table(self, node: Table, target: int):
        # count positional fields for the array part hint
        arr = sum(1 for k, _ in node.fields if k is None)
        self.emit_abc("NEWTABLE", target, 0, 0)
        self.emit_aux(arr)
        pos = 0
        fields = node.fields
        i = 0
        nfields = len(fields)
        while i < nfields:
            key, val = fields[i]
            if key is not None:
                vreg = self.compile_expr(val)
                if isinstance(key, String):
                    k = self.str_const(key.value)
                    self.emit_abc("SETTABLEKS", vreg, target, 0)
                    self.emit_aux(k)
                else:
                    kreg = self.compile_expr(key)
                    self.emit_abc("SETTABLE", vreg, target, kreg)
                    self.free_reg(kreg)
                self.free_reg(vreg)
                i += 1
                continue

            # maximal run of positional fields -> one SETLIST
            j = i
            run = []
            while j < nfields and fields[j][0] is None:
                run.append(fields[j][1])
                j += 1
            start_index = pos + 1
            pos += len(run)
            base = target + 1
            # Flush long positional runs in batches so a 200-element array
            # literal does not need 200 live registers at once.
            batch_cap = max(1, min(50, 255 - base))
            offset = 0
            while offset < len(run):
                batch = min(batch_cap, len(run) - offset)
                chunk_start = start_index + offset
                multret = False
                for k in range(batch):
                    value = run[offset + k]
                    last_overall = (i + offset + k == nfields - 1)
                    if last_overall and isinstance(value, (Call, Vararg)):
                        self.free_to(base + k)
                        if isinstance(value, Call):
                            self.compile_call(value, nresults=-1)
                        else:
                            r = self.alloc_reg()
                            self.emit_abc("GETVARARGS", r, 0)
                        self.emit_abc("SETLIST", target, base, 0)
                        self.emit_aux(chunk_start)
                        multret = True
                        break
                    self.free_to(base + k)
                    r = self.alloc_reg()
                    self.compile_expr_into(value, r)
                if not multret:
                    self.emit_abc("SETLIST", target, base, batch + 1)
                    self.emit_aux(chunk_start)
                offset += batch
                self.free_to(base)
            i = j

        if self.c.instrument:
            self._emit_track(target)

    def _emit_track(self, reg: int):
        """Record a closure/table with the runtime's weak GC registry."""
        base = self.freereg
        freg = self.alloc_reg()
        areg = self.alloc_reg()
        self.emit_abc("GETGLOBAL", freg, 0, 0)
        key = self.str_const("__misery_track")
        self.internal_consts.add(key)
        self.emit_aux(key)
        skip = self.new_label()
        self.emit_jump("JUMPIFNOT", freg, skip)
        self.emit_abc("MOVE", areg, reg)
        self.emit_abc("CALL", freg, 2, 1)
        self.bind(skip)
        self.free_to(base)

    def compile_function(self, node: Function, target: int, instrument=None):
        enabled = self.c.instrument if instrument is None else instrument
        # Instrumentation adds a handful of temporaries; functions already
        # using almost every register (e.g. generated 250-argument helpers)
        # must stay uninstrumented so they still compile.
        if enabled and len(node.params) > 180:
            enabled = False
        child = FuncState(self.c, self, node.params, node.is_vararg)
        child.instrument = enabled
        child.user_defined = enabled
        child.linedefined = int(getattr(node, "line", self.current_line) or self.current_line)
        child.current_line = child.linedefined
        for p in node.params:
            child.add_local(p)
        if child.instrument:
            for index, name in enumerate(node.params):
                child._emit_bind(index, name)
        child.compile_block(node.body, top_level=False)
        if not child.code or self._decoded_op(child.code[-1]) != OP["RETURN"]:
            child.emit_abc("RETURN", 0, 1)
        child.resolve_pending()
        if child.is_vararg:
            # PREPVARARGS must be first. inserting a word shifts both the jump
            # instruction and its target by one, so relative offsets are unchanged
            child.code.insert(0, self._encode_abc("PREPVARARGS", len(node.params), 0, 0))
            child.lines.insert(0, child.linedefined)
        child.maxstack = max(child.maxstack, 2)
        child.user_proto_count = sum(
            1 for pid in child.children
            if pid < len(self.c.protos) and self.c.protos[pid].user_defined
        )
        local_index = len(self.children)
        pid = self.c.add_proto(child)
        self.children.append(pid)
        self.emit_ad("NEWCLOSURE", target, local_index)
        for uv in child.upvals:
            if uv.kind == "local":
                self.emit_abc("CAPTURE", 1, uv.ref, 0)   # REF
            elif uv.kind == "upval":
                self.emit_abc("CAPTURE", 2, uv.ref, 0)   # UPVAL
            else:
                self.emit_abc("CAPTURE", 0, uv.ref, 0)   # VAL

        if child.instrument and (child.upvals or child.consts):
            self._emit_upvalue_registration(
                target, child.upvals, child.consts, child.global_consts,
                child.internal_consts,
            )
        if child.instrument:
            self._emit_track(target)
        if child.user_defined:
            self._emit_protos(target, child.user_proto_count)

    def _emit_upvalue_registration(self, closure_reg: int, upvals, consts, global_consts,
                                   internal_consts=()):
        """Emit `__misery_register(closure, getter, setter, constants)`.

        The getter/setter are ordinary nested functions compiled in the same
        scope, so they capture the exact same upvalue cells as the target.  The
        constants list mirrors the reference compiler's layout: an import
        placeholder follows every constant that names a global.  A nil check
        keeps instrumented chunks working in environments that do not provide
        the runtime (for example a core module injected by a script).
        """
        # Building a huge table literal in one go would burn a register per
        # field.  Debug introspection of gigantic functions is not worth a
        # compile failure, so only register a bounded constant list.
        if len(consts) > 48:
            consts = []
            global_consts = set()
            internal_consts = set()

        base = self.freereg
        freg = self.alloc_reg()
        areg = self.alloc_reg()
        greg = self.alloc_reg()
        sreg = self.alloc_reg()
        creg = self.alloc_reg()

        self.emit_abc("GETGLOBAL", freg, 0, 0)
        register_k = self.str_const("__misery_register")
        self.internal_consts.add(register_k)
        self.emit_aux(register_k)
        skip = self.new_label()
        self.emit_jump("JUMPIFNOT", freg, skip)

        self.emit_abc("MOVE", areg, closure_reg)

        if upvals:
            getter = Function([], False, Block([
                Return([Table([(None, Name(uv.name)) for uv in upvals])]),
            ]))
            self.compile_function(getter, greg, instrument=False)

            setter_body = []
            for index, uv in enumerate(upvals, 1):
                setter_body.append(Assign(
                    [Name(uv.name)],
                    [Index(Name("__misery_values"), Number(float(index)))],
                ))
            setter = Function(["__misery_values"], False, Block(setter_body))
            self.compile_function(setter, sreg, instrument=False)
        else:
            self.emit_abc("LOADNIL", greg)
            self.emit_abc("LOADNIL", sreg)

        if consts:
            fields = []
            for index, const in enumerate(consts):
                if index in internal_consts:
                    continue
                kind = const.kind
                if kind == C_BOOL:
                    fields.append((None, Number(1.0)))
                    fields.append((None, Bool(bool(const.value))))
                elif kind == C_NUM:
                    fields.append((None, Number(2.0)))
                    fields.append((None, Number(float(const.value))))
                elif kind == C_STR:
                    fields.append((None, Number(3.0)))
                    fields.append((None, String(const.value)))
                else:
                    fields.append((None, Number(0.0)))
                    fields.append((None, Bool(False)))
                if index in global_consts:
                    fields.append((None, Number(0.0)))
                    fields.append((None, Bool(False)))
            self.compile_expr_into(Table(fields), creg)
        else:
            self.emit_abc("LOADNIL", creg)

        self.emit_abc("CALL", freg, 5, 1)
        self.bind(skip)
        self.free_to(base)

    def _emit_stack_set(self, reg: int, slot: int):
        """Record a local's current value for debug.getstack."""
        base = self.freereg
        freg = self.alloc_reg()
        areg = self.alloc_reg()
        vreg = self.alloc_reg()
        self.emit_abc("GETGLOBAL", freg, 0, 0)
        k = self.str_const("__misery_stack_set")
        self.internal_consts.add(k)
        self.emit_aux(k)
        skip = self.new_label()
        self.emit_jump("JUMPIFNOT", freg, skip)
        self.emit_ad("LOADN", areg, slot)
        self.emit_abc("MOVE", vreg, reg)
        self.emit_abc("CALL", freg, 3, 1)
        self.bind(skip)
        self.free_to(base)

    def _emit_bind(self, reg: int, name: str):
        """Register a setter that can rebind a local function (hookfunction)."""
        base = self.freereg
        freg = self.alloc_reg()
        areg = self.alloc_reg()
        sreg = self.alloc_reg()
        self.emit_abc("GETGLOBAL", freg, 0, 0)
        k = self.str_const("__misery_bind")
        self.internal_consts.add(k)
        self.emit_aux(k)
        skip = self.new_label()
        self.emit_jump("JUMPIFNOT", freg, skip)
        self.emit_abc("MOVE", areg, reg)
        setter = Function(["__misery_value"], False, Block([
            Assign([Name(name)], [Name("__misery_value")]),
        ]))
        self.compile_function(setter, sreg, instrument=False)
        self.emit_abc("CALL", freg, 3, 1)
        self.bind(skip)
        self.free_to(base)
        self._emit_name(reg, name)

    def _emit_name(self, reg: int, name: str):
        base = self.freereg
        freg = self.alloc_reg()
        areg = self.alloc_reg()
        self.emit_abc("GETGLOBAL", freg, 0, 0)
        k = self.str_const("__misery_name")
        self.internal_consts.add(k)
        self.emit_aux(k)
        self.emit_abc("MOVE", areg, reg)
        nk = self.str_const(name)
        self.internal_consts.add(nk)
        nreg = self.alloc_reg()
        self.emit_loadk(nreg, nk)
        skip = self.new_label()
        self.emit_jump("JUMPIFNOT", freg, skip)
        self.emit_abc("CALL", freg, 3, 1)
        self.bind(skip)
        self.free_to(base)

    def _emit_namecall(self, method: str):
        """Record the method name a NAMECALL is about to dispatch."""
        base = self.freereg
        freg = self.alloc_reg()
        mreg = self.alloc_reg()
        self.emit_abc("GETGLOBAL", freg, 0, 0)
        k = self.str_const("__misery_namecall")
        self.internal_consts.add(k)
        self.emit_aux(k)
        mk = self.str_const(method)
        self.emit_loadk(mreg, mk)
        skip = self.new_label()
        self.emit_jump("JUMPIFNOT", freg, skip)
        self.emit_abc("CALL", freg, 2, 1)
        self.bind(skip)
        self.free_to(base)

    def _emit_protos(self, reg: int, count: int):
        """Record how many nested source functions a closure contains."""
        base = self.freereg
        freg = self.alloc_reg()
        areg = self.alloc_reg()
        creg = self.alloc_reg()
        self.emit_abc("GETGLOBAL", freg, 0, 0)
        k = self.str_const("__misery_protos")
        self.internal_consts.add(k)
        self.emit_aux(k)
        skip = self.new_label()
        self.emit_jump("JUMPIFNOT", freg, skip)
        self.emit_abc("MOVE", areg, reg)
        self.emit_ad("LOADN", creg, count)
        self.emit_abc("CALL", freg, 3, 1)
        self.bind(skip)
        self.free_to(base)

    def _encode_abc(self, op, a, b, c):
        return ((OP[op] * OPCODE_SCALE) & 0xFF) | ((a & 0xFF) << 8) | ((b & 0xFF) << 16) | ((c & 0xFF) << 24)

    @staticmethod
    def _decoded_op(word: int) -> int:
        return ((word & 0xFF) * 203) & 0xFF

    def compile_call(self, node: Call, nresults: int) -> int:
        saved_line = self.current_line
        line = getattr(node, "line", None)
        if line:
            self.current_line = int(line)
        if (node.method in ("Connect", "Once") and self.instrument
                and not self._in_tracked_rewrite):
            self._in_tracked_rewrite = True
            try:
                rewritten = Call(
                    Name("__misery_methodcall"),
                    [node.func, String(node.method)] + list(node.args),
                    method=None,
                )
                return self.compile_call(rewritten, nresults)
            finally:
                self._in_tracked_rewrite = False
        freg = self.alloc_reg()
        if node.method is not None:
            # object lives in the call base register; NAMECALL needs the
            # self slot right after it and must be immediately followed by CALL
            self.compile_expr_into(node.func, freg)
            self.alloc_reg()  # reserve self slot at freg + 1
            argbase = self.freereg
            nargs = 0
            multret = False
            for i, a in enumerate(node.args):
                if i == len(node.args) - 1 and isinstance(a, (Call, Vararg)):
                    self.free_to(argbase + i)
                    if isinstance(a, Call):
                        self.compile_call(a, nresults=-1)
                    else:
                        r = self.alloc_reg()
                        self.emit_abc("GETVARARGS", r, 0)
                    multret = True
                else:
                    self.free_to(argbase + i)
                    areg = self.alloc_reg()
                    self.compile_expr_into(a, areg)
                    nargs += 1
            if self.instrument:
                self._emit_namecall(node.method)
            k = self.str_const(node.method)
            self.emit_abc("NAMECALL", freg, freg, 0)
            self.emit_aux(k)
            cfield = 0 if nresults < 0 else nresults + 1
            bfield = 0 if multret else nargs + 2
            self.emit_abc("CALL", freg, bfield, cfield)
            endreg = freg + (nresults if nresults > 0 else 1)
            if self.freereg < endreg:
                self.freereg = endreg
                self.maxstack = max(self.maxstack, endreg)
            else:
                self.free_to(endreg)
            self.current_line = saved_line
            return freg

        self.compile_expr_into(node.func, freg)
        argbase = self.freereg
        nargs = 0
        multret = False
        for i, a in enumerate(node.args):
            if i == len(node.args) - 1 and isinstance(a, (Call, Vararg)):
                self.free_to(argbase + i)
                if isinstance(a, Call):
                    self.compile_call(a, nresults=-1)
                else:
                    r = self.alloc_reg()
                    self.emit_abc("GETVARARGS", r, 0)
                multret = True
            else:
                self.free_to(argbase + i)
                areg = self.alloc_reg()
                self.compile_expr_into(a, areg)
                nargs += 1
        cfield = 0 if nresults < 0 else nresults + 1
        bfield = 0 if multret else nargs + 1
        self.emit_abc("CALL", freg, bfield, cfield)
        endreg = freg + (nresults if nresults > 0 else 1)
        if self.freereg < endreg:
            self.freereg = endreg
            self.maxstack = max(self.maxstack, endreg)
        else:
            self.free_to(endreg)
        self.current_line = saved_line
        return freg

    # ---- statements ----
    def compile_block(self, block: Block, top_level=False):
        saved_fr = self.freereg
        saved_locals = len(self.locals)
        self.push_block()
        for st in block.stmts:
            self.compile_stmt(st)
            # drop temporaries but keep locals declared by the statement
            self.freereg = (self.locals[-1].reg + 1) if self.locals else 0
        self.pop_block(saved_fr, saved_locals)

    def compile_stmt(self, st: Node):
        line = getattr(st, "line", None)
        if line:
            self.current_line = int(line)
        if isinstance(st, LocalDecl):
            self.compile_local(st)
        elif isinstance(st, Assign):
            self.compile_assign(st)
        elif isinstance(st, CallStmt):
            self.compile_call(st.call, nresults=0)
        elif isinstance(st, Do):
            self.compile_block(st.body)
        elif isinstance(st, If):
            self.compile_if(st)
        elif isinstance(st, While):
            self.compile_while(st)
        elif isinstance(st, IfLocal):
            self.compile_if_local(st)
        elif isinstance(st, WhileLocal):
            self.compile_while_local(st)
        elif isinstance(st, ClassDecl):
            self.compile_class(st)
        elif isinstance(st, Repeat):
            self.compile_repeat(st)
        elif isinstance(st, NumFor):
            self.compile_numfor(st)
        elif isinstance(st, GenFor):
            self.compile_genfor(st)
        elif isinstance(st, FuncDecl):
            self.compile_funcdecl(st)
        elif isinstance(st, Return):
            self.compile_return(st)
        elif isinstance(st, Break):
            self.emit_break()
        elif isinstance(st, Continue):
            self.emit_continue()
        else:
            raise CompileError(f"cannot compile statement {type(st).__name__}")

    def compile_expr_list_into(self, exprs, base, want):
        """Evaluate `exprs` leaving `want` values in registers base..base+want-1.

        The final expression may be a call/vararg and is evaluated with the
        exact number of wanted results (or multret when want < 0).
        """
        n = len(exprs)
        for i, e in enumerate(exprs):
            if i == n - 1 and isinstance(e, (Call, Vararg)):
                last_want = want - i if want >= 0 else -1
                self.free_to(base + i)
                if isinstance(e, Call):
                    self.compile_call(e, nresults=last_want)
                else:
                    r = self.alloc_reg()
                    self.emit_abc("GETVARARGS", r, 0 if last_want < 0 else last_want + 1)
                return
            if i >= want:
                r = self.compile_expr(e)
                self.free_reg(r)
                continue
            self.free_to(base + i)
            r = self.alloc_reg()
            self.compile_expr_into(e, r)
        for i in range(n, want):
            self.free_to(base + i)
            r = self.alloc_reg()
            self.emit_abc("LOADNIL", r)

    def compile_local(self, st: LocalDecl):
        # local f = function() ... end (and `local function f`) must see `f`
        # inside the body so recursion resolves to the new local.
        if len(st.names) == 1 and len(st.exprs) == 1 and isinstance(st.exprs[0], Function):
            reg = self.alloc_reg()
            self.locals.append(Local(st.names[0], reg))
            self.compile_expr_into(st.exprs[0], reg)
            if self.instrument:
                self._emit_stack_set(reg, reg + 1)
                self._emit_bind(reg, st.names[0])
            return
        n = len(st.names)
        base = self.freereg
        self.compile_expr_list_into(st.exprs, base, n)
        for i, name in enumerate(st.names):
            self.locals.append(Local(name, base + i))
        self.freereg = base + n
        self.maxstack = max(self.maxstack, self.freereg)
        if self.instrument:
            for i in range(n):
                self._emit_stack_set(base + i, base + i + 1)
                self._emit_bind(base + i, st.names[i])

    def compile_assign(self, st: Assign):
        base = self.freereg
        self.compile_expr_list_into(st.exprs, base, len(st.targets))
        vals = [base + i for i in range(len(st.targets))]
        # assign in reverse for overlapping registers
        for tgt, val in reversed(list(zip(st.targets, vals))):
            self.store_target(tgt, val)
        if self.instrument:
            for tgt in st.targets:
                if isinstance(tgt, Name):
                    loc = self.find_local(tgt.name)
                    if loc is not None:
                        self._emit_stack_set(loc.reg, loc.reg + 1)

    def store_target(self, tgt: Node, val: int):
        if isinstance(tgt, Name):
            loc = self.find_local(tgt.name)
            if loc is not None:
                self.emit_abc("MOVE", loc.reg, val)
                return
            uv = self.resolve_upval(tgt.name)
            if uv is not None:
                self.emit_abc("SETUPVAL", val, uv)
                return
            k = self.str_const(tgt.name)
            self.global_consts.add(k)
            self.emit_abc("SETGLOBAL", val, 0, 0)
            self.emit_aux(k)
            return
        if isinstance(tgt, Index):
            base = self.compile_expr(tgt.obj)
            if isinstance(tgt.key, String):
                k = self.str_const(tgt.key.value)
                self.emit_abc("SETTABLEKS", val, base, 0)
                self.emit_aux(k)
            else:
                key = self.compile_expr(tgt.key)
                self.emit_abc("SETTABLE", val, base, key)
                self.free_reg(key)
            self.free_reg(base)
            return
        raise CompileError("invalid assignment target")

    def compile_if(self, st: If):
        end = self.new_label()
        for i, (cond, body) in enumerate(st.branches):
            nxt = self.new_label()
            cr = self.compile_expr(cond)
            self.emit_jump("JUMPIFNOT", cr, nxt)
            self.free_reg(cr)
            self.compile_block(body)
            self.emit_jump("JUMP", 0, end)
            self.bind(nxt)
        if st.orelse is not None:
            self.compile_block(st.orelse)
        self.bind(end)

    def compile_if_local(self, st: IfLocal):
        end = self.new_label()
        for name, cond, body in st.branches:
            nxt = self.new_label()
            saved_fr = self.freereg
            saved_locals = len(self.locals)
            cr = self.compile_expr(cond)
            self.emit_jump("JUMPIFNOT", cr, nxt)
            if name is not None:
                # The condition value *is* the branch-local binding.
                self.push_block()
                self.locals.append(Local(name, cr))
                self.freereg = max(self.freereg, cr + 1)
                self.maxstack = max(self.maxstack, self.freereg)
                self.compile_block(body)
                self.pop_block(saved_fr, saved_locals)
            else:
                self.free_reg(cr)
                self.compile_block(body)
            self.emit_jump("JUMP", 0, end)
            self.bind(nxt)
            self.free_to(saved_fr)
        if st.orelse is not None:
            self.compile_block(st.orelse)
        self.bind(end)

    def compile_if_local_expr(self, node: IfLocalExpr, target: int):
        end = self.new_label()
        for name, cond, value in node.branches:
            nxt = self.new_label()
            saved_fr = self.freereg
            saved_locals = len(self.locals)
            cr = self.compile_expr(cond)
            self.emit_jump("JUMPIFNOT", cr, nxt)
            if name is not None:
                self.push_block()
                self.locals.append(Local(name, cr))
                self.freereg = max(self.freereg, cr + 1)
                self.maxstack = max(self.maxstack, self.freereg)
                self.compile_expr_into(value, target)
                self.pop_block(saved_fr, saved_locals)
            else:
                self.free_reg(cr)
                self.compile_expr_into(value, target)
            self.emit_jump("JUMP", 0, end)
            self.bind(nxt)
            self.free_to(saved_fr)
        if node.orelse is not None:
            self.compile_expr_into(node.orelse, target)
        else:
            self.emit_abc("LOADNIL", target)
        self.bind(end)

    def compile_while_local(self, st: WhileLocal):
        loop = self.new_label()
        end = self.new_label()
        self.loops.append({"break": [], "continue": loop})
        self.bind(loop)
        saved_fr = self.freereg
        saved_locals = len(self.locals)
        cr = self.compile_expr(st.cond)
        self.emit_jump("JUMPIFNOT", cr, end)
        self.push_block()
        self.locals.append(Local(st.name, cr))
        self.freereg = max(self.freereg, cr + 1)
        self.maxstack = max(self.maxstack, self.freereg)
        self.compile_block(st.body)
        self.pop_block(saved_fr, saved_locals)
        self.emit_jump("JUMPBACK", 0, loop)
        self.bind(end)
        self.finish_loop()

    # -- class declarations ----------------------------------------------
    def _set_class_field(self, class_reg: int, name: str, value_reg: int):
        key = self.str_const(name)
        self.emit_abc("SETTABLEKS", value_reg, class_reg, 0)
        self.emit_aux(key)

    def _class_index_function(self) -> Function:
        """`__index` walks the class and its `__base` chain."""
        body = Block([
            LocalDecl(
                ["c"],
                [Call(Name("rawget"), [Name("self"), String("__misery_class")])],
            ),
            While(Name("c"), Block([
                LocalDecl(
                    ["v"],
                    [Call(Name("rawget"), [Name("c"), Name("key")])],
                ),
                If([(Binary("~=", Name("v"), Nil()),
                     Block([Return([Name("v")])]))], None),
                Assign(
                    [Name("c")],
                    [Call(Name("rawget"), [Name("c"), String("__base")])],
                ),
            ])),
            Return([Nil()]),
        ])
        return Function(["self", "key"], False, body)

    def _class_call_function(self) -> Function:
        """Constructor used by `Class(...)` and `Class { ... }`."""
        copy_table = GenFor(
            ["k", "v"],
            [Call(Name("pairs"), [Name("arg")])],
            Block([
                CallStmt(Call(Name("rawset"),
                              [Name("self"), Name("k"), Name("v")])),
            ]),
        )
        body = Block([
            LocalDecl(
                ["self"],
                [Call(Name("setmetatable"), [Table([]), Name("cls")])],
            ),
            CallStmt(Call(Name("rawset"),
                          [Name("self"), String("__misery_class"), Name("cls")])),
            LocalDecl(["init"], [Index(Name("cls"), String("__init"))]),
            If(
                [(Binary("~=", Name("init"), Nil()),
                  Block([CallStmt(Call(Name("init"),
                                       [Name("self"), Vararg()]))]))],
                Block([
                    LocalDecl(["arg"], [Vararg()]),
                    If(
                        [(Binary("==",
                                 Call(Name("type"), [Name("arg")]),
                                 String("table")),
                          Block([copy_table]))],
                        None,
                    ),
                ]),
            ),
            Return([Name("self")]),
        ])
        return Function(["cls"], True, body)

    def compile_class(self, st: ClassDecl) -> int:
        """Desugar a class into ordinary tables/metatables.

        The result is a local (or exported global) class object that supports
        `Class(...)`, `Class { ... }`, methods, fields, static members,
        inheritance, and the `class.isinstance`/`class.classof` helpers.
        """
        reg = self.alloc_reg()
        self.locals.append(Local(st.name, reg))
        self.emit_abc("NEWTABLE", reg, 0, 0)
        self.emit_aux(0)

        name_reg = self.alloc_reg()
        self.compile_expr_into(String(st.name), name_reg)
        self._set_class_field(reg, "__name", name_reg)
        self.free_reg(name_reg)

        if st.base is not None:
            base_reg = self.compile_expr(st.base)
            self._set_class_field(reg, "__base", base_reg)
            self.free_reg(base_reg)

        for member in st.members:
            if isinstance(member, ClassField):
                if member.default is not None:
                    vreg = self.compile_expr(member.default)
                    self._set_class_field(reg, member.name, vreg)
                    self.free_reg(vreg)
            elif isinstance(member, ClassMethod):
                mreg = self.alloc_reg()
                self.compile_function(member.func, mreg)
                self._set_class_field(reg, member.name, mreg)
                self.free_reg(mreg)
            elif isinstance(member, ClassDecl):
                nested_reg = self.compile_class(member)
                self._set_class_field(reg, member.name, nested_reg)

        idx_reg = self.alloc_reg()
        self.compile_function(self._class_index_function(), idx_reg)
        self._set_class_field(reg, "__index", idx_reg)
        self.free_reg(idx_reg)

        # Class metatable: __call constructs instances, __index inherits statics.
        meta = Table([
            (String("__call"), self._class_call_function()),
            (String("__index"), st.base if st.base is not None else Nil()),
        ])
        setup = Call(Name("setmetatable"), [Name(st.name), meta])
        result = self.compile_expr(setup)
        self.free_reg(result)

        if st.is_export:
            key = self.str_const(st.name)
            self.global_consts.add(key)
            self.emit_abc("SETGLOBAL", reg, 0, 0)
            self.emit_aux(key)
        return reg

    def compile_while(self, st: While):
        loop = self.new_label()
        end = self.new_label()
        self.loops.append({"break": [], "continue": loop})
        self.bind(loop)
        cr = self.compile_expr(st.cond)
        self.emit_jump("JUMPIFNOT", cr, end)
        self.free_reg(cr)
        self.compile_block(st.body)
        self.emit_jump("JUMPBACK", 0, loop)
        self.bind(end)
        self.finish_loop()

    def compile_repeat(self, st: Repeat):
        loop = self.new_label()
        end = self.new_label()
        cont = self.new_label()
        self.loops.append({"break": [], "continue": cont})
        self.bind(loop)
        self.compile_block(st.body)
        self.bind(cont)
        cr = self.compile_expr(st.cond)
        self.emit_jump("JUMPIF", cr, end)
        self.free_reg(cr)
        self.emit_jump("JUMPBACK", 0, loop)
        self.bind(end)
        self.finish_loop()

    def compile_numfor(self, st: NumFor):
        regs = self.alloc_reg()  # limit
        self.alloc_reg()         # step
        self.alloc_reg()         # index
        # from -> index, to -> limit, step -> step
        ir = self.compile_expr(st.start)
        self.emit_abc("MOVE", regs + 2, ir)
        self.free_reg(ir)
        lr = self.compile_expr(st.stop)
        self.emit_abc("MOVE", regs + 0, lr)
        self.free_reg(lr)
        if st.step is not None:
            sr = self.compile_expr(st.step)
            self.emit_abc("MOVE", regs + 1, sr)
            self.free_reg(sr)
        else:
            self.emit_ad("LOADN", regs + 1, 1)
        self.free_to(regs + 3)
        if self.freereg < regs + 3:
            self.freereg = regs + 3
            self.maxstack = max(self.maxstack, self.freereg)
        prep = self.emit_ad("FORNPREP", regs, 0)
        loop = self.new_label()
        cont = self.new_label()
        self.bind(loop)
        self.loops.append({"break": [], "continue": cont})
        self.push_block()
        self.locals.append(Local(st.var, regs + 2))
        self.compile_block(st.body)
        # remove the synthetic loop var but keep control regs
        if self.locals and self.locals[-1].name == st.var:
            del self.locals[-1]
        self.block_captures.pop()
        self.free_to(regs + 3)
        self.bind(cont)
        loopl = self.emit_ad("FORNLOOP", regs, 0)
        # FORNPREP jumps to the instruction after FORNLOOP
        end = len(self.code)
        self.patch_d(prep, end)
        self.patch_d(loopl, loop[0])
        self.finish_loop()

    def compile_genfor(self, st: GenFor):
        regs = self.alloc_reg()  # generator
        self.alloc_reg()         # state
        self.alloc_reg()         # index
        # evaluate explist into generator,state,index (last call is multret)
        self.compile_expr_list_into(st.exprs, regs, 3)
        nvars = max(len(st.names), 2)
        self.free_to(regs + 3)
        # FORGPREP writes iterator results at regs+3; body temporaries must not
        # be allocated on top of them (the first statement is compiled before
        # compile_block can restore the watermark from locals).
        if self.freereg < regs + 3:
            self.freereg = regs + 3
            self.maxstack = max(self.maxstack, self.freereg)
        for _ in range(nvars):
            self.alloc_reg()
        self.free_to(regs + 3 + nvars)
        prep = self.emit_ad("FORGPREP", regs, 0)
        loop = self.new_label()
        cont = self.new_label()
        self.bind(loop)
        self.loops.append({"break": [], "continue": cont})
        self.push_block()
        for i, name in enumerate(st.names):
            self.locals.append(Local(name, regs + 3 + i))
        self.compile_block(st.body)
        if st.names:
            del self.locals[len(self.locals) - len(st.names):]
        self.block_captures.pop()
        self.free_to(regs + 3 + nvars)
        self.bind(cont)
        back = len(self.code)
        self.emit_ad("FORGLOOP", regs, 0)
        self.emit_aux(len(st.names))
        self.patch_d(prep, back)
        self.patch_d(back, loop[0])
        self.finish_loop()

    def compile_funcdecl(self, st: FuncDecl):
        if isinstance(st.target, Name):
            loc = self.find_local(st.target.name)
            if loc is not None:
                # local function f: declare before compile for recursion
                self.compile_expr_into(st.func, loc.reg)
                if self.instrument:
                    self._emit_stack_set(loc.reg, loc.reg + 1)
                    self._emit_bind(loc.reg, st.target.name)
                return
        r = self.compile_expr(st.func)
        self.store_target(st.target, r)
        if self.instrument and isinstance(st.target, Name):
            self._emit_name(r, st.target.name)
        self.free_reg(r)

    def compile_return(self, st: Return):
        if not st.exprs:
            self._close_upvals()
            self.emit_abc("RETURN", 0, 1)
            return

        n = len(st.exprs)
        last_multret = isinstance(st.exprs[-1], (Call, Vararg))

        # A return with hundreds of values cannot also afford the helper slot
        # that instrumentation reserves; fall back to a plain return there.
        if self.instrument and 0 < n <= 200:
            # Route return values through __misery_return so
            # debug.setconstant/debug.setstack can override them.
            first = self.freereg
            self.alloc_reg()  # slot for __misery_return itself

            for i, e in enumerate(st.exprs):
                if i == n - 1 and last_multret:
                    self.free_to(first + 1 + i)
                    if isinstance(e, Call):
                        self.compile_call(e, nresults=-1)
                    else:
                        r = self.alloc_reg()
                        self.emit_abc("GETVARARGS", r, 0)
                else:
                    self.free_to(first + 1 + i)
                    r = self.alloc_reg()
                    self.compile_expr_into(e, r)

            self.emit_abc("GETGLOBAL", first, 0, 0)
            k = self.str_const("__misery_return")
            self.internal_consts.add(k)
            self.emit_aux(k)
            # a chunk can run with a custom environment that has no executor
            # helpers (setfenv/loadstring); fall back to a plain return then
            fallback = self.new_label()
            self.emit_jump("JUMPIFNOT", first, fallback)
            # B=0 forwards the multret tail, B=n+1 forwards fixed values
            self.emit_abc("CALL", first, 0 if last_multret else n + 1, 0)
            self._close_upvals()
            self.emit_abc("RETURN", first, 0)
            self.bind(fallback)
            self._close_upvals()
            self.emit_abc("RETURN", first + 1, 0 if last_multret else n + 1)
            self.free_to(first)
            return

        first = self.freereg
        for i, e in enumerate(st.exprs):
            if i == len(st.exprs) - 1 and last_multret:
                if isinstance(e, Call):
                    self.compile_call(e, nresults=-1)
                else:
                    r = self.alloc_reg()
                    self.emit_abc("GETVARARGS", r, 0)
            else:
                r = self.alloc_reg()
                self.compile_expr_into(e, r)
        b = 0 if last_multret else n + 1
        # An explicit return jumps over the block's CLOSEUPVALS, so captured
        # locals would keep pointing at this (soon dead) frame.  Close them
        # before leaving, exactly like the reference compiler does.
        self._close_upvals()
        self.emit_abc("RETURN", first, b)
        self.free_to(first)

    def _close_upvals(self):
        if any(self.block_captures):
            self.emit_abc("CLOSEUPVALS", 0)

    def emit_break(self):
        if not self.loops:
            raise CompileError("break outside loop")
        lab = self.new_label()
        self.emit_jump("JUMP", 0, lab)
        self.loops[-1]["break"].append(lab)

    def emit_continue(self):
        if not self.loops:
            raise CompileError("continue outside loop")
        lab = self.loops[-1].get("continue")
        if lab is None:
            raise CompileError("continue target unavailable")
        self.emit_jump("JUMP", 0, lab)

    def finish_loop(self):
        ctx = self.loops.pop()
        for lab in ctx["break"]:
            self.bind(lab)


_RAW_BYTE_BASE = 0xE000


def _encode_lua_string(value: str) -> bytes:
    """Encode a pool string the way Luau stores it.

    ``\\ddd``/``\\xNN`` escapes for bytes >= 0x80 are kept as private-use
    codepoints by the lexer so they can be written back as one raw byte;
    every other character is real UTF-8 text from the source.
    """
    out = bytearray()
    for ch in value:
        code = ord(ch)
        if _RAW_BYTE_BASE <= code <= _RAW_BYTE_BASE + 0xFF:
            out.append(code - _RAW_BYTE_BASE)
        else:
            try:
                out += ch.encode("utf-8")
            except UnicodeEncodeError:
                # `\u{D800}`-style escapes can produce lone surrogates; the
                # Luau VM stores strings as raw bytes, so keep the UTF-8 form.
                out += ch.encode("utf-8", "surrogatepass")
    return bytes(out)


class Compiler:
    def __init__(self):
        self.strings = StringPool()
        self.protos: List[FuncState] = []
        # When enabled, every closure that captures upvalues registers a
        # getter/setter pair with the runtime.  That is what lets the pure-Lua
        # `debug.getupvalue`/`setupvalue` shim see real upvalues without VM
        # internals.  init.lua itself is compiled with this off.
        self.instrument = False

    def add_proto(self, fs: FuncState) -> int:
        self.protos.append(fs)
        return len(self.protos) - 1

    # ---- serialization ----
    @staticmethod
    def _varint(v: int) -> bytes:
        if v < 0:
            raise CompileError("negative varint")
        out = bytearray()
        while True:
            b = v & 0x7F
            v >>= 7
            if v:
                out.append(b | 0x80)
            else:
                out.append(b)
                return bytes(out)

    def _write_proto(self, fs: FuncState) -> bytes:
        out = bytearray()
        out += bytes([min(fs.maxstack, 255), len(fs.params) & 0xFF,
                      len(fs.upvals) & 0xFF, 1 if fs.is_vararg else 0,
                      0x0A])  # LPF_NATIVE_COLD | LPF_INLINABLE (as the client compiler emits)
        out += self._varint(0)  # typesize
        out += self._varint(len(fs.code))
        for w in fs.code:
            out += struct.pack("<I", w & 0xFFFFFFFF)
        out += self._varint(len(fs.consts))
        for c in fs.consts:
            if c.kind == C_NIL:
                out.append(C_NIL)
            elif c.kind == C_BOOL:
                out.append(C_BOOL); out.append(1 if c.value else 0)
            elif c.kind == C_NUM:
                out.append(C_NUM); out += struct.pack("<d", float(c.value))
            elif c.kind == C_STR:
                out.append(C_STR); out += self._varint(self.strings.ids[c.value])
            elif c.kind == C_CLOSURE:
                out.append(C_CLOSURE); out += self._varint(int(c.value))
            else:
                raise CompileError(f"cannot serialize constant kind {c.kind}")
        out += self._varint(len(fs.children))
        for fid in fs.children:
            out += self._varint(fid)
        out += self._varint(max(1, fs.linedefined))
        out += self._varint(0)  # debugname (none)
        lines = []
        for index in range(len(fs.code)):
            line = fs.lines[index] if index < len(fs.lines) else fs.current_line
            lines.append(max(1, int(line)))
        if lines:
            out.append(1)               # has line info
            out += self._lineinfo_bytes(lines)
        else:
            out.append(0)               # no line info
        out.append(1)           # debuginfo present (location/upvalue names follow)
        out += self._varint(0)  # sizelocvars
        out += self._varint(0)  # sizeupvalues
        out += self._varint(0)  # feedback vector size
        out += self._varint(0)  # inlinable cost (flags & LPF_INLINABLE)
        return bytes(out)

    @staticmethod
    def _log2(v: int) -> int:
        r = 0
        while v >= (2 << r):
            r += 1
        return r

    def _lineinfo_bytes(self, lines) -> bytes:
        """Serialize Luau line info exactly like BytecodeBuilder::writeLineInfo."""
        n = len(lines)
        span = 1 << 24
        offset = 0
        while offset < n:
            lo = hi = lines[offset]
            nxt = offset
            while nxt < n and nxt < offset + span:
                if lines[nxt] < lo:
                    lo = lines[nxt]
                if lines[nxt] > hi:
                    hi = lines[nxt]
                if hi - lo > 255:
                    break
                nxt += 1
            if nxt < n and (nxt - offset) < span:
                span = 1 << self._log2(nxt - offset)
            offset += span

        baseline = []
        offset = 0
        while offset < n:
            lo = lines[offset]
            nxt = offset
            while nxt < n and nxt < offset + span:
                if lines[nxt] < lo:
                    lo = lines[nxt]
                nxt += 1
            baseline.append(lo)
            offset += span

        logspan = self._log2(span)
        out = bytearray()
        out.append(logspan & 0xFF)
        last_offset = 0
        for i in range(n):
            delta = (lines[i] - baseline[i >> logspan]) & 0xFF
            out.append((delta - last_offset) & 0xFF)
            last_offset = delta
        last_line = 0
        for base in baseline:
            out += struct.pack("<i", base - last_line)
            last_line = base
        return bytes(out)

    def serialize(self, main_id: int) -> bytes:
        out = bytearray()
        out += bytes([14, 3])
        out += self._varint(len(self.strings.items))
        for s in self.strings.items:
            b = _encode_lua_string(s)
            out += self._varint(len(b))
            out += b
        out.append(0)  # userdata remapping terminator
        out += self._varint(len(self.protos))
        for fs in self.protos:
            pb = self._write_proto(fs)
            out += self._varint(len(pb))
            out += pb
        out += self._varint(main_id)
        return bytes(out)


def _class_helper_statements():
    """Runtime `class` table used by scripts that declare classes."""
    is_table = lambda node: Call(Name("type"), [node])
    isinstance_body = Block([
        If([(Binary(
            "or",
            Binary("~=", is_table(Name("obj")), String("table")),
            Binary("~=", is_table(Name("cls")), String("table")),
        ), Block([Return([Bool(False)])]))], None),
        LocalDecl(
            ["c"],
            [Call(Name("rawget"), [Name("obj"), String("__misery_class")])],
        ),
        While(Name("c"), Block([
            If([(Binary("==", Name("c"), Name("cls")),
                 Block([Return([Bool(True)])]))], None),
            Assign(
                [Name("c")],
                [Call(Name("rawget"), [Name("c"), String("__base")])],
            ),
        ])),
        Return([Bool(False)]),
    ])
    classof_body = Block([
        If([(Binary("~=", is_table(Name("obj")), String("table")),
             Block([Return([Nil()])]))], None),
        Return([Call(Name("rawget"),
                     [Name("obj"), String("__misery_class")])]),
    ])
    name_body = Block([
        Return([Call(Name("rawget"), [Name("cls"), String("__name")])]),
    ])
    return [
        LocalDecl(["class"], [Binary("or", Name("class"), Table([]))]),
        Assign([Index(Name("class"), String("isinstance"))],
               [Function(["obj", "cls"], False, isinstance_body)]),
        Assign([Index(Name("class"), String("classof"))],
               [Function(["obj"], False, classof_body)]),
        Assign([Index(Name("class"), String("name"))],
               [Function(["cls"], False, name_body)]),
    ]


def compile_source(source: str, instrument: bool = False,
                   optimize: bool = True) -> bytes:
    """Compile a Luau chunk (which may use varargs) to a v14 bytecode blob.

    This is the only compiler path: misery is pure Python end to end.

    ``instrument`` registers closure upvalues with the Lua runtime so the
    debug library shim can introspect them; it is enabled for user scripts and
    disabled for the executor's own init chunk.
    """
    parser = Parser(source)
    block = parser.parse()
    if parser.uses_class:
        block.stmts[0:0] = _class_helper_statements()
    if optimize:
        try:
            from .optimizer import optimize_block
            block = optimize_block(block)
        except Exception:
            # Optimization must never make a previously-compilable script fail.
            pass
    comp = Compiler()
    comp.instrument = instrument
    main = FuncState(comp, None, [], True)
    # The top-level chunk is the module wrapper (`return function(...) ... end`)
    # and runs in the core module environment, which does not have the debug
    # helpers.  Only functions defined inside the user source are instrumented.
    main.instrument = False
    main.compile_block(block, top_level=True)
    if not main.code or FuncState._decoded_op(main.code[-1]) != OP["RETURN"]:
        main.emit_abc("RETURN", 0, 1)
    main.resolve_pending()
    if main.is_vararg:
        # PREPVARARGS must be first. inserting one word shifts every instruction
        # and every relative jump target by the same amount, so offsets are
        # unchanged.
        main.code.insert(0, (OP["PREPVARARGS"] * OPCODE_SCALE & 0xFF))
        main.lines.insert(0, main.linedefined)
    main.maxstack = max(main.maxstack, 2)
    mid = comp.add_proto(main)
    return comp.serialize(mid)


# historical name kept so existing tooling keeps working
compile_source_python = compile_source


def compile_function_source(source: str) -> bytes:
    """Compile `source` as the body of a vararg function and return a chunk
    that evaluates to that function (what the misery module bridge expects)."""
    wrapped = "return function(...)\n" + source + "\nend"
    return compile_source(wrapped)
