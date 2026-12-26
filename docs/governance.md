# Gobernanza de sigma-system-specs

## Jerarquía de autoridad (5 niveles)
1. Normativa nacional (Constitución, Ley de Universidades, LOPA).
2. Reglamentos UNEG (RPA, RCO, ICO, RSI, MDC).
3. Decisiones ratificadas `DEC-*`.
4. `canonical/`.
5. Validadores e IA (`OP-IA` integrada en `QA`).

Regla de desempate: nivel numérico menor prevalece. Conflicto contra nivel 1 → `LEGAL_HIERARCHY_CONFLICT` escalado a Consultoría Jurídica y Consejo Universitario UNEG. Conflicto dentro del nivel 2 → ficha `DEC-*` con `NORMATIVE_ANTINOMY` dirigida a UNEG.

## Matriz RACI (11 actividades × 6 roles: LT, DBA, AN, QA, RI, UNEG; `OP-IA` subfunción de `QA`, sin fila ni columna)

| # | Actividad / Entregable | LT | DBA | AN | QA | RI | UNEG |
|---|------------------------|----|-----|----|----|----|------|
| 1 | Congelamiento `docs/normativa/pdfs/`, `docs/normativa/baseline/` y `SHA256SUMS.txt` | A | I | C | R | I (audita) | I |
| 2 | Transcripción OCR, catálogo `REG-*` y borradores `DEC-*` (`docs/normativa/`) | A (calidad/cotejo cruzado) | I | R | C (valida esquemas) | I (audita) | C |
| 3 | Mantenimiento de `canonical/migrations/`, `canonical/schema.dbml`, endurecimiento PG15 y DR/PITR | A (CODEOWNER cruzado) | R | I | C | I (audita) | I |
| 4 | Mantenimiento de `canonical/openapi.yaml`, `rbac.yaml`, `fsm.yaml`, `ux-routes.yaml`, `stories.yaml`, `traceability.yaml` | R | A (CODEOWNER cruzado) | C | C (validadores) | I (audita) | I |
| 5 | Mantenimiento de `verification/`, `audit/eval-corpus/calibration-set/`, CI (`SAST`/`SCA`/secretos), `sigma-system-specs-evidence-runs/` y `QA-STAGE-2` (sin lectura de holdout) | C | C (pgTAP) | C (corpus) | A/R | I (audita) | I |
| 6 | Gestión de `audit/findings-ledger.yaml`, calibración de severidades, disensos (`INCONCLUSIVE`) y cierres `P2_MEDIUM`/`P3_LOW` | C | C | C | A/R (!= author) | I (audita) | I |
| 7 | Aprobación y renovación única de excepciones temporales (`P1_HIGH` no crítico, `<= 15` d.h., máx. `1` renovación) | R (su dominio) | R (su dominio) | C | A (sin autoría) | C (consultivo; nunca A) | I (acepta en CERT-RELEASE) |
| 8 | Cambios de emergencia (hotfix) y CCB (asignación condicional mutuamente excluyente por autoría: exactamente `1` `A`, `A != R`) | A (autor != LT) / R (autor = LT) | R (autor = DBA) / A (autor = LT) | I | C (pruebas rápidas) | C (auditoría post-hoc <= 48 h.h.) | C (obligatorio si altera regla de negocio) |
| 9 | Autoría y custodia exclusiva de `sigma-system-specs-holdout/`, cierre independiente `P0_CRITICAL`/`P1_HIGH` y muestreo humano estratificado `OK` | C | C | C | I (sin lectura de holdout) | A/R (!= author) | I |
| 10 | Emisión de actas técnicas `CERT-SPEC` y `CERT-BUILD` | C (conformidad) | C (conformidad) | C (conformidad) | C (evidencias) | A/R | I |
| 11 | Ratificación de decisiones `CLASS_2_PROVISIONAL_APPROVAL`/`CLASS_3_FLOW_BLOCKING`, aceptación de excepciones y emisión externa `CERT-RELEASE` | I | I | C (dossier) | I | I | A/R |

## Política de recusación, CODEOWNERS, rama y aislamiento
- Recusación: `author != approver` con rotación cruzada en `1,5–3,0` FTE (`LT`, `DBA`, `AN`, `QA`).
- `RI` nunca aprueba (`A`) excepciones temporales ni edita `docs/normativa/`, `canonical/` ni `verification/`; custodia exclusiva de `sigma-system-specs-holdout/`.
- `QA` sin lectura de holdout; `QA-STAGE-2` sin lectura de holdout.
- `CODEOWNERS`: política objetivo por rol (`LT` sobre `canonical/openapi.yaml` y `canonical/fsm.yaml`; `DBA` sobre `canonical/migrations/` y `canonical/schema.dbml`; `AN` sobre `docs/normativa/`; `QA` sobre `verification/` y `audit/`). Estado efectivo en esta cuenta personal (`@jose-miserol`): `.github/CODEOWNERS` cubre explícitamente todas estas rutas asignadas transitoriamente a `@jose-miserol` (y `.github/rulesets/main-protection.json` mantiene `require_code_owner_review: false`); la segregación técnica automática `LT != DBA` y `author != approver` en GitHub se activa al migrar a una organización o incorporar cuentas distintas por rol (`@<org>/<equipo>`), verificable con `verify_codeowners(..., require_distinct_domain_owners=True)`.
- Rama `main`: `Require branches to be up to date before merging` (sin `GitHub Merge Queue` Enterprise); `author != approver` en revisión `CODEOWNERS` al operar con equipo multi-cuenta.
- Aislamiento físico obligatorio de `sigma-system-specs-holdout/` y `sigma-system-specs-evidence-runs/` fuera del repositorio principal:
  - `jose-miserol/sigma-system-specs-holdout` (privado, custodia exclusiva `RI`; 0 colaboradores externos `QA`; prueba negativa sin credenciales `RI` rechazada con HTTP `404` y `git ls-remote` código `128`; al migrar a organización restringir solo a `@<org>/sigma-ri` y runner CI de benchmark).
  - `jose-miserol/sigma-system-specs-evidence-runs` (almacén externo libre de PII y secretos, público bajo GitHub Free para habilitar rulesets activos sin *bypass* `evidence-branches-immutability` `#30550575` y `evidence-tags-immutability` `#30550577` con `deletion` y `non_fast_forward` sobre `~ALL`, migrable a privado con GitHub Pro/org; pruebas negativas verificadas rechazando `git push --force` con `GH013` y `git push --delete`).
