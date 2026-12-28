# Informe de Certificación Técnica de Especificaciones (`CERT-SPEC` · Tarea 6.1)

- **Acto de certificación:** `CERT-SPEC` (Fase 6 — ruta crítica técnica desacoplada de `CERT-RELEASE` institucional UNEG)
- **Commit certificado de `sigma-system-specs`:** `f33c73d4f5ee978ac25c3e5427914447189ff36a`
- **Manifiesto sellado (`40` artefactos):** `docs/certification/CERT-SPEC-MANIFEST.sha256` (verificado con `sha256sum -c`, `0` errores)
- **Almacén externo de evidencias firmadas:** `jose-miserol/sigma-system-specs-evidence-runs`
  - Commit firmado SSH (`ed25519`): `e1b4af41dec819e9bd2c7699be8374222c11fd7b`
  - Tag anotado firmado SSH: `cert-spec-v1.0.0` (verificado con `git verify-tag cert-spec-v1.0.0` -> `Good "git" signature`, huella `SHA256:zK8uLT/8V6ucUyHDl/K9pKzgZLCRGfhFA9Tx5VM+iY4`)
  - Referencia en repositorio: `audit/runs-manifest.sha256` (`runs/cert-spec-v1.0.0/SHA256SUMS.txt` = `50649119e7f9351739cf65fc9c3659a53b93782a125ac4d7757bddddb7089564`)
- **Revisor Independiente emisor (`RI`):** `RI-01` (conformidades técnicas de `AN-01`, `LT-01`, `DBA-01` y `QA-01` registradas en artefactos trazados)
- **Veredicto `CERT-SPEC`:** **EMITIDO / APROBADO**

## Evaluación de las `9` áreas de compuerta `CERT-SPEC`

| # | Área de compuerta | Evidencia verificada | Estado |
| :-: | :--- | :--- | :---: |
| 1 | **Universo normativo (`documents[]` y OCR)** | `5` PDFs congelados con Git LFS + `docs/normativa/SHA256SUMS.txt`; `276/276` unidades primarias activas (`RPA=202`, `RCO=27`, `ICO=47`) en `docs/normativa/rule-catalog.yaml` (`5` capas, `0` huecos, `CER = 0.299 % <= 1 %`, `0` discrepancias OCR). | **PASA** |
| 2 | **Trazabilidad y documentación generada** | `canonical/traceability.yaml` con `7/7` enlaces `VERIFIED` (`5/5 CRITICAL` + `2/2 ROUTINE`, `0` enlaces sospechosos, `author != independent_reviewer`); `docs/generated/traceability-matrix.{md,csv}` bit a bit conformes (`check_citations --require-coverage`). | **PASA** |
| 3 | **Base de datos y migraciones PG15** | `canonical/schema.dbml` sincronizado 1:1 con `canonical/migrations/*.sql` (`104` tablas, `101` enums, `219/219` FK dirigidas en `check_referential_integrity.py`); cabeceras `-- sigma-migration:` y `lock_timeout` en `10/10` migraciones. | **PASA** |
| 4 | **Contratos API OpenAPI 3.1 y UX** | `canonical/openapi.yaml` (`240` paths `/api/v1/*`) validado con Redocly CLI (`0` errores, `0` advertencias); `canonical/ux-routes.yaml` (`13` rutas cubriendo `54/54` historias Sprint 0). | **PASA** |
| 5 | **Máquinas EFSM y colas** | `canonical/fsm.yaml` (`ASC`, `CONV`, `INSC`, `18` transiciones) verificado con `check_efsm.py`: guardas MECE sin solapamientos, estados terminales absorbentes, alcanzabilidad sin livelocks y permisos alineados con `canonical/rbac.yaml`. | **PASA** |
| 6 | **Seguridad de app, PG15 y aislamiento Fase 2** | `6` roles PG15, `RLS FORCE` (`PERMISSIVE` + `RESTRICTIVE` + `sigma_migrator`), `fn_contexto_actual()` con `InitPlan`, `35/35` pruebas `pgTAP` y `8/8` mutaciones de seguridad eliminadas (`pgtap` live en CI); `Bandit`, `pip-audit`, `gitleaks` y branch protection `up-to-date` activos. | **PASA** |
| 7 | **Auditoría IA `QA-STAGE-2`, benchmark y ledger** | Benchmark `K = 3` (`NVIDIA Nemotron 3.5 Super` + `Google Gemini Helium`, `Recall = 100 %`, `Precision = 100 %`, `TECN = 0 %`, `SFR = 0 %`, `FN_{A∩B} = 0 %`, `exposure_count = 1`); `452/452` unidades Sprint 0 cubiertas; muestra humana `OK` de `64/396` (`16.2 % >= 15 %`); ledger `audit/findings-ledger.yaml` (`57` registros): `0` `P0_CRITICAL` abiertos, `0` `P1_HIGH` técnicos abiertos (`FND-2026-0057` cerrado por `RI-01`). | **PASA** |
| 8 | **Incertidumbre normativa y registro de riesgos** | `22` decisiones `DEC-01`..`DEC-22` en `docs/normativa/institutional-decisions.yaml` (`13` `CLASS_3_FLOW_BLOCKING` con `blocking_gate_active = true` y `50` hallazgos en `INSTITUTIONAL_DECISION`), dossier UNEG en `docs/certification/uneg-consultation-dossier.md` y registro de `12` riesgos `RSK-01`..`RSK-12` en `docs/certification/risk-register.yaml`. | **PASA** |
| 9 | **Manifiesto sellado y evidencias firmadas** | `100 %` de trazas promovidas (`0` en staging) a `sigma-system-specs-evidence-runs` bajo commit `e1b4af4` y tag `cert-spec-v1.0.0` firmados con SSH (`git verify-tag` aprobado) y `docs/certification/CERT-SPEC-MANIFEST.sha256` validado con `sha256sum -c`. | **PASA** |

## Condiciones de vigencia e invalidación (CCB)

1. Este acto certifica exclusivamente el commit `f33c73d4f5ee978ac25c3e5427914447189ff36a` y los artefactos listados en `docs/certification/CERT-SPEC-MANIFEST.sha256`.
2. Cualquier modificación posterior en `docs/normativa/` o `canonical/` invalida automáticamente este certificado conforme a la política CCB.
3. `CERT-RELEASE` permanece como acto externo de la UNEG sujeto a la ratificación de las `13` decisiones `CLASS_3_FLOW_BLOCKING` pendientes; mientras tanto las ramas afectadas conservan su compuerta fail-closed activa.
