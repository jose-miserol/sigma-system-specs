"""Pruebas unitarias y negativas para check_investigation_backlog.py."""

from __future__ import annotations

import copy
from pathlib import Path
from typing import Any

import pytest

from verification.validators.check_investigation_backlog import (
    InvestigationBacklogError,
    load_yaml_strict,
    run_backlog_checks,
    validate_investigation_backlog,
)

KNOWN_RULES = {"REG-RPA-ART-014", "REG-RPA-ART-063", "REG-RPA-ART-082"}
KNOWN_DECISIONS = {"DEC-11", "DEC-21", "DEC-22"}


def _make_ticket(
    index: int, ev_file: str = "docs/normativa/baseline/sigma-datamodel.dbml"
) -> dict[str, Any]:
    return {
        "ticket_id": f"INV-{index:02d}",
        "title": f"Investigación técnica {index:02d}",
        "evidence_status": "HYPOTHESIS" if index % 2 else "OBSERVED",
        "severity": "PENDING_CALIBRATION",
        "auto_patch_authorized": False,
        "baseline_observation": f"Observación verificable para INV-{index:02d}.",
        "reproducible_evidence": [{"file": ev_file, "lines": "1-3", "detail": "Extracto base."}],
        "normative_refs": ["REG-RPA-ART-063"] if index == 1 else [],
        "linked_decision_ids": ["DEC-21"] if index == 12 else [],
        "required_verification": "Ejecutar verificación normativa o técnica previa.",
    }


def _valid_backlog(ev_file: str = "docs/normativa/baseline/sigma-datamodel.dbml") -> dict[str, Any]:
    return {
        "schema_version": "1.0",
        "repository": "sigma-system-specs",
        "tickets": [_make_ticket(i, ev_file) for i in range(1, 17)],
    }


_HDR = 'schema_version: "1.0"\nrepository: "sigma-system-specs"\n'


def _seed_repo(tmp_path: Path, *, include_backlog: bool = True) -> Path:
    evidence = tmp_path / "docs/normativa/baseline/sigma-datamodel.dbml"
    evidence.parent.mkdir(parents=True, exist_ok=True)
    evidence.write_text("line 1\nline 2\nline 3\nline 4\n", encoding="utf-8")
    (tmp_path / "docs/normativa/rule-catalog.yaml").write_text(
        f'{_HDR}rules:\n  - rule_id: "REG-RPA-ART-063"\n', encoding="utf-8"
    )
    (tmp_path / "docs/normativa/institutional-decisions.yaml").write_text(
        f'{_HDR}decisions:\n  - decision_id: "DEC-21"\n', encoding="utf-8"
    )
    if include_backlog:
        from ruamel.yaml import YAML

        backlog_path = tmp_path / "audit/investigation-backlog.yaml"
        backlog_path.parent.mkdir(parents=True, exist_ok=True)
        with backlog_path.open("w", encoding="utf-8") as handle:
            YAML(typ="safe", pure=True).dump(_valid_backlog(), handle)
    return tmp_path


def _validate(payload: dict[str, Any], repo: Path) -> int:
    return validate_investigation_backlog(
        payload, known_rule_ids=KNOWN_RULES, known_decision_ids=KNOWN_DECISIONS, repo_root=repo
    )


def test_valid_backlog_passes_with_real_evidence_bounds(tmp_path: Path) -> None:
    assert _validate(_valid_backlog(), _seed_repo(tmp_path, include_backlog=False)) == 16


_INVALID_CASES: list[tuple[str, Any]] = [
    ("bad-version", lambda d: d.update({"schema_version": "2.0"})),
    ("bad-repo", lambda d: d.update({"repository": "other"})),
    ("extra-root-key", lambda d: d.update({"extra": True})),
    ("missing-ticket", lambda d: d["tickets"].pop()),
    ("non-dict-ticket", lambda d: d["tickets"].__setitem__(0, "bad")),
    ("duplicate-ticket-id", lambda d: d["tickets"].__setitem__(0, copy.deepcopy(d["tickets"][1]))),
    ("out-of-order", lambda d: d["tickets"].reverse()),
    ("sev", lambda d: d["tickets"][0].update({"severity": "P1_HIGH"})),
    ("ap-true", lambda d: d["tickets"][0].update({"auto_patch_authorized": True})),
    ("ap-zero", lambda d: d["tickets"][0].update({"auto_patch_authorized": 0})),
    ("ap-one", lambda d: d["tickets"][0].update({"auto_patch_authorized": 1})),
    ("bad-status", lambda d: d["tickets"][0].update({"evidence_status": "REPRODUCED"})),
    ("status-list", lambda d: d["tickets"][0].update({"evidence_status": ["OBSERVED"]})),
    ("blank-title", lambda d: d["tickets"][0].update({"title": "   "})),
    ("no-ev", lambda d: d["tickets"][0].update({"reproducible_evidence": []})),
    ("ev-int", lambda d: d["tickets"][0].update({"reproducible_evidence": [1]})),
    ("ev-extra-key", lambda d: d["tickets"][0]["reproducible_evidence"][0].update({"extra": "x"})),
    ("lines-zero", lambda d: d["tickets"][0]["reproducible_evidence"][0].update({"lines": "0"})),
    ("lines-end-0", lambda d: d["tickets"][0]["reproducible_evidence"][0].update({"lines": "1-0"})),
    (
        "lines-space",
        lambda d: d["tickets"][0]["reproducible_evidence"][0].update({"lines": " 1-2"}),
    ),
    ("lines-inv", lambda d: d["tickets"][0]["reproducible_evidence"][0].update({"lines": "5-2"})),
    ("lines-oob", lambda d: d["tickets"][0]["reproducible_evidence"][0].update({"lines": "1-99"})),
    ("ev-missing", lambda d: d["tickets"][0]["reproducible_evidence"][0].update({"file": "x.md"})),
    ("ref-str", lambda d: d["tickets"][0].update({"normative_refs": "REG-1"})),
    ("ref-int", lambda d: d["tickets"][0].update({"normative_refs": [123]})),
    ("unknown-rule", lambda d: d["tickets"][0].update({"normative_refs": ["REG-RPA-ART-999"]})),
    (
        "dup-rule",
        lambda d: d["tickets"][0].update(
            {"normative_refs": ["REG-RPA-ART-063", "REG-RPA-ART-063"]}
        ),
    ),
    ("unknown-dec", lambda d: d["tickets"][0].update({"linked_decision_ids": ["DEC-99"]})),
]


@pytest.mark.parametrize(("case_id", "mutate"), _INVALID_CASES, ids=[c[0] for c in _INVALID_CASES])
def test_backlog_rejects_invalid_payloads(case_id: str, mutate: Any, tmp_path: Path) -> None:
    assert case_id
    payload = _valid_backlog()
    mutate(payload)
    with pytest.raises(InvestigationBacklogError):
        _validate(payload, _seed_repo(tmp_path, include_backlog=False))


@pytest.mark.parametrize("bad_path", ["/etc/passwd", "../outside.txt"], ids=["abs", "traversal"])
def test_backlog_rejects_evidence_paths_outside_repo(bad_path: str, tmp_path: Path) -> None:
    with pytest.raises(InvestigationBacklogError):
        _validate(_valid_backlog(bad_path), _seed_repo(tmp_path, include_backlog=False))


def test_backlog_rejects_symlink_pointing_outside_repo(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    repo = _seed_repo(tmp_path / "repo", include_backlog=False)
    outside = tmp_path / "outside.txt"
    outside.write_text("secret\n", encoding="utf-8")
    link = repo / "docs/normativa/baseline/escape.md"
    try:
        link.symlink_to(outside)
    except OSError:
        link.write_text("stub\n", encoding="utf-8")
        orig = Path.resolve
        monkeypatch.setattr(
            Path, "resolve", lambda s, *a, **k: outside if s == link else orig(s, *a, **k)
        )
    with pytest.raises(InvestigationBacklogError):
        _validate(_valid_backlog("docs/normativa/baseline/escape.md"), repo)


def test_load_yaml_strict_rejects_duplicate_keys_and_non_utf8(tmp_path: Path) -> None:
    dup = tmp_path / "dup.yaml"
    dup.write_text('schema_version: "1.0"\nschema_version: "1.0"\n', encoding="utf-8")
    with pytest.raises(InvestigationBacklogError):
        load_yaml_strict(dup)
    bad = tmp_path / "bad.yaml"
    bad.write_bytes(b"\xff\xfe\x00")
    with pytest.raises(InvestigationBacklogError):
        load_yaml_strict(bad)


def test_run_backlog_checks_rejects_malformed_catalogs_and_binary_ev(tmp_path: Path) -> None:
    repo = _seed_repo(tmp_path / "badcat", include_backlog=False)
    (repo / "docs/normativa/rule-catalog.yaml").write_text(
        f'{_HDR}rules:\n  - rule_id: "BAD"\n', encoding="utf-8"
    )
    with pytest.raises(InvestigationBacklogError):
        run_backlog_checks(repo, require_file=False)
    repo_dec = _seed_repo(tmp_path / "baddec", include_backlog=False)
    (repo_dec / "docs/normativa/institutional-decisions.yaml").write_text(
        f'{_HDR}decisions:\n  - decision_id: "X"\n', encoding="utf-8"
    )
    with pytest.raises(InvestigationBacklogError):
        run_backlog_checks(repo_dec, require_file=False)
    repo_bin = _seed_repo(tmp_path / "bin", include_backlog=True)
    (repo_bin / "docs/normativa/baseline/sigma-datamodel.dbml").write_bytes(b"\xff\xfe")
    with pytest.raises(InvestigationBacklogError):
        run_backlog_checks(repo_bin, require_file=True)


def test_run_backlog_checks_optional_and_required(tmp_path: Path) -> None:
    repo_empty = _seed_repo(tmp_path / "empty", include_backlog=False)
    assert run_backlog_checks(repo_empty, require_file=False) == {"tickets": 0}
    with pytest.raises(InvestigationBacklogError):
        run_backlog_checks(repo_empty, require_file=True)
    repo_full = _seed_repo(tmp_path / "full", include_backlog=True)
    assert run_backlog_checks(repo_full, require_file=True) == {"tickets": 16}
