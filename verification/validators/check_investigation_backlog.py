"""Validador estricto del backlog inicial de investigaciones (INV-01 a INV-16)."""

from __future__ import annotations

import re
import sys
from pathlib import Path

from ruamel.yaml import YAML


class InvestigationBacklogError(ValueError):
    """Error de validación del backlog de investigaciones pendientes."""


_INV_ID_RE = re.compile(r"^INV-(0[1-9]|1[0-6])$")
_RULE_ID_RE = re.compile(r"^REG-[A-Z0-9]+-[A-Z0-9-]+$")
_DEC_ID_RE = re.compile(r"^DEC-[0-9]{2,4}$")
_LINES_RE = re.compile(r"^([1-9][0-9]*)(?:-([1-9][0-9]*))?$")
_EXPECTED_INV_IDS = [f"INV-{n:02d}" for n in range(1, 17)]
_ROOT_KEYS = {"schema_version", "repository", "tickets"}
_TICKET_KEYS = {
    "ticket_id",
    "title",
    "evidence_status",
    "severity",
    "auto_patch_authorized",
    "baseline_observation",
    "reproducible_evidence",
    "normative_refs",
    "linked_decision_ids",
    "required_verification",
}
_EVIDENCE_KEYS = {"file", "lines", "detail"}
_EVIDENCE_STATUSES = {"OBSERVED", "HYPOTHESIS"}


def _fail(message: str) -> None:
    raise InvestigationBacklogError(message)


def load_yaml_strict(path: Path) -> object:
    """Carga YAML 1.2 en modo seguro rechazando claves duplicadas."""
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise InvestigationBacklogError(f"no se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        return yaml.load(text)
    except Exception as exc:
        raise InvestigationBacklogError(f"YAML inválido en {path}: {exc}") from exc


def _check_unique_refs(
    items: object, pattern: re.Pattern[str], known_ids: set[str], ctx: str, label: str
) -> None:
    if not isinstance(items, list):
        _fail(f"{ctx}: {label}[] debe ser una lista")
    seen: set[str] = set()
    for item in items:
        if not isinstance(item, str) or not pattern.fullmatch(item):
            _fail(f"{ctx}: {label} con formato inválido ({item!r})")
        if item in seen or item not in known_ids:
            _fail(f"{ctx}: {label} duplicado o desconocido ({item!r})")
        seen.add(item)


def _check_evidence_entry(
    entry: object, ctx: str, repo_root: Path, line_cache: dict[Path, int]
) -> None:
    if not isinstance(entry, dict) or set(entry.keys()) != _EVIDENCE_KEYS:
        _fail(f"{ctx}: reproducible_evidence requiere file, lines y detail")
    for field in ("file", "lines", "detail"):
        val = entry.get(field)
        if not isinstance(val, str) or not val.strip():
            _fail(f"{ctx}: reproducible_evidence.{field} vacío")
    match = _LINES_RE.fullmatch(entry["lines"])
    if not match:
        _fail(f"{ctx}: rango de líneas inválido ({entry['lines']!r})")
    start_line = int(match.group(1))
    end_line = int(match.group(2)) if match.group(2) else start_line
    if end_line < start_line:
        _fail(f"{ctx}: rango de líneas invertido ({entry['lines']!r})")
    evidence_path = Path(entry["file"])
    if evidence_path.is_absolute() or ".." in evidence_path.parts:
        _fail(f"{ctx}: ruta fuera del repositorio ({entry['file']!r})")
    root = repo_root.resolve()
    resolved = (root / evidence_path).resolve()
    try:
        resolved.relative_to(root)
    except ValueError:
        _fail(f"{ctx}: ruta fuera del repositorio ({entry['file']!r})")
    if not resolved.is_file():
        _fail(f"{ctx}: archivo inexistente ({entry['file']!r})")
    if resolved not in line_cache:
        try:
            line_cache[resolved] = len(resolved.read_text(encoding="utf-8").splitlines())
        except (OSError, UnicodeDecodeError) as exc:
            _fail(f"{ctx}: no se puede leer evidencia {entry['file']!r}: {exc}")
    if end_line > line_cache[resolved]:
        _fail(f"{ctx}: líneas {entry['lines']} exceden {entry['file']} ({line_cache[resolved]})")


def validate_investigation_backlog(
    data: object,
    *,
    known_rule_ids: set[str],
    known_decision_ids: set[str],
    repo_root: Path,
) -> int:
    """Valida los 16 tickets INV-01..INV-16 en PENDING_CALIBRATION."""
    if not isinstance(data, dict) or set(data.keys()) != _ROOT_KEYS:
        _fail("raíz inválida: solo schema_version, repository y tickets")
    if data["schema_version"] != "1.0" or data["repository"] != "sigma-system-specs":
        _fail('schema_version debe ser "1.0" y repository "sigma-system-specs"')
    tickets = data["tickets"]
    if not isinstance(tickets, list) or len(tickets) != 16:
        _fail("tickets[] debe contener exactamente 16 entradas (INV-01 a INV-16)")
    ticket_ids = [t.get("ticket_id") if isinstance(t, dict) else None for t in tickets]
    if any(not isinstance(tid, str) or not _INV_ID_RE.fullmatch(tid) for tid in ticket_ids):
        _fail("tickets[]: ticket_id con formato inválido")
    if ticket_ids != _EXPECTED_INV_IDS:
        _fail("tickets[] debe listar INV-01 a INV-16 en orden exacto sin duplicados ni huecos")
    line_cache: dict[Path, int] = {}
    for ticket in tickets:
        ctx = f"ticket {ticket['ticket_id']}"
        if set(ticket.keys()) != _TICKET_KEYS:
            _fail(f"{ctx}: claves faltantes o no permitidas")
        if (
            not isinstance(ticket["evidence_status"], str)
            or ticket["evidence_status"] not in _EVIDENCE_STATUSES
        ):
            _fail(f"{ctx}: evidence_status inválido ({ticket['evidence_status']!r})")
        if (
            ticket["severity"] != "PENDING_CALIBRATION"
            or ticket["auto_patch_authorized"] is not False
        ):
            _fail(f"{ctx}: exige severity=PENDING_CALIBRATION y auto_patch_authorized=false")
        for field in ("title", "baseline_observation", "required_verification"):
            if not isinstance(ticket[field], str) or not ticket[field].strip():
                _fail(f"{ctx}: {field} vacío")
        evidence = ticket["reproducible_evidence"]
        if not isinstance(evidence, list) or not evidence:
            _fail(f"{ctx}: reproducible_evidence[] vacío")
        for entry in evidence:
            _check_evidence_entry(entry, ctx, repo_root, line_cache)
        _check_unique_refs(
            ticket["normative_refs"], _RULE_ID_RE, known_rule_ids, ctx, "normative_ref"
        )
        _check_unique_refs(
            ticket["linked_decision_ids"], _DEC_ID_RE, known_decision_ids, ctx, "linked_decision_id"
        )
    return len(tickets)


def _extract_valid_ids(items: list[object], key: str, pattern: re.Pattern[str]) -> set[str]:
    return {
        item[key]
        for item in items
        if isinstance(item, dict)
        and isinstance(item.get(key), str)
        and pattern.fullmatch(item[key])
    }


def run_backlog_checks(repo_root: Path, *, require_file: bool = False) -> dict[str, int]:
    """Ejecuta la validación integral del backlog contra catálogo y decisiones."""
    catalog = load_yaml_strict(repo_root / "docs" / "normativa" / "rule-catalog.yaml")
    decisions = load_yaml_strict(repo_root / "docs" / "normativa" / "institutional-decisions.yaml")
    if not isinstance(catalog, dict) or not isinstance(catalog.get("rules"), list):
        _fail("rule-catalog.yaml debe declarar rules[]")
    if not isinstance(decisions, dict) or not isinstance(decisions.get("decisions"), list):
        _fail("institutional-decisions.yaml debe declarar decisions[]")
    known_rules = _extract_valid_ids(catalog["rules"], "rule_id", _RULE_ID_RE)
    known_decs = _extract_valid_ids(decisions["decisions"], "decision_id", _DEC_ID_RE)
    if not known_rules or not known_decs:
        _fail("rule-catalog.yaml e institutional-decisions.yaml deben declarar IDs válidos")
    backlog_path = repo_root / "audit" / "investigation-backlog.yaml"
    if not backlog_path.is_file():
        if require_file:
            _fail(f"archivo requerido ausente: {backlog_path}")
        return {"tickets": 0}
    count = validate_investigation_backlog(
        load_yaml_strict(backlog_path),
        known_rule_ids=known_rules,
        known_decision_ids=known_decs,
        repo_root=repo_root,
    )
    return {"tickets": count}


if __name__ == "__main__":
    require_file = "--require-file" in sys.argv[1:]
    positional = [arg for arg in sys.argv[1:] if arg != "--require-file"]
    target = Path(positional[0]) if positional else Path.cwd()
    try:
        summary = run_backlog_checks(target, require_file=require_file)
    except InvestigationBacklogError as exc:
        print(f"FALLO: {exc}", file=sys.stderr)
        sys.exit(1)
    print(f"OK: backlog verificado (tickets={summary['tickets']})", file=sys.stderr)
    sys.exit(0)
