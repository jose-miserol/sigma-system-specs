"""Pruebas positivas y negativas para verification/validators/check_citations.py."""

from __future__ import annotations

import hashlib
from pathlib import Path
from typing import Any

import pytest
from ruamel.yaml import YAML

from verification.validators.check_citations import (
    DEFAULT_GENERATED_DIR,
    DEFAULT_TRACE_PATH,
    CitationsError,
    detect_and_revert_suspect_links,
    run_checks,
)
from verification.validators.generate_docs import write_generated_docs


def _sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def _dump_yaml(path: Path, data: dict[str, Any]) -> None:
    yaml = YAML(typ="safe", pure=True)
    with path.open("w", encoding="utf-8", newline="\n") as fh:
        yaml.dump(data, fh)


def _build_fixture(tmp_path: Path) -> tuple[Path, Path, Path, dict[str, Any]]:
    src = tmp_path / "canonical" / "rbac.yaml"
    tgt = tmp_path / "canonical" / "fsm.yaml"
    ux = tmp_path / "canonical" / "ux-routes.yaml"
    stories = tmp_path / "canonical" / "stories.yaml"
    for p, content in (
        (src, "rbac: v1\n"),
        (tgt, "fsm: v1\n"),
        (ux, "ux: v1\n"),
        (stories, "stories: v1\n"),
    ):
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(content, encoding="utf-8")

    data: dict[str, Any] = {
        "schema_version": "1.0",
        "repository": "sigma-system-specs",
        "links": [
            {
                "link_id": "TRC-001",
                "source_artifact": "canonical/rbac.yaml",
                "target_artifact": "canonical/fsm.yaml",
                "source_hash": _sha(src),
                "target_hash": _sha(tgt),
                "criticality": "CRITICAL",
                "semantic_review_status": "VERIFIED",
                "author": "LT-01",
                "independent_reviewer": "RI-01",
                "rejection_finding_id": None,
                "test_ids": ["TEST-001"],
                "rationale": "Permisos RBAC en EFSM",
            },
            {
                "link_id": "TRC-002",
                "source_artifact": "canonical/ux-routes.yaml",
                "target_artifact": "canonical/stories.yaml",
                "source_hash": _sha(ux),
                "target_hash": _sha(stories),
                "criticality": "ROUTINE",
                "semantic_review_status": "VERIFIED",
                "author": "LT-01",
                "independent_reviewer": "QA-01",
                "rejection_finding_id": None,
                "test_ids": ["TEST-002"],
                "rationale": "Rutas UX hacia historias",
            },
        ],
        "coverage_exceptions": [],
    }
    trace = tmp_path / "canonical" / "traceability.yaml"
    gen_dir = tmp_path / "docs" / "generated"
    _dump_yaml(trace, data)
    write_generated_docs(trace, gen_dir)
    return trace, gen_dir, tmp_path, data


def test_real_repository_citations_and_generated_docs_pass() -> None:
    res = run_checks(DEFAULT_TRACE_PATH, generated_dir=DEFAULT_GENERATED_DIR, check_coverage=False)
    links = YAML(typ="safe", pure=True).load(DEFAULT_TRACE_PATH)["links"]
    assert res["links"] == len(links)
    assert {f"TRC-{n:03}" for n in range(1, 38)} <= {x["link_id"] for x in links}
    migrations = DEFAULT_TRACE_PATH.parent / "migrations"
    targets = {x["target_artifact"] for x in links if x["criticality"] == "CRITICAL"}
    for sql in migrations.glob("*.sql"):
        assert f"canonical/migrations/{sql.name}" in targets
    assert res["suspects"] == []


def test_full_cert_spec_and_cert_build_fixture_pass(tmp_path: Path) -> None:
    trace, gen_dir, root, _ = _build_fixture(tmp_path)
    res = run_checks(
        trace, repo_root=root, generated_dir=gen_dir, check_coverage=True, cert_stage="CERT-BUILD"
    )
    assert res["links"] == 2


def test_detects_and_reverts_suspect_link_on_source_or_target_hash_change(tmp_path: Path) -> None:
    trace, gen_dir, root, data = _build_fixture(tmp_path)
    (root / "canonical" / "fsm.yaml").write_text("fsm: v2-mutated\n", encoding="utf-8")

    with pytest.raises(CitationsError, match="sospechoso"):
        run_checks(trace, repo_root=root, generated_dir=gen_dir, check_generated=False)

    reverted = detect_and_revert_suspect_links(data, repo_root=root)
    assert reverted == ["TRC-001"]
    assert data["links"][0]["semantic_review_status"] == "UNREVIEWED"
    assert data["links"][0]["independent_reviewer"] is None


def test_rejects_manual_edit_in_generated_docs(tmp_path: Path) -> None:
    trace, gen_dir, root, _ = _build_fixture(tmp_path)
    md = gen_dir / "traceability-matrix.md"
    md.write_text(md.read_text(encoding="utf-8") + "\nmanual line\n", encoding="utf-8")
    with pytest.raises(CitationsError, match="Edición manual"):
        run_checks(trace, repo_root=root, generated_dir=gen_dir)


def test_rejects_security_link_marked_routine_and_self_review(tmp_path: Path) -> None:
    trace, gen_dir, root, data = _build_fixture(tmp_path)
    data["links"][0]["criticality"] = "ROUTINE"
    _dump_yaml(trace, data)
    with pytest.raises(CitationsError, match="criticality=CRITICAL"):
        run_checks(trace, repo_root=root, generated_dir=gen_dir, check_generated=False)

    trace2, gen_dir2, root2, data2 = _build_fixture(tmp_path)
    data2["links"][0]["independent_reviewer"] = "LT-01"
    _dump_yaml(trace2, data2)
    with pytest.raises(CitationsError, match="independencia de revisión"):
        run_checks(trace2, repo_root=root2, generated_dir=gen_dir2, check_generated=False)


def test_rejects_exception_sod_violations(tmp_path: Path) -> None:
    for req, app, expected in (
        ("QA-01", "QA-01", "requester == approver"),
        ("AN-01", "LT-01", "approver == author"),
        ("AN-01", "RI-01", "approver == independent_reviewer"),
    ):
        trace, gen_dir, root, data = _build_fixture(tmp_path)
        data["coverage_exceptions"] = [
            {
                "exception_id": "EXC-001",
                "target_artifact": "canonical/fsm.yaml",
                "exception_type": "EXCLUDED_WITH_BASIS",
                "justification": "Justificación válida",
                "requester": req,
                "approver": app,
                "approved_at": "2026-12-28T10:00:00Z",
            }
        ]
        _dump_yaml(trace, data)
        with pytest.raises(CitationsError, match=expected):
            run_checks(trace, repo_root=root, generated_dir=gen_dir, check_generated=False)


def test_rejected_link_requires_p1_finding_and_escalates_module_to_100_percent(
    tmp_path: Path,
) -> None:
    trace, gen_dir, root, data = _build_fixture(tmp_path)
    ux = root / "canonical" / "ux-routes.yaml"
    stories = root / "canonical" / "stories.yaml"
    data["links"].append(
        {
            "link_id": "TRC-003",
            "source_artifact": "canonical/ux-routes.yaml",
            "target_artifact": "canonical/stories.yaml",
            "source_hash": _sha(ux),
            "target_hash": _sha(stories),
            "criticality": "ROUTINE",
            "semantic_review_status": "UNREVIEWED",
            "author": "LT-01",
            "independent_reviewer": None,
            "rejection_finding_id": None,
            "test_ids": [],
            "rationale": "Segundo enlace del módulo stories",
        }
    )
    data["links"][1]["semantic_review_status"] = "REJECTED"
    data["links"][1]["rejection_finding_id"] = "FND-2026-0001"
    _dump_yaml(trace, data)

    ledger = root / "audit" / "findings-ledger.yaml"
    ledger.parent.mkdir(parents=True, exist_ok=True)
    _dump_yaml(
        ledger,
        {
            "findings": [
                {
                    "finding_id": "FND-2026-0001",
                    "severity": "P1_HIGH",
                    "finding_type": "IMPERTINENT_TRACEABILITY",
                }
            ]
        },
    )
    with pytest.raises(CitationsError, match="no está VERIFIED"):
        run_checks(
            trace,
            repo_root=root,
            generated_dir=gen_dir,
            check_generated=False,
            check_coverage=True,
            ledger_path=ledger,
        )


def test_cert_build_rejects_empty_test_ids_and_path_traversal(tmp_path: Path) -> None:
    trace, gen_dir, root, data = _build_fixture(tmp_path)
    data["links"][0]["test_ids"] = []
    _dump_yaml(trace, data)
    with pytest.raises(CitationsError, match="CERT-BUILD"):
        run_checks(
            trace,
            repo_root=root,
            generated_dir=gen_dir,
            check_generated=False,
            check_coverage=True,
            cert_stage="CERT-BUILD",
        )

    data["links"][0]["source_artifact"] = "../outside.yaml"
    _dump_yaml(trace, data)
    with pytest.raises(CitationsError, match="fuera del repositorio"):
        run_checks(trace, repo_root=root, generated_dir=gen_dir, check_generated=False)
