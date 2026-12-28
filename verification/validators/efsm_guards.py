"""Gramática decidible de guardas EFSM y construcción de dominios finitos."""

from __future__ import annotations

import re
from typing import Any


class EfsmError(ValueError):
    """Error lanzado al detectar una violación de invariantes EFSM."""


_TOKEN_RE = re.compile(
    r"\s*(?:"
    r"(?P<lpar>\()|(?P<rpar>\))|"
    r"(?P<and>\bAND\b)|(?P<or>\bOR\b)|(?P<not>\bNOT\b)|"
    r"(?P<cmp><=|>=|=|<|>)|"
    r"(?P<str>'[^']*'|\"[^\"]*\")|(?P<num>-?\d+(?:\.\d+)?)|(?P<bool>\btrue\b|\bfalse\b)|"
    r"(?P<ident>[A-Za-z_][A-Za-z0-9_.]*)"
    r")"
)


def tokenize_guard(expr: str) -> list[tuple[str, str]]:
    tokens: list[tuple[str, str]] = []
    pos = 0
    while pos < len(expr):
        match = _TOKEN_RE.match(expr, pos)
        if not match or match.lastgroup is None:
            raise EfsmError(f"Token no reconocido en guarda en posición {pos}: {expr[pos:]!r}")
        kind = match.lastgroup
        tokens.append((kind, match.group(kind)))
        pos = match.end()
    if not tokens:
        raise EfsmError("Expresión de guarda vacía")
    return tokens


class _GuardParser:
    def __init__(self, tokens: list[tuple[str, str]]) -> None:
        self.tokens = tokens
        self.pos = 0

    def _peek(self) -> tuple[str, str] | None:
        return self.tokens[self.pos] if self.pos < len(self.tokens) else None

    def _consume(self, expected: tuple[str, ...] | None = None) -> tuple[str, str]:
        tok = self._peek()
        if tok is None:
            raise EfsmError("Fin inesperado en expresión de guarda")
        if expected and tok[0] not in expected:
            raise EfsmError(f"Se esperaba {expected}, se encontró {tok[0]!r}")
        self.pos += 1
        return tok

    def parse(self) -> tuple[Any, ...]:
        node = self._or()
        if self.pos != len(self.tokens):
            raise EfsmError(f"Tokens sobrantes en guarda: {self.tokens[self.pos :]}")
        return node

    def _or(self) -> tuple[Any, ...]:
        node = self._and()
        while (tok := self._peek()) and tok[0] == "or":
            self._consume(("or",))
            node = ("or", node, self._and())
        return node

    def _and(self) -> tuple[Any, ...]:
        node = self._not()
        while (tok := self._peek()) and tok[0] == "and":
            self._consume(("and",))
            node = ("and", node, self._not())
        return node

    def _not(self) -> tuple[Any, ...]:
        if (tok := self._peek()) and tok[0] == "not":
            self._consume(("not",))
            return ("not", self._not())
        return self._cmp()

    def _cmp(self) -> tuple[Any, ...]:
        left = self._atom()
        if (tok := self._peek()) and tok[0] == "cmp":
            op = self._consume(("cmp",))[1]
            right = self._atom()
            valid = (left[0] == "var" and right[0] == "lit") or (
                left[0] == "lit" and right[0] == "var"
            )
            if not valid:
                raise EfsmError(f"Comparación no lineal o inválida en guarda: {left} {op} {right}")
            return ("cmp", op, left, right)
        return left

    def _atom(self) -> tuple[Any, ...]:
        tok = self._peek()
        if tok is None:
            raise EfsmError("Expresión de guarda incompleta")
        kind, val = tok
        if kind == "lpar":
            self._consume(("lpar",))
            node = self._or()
            self._consume(("rpar",))
            return node
        self._consume()
        if kind == "str":
            return ("lit", val[1:-1])
        if kind == "num":
            return ("lit", float(val) if "." in val else int(val))
        if kind == "bool":
            return ("lit", val == "true")
        if kind == "ident":
            return ("var", val)
        raise EfsmError(f"Token inesperado en guarda: {tok!r}")


def parse_guard(expr: str) -> tuple[Any, ...]:
    """Parsea una expresión de guarda dentro de la gramática decidible."""
    return _GuardParser(tokenize_guard(expr)).parse()


def eval_guard(node: tuple[Any, ...], env: dict[str, Any]) -> bool:
    kind = node[0]
    if kind == "lit":
        return bool(node[1])
    if kind == "var":
        if node[1] not in env:
            raise EfsmError(f"Variable no declarada en guarda: {node[1]!r}")
        return bool(env[node[1]])
    if kind == "not":
        return not eval_guard(node[1], env)
    if kind == "and":
        return eval_guard(node[1], env) and eval_guard(node[2], env)
    if kind == "or":
        return eval_guard(node[1], env) or eval_guard(node[2], env)
    if kind == "cmp":
        _, op, left, right = node
        a = env[left[1]] if left[0] == "var" else left[1]
        b = env[right[1]] if right[0] == "var" else right[1]
        if op == "=":
            return bool(a == b)
        if op == "<":
            return bool(a < b)
        if op == "<=":
            return bool(a <= b)
        if op == ">":
            return bool(a > b)
        if op == ">=":
            return bool(a >= b)
    raise EfsmError(f"Nodo AST desconocido: {node!r}")


def collect_vars(node: tuple[Any, ...], vars_out: set[str], consts: dict[str, set[Any]]) -> None:
    kind = node[0]
    if kind == "var":
        vars_out.add(node[1])
    elif kind == "cmp":
        _, _, left, right = node
        collect_vars(left, vars_out, consts)
        collect_vars(right, vars_out, consts)
        if left[0] == "var" and right[0] == "lit":
            consts.setdefault(left[1], set()).add(right[1])
        elif right[0] == "var" and left[0] == "lit":
            consts.setdefault(right[1], set()).add(left[1])
    elif kind in ("and", "or"):
        collect_vars(node[1], vars_out, consts)
        collect_vars(node[2], vars_out, consts)
    elif kind == "not":
        collect_vars(node[1], vars_out, consts)


def _domain_values(var: str, spec: dict[str, Any], consts: set[Any]) -> list[Any]:
    dtype = spec.get("type")
    if dtype == "boolean":
        return [False, True]
    if dtype == "enum":
        values = spec.get("values")
        if not isinstance(values, list) or not values:
            raise EfsmError(f"Dominio enum de '{var}' requiere 'values' no vacío")
        return list(values)
    if dtype == "integer":
        lo, hi = spec.get("min"), spec.get("max")
        if (
            isinstance(lo, bool)
            or isinstance(hi, bool)
            or not isinstance(lo, int)
            or not isinstance(hi, int)
        ):
            raise EfsmError(f"Dominio integer de '{var}' requiere 'min' y 'max' enteros")
        if lo > hi:
            raise EfsmError(f"Dominio integer de '{var}' inválido: min={lo} > max={hi}")
        if hi - lo <= 32:
            return list(range(lo, hi + 1))
        pts = {lo, hi}
        for c in consts:
            if isinstance(c, int) and not isinstance(c, bool):
                for p in (c - 1, c, c + 1):
                    if lo <= p <= hi:
                        pts.add(p)
        return sorted(pts)
    raise EfsmError(f"Tipo de dominio inválido para '{var}': {dtype!r}")


def build_domains(
    machine_name: str,
    machine: dict[str, Any],
    guard_vars: set[str],
    consts: dict[str, set[Any]],
) -> tuple[dict[str, list[Any]], list[list[str]]]:
    initial_values = machine.get("initial_values")
    if not isinstance(initial_values, dict):
        raise EfsmError(f"{machine_name}: falta mapeo 'initial_values'")
    raw_domains = machine.get("domains") or {}
    if not isinstance(raw_domains, dict):
        raise EfsmError(f"{machine_name}: 'domains' debe ser un mapeo")
    axioms = machine.get("mutex_axioms") or []
    if not isinstance(axioms, list) or not all(
        isinstance(group, list) and all(isinstance(p, str) and p.strip() for p in group)
        for group in axioms
    ):
        raise EfsmError(f"{machine_name}: 'mutex_axioms' debe ser lista de listas de predicados")
    axiom_preds = {p for group in axioms for p in group}

    domains: dict[str, list[Any]] = {}
    for var in sorted(guard_vars):
        if var in raw_domains:
            domains[var] = _domain_values(var, raw_domains[var], consts.get(var, set()))
        elif (var in initial_values and isinstance(initial_values[var], bool)) or (
            var in axiom_preds
        ):
            domains[var] = [False, True]
        else:
            raise EfsmError(
                f"{machine_name}: variable de guarda '{var}' no declarada en "
                "'domains', 'initial_values' (bool) ni 'mutex_axioms'"
            )
    for var, init_val in initial_values.items():
        if var in raw_domains:
            spec = raw_domains[var]
            dtype = spec.get("type")
            if dtype == "boolean" and not isinstance(init_val, bool):
                raise EfsmError(f"{machine_name}: initial_values['{var}'] debe ser booleano")
            if dtype == "enum" and init_val not in spec.get("values", []):
                raise EfsmError(f"{machine_name}: initial_values['{var}'] fuera de enum")
            if dtype == "integer" and (
                isinstance(init_val, bool)
                or not isinstance(init_val, int)
                or not (spec["min"] <= init_val <= spec["max"])
            ):
                raise EfsmError(f"{machine_name}: initial_values['{var}'] fuera de rango")
    return domains, axioms
