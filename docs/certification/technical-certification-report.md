# Informe de Certificación Técnica de Especificaciones (`CERT-SPEC v1.1.0` · CCB Re-certificación)

- **Acto de certificación:** `CERT-SPEC v1.1.0` (actualización CCB tras auditoría de completitud artículo por artículo `276/276` y cierre de brechas en PRs `#72`–`#74`; ruta crítica técnica desacoplada de `CERT-RELEASE` institucional UNEG)
- **Commit certificado de `sigma-system-specs`:** `e7eb7db319dc39a6cd159de3042e4a258950588b`
- **Manifiesto sellado (`42` artefactos):** `docs/certification/CERT-SPEC-MANIFEST.sha256` (verificado con `sha256sum -c`, `0` errores)
- **Almacén externo de evidencias firmadas:** `jose-miserol/sigma-system-specs-evidence-runs`
  - `v1.0.0`: commit `e1b4af41dec819e9bd2c7699be8374222c11fd7b`, tag `cert-spec-v1.0.0` (`QA-STAGE-2` Ascenso + Sprint 0)
  - `v1.1.0`: commit `45b702d82d6678f132bf4012646f60e1590a0c92`, tag anotado firmado SSH **`cert-spec-v1.1.0`** (verificado con `git verify-tag cert-spec-v1.1.0` -> `Good "git" signature`, huella `SHA256:zK8uLT/8V6ucUyHDl/K9pKzgZLCRGfhFA9Tx5VM+iY4`)
  - Referencia en repositorio: `audit/runs-manifest.sha256` (`runs/cert-spec-v1.1.0/SHA256SUMS.txt` = `babede1d565a51276c424db09b278c9225927b99e5334158003d1b56259d89d2`)
- **Revisor Independiente emisor (`RI`):** `RI-01` (conformidades técnicas de `AN-01`, `LT-01`, `DBA-01` y `QA-01` registradas en artefactos trazados)
- **Veredicto `CERT-SPEC v1.1.0`:** **EMITIDO / APROBADO**

## Evaluación de las `9` áreas de compuerta `CERT-SPEC v1.1.0`

| # | Área de compuerta | Evidencia verificada | Estado |
| :-: | :--- | :--- | :---: |
| 1 | **Universo normativo (`documents[]` y OCR)** | `5` PDFs congelados con Git LFS + `docs/normativa/SHA256SUMS.txt`; `276/276` unidades primarias activas (`RPA=202`, `RCO=27`, `ICO=47`) en `docs/normativa/rule-catalog.yaml` (`5` capas, `0` huecos, `CER = 0.299 % <= 1 %`, `0` discrepancias OCR). | **PASA** |
| 2 | **Trazabilidad y documentación generada** | `canonical/traceability.yaml` con `7/7` enlaces `VERIFIED` (`5/5 CRITICAL` + `2/2 ROUTINE`, `0` enlaces sospechosos, `author != independent_reviewer`); `docs/generated/traceability-matrix.{md,csv}` bit a bit conformes (`check_citations --require-coverage`). | **PASA** |
| 3 | **Base de datos y migraciones PG15** | `canonical/schema.dbml` sincronizado 1:1 con `canonical/migrations/0001..0012` (`104` tablas, `101` enums ampliados con `TRASLADO`, `EXPEDIENTE_DISCIPLINARIO` y causales `RPA 169–171`, `220/220` FK dirigidas, `14` columnas de completitud y `10` semillas `regla_plazo` aplicadas sobre PG15 real); cabeceras `-- sigma-migration:` y `lock_timeout` en `12/12` migraciones. | **PASA** |
| 4 | **Contratos API OpenAPI 3.1 y UX** | `canonical/openapi.yaml` (`246` paths `/api/v1/*`, incluyendo contratación por necesidad impostergable, asesores académicos, labor externa `<= 40 h`, carga académica DE/TC, carteles disciplinarios y dedicación de auxiliares) validado con Redocly CLI (`0` errores, `0` advertencias); `canonical/ux-routes.yaml` (`13` rutas cubriendo `57/57` historias Sprint 0). | **PASA** |
| 5 | **Máquinas EFSM y colas** | `canonical/fsm.yaml` reconstruido con paridad exacta `41/41` estados contra `0001_enums.sql` (`17 ASC` / `37` transiciones, `10 CONV` / `15` transiciones, `14 INSC` / `25` transiciones = `77` transiciones MECE) y guarda bloqueante SQL en `check_efsm.py` (`11/11` pruebas). | **PASA** |
| 6 | **Seguridad de app, PG15 y aislamiento Fase 2** | `6` roles PG15, `RLS FORCE` (`PERMISSIVE` + `RESTRICTIVE` + `sigma_migrator`), `fn_contexto_actual()` con `InitPlan`, `35/35` pruebas `pgTAP` y `8/8` mutaciones de seguridad eliminadas (`pgtap` live en CI sobre `0001..0012`); `Bandit`, `pip-audit`, `gitleaks` y branch protection `up-to-date` activos. | **PASA** |
| 7 | **Auditoría IA `QA-STAGE-2`, completitud `276/276` y ledger** | Benchmark `K = 3` (`Recall = 100 %`, `Precision = 100 %`, `TECN = 0 %`, `FN_{A∩B} = 0 %`); auditoría de completitud artículo por artículo `276/276` (`8` shards `Nemotron 3.5 Super` + `3` lotes `Gemini Helium Medium`) remediada en PRs `#72`–`#74`; ledger `audit/findings-ledger.yaml` (`59` registros): `0` `P0_CRITICAL` abiertos, `0` `P1_HIGH` técnicos abiertos (`FND-2026-0057` y `FND-2026-0058` cerrados por `RI-01`). | **PASA** |
| 8 | **Incertidumbre normativa y registro de riesgos** | `22` decisiones `DEC-01`..`DEC-22` en `docs/normativa/institutional-decisions.yaml` (`13` `CLASS_3_FLOW_BLOCKING` con `blocking_gate_active = true` y `50` hallazgos en `INSTITUTIONAL_DECISION`), dossier UNEG en `docs/certification/uneg-consultation-dossier.md` y registro de `12` riesgos `RSK-01`..`RSK-12` en `docs/certification/risk-register.yaml`. | **PASA** |
| 9 | **Manifiesto sellado y evidencias firmadas** | `100 %` de trazas promovidas (`0` en staging) a `sigma-system-specs-evidence-runs` bajo commit `45b702d` y tag `cert-spec-v1.1.0` firmados con SSH (`git verify-tag` aprobado) y `docs/certification/CERT-SPEC-MANIFEST.sha256` (`42/42`) validado con `sha256sum -c`. | **PASA** |

## Condiciones de vigencia e invalidación (CCB)

1. Este acto reemplaza a `CERT-SPEC v1.0.0` y certifica exclusivamente el commit `e7eb7db319dc39a6cd159de3042e4a258950588b` y los `42` artefactos listados en `docs/certification/CERT-SPEC-MANIFEST.sha256`.
2. Cualquier modificación posterior en `docs/normativa/` o `canonical/` invalida automáticamente este certificado conforme a la política CCB.
3. `CERT-RELEASE` permanece como acto externo de la UNEG sujeto a la ratificación de las `13` decisiones `CLASS_3_FLOW_BLOCKING` pendientes; mientras tanto las ramas afectadas conservan su compuerta fail-closed activa.
