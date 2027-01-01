"""Pruebas de contrato OpenAPI 3.1.0 para operaciones Sprint 0 (requestBody, 2xx y UX)."""

from __future__ import annotations

import copy
from pathlib import Path
from typing import Any

import pytest

from verification.validators.rule_matrix_index import load_yaml_strict

REPO_ROOT = Path(__file__).resolve().parents[2]
OPENAPI_PATH = REPO_ROOT / "canonical/openapi.yaml"
UX_PATH = REPO_ROOT / "canonical/ux-routes.yaml"
RBAC_PATH = REPO_ROOT / "canonical/rbac.yaml"


def verify_sprint0_openapi_contracts(
    oa: dict[str, Any], ux: dict[str, Any], rbac: dict[str, Any]
) -> tuple[int, int]:
    schemas = set((oa.get("components") or {}).get("schemas") or {})
    ux_ops = {oid for r in ux.get("screens") or [] for oid in r.get("operation_ids") or []}
    used_perms: set[str] = set()
    writes, resp_2xx = 0, 0

    for path, pitem in (oa.get("paths") or {}).items():
        for method, op in pitem.items():
            if not isinstance(op, dict):
                continue
            op_id = op["operationId"]
            active = op["x-phase"] == "sprint0"
            if not active:
                deferred = "#/components/responses/ModuloDeshabilitado"
                assert op["responses"]["501"]["$ref"] == deferred
                headers = oa["components"]["responses"]["ModuloDeshabilitado"]["headers"]
                ref = headers["Cache-Control"]["$ref"]
                assert ref == "#/components/headers/CacheControlNoStore"
            assert op.get("x-source-line", 0) > 0, f"{op_id}: x-source-line invalido"
            if path.startswith("/internal/v1/"):
                assert op_id not in ux_ops, f"{op_id}: operación interna expuesta en UX"
                assert op["security"] == [{"agentCertificate": [], "serviceJwt": []}]
            else:
                assert op_id in ux_ops, f"{op_id}: operación sin pantalla en ux-routes.yaml"
                assert "429" in op["responses"]
            if op.get("x-required-permission"):
                used_perms.add(op["x-required-permission"])
            if method.lower() in {"post", "put", "patch"}:
                rb = op.get("requestBody") or {}
                content = rb.get("content") or {}
                if method.lower() == "patch":
                    assert "application/merge-patch+json" in content, (
                        f"{op_id}: PATCH debe usar application/merge-patch+json"
                    )
                    mobj = content["application/merge-patch+json"]
                else:
                    mobj = (
                        content.get("application/json") or content.get("multipart/form-data") or {}
                    )
                ref = (mobj.get("schema") or {}).get("$ref", "")
                assert ref.startswith("#/components/schemas/"), f"{op_id} ({path}): sin requestBody"
                sname = ref.removeprefix("#/components/schemas/")
                assert sname in schemas, f"{op_id}: schema requestBody inexistente {sname}"
                if "multipart/form-data" in content:
                    assert {"413", "415"} <= op["responses"].keys()
                writes += active
            for code, robj in (op.get("responses") or {}).items():
                if str(code) == "201":
                    assert "Location" in (robj.get("headers") or {}), (
                        f"{op_id}: 201 sin cabecera Location"
                    )
                if str(code).startswith("2") and str(code) != "204":
                    content = robj.get("content") or {}
                    if "application/pdf" in content:
                        pdf_schema = (content["application/pdf"] or {}).get("schema") or {}
                        assert pdf_schema.get("format") == "binary", (
                            f"{op_id}: PDF sin schema binary"
                        )
                        hdrs = robj.get("headers") or {}
                        assert "X-Content-SHA256" in hdrs and "Cache-Control" in hdrs, (
                            f"{op_id}: PDF sin cabeceras de integridad"
                        )
                    else:
                        ref = ((content.get("application/json") or {}).get("schema") or {}).get(
                            "$ref", ""
                        )
                        assert ref.startswith("#/components/schemas/"), f"{op_id}: 2xx sin schema"
                        sname = ref.removeprefix("#/components/schemas/")
                        assert sname in schemas, f"{op_id}: schema 2xx inexistente {sname}"
                    resp_2xx += active

    active_perms = {p["id"] for p in rbac.get("permissions") or [] if p.get("status") == "active"}
    assert "oposicion:postular_auxiliar" in used_perms
    assert active_perms.issubset(used_perms), (
        f"Permisos Sprint 0 sin endpoint OpenAPI: {sorted(active_perms - used_perms)}"
    )
    return writes, resp_2xx


def test_real_sprint0_openapi_contracts_pass() -> None:
    oa = load_yaml_strict(OPENAPI_PATH)
    ux = load_yaml_strict(UX_PATH)
    rbac = load_yaml_strict(RBAC_PATH)
    writes, resp_2xx = verify_sprint0_openapi_contracts(oa, ux, rbac)
    assert writes >= 169
    assert resp_2xx >= 206


def test_negative_missing_request_body_fails() -> None:
    oa = copy.deepcopy(load_yaml_strict(OPENAPI_PATH))
    ux = load_yaml_strict(UX_PATH)
    rbac = load_yaml_strict(RBAC_PATH)
    oa["paths"]["/api/v1/ascensos"]["post"].pop("requestBody")
    with pytest.raises(AssertionError, match="sin requestBody"):
        verify_sprint0_openapi_contracts(oa, ux, rbac)


def test_negative_missing_2xx_response_schema_fails() -> None:
    oa = copy.deepcopy(load_yaml_strict(OPENAPI_PATH))
    ux = load_yaml_strict(UX_PATH)
    rbac = load_yaml_strict(RBAC_PATH)
    oa["paths"]["/api/v1/ascensos"]["post"]["responses"]["201"].pop("content")
    with pytest.raises(AssertionError, match="2xx sin schema"):
        verify_sprint0_openapi_contracts(oa, ux, rbac)
