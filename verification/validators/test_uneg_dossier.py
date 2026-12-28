"""Pruebas unitarias, negativas e integración real para check_uneg_dossier.py."""

from __future__ import annotations

from pathlib import Path
from typing import Any

import pytest

from verification.validators.check_uneg_dossier import (
    UnegDossierError,
    load_yaml_strict,
    run_dossier_checks,
    validate_uneg_dossier,
)

_S3 = "## Decisiones bloqueantes de flujo pendientes de ratificación (CLASS_3_FLOW_BLOCKING)"
_S2 = (
    "## Decisiones provisionales pendientes de aval vigente o ratificación institucional "
    "(CLASS_2_PROVISIONAL_APPROVAL)"
)
_S1 = "## Decisiones operativas neutras informativas (CLASS_1_OPERATIONAL_NEUTRAL)"
_SE = "## Fuentes externas citadas (UNAUDITED_EXTERNAL_SOURCE)"
_D01 = (
    "- **DEC-01**: Calificación disciplinaria (`PENDING_UNEG`, "
    "`blocking_gate_active=true`, reglas: REG-RPA-ART-043)."
)
_D12 = (
    "- **DEC-12**: Admisibilidad del Trabajo de Grado (`PENDING_UNEG`, "
    "`blocking_gate_active=true`, reglas: REG-RPA-ART-040)."
)
_D20 = (
    "- **DEC-20**: Parametrización técnica neutra (`ENGINEERING_DEFINED`, "
    "`blocking_gate_active=false`)."
)
_EXT = "- **EXT-CRBV**: Constitución de la República Bolivariana de Venezuela."


def _sample_decisions() -> list[dict[str, object]]:
    keys = (
        "decision_id",
        "title",
        "decision_class",
        "ratification_status",
        "blocking_gate_active",
        "conflicting_rules",
    )
    rows = [
        (
            "DEC-01",
            "Calificación disciplinaria",
            "CLASS_3_FLOW_BLOCKING",
            "PENDING_UNEG",
            True,
            ["REG-RPA-ART-043"],
        ),
        (
            "DEC-12",
            "Admisibilidad del Trabajo de Grado",
            "CLASS_2_PROVISIONAL_APPROVAL",
            "PENDING_UNEG",
            True,
            ["REG-RPA-ART-040"],
        ),
        (
            "DEC-20",
            "Parametrización técnica neutra",
            "CLASS_1_OPERATIONAL_NEUTRAL",
            "ENGINEERING_DEFINED",
            False,
            [],
        ),
    ]
    return [dict(zip(keys, row, strict=True)) for row in rows]


def _sample_sources() -> list[dict[str, object]]:
    return [{"law_id": "EXT-CRBV", "name": "Constitución de la República Bolivariana de Venezuela"}]


def _sample_dossier() -> str:
    hdr = "# Dossier UNEG\nBLOCKED_PENDING_UNEG_RESOLUTION / UNAUDITED_EXTERNAL_SOURCE"
    return "\n".join([hdr, _S3, _D01, _S2, _D12, _S1, _D20, _SE, _EXT])


def test_valid_sample_dossier_passes() -> None:
    assert validate_uneg_dossier(
        _sample_dossier(), decisions=_sample_decisions(), external_sources=_sample_sources()
    ) == {"class3_blocking": 1, "class2_provisional": 1, "class1_neutral": 1, "external_sources": 1}


_MUTATIONS: list[tuple[str, Any]] = [
    ("missing-blocked", lambda s: s.replace("BLOCKED_PENDING_UNEG_RESOLUTION", "OK")),
    ("missing-unaudited", lambda s: s.replace("UNAUDITED_EXTERNAL_SOURCE", "AUDITED")),
    ("hallucinated-title", lambda s: s.replace("Calificación disciplinaria", "Título inventado")),
    ("mismatched-status", lambda s: s.replace("`PENDING_UNEG`", "`UNEG_RATIFIED`", 1)),
    (
        "altered-gate-c3",
        lambda s: s.replace("`blocking_gate_active=true`", "`blocking_gate_active=false`", 1),
    ),
    ("altered-rule-c2", lambda s: s.replace("REG-RPA-ART-040", "REG-RPA-ART-999")),
    ("dropped-rule-c3", lambda s: s.replace(", reglas: REG-RPA-ART-043", "")),
    ("missing-dec12", lambda s: "\n".join(ln for ln in s.splitlines() if "DEC-12" not in ln)),
    ("duplicate-dec01", lambda s: s.replace(_D01, f"{_D01}\n{_D01}")),
    ("class1-in-c3", lambda s: s.replace(f"{_S1}\n{_D20}", _S1).replace(_D01, f"{_D01}\n{_D20}")),
    (
        "star-extra-dec",
        lambda s: s.replace(
            _D01, f"{_D01}\n* **DEC-99**: Extra (`PENDING_UNEG`, `blocking_gate_active=true`)."
        ),
    ),
    ("star-extra-ext", lambda s: f"{s}\n* **EXT-FAKE**: Fuente falsa."),
    ("missing-ext", lambda s: "\n".join(ln for ln in s.splitlines() if "EXT-CRBV" not in ln)),
    ("hallucinated-ext", lambda s: s.replace("Constitución", "Ley inventada")),
]


@pytest.mark.parametrize(("case_id", "mutate"), _MUTATIONS, ids=[c[0] for c in _MUTATIONS])
def test_dossier_rejects_text_deviations(case_id: str, mutate: Any) -> None:
    assert case_id
    with pytest.raises(UnegDossierError):
        validate_uneg_dossier(
            mutate(_sample_dossier()),
            decisions=_sample_decisions(),
            external_sources=_sample_sources(),
        )


def test_dossier_rejects_incompatible_gates_and_invalid_files(tmp_path: Path) -> None:
    for idx in (0, 1):
        decs = _sample_decisions()
        decs[idx]["blocking_gate_active"] = False
        with pytest.raises(UnegDossierError):
            validate_uneg_dossier(
                _sample_dossier(), decisions=decs, external_sources=_sample_sources()
            )
    dup = tmp_path / "dup.yaml"
    dup.write_text('a: "1"\na: "2"\n', encoding="utf-8")
    with pytest.raises(UnegDossierError):
        load_yaml_strict(dup)
    bad = tmp_path / "bad.yaml"
    bad.write_bytes(b"\xff\xfe")
    with pytest.raises(UnegDossierError):
        load_yaml_strict(bad)


def test_run_dossier_checks_optional_and_required(tmp_path: Path) -> None:
    (tmp_path / "docs/normativa").mkdir(parents=True, exist_ok=True)
    hdr = 'schema_version: "1.0"\nrepository: "sigma-system-specs"\n'
    (tmp_path / "docs/normativa/institutional-decisions.yaml").write_text(
        f"{hdr}decisions: []\n", encoding="utf-8"
    )
    (tmp_path / "docs/normativa/external-boundary.yaml").write_text(
        f"{hdr}external_sources: []\n", encoding="utf-8"
    )
    assert run_dossier_checks(tmp_path, require_file=False)["external_sources"] == 0
    with pytest.raises(UnegDossierError):
        run_dossier_checks(tmp_path, require_file=True)
