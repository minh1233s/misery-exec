"""AST optimiser for the pure-Python Luau compiler.

The optimiser is deliberately conservative: every rewrite preserves Luau's
runtime semantics (including short-circuiting and multiple-return rules).
It performs four passes in one traversal:

* constant folding for literal arithmetic/comparisons/logical operators
* algebraic simplification of literal expressions
* dead-branch removal for `if`/`while` with literal conditions
* dead-code removal after `return`/`break`/`continue`
* local constant propagation for locals that are never reassigned

It is optional (`compile_source(..., optimize=False)`) and failures are
swallowed by the compiler, so optimisation can never break a script.
"""

from __future__ import annotations

import dataclasses
import math
from typing import Optional

from . import luau_compiler as lc


_LITERALS = (lc.Number, lc.String, lc.Bool, lc.Nil)


def _is_literal(node) -> bool:
    return isinstance(node, _LITERALS)


def _truthy(node) -> Optional[bool]:
    """Return Lua truthiness for a literal node, or None if unknown."""
    if isinstance(node, lc.Nil):
        return False
    if isinstance(node, lc.Bool):
        return bool(node.value)
    return True


def _single(node):
    """Force one value where an expression could otherwise be multi-return."""
    if isinstance(node, (lc.Call, lc.Vararg)):
        return lc.Paren(node)
    return node


def _same_literal(a, b) -> bool:
    if isinstance(a, lc.Nil) and isinstance(b, lc.Nil):
        return True
    if isinstance(a, lc.Bool) and isinstance(b, lc.Bool):
        return a.value == b.value
    if isinstance(a, lc.Number) and isinstance(b, lc.Number):
        return a.value == b.value
    if isinstance(a, lc.String) and isinstance(b, lc.String):
        return a.value == b.value
    return False


class _Optimizer:
    def __init__(self):
        self.stats = {"folded": 0, "dead": 0, "substituted": 0}

    # -- names -----------------------------------------------------------
    def _assigned_names(self, block) -> set:
        names = set()

        def walk(value):
            if isinstance(value, lc.Node):
                if isinstance(value, lc.Assign):
                    for target in value.targets:
                        if isinstance(target, lc.Name):
                            names.add(target.name)
                elif isinstance(value, lc.FuncDecl):
                    if isinstance(value.target, lc.Name):
                        names.add(value.target.name)
                for field in dataclasses.fields(value):
                    walk(getattr(value, field.name))
            elif isinstance(value, (list, tuple)):
                for item in value:
                    walk(item)

        walk(block)
        return names

    # -- expressions -----------------------------------------------------
    def expr(self, node, env=None):
        env = env or {}
        if isinstance(node, lc.Name):
            if node.name in env:
                self.stats["substituted"] += 1
                return env[node.name]
            return node
        if isinstance(node, lc.Paren):
            inner = self.expr(node.expr, env)
            if _is_literal(inner):
                return inner
            return lc.Paren(inner)
        if isinstance(node, lc.Unary):
            inner = self.expr(node.expr, env)
            return self._unary(node.op, inner)
        if isinstance(node, lc.Binary):
            left = self.expr(node.left, env)
            right = self.expr(node.right, env)
            return self._binary(node.op, left, right)
        if isinstance(node, lc.IfLocalExpr):
            branches = []
            orelse = self.expr(node.orelse, env) if node.orelse is not None else None
            for name, cond, value in node.branches:
                c = self.expr(cond, env)
                v = self.expr(value, env)
                if name is None:
                    truth = _truthy(c) if _is_literal(c) else None
                    if truth is True:
                        return _single(v)
                    if truth is False:
                        continue
                branches.append((name, c, v))
            if not branches:
                return _single(orelse) if orelse is not None else lc.Nil()
            return lc.IfLocalExpr(branches, orelse)
        if isinstance(node, lc.IfExpr):
            branches = []
            orelse = self.expr(node.orelse, env) if node.orelse is not None else None
            for cond, value in node.branches:
                c = self.expr(cond, env)
                v = self.expr(value, env)
                truth = _truthy(c) if _is_literal(c) else None
                if truth is True:
                    return _single(v)
                if truth is False:
                    continue
                branches.append((c, v))
            if not branches:
                return _single(orelse) if orelse is not None else lc.Nil()
            return lc.IfExpr(branches, orelse)
        if isinstance(node, lc.Index):
            return lc.Index(self.expr(node.obj, env), self.expr(node.key, env))
        if isinstance(node, lc.Call):
            return lc.Call(
                self.expr(node.func, env),
                [self.expr(arg, env) for arg in node.args],
                node.method,
            )
        if isinstance(node, lc.Table):
            fields = []
            for key, value in node.fields:
                fields.append((
                    self.expr(key, env) if key is not None else None,
                    self.expr(value, env),
                ))
            return lc.Table(fields)
        if isinstance(node, lc.Function):
            # Do not leak outer constants into a closure's scope.
            return lc.Function(node.params, node.is_vararg, self.block(node.body))
        return node

    def _unary(self, op, value):
        if isinstance(value, lc.Number):
            if op == "-":
                self.stats["folded"] += 1
                return lc.Number(-value.value)
        if isinstance(value, lc.Bool):
            if op == "not":
                self.stats["folded"] += 1
                return lc.Bool(not value.value)
        if isinstance(value, lc.Nil) and op == "not":
            self.stats["folded"] += 1
            return lc.Bool(True)
        return lc.Unary(op, value)

    def _binary(self, op, left, right):
        if op in ("and", "or"):
            if _is_literal(left):
                truth = _truthy(left)
                if op == "and":
                    if not truth:
                        self.stats["folded"] += 1
                        return left
                    self.stats["folded"] += 1
                    return _single(right)
                if truth:
                    self.stats["folded"] += 1
                    return left
                self.stats["folded"] += 1
                return _single(right)
            return lc.Binary(op, left, right)

        if op in ("==", "~="):
            if _is_literal(left) and _is_literal(right):
                equal = _same_literal(left, right)
                self.stats["folded"] += 1
                return lc.Bool(equal if op == "==" else not equal)
            return lc.Binary(op, left, right)

        if op in ("<", "<=", ">", ">="):
            if isinstance(left, lc.Number) and isinstance(right, lc.Number):
                a, b = left.value, right.value
            elif isinstance(left, lc.String) and isinstance(right, lc.String):
                a, b = left.value, right.value
            else:
                return lc.Binary(op, left, right)
            result = {
                "<": a < b, "<=": a <= b, ">": a > b, ">=": a >= b,
            }[op]
            self.stats["folded"] += 1
            return lc.Bool(result)

        if op == "..":
            if isinstance(left, lc.String) and isinstance(right, lc.String):
                self.stats["folded"] += 1
                return lc.String(left.value + right.value)
            return lc.Binary(op, left, right)

        if op in ("+", "-", "*", "/", "//", "%", "^"):
            if isinstance(left, lc.Number) and isinstance(right, lc.Number):
                a, b = float(left.value), float(right.value)
                try:
                    if op == "+":
                        result = a + b
                    elif op == "-":
                        result = a - b
                    elif op == "*":
                        result = a * b
                    elif op == "/":
                        if b == 0.0:
                            result = math.copysign(math.inf, a) if a else math.nan
                        else:
                            result = a / b
                    elif op == "//":
                        if b == 0.0:
                            result = math.copysign(math.inf, a) if a else math.nan
                        else:
                            result = math.floor(a / b)
                    elif op == "%":
                        if b == 0.0:
                            result = math.nan
                        else:
                            result = a - math.floor(a / b) * b
                    else:
                        result = a ** b
                except (OverflowError, ValueError):
                    return lc.Binary(op, left, right)
                if isinstance(result, complex):
                    return lc.Binary(op, left, right)
                self.stats["folded"] += 1
                return lc.Number(result)
            return lc.Binary(op, left, right)

        return lc.Binary(op, left, right)

    # -- statements ------------------------------------------------------
    def block(self, block, env=None):
        env = dict(env or {})
        assigned = self._assigned_names(block)
        out = []
        terminated = False
        for stmt in block.stmts:
            if terminated:
                self.stats["dead"] += 1
                continue
            if isinstance(stmt, lc.LocalDecl):
                exprs = [self.expr(e, env) for e in stmt.exprs]
                for name in stmt.names:
                    env.pop(name, None)
                if (len(stmt.names) == 1 and len(exprs) == 1
                        and stmt.names[0] not in assigned
                        and _is_literal(exprs[0])):
                    env[stmt.names[0]] = exprs[0]
                stmt = lc.LocalDecl(stmt.names, exprs)
                out.append(stmt)
                continue

            stmt = self.stmt(stmt, env)
            if stmt is None:
                continue
            if isinstance(stmt, (lc.Return, lc.Break, lc.Continue)):
                terminated = True
            out.append(stmt)
        return lc.Block(out)

    def stmt(self, stmt, env):
        if isinstance(stmt, lc.Assign):
            targets = [self.expr(t, env) for t in stmt.targets]
            exprs = [self.expr(e, env) for e in stmt.exprs]
            for target in stmt.targets:
                if isinstance(target, lc.Name):
                    env.pop(target.name, None)
            return lc.Assign(targets, exprs)

        if isinstance(stmt, lc.CallStmt):
            return lc.CallStmt(self.expr(stmt.call, env))

        if isinstance(stmt, lc.Do):
            return lc.Do(self.block(stmt.body, env))

        if isinstance(stmt, lc.If):
            branches = []
            for cond, body in stmt.branches:
                c = self.expr(cond, env)
                truth = _truthy(c) if _is_literal(c) else None
                if truth is True:
                    self.stats["dead"] += 1
                    return lc.Do(self.block(body, env))
                if truth is False:
                    self.stats["dead"] += 1
                    continue
                branches.append((c, self.block(body, env)))
            orelse = self.block(stmt.orelse, env) if stmt.orelse is not None else None
            if not branches:
                return lc.Do(orelse) if orelse is not None else None
            return lc.If(branches, orelse)

        if isinstance(stmt, lc.IfLocal):
            branches = []
            for name, cond, body in stmt.branches:
                c = self.expr(cond, env)
                truth = _truthy(c) if _is_literal(c) else None
                if truth is True and name is not None:
                    inner = self.block(body, env)
                    return lc.Do(lc.Block(
                        [lc.LocalDecl([name], [c])] + inner.stmts
                    ))
                if truth is True:
                    return lc.Do(self.block(body, env))
                if truth is False:
                    self.stats["dead"] += 1
                    continue
                inner_env = dict(env)
                if name is not None:
                    inner_env.pop(name, None)
                branches.append((name, c, self.block(body, inner_env)))
            orelse = self.block(stmt.orelse, env) if stmt.orelse is not None else None
            if not branches:
                return lc.Do(orelse) if orelse is not None else None
            return lc.IfLocal(branches, orelse)

        if isinstance(stmt, lc.While):
            c = self.expr(stmt.cond, env)
            truth = _truthy(c) if _is_literal(c) else None
            if truth is False:
                self.stats["dead"] += 1
                return None
            return lc.While(c, self.block(stmt.body, env))

        if isinstance(stmt, lc.WhileLocal):
            c = self.expr(stmt.cond, env)
            truth = _truthy(c) if _is_literal(c) else None
            if truth is False:
                self.stats["dead"] += 1
                return None
            inner_env = dict(env)
            inner_env.pop(stmt.name, None)
            return lc.WhileLocal(stmt.name, c, self.block(stmt.body, inner_env))

        if isinstance(stmt, lc.Repeat):
            return lc.Repeat(self.block(stmt.body, env),
                             self.expr(stmt.cond, env))

        if isinstance(stmt, lc.NumFor):
            inner_env = dict(env)
            inner_env.pop(stmt.var, None)
            return lc.NumFor(
                stmt.var,
                self.expr(stmt.start, env),
                self.expr(stmt.stop, env),
                self.expr(stmt.step, env) if stmt.step is not None else None,
                self.block(stmt.body, inner_env),
            )

        if isinstance(stmt, lc.GenFor):
            inner_env = dict(env)
            for name in stmt.names:
                inner_env.pop(name, None)
            return lc.GenFor(
                stmt.names,
                [self.expr(e, env) for e in stmt.exprs],
                self.block(stmt.body, inner_env),
            )

        if isinstance(stmt, lc.FuncDecl):
            return lc.FuncDecl(
                self.expr(stmt.target, env),
                self.expr(stmt.func, env),
            )

        if isinstance(stmt, lc.Return):
            return lc.Return([self.expr(e, env) for e in stmt.exprs])

        if isinstance(stmt, lc.ClassDecl):
            members = []
            for member in stmt.members:
                if isinstance(member, lc.ClassField):
                    member = lc.ClassField(
                        member.name, member.access, member.static,
                        member.readonly,
                        self.expr(member.default, env)
                        if member.default is not None else None,
                    )
                elif isinstance(member, lc.ClassMethod):
                    member = lc.ClassMethod(
                        member.name, self.expr(member.func, env),
                        member.access, member.static,
                    )
                elif isinstance(member, lc.ClassDecl):
                    member = self.stmt(member, env)
                members.append(member)
            return lc.ClassDecl(
                stmt.name, stmt.base, members,
                stmt.is_local, stmt.is_export, stmt.is_open,
            )

        return stmt


def optimize_block(block, stats: Optional[dict] = None):
    """Return an optimised copy of ``block``.

    ``stats`` (if provided) is updated with the number of folded expressions,
    removed dead statements, and propagated constants.
    """
    opt = _Optimizer()
    result = opt.block(block)
    if stats is not None:
        stats.update(opt.stats)
    return result


__all__ = ["optimize_block"]
