"""Validador de decisiones institucionales de sigma-system-specs (institutional-decisions.v1)."""

from __future__ import annotations

import datetime as dt
import json
import re
import sys
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker
from ruamel.yaml import YAML


class InstitutionalDecisionsError(ValueError):
    """Error lanzado cuando falla una invariante de decisiones institucionales."""


def load_yaml_strict(path: Path) -> object:
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as exc:
        raise InstitutionalDecisionsError(f"no se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        return yaml.load(text)
    except Exception as exc:
        raise InstitutionalDecisionsError(f"YAML invalido en {path}: {exc}") from exc


_DEC_ID_RE = re.compile(r"^DEC-[0-9]{2,4}$")
_RULE_ID_RE = re.compile(r"^REG-[A-Z0-9]+-[A-Z0-9-]+$")
_EXT_ID_RE = re.compile(r"^EXT-[A-Z0-9-]+$")

DEFAULT_DECISIONS_SCHEMA_PATH = (
    Path(__file__).resolve().parents[2]
    / "audit"
    / "schemas"
    / "institutional-decisions.v1.schema.json"
)


def _is_non_blank(value: object) -> bool:
    return isinstance(value, str) and bool(value.strip())


def validate_decisions_schema(
    data: object, schema_path: Path = DEFAULT_DECISIONS_SCHEMA_PATH
) -> None:
    try:
        schema = json.loads(schema_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        raise InstitutionalDecisionsError(
            f"esquema invalido o ilegible {schema_path}: {exc}"
        ) from exc
    checker = FormatChecker()
    if "date-time" not in checker.checkers or "date" not in checker.checkers:
        raise InstitutionalDecisionsError("FormatChecker carece de validadores date/date-time")
    validator = Draft202012Validator(schema, format_checker=checker)
    errores = sorted(validator.iter_errors(data), key=lambda e: list(e.path))
    if errores:
        detalle = "; ".join(
            f"{'/'.join(str(p) for p in e.path) or '(raiz)'}: {e.message}" for e in errores[:8]
        )
        raise InstitutionalDecisionsError(f"decisiones invalidas frente a {schema_path}: {detalle}")


def validate_decisions_rules(
    data: dict[str, object],
    *,
    known_rule_ids: set[str] | None = None,
    reference_date: dt.date | None = None,
) -> int:
    if not isinstance(data, dict):
        raise InstitutionalDecisionsError("el documento de decisiones debe ser un mapeo")
    decisions = data.get("decisions")
    if not isinstance(decisions, list):
        raise InstitutionalDecisionsError("decisions[] debe ser una lista")
    seen_ids: set[str] = set()
    for decision in decisions:
        if not isinstance(decision, dict):
            raise InstitutionalDecisionsError("cada entrada de decisions[] debe ser un mapeo")
        did = decision.get("decision_id")
        if not isinstance(did, str) or not _DEC_ID_RE.match(did):
            raise InstitutionalDecisionsError(f"decision_id invalido: {did!r}")
        if did in seen_ids:
            raise InstitutionalDecisionsError(f"decision_id duplicado: {did!r}")
        seen_ids.add(did)

        decision_class = decision.get("decision_class")
        ratification_status = decision.get("ratification_status")

        if reference_date is None:
            reference_date = dt.date.today()
        elif isinstance(reference_date, str):
            reference_date = dt.date.fromisoformat(reference_date)

        if (
            decision_class == "CLASS_2_PROVISIONAL_APPROVAL"
            and ratification_status == "PROVISIONALLY_ENDORSED"
        ):
            expiry = decision.get("endorsement_expiry_date")
            if isinstance(expiry, str):
                try:
                    if dt.date.fromisoformat(expiry) < reference_date:
                        raise InstitutionalDecisionsError(f"{did}: aval provisional vencido")
                except ValueError as exc:
                    raise InstitutionalDecisionsError(
                        f"{did}: endorsement_expiry_date invalida ({expiry!r})"
                    ) from exc

        conflicting_rules = decision.get("conflicting_rules")
        if isinstance(conflicting_rules, list) and known_rule_ids is not None:
            for rule_id in conflicting_rules:
                if rule_id not in known_rule_ids:
                    raise InstitutionalDecisionsError(
                        f"{did}: regla desconocida en conflicting_rules ({rule_id!r})"
                    )

        reclassification_history = decision.get("reclassification_history")
        if isinstance(reclassification_history, list):
            for entry in reclassification_history:
                if not isinstance(entry, dict):
                    raise InstitutionalDecisionsError(
                        "cada entrada de reclassification_history debe ser un mapeo"
                    )
                previous_class = entry.get("previous_class")
                new_class = entry.get("new_class")
                if previous_class == new_class:
                    raise InstitutionalDecisionsError(
                        f"{did}: previous_class y new_class deben diferir"
                    )
                justification = entry.get("normative_justification")
                if (
                    not isinstance(justification, str)
                    or len(re.sub(r"\s+", "", justification)) < 20
                ):
                    raise InstitutionalDecisionsError(
                        f"{did}: normative_justification requiere >= 20 caracteres no blancos"
                    )
                an_signer = entry.get("an_signer")
                qa_signer = entry.get("qa_signer")
                ri_reviewer = entry.get("ri_reviewer")
                an_s = an_signer.strip() if isinstance(an_signer, str) else ""
                qa_s = qa_signer.strip() if isinstance(qa_signer, str) else ""
                if not an_s:
                    raise InstitutionalDecisionsError(
                        f"{did}: an_signer obligatorio en reclassification_history"
                    )
                if not qa_s:
                    raise InstitutionalDecisionsError(
                        f"{did}: qa_signer obligatorio en reclassification_history"
                    )
                if an_s == qa_s:
                    raise InstitutionalDecisionsError(
                        f"{did}: an_signer y qa_signer deben ser distintos"
                    )
                if ri_reviewer is not None:
                    if not isinstance(ri_reviewer, str):
                        raise InstitutionalDecisionsError(
                            f"{did}: ri_reviewer invalido en reclassification_history"
                        )
                    ri_s = ri_reviewer.strip()
                    if ri_s in (an_s, qa_s):
                        raise InstitutionalDecisionsError(
                            f"{did}: ri_reviewer debe ser distinto de an_signer y qa_signer"
                        )
                if (
                    previous_class == "CLASS_3_FLOW_BLOCKING"
                    and new_class != "CLASS_3_FLOW_BLOCKING"
                ):
                    if not isinstance(ri_reviewer, str) or not ri_reviewer.strip():
                        raise InstitutionalDecisionsError(
                            f"{did}: rebaja desde CLASS_3_FLOW_BLOCKING exige ri_reviewer no vacio"
                        )
                    ri_s = ri_reviewer.strip()
                    if ri_s in (an_s, qa_s):
                        raise InstitutionalDecisionsError(
                            f"{did}: ri_reviewer debe ser distinto de an_signer y qa_signer"
                        )
    return len(decisions)


def validate_external_boundary(
    data: object,
    *,
    known_rule_ids: set[str] | None = None,
) -> int:
    if not isinstance(data, dict):
        raise InstitutionalDecisionsError("external-boundary.yaml debe ser un mapeo")
    if set(data.keys()) != {"schema_version", "repository", "external_sources"}:
        raise InstitutionalDecisionsError(
            "external-boundary.yaml solo admite schema_version, repository y external_sources"
        )
    if data.get("schema_version") != "1.0":
        raise InstitutionalDecisionsError('schema_version debe ser "1.0"')
    if data.get("repository") != "sigma-system-specs":
        raise InstitutionalDecisionsError('repository debe ser "sigma-system-specs"')
    sources = data.get("external_sources")
    if not isinstance(sources, list):
        raise InstitutionalDecisionsError("external_sources[] debe ser una lista")
    seen_law_ids: set[str] = set()
    for source in sources:
        if not isinstance(source, dict):
            raise InstitutionalDecisionsError(
                "cada entrada de external_sources[] debe ser un mapeo"
            )
        if set(source.keys()) != {
            "law_id",
            "name",
            "status",
            "verified_by_primary_source",
            "cited_by_rules",
            "notes",
        }:
            raise InstitutionalDecisionsError(
                "entrada de external_sources[] con claves extra o faltantes"
            )
        law_id = source.get("law_id")
        if not isinstance(law_id, str) or not _EXT_ID_RE.match(law_id):
            raise InstitutionalDecisionsError(f"law_id invalido: {law_id!r}")
        if law_id in seen_law_ids:
            raise InstitutionalDecisionsError(f"law_id duplicado: {law_id!r}")
        seen_law_ids.add(law_id)
        if not _is_non_blank(source.get("name")):
            raise InstitutionalDecisionsError(f"{law_id}: name obligatorio")
        if source.get("status") != "UNAUDITED_EXTERNAL_SOURCE":
            raise InstitutionalDecisionsError(
                f"{law_id}: status debe ser UNAUDITED_EXTERNAL_SOURCE"
            )
        if source.get("verified_by_primary_source") is not False:
            raise InstitutionalDecisionsError(
                f"{law_id}: verified_by_primary_source debe ser false (no verificado)"
            )
        cited_by_rules = source.get("cited_by_rules")
        if not isinstance(cited_by_rules, list) or not cited_by_rules:
            raise InstitutionalDecisionsError(f"{law_id}: cited_by_rules[] no vacia obligatoria")
        seen_cited: set[str] = set()
        for rule_id in cited_by_rules:
            if not isinstance(rule_id, str) or not _RULE_ID_RE.match(rule_id):
                raise InstitutionalDecisionsError(
                    f"{law_id}: cited_by_rules invalido ({rule_id!r})"
                )
            if rule_id in seen_cited:
                raise InstitutionalDecisionsError(
                    f"{law_id}: cited_by_rules duplicado ({rule_id!r})"
                )
            seen_cited.add(rule_id)
            if known_rule_ids is not None and rule_id not in known_rule_ids:
                raise InstitutionalDecisionsError(
                    f"{law_id}: regla citada desconocida ({rule_id!r})"
                )
        if not _is_non_blank(source.get("notes")):
            raise InstitutionalDecisionsError(f"{law_id}: notes obligatorio")
    return len(sources)


def run_decisions_checks(
    repo_root: Path,
    *,
    reference_date: dt.date | None = None,
    require_files: bool = False,
    require_rule_cross_check: bool = False,
) -> dict[str, int]:
    catalog_path = repo_root / "docs" / "normativa" / "rule-catalog.yaml"
    schema_path = repo_root / "audit" / "schemas" / "institutional-decisions.v1.schema.json"

    known_rule_ids: set[str] | None = None
    if catalog_path.is_file():
        catalog = load_yaml_strict(catalog_path)
        if not isinstance(catalog, dict):
            raise InstitutionalDecisionsError("rule-catalog.yaml debe ser un mapeo")
        rules = catalog.get("rules")
        if isinstance(rules, list):
            known_rule_ids = {
                rule["rule_id"]
                for rule in rules
                if isinstance(rule, dict) and isinstance(rule.get("rule_id"), str)
            }
        elif require_rule_cross_check:
            raise InstitutionalDecisionsError("rule-catalog.yaml no declara rules[]")
    elif require_rule_cross_check:
        raise InstitutionalDecisionsError("rule-catalog.yaml ausente")

    decisions_path = repo_root / "docs" / "normativa" / "institutional-decisions.yaml"
    boundary_path = repo_root / "docs" / "normativa" / "external-boundary.yaml"

    if require_files:
        missing = [
            str(p)
            for p in (schema_path, catalog_path, decisions_path, boundary_path)
            if not p.is_file()
        ]
        if missing:
            raise InstitutionalDecisionsError(f"archivos requeridos ausentes: {missing}")
    elif not schema_path.is_file():
        schema_path = DEFAULT_DECISIONS_SCHEMA_PATH

    n_dec = 0
    if decisions_path.is_file():
        decisions_data = load_yaml_strict(decisions_path)
        validate_decisions_schema(decisions_data, schema_path=schema_path)
        n_dec = validate_decisions_rules(
            decisions_data, known_rule_ids=known_rule_ids, reference_date=reference_date
        )

    n_ext = 0
    if boundary_path.is_file():
        boundary_data = load_yaml_strict(boundary_path)
        n_ext = validate_external_boundary(boundary_data, known_rule_ids=known_rule_ids)

    return {"decisions": n_dec, "external_sources": n_ext}


if __name__ == "__main__":
    require_files = False
    require_rule_cross_check = False
    reference_date: dt.date | None = None
    positional: list[str] = []
    argv = sys.argv[1:]
    i = 0
    while i < len(argv):
        arg = argv[i]
        if arg == "--require-files":
            require_files = True
        elif arg == "--require-rule-cross-check":
            require_rule_cross_check = True
        elif arg == "--reference-date" and i + 1 < len(argv):
            reference_date = dt.date.fromisoformat(argv[i + 1])
            i += 1
        elif arg.startswith("--reference-date="):
            reference_date = dt.date.fromisoformat(arg.split("=", 1)[1])
        else:
            positional.append(arg)
        i += 1
    target = Path(positional[0]) if positional else Path.cwd()
    try:
        result = run_decisions_checks(
            target,
            reference_date=reference_date,
            require_files=require_files,
            require_rule_cross_check=require_rule_cross_check,
        )
    except InstitutionalDecisionsError as exc:
        print(f"FALLO: {exc}", file=sys.stderr)
        sys.exit(1)
    print(
        f"OK: decisiones institucionales verificadas "
        f"(decisiones={result['decisions']}, fuentes_externas={result['external_sources']})"
    )
    sys.exit(0)
