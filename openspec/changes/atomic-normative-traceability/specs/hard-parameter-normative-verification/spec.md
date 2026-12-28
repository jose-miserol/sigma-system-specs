# Spec Delta: Verificación quirúrgica de parámetros duros y recertificación CCB

## Purpose

Sustituye las rondas genéricas repetitivas por una auditoría dirigida y reproducible sobre plazos, umbrales, quórum, conteos y órganos competentes contra el texto verbatim de los PDFs y páginas PNG, respaldada por `audit/hard-parameters-expected.yaml`, pruebas deterministas en CI y recertificación CCB `CERT-SPEC v1.2.0`.

## ADDED Requirements

### Requirement: Catálogo estructurado y verificación dual de parámetros duros y autoridades
Todos los parámetros numéricos, temporales y de autoridad firmante de las reglas activas de `docs/normativa/rule-catalog.yaml` MUST extraerse a `audit/hard-parameters-expected.yaml`, verificarse mediante dos familias independientes de modelos en solo lectura y comprobarse deterministamente en CI con `verification/validators/test_hard_parameters.py`.

#### Scenario: Contraste determinista y dual contra migraciones reales, EFSM, OpenAPI y RBAC
- **GIVEN** `docs/normativa/rule-catalog.yaml`, las páginas renderizadas en `docs/normativa/images/<doc_version_id>/` y el catálogo estructurado `audit/hard-parameters-expected.yaml` (`rule_id`, `parameter_type`, `expected_value`, `unit`, `authority_role`, `source_page`, `verbatim_quote`)
- **WHEN** `[AUTOMATIZADO: test_hard_parameters.py]` y la auditoría dual de dos familias independientes (proveedores distintos y contexto aislado) contrastan contra `canonical/migrations/0012_completeness_schema_and_seeds.sql`, `0007_comments.sql`, restricciones `CHECK`, guardas EFSM, esquemas OpenAPI y roles RBAC
- **THEN** verifican exactitud en tipo de día (`DIAS_HABILES` vs. `DIAS_CONTINUOS`), duración, puntajes, porcentajes, quórum, jurados/ejemplares y correspondencia entre el órgano facultado en el artículo y el rol autorizado en `rbac.yaml`/`fsm.yaml`
- **AND** ante cualquier ambigüedad textual realizan cotejo visual directo sobre el PNG correspondiente antes de emitir dictamen
- **AND** consolidan citas literales y referencias de ambas rondas en `audit/hard-parameters-audit-report.md`

#### Scenario: Error ante deriva en plazos, reporte ausente o PNG faltante
- **GIVEN** una modificación que altera un valor en `sigma_core.regla_plazo` o `CHECK`, o una ejecución donde falte `audit/hard-parameters-expected.yaml`, `audit/hard-parameters-audit-report.md` o un PNG citado en `source_page`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `verification/validators/test_hard_parameters.py`
- **THEN** la prueba falla en rojo indicando el `rule_id` afectado, el valor divergente o la evidencia ausente

### Requirement: Remediación trazable, migraciones seguras y recertificación CCB CERT-SPEC v1.2.0
Toda discrepancia confirmada MUST registrarse como hallazgo `FND-YYYY-NNNN` en `audit/findings-ledger.yaml`, remediarse con recusación formal y cerrarse mediante recertificación CCB `CERT-SPEC v1.2.0` emitida por `RI`.

#### Scenario: Cierre fail-closed, autorización independiente y emisión de CERT-SPEC v1.2.0
- **GIVEN** los hallazgos abiertos en la auditoría de parámetros duros y la integración completa de `canonical/rule-matrix.yaml`, anclajes bidireccionales y `TRC-001`–`TRC-007` en `main`
- **WHEN** `[MANUAL: RI]` cierra la recertificación CCB tras completar todas las tareas y verificar `make verify` en verde
- **THEN** exige `0` hallazgos `P0_CRITICAL` y `0` hallazgos técnicos `P1_HIGH` abiertos con recusación obligatoria (`finding_author != corroboration_reviewer`, `patch_author != closure_reviewer`, bloqueo de autoaprobación en cierre por `[MANUAL: RI/QA]`)
- **AND** toda migración `0013+` que corrija un seed de `regla_plazo` emplea `ON CONFLICT (codigo) DO UPDATE SET ...` con prueba `pgTAP` sobre base precargada
- **AND** promueve los reportes y trazas de ambas familias al repositorio externo `sigma-system-specs-evidence-runs` con commit y tag SSH firmado `cert-spec-v1.2.0` más `SHA256SUMS.txt`
- **AND** actualiza `audit/runs-manifest.sha256`, `docs/certification/CERT-SPEC-MANIFEST.sha256` (`sha256sum -c`) y `docs/certification/technical-certification-report.md`, manteniendo `PENDING_UNEG` en las `13` decisiones `CLASS_3_FLOW_BLOCKING`
