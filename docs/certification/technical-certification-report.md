# Informe de Certificación Técnica de Especificaciones (`CERT-SPEC v1.2.0` · CCB Re-certificación)

- **Acto de certificación:** `CERT-SPEC v1.2.0` (actualización CCB tras implementar `atomic-normative-traceability`: matriz atómica `276/276`, anclaje bidireccional 1:1 en los `6` canónicos, auditoría quirúrgica dual de parámetros duros y remediaciones en PRs `#76`–`#82`; ruta crítica técnica desacoplada de `CERT-RELEASE` institucional UNEG)
- **Commit certificado de `sigma-system-specs`:** `7c7a36658208027c524be321f3e0b1ceed8924bc`
- **Manifiesto sellado (`49` artefactos):** `docs/certification/CERT-SPEC-MANIFEST.sha256` (verificado con `sha256sum -c`, `0` errores)
- **Almacén externo de evidencias firmadas:** `jose-miserol/sigma-system-specs-evidence-runs`
  - `v1.0.0`: commit `e1b4af41dec819e9bd2c7699be8374222c11fd7b`, tag `cert-spec-v1.0.0` (`QA-STAGE-2` Ascenso + Sprint 0)
  - `v1.1.0`: commit `45b702d82d6678f132bf4012646f60e1590a0c92`, tag `cert-spec-v1.1.0` (auditoría completitud `276/276` + PRs `#72`–`#74`)
  - `v1.2.0`: commit `9a86def3cc9e2041bc445ea873fd9dd5dd581393`, tag anotado firmado SSH **`cert-spec-v1.2.0`** (`git verify-tag cert-spec-v1.2.0` -> `Good "git" signature`, huella `SHA256:zK8uLT/8V6ucUyHDl/K9pKzgZLCRGfhFA9Tx5VM+iY4`)
  - Referencia en repositorio: `audit/runs-manifest.sha256` (`runs/cert-spec-v1.2.0/SHA256SUMS.txt` = `b7a64f13d6a894df22101fb949045625f495e72126cfeb07d277a7196256f88c`)
- **Revisor Independiente emisor (`RI`):** `RI-01` (conformidades técnicas de `AN-01`, `LT-01`, `DBA-01` y `QA-01` registradas en artefactos trazados)
- **Veredicto `CERT-SPEC v1.2.0`:** **EMITIDO / APROBADO**

## Evaluación de las `9` áreas de compuerta `CERT-SPEC v1.2.0`

| # | Área de compuerta | Evidencia verificada | Estado |
| :-: | :--- | :--- | :---: |
| 1 | **Universo normativo (`documents[]` y OCR)** | `5` PDFs congelados con Git LFS + `docs/normativa/SHA256SUMS.txt`; `276/276` unidades primarias activas (`RPA=202`, `RCO=27`, `ICO=47`) en `docs/normativa/rule-catalog.yaml` (`5` capas, `0` huecos, `CER = 0.299 % <= 1 %`, `0` discrepancias OCR). | **PASA** |
| 2 | **Trazabilidad atómica bidireccional y documentación generada** | `canonical/rule-matrix.yaml` (`rule-matrix.v1.schema.json`, `276/276` reglas con simetría bidireccional 1:1 contra los `6` archivos de `canonical/` y `0` fugas a Fase 2); `canonical/traceability.yaml` con `7/7` enlaces `VERIFIED` (`TRC-007` actualizado a `57` historias Sprint 0, `0` sospechosos, `RI-01`); `4/4` vistas en `docs/generated/` bit a bit conformes (`generate_docs --check`, `check_rule_matrix`, `check_citations --require-coverage`). | **PASA** |
| 3 | **Base de datos y migraciones PG15** | `canonical/schema.dbml` sincronizado 1:1 con `canonical/migrations/0001..0013` (`104` tablas con anclajes `[REG-*]`/`[OPERATIONAL_EXTENSION]` en Sprint 0, `101` enums, `220/220` FK dirigidas, `10` semillas `regla_plazo` actualizadas vía `ON CONFLICT (codigo) DO UPDATE` en `0013`); cabeceras `-- sigma-migration:` y `lock_timeout` en `13/13` migraciones. | **PASA** |
| 4 | **Contratos API OpenAPI 3.1 y UX** | `canonical/openapi.yaml` (`246` paths `/api/v1/*`, `207` operaciones Sprint 0 ancladas con `x-normative-refs`, `56` Fase 2 aisladas) validado con Redocly CLI (`0` errores, `0` advertencias); `canonical/ux-routes.yaml` (`13` rutas cubriendo `57/57` historias Sprint 0). | **PASA** |
| 5 | **Máquinas EFSM y colas** | `canonical/fsm.yaml` con `41/41` valores de estado SQL (`17 ASC` / `37` transiciones, `10 CONV` / `15` transiciones, `14 INSC` / `25` transiciones = `77` transiciones MECE) realineadas 1:1 con `RPA 2022` y `RCO 2006` (`FND-2026-0062` cerrado) y `check_efsm.py` en verde. | **PASA** |
| 6 | **Seguridad de app, PG15 y aislamiento Fase 2** | `6` roles PG15, `RLS FORCE` (`PERMISSIVE` + `RESTRICTIVE` + `sigma_migrator`), `fn_contexto_actual()` con `InitPlan`, `45/45` pruebas `pgTAP` (`01`+`02`+`03_hard_parameters_seeds.sql`) y `8/8` mutaciones eliminadas en CI vivo sobre `0001..0013`; `rbac.v1.schema.json` extendido conservando `additionalProperties: false` y línea base `33/9/188`; `check_rbac`, `check_rule_matrix` y `test_hard_parameters.py` activos en `qa-stage-1`. | **PASA** |
| 7 | **Auditoría IA `QA-STAGE-2`, parámetros duros y ledger** | Benchmark `K = 3` (`Recall = 100 %`, `Precision = 100 %`, `TECN = 0 %`, `FN_{A∩B} = 0 %`); auditoría quirúrgica dual de parámetros duros (`Nemotron 3.5 Super` + `Gemini Helium Medium`) consolidada en `audit/hard-parameters-audit-report.md` y `audit/hard-parameters-expected.yaml` (`18/18` aserciones CI); ledger `audit/findings-ledger.yaml` (`63` registros): `0` `P0_CRITICAL` abiertos, `0` `P1_HIGH` técnicos abiertos (`FND-2026-0060`–`0062` cerrados por `RI-01`, `FND-2026-0063` por `QA-01`). | **PASA** |
| 8 | **Incertidumbre normativa, ADRs y registro de riesgos** | `22` decisiones `DEC-01`..`DEC-22` (`13` `CLASS_3_FLOW_BLOCKING` en `PENDING_UNEG` con `blocking_gate_active = true`), `docs/adr/ADR-0001`–`ADR-0005` (`ADR-0001.md:17` enmendado por `ADR-0005`), `docs/architecture.md`, `docs/threat-model.md`, dossier UNEG y `12` riesgos `RSK-01`..`RSK-12`. | **PASA** |
| 9 | **Manifiesto sellado y evidencias firmadas** | `100 %` de trazas promovidas (`0` en staging) a `sigma-system-specs-evidence-runs` bajo commit `9a86def` y tag `cert-spec-v1.2.0` firmados con SSH (`git verify-tag` aprobado) y `docs/certification/CERT-SPEC-MANIFEST.sha256` (`49/49`) validado con `sha256sum -c`. | **PASA** |

## Condiciones de vigencia e invalidación (CCB)

1. Este acto reemplaza a `CERT-SPEC v1.1.0` y certifica exclusivamente el commit `7c7a36658208027c524be321f3e0b1ceed8924bc` y los `49` artefactos listados en `docs/certification/CERT-SPEC-MANIFEST.sha256`.
2. Cualquier modificación posterior en `docs/normativa/` o `canonical/` invalida automáticamente este certificado conforme a la política CCB.
3. `CERT-RELEASE` permanece como acto externo de la UNEG sujeto a la ratificación de las `13` decisiones `CLASS_3_FLOW_BLOCKING` pendientes; mientras tanto las ramas afectadas conservan su compuerta fail-closed activa.
