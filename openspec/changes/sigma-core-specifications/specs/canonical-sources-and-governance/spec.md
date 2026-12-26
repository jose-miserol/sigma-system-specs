# Spec Delta: Fuentes canónicas, propiedad y gobierno institucional

## Purpose

Describe cómo se organiza `sigma-system-specs` junto a sus almacenes externos aislados, qué artefacto manda en cada dominio sin formar ciclos, cómo se resuelven conflictos de autoridad en 5 niveles y cómo operan la matriz RACI, la recusación y las decisiones institucionales DEC-*.

## ADDED Requirements

### Requirement: Estructura del repositorio principal y almacenes externos aislados
El repositorio `sigma-system-specs` MUST organizar sus artefactos en rutas coherentes (`docs/normativa/`, `docs/governance.md`, `docs/generated/`, `docs/certification/`, `canonical/`, `verification/` y `audit/`), manteniendo PDFs y PNGs bajo Git LFS y alojando el holdout y las evidencias selladas en almacenes externos independientes.

#### Scenario: Separación física del conjunto holdout y del repositorio de evidencias
- **GIVEN** la configuración de `sigma-system-specs` con Git LFS para `docs/normativa/pdfs/` y `docs/normativa/images/`
- **WHEN** `[MANUAL: QA/RI]` aprovisionan el almacén externo `sigma-system-specs-holdout/` y el repositorio externo `sigma-system-specs-evidence-runs/`
- **THEN** el almacén de holdout reside fuera de `sigma-system-specs` con acceso de lectura restringido solo a `RI` y al token del runner CI
- **AND** el repositorio de evidencias reside en un repositorio Git separado protegido contra `force-push` y borrado
- **AND** cada publicación de evidencias lleva commits y tags firmados con GPG/SSH más manifiestos `SHA256SUMS.txt` referenciados en `audit/runs-manifest.sha256`

#### Scenario: Bloqueo cuando se intenta guardar el holdout dentro del repositorio principal
- **GIVEN** una propuesta para alojar el conjunto holdout como carpeta o rama dentro de `sigma-system-specs`
- **WHEN** `[MANUAL: RI]` audita el aislamiento previo a `QA-STAGE-2`
- **THEN** la configuración es rechazada porque Git no permite restringir lectura por carpeta o rama para separar a `QA` de los casos de evaluación

### Requirement: Propiedad exclusiva por dominio y grafo acíclico de dependencias
Los archivos editables de `canonical/` MUST tener un único propietario funcional formando un grafo acíclico dirigido (DAG) validado en CI por `verification/validators/check_referential_integrity.py`, con `canonical/migrations/*.sql` como fuente ejecutable y `docs/generated/` estrictamente derivado.

#### Scenario: Precedencia ejecutable de canonical/migrations/*.sql y ruptura del ciclo FSM-OpenAPI
- **GIVEN** las fuentes canónicas `canonical/migrations/*.sql`, `canonical/schema.dbml`, `canonical/rbac.yaml`, `canonical/fsm.yaml`, `canonical/openapi.yaml`, `canonical/ux-routes.yaml`, `canonical/stories.yaml` y `canonical/traceability.yaml`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `verification/validators/check_referential_integrity.py` en un PR
- **THEN** `canonical/migrations/*.sql` actúa como fuente ejecutable de verdad en PostgreSQL 15
- **AND** CI falla si `canonical/schema.dbml` diverge del SQL en tablas, columnas, tipos base, PK, FK o enums
- **AND** `canonical/fsm.yaml` referencia únicamente enums de `canonical/migrations/*.sql` y permisos de `canonical/rbac.yaml`, sin mencionar ningún `operationId` de `canonical/openapi.yaml`
- **AND** `canonical/openapi.yaml` expone DTOs `camelCase` vinculados a eventos de `canonical/fsm.yaml` y permisos de `canonical/rbac.yaml` sin acoplarse a nombres físicos de columnas
- **AND** `canonical/ux-routes.yaml` consume únicamente permisos de `canonical/rbac.yaml` y `operationId` de `canonical/openapi.yaml` sin crear permisos ni rutas nuevas

#### Scenario: Fallo de CI ante edición manual en docs/generated o ciclo en el DAG
- **GIVEN** un PR que modifica manualmente `docs/generated/*` (incluyendo `traceability-matrix.md` o `traceability-matrix.csv`) o añade una referencia de `canonical/fsm.yaml` hacia `canonical/openapi.yaml`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `QA-STAGE-1`
- **THEN** CI rechaza el PR al detectar diferencia bit a bit frente a `verification/validators/generate_docs.py` o la existencia de un ciclo en el grafo de dependencias

### Requirement: Jerarquía de autoridad de 5 niveles y regla de desempate ante conflictos
Cuando dos fuentes se contradigan, el equipo y los validadores MUST aplicar la jerarquía de cinco niveles (1: normativa nacional, 2: reglamentos UNEG, 3: decisiones ratificadas `DEC-*`, 4: `canonical/`, 5: validadores e IA), donde el nivel numérico menor siempre prevalece.

#### Scenario: Escalado obligatorio ante contradicción con normativa nacional (nivel 1)
- **GIVEN** una contradicción entre un reglamento UNEG (nivel 2), una ficha `DEC-*` (nivel 3) o un artefacto en `canonical/` (nivel 4) frente a normativa nacional de nivel 1 (Constitución, Ley de Universidades o LOPA)
- **WHEN** `[MANUAL: AN/LT]` o un validador detecta la colisión
- **THEN** el caso se registra en `docs/normativa/institutional-decisions.yaml` con `conflict_type = LEGAL_HIERARCHY_CONFLICT`
- **AND** se escala a Consultoría Jurídica y al Consejo Universitario de la UNEG (`UNEG`), impidiendo cualquier resolución unilateral por ingeniería, validadores o agentes IA (nivel 5)

#### Scenario: Resolución entre reglamentos UNEG (nivel 2), decisiones DEC-* (nivel 3) y canonical/ (nivel 4)
- **GIVEN** una contradicción entre dos fuentes de distinto nivel o entre dos normas dentro del nivel 2 (`RPA 2022`, `RCO 2006`, `ICO 2006` u otra normativa declarada en `documents[]`)
- **WHEN** `[MANUAL: LT/AN]` determina qué obligación prevalece y dónde aplicar el cambio
- **THEN** ante distinto nivel prevalece siempre la fuente de menor número (nivel 2 sobre niveles 3–5; nivel 3 ratificado sobre niveles 4–5; nivel 4 sobre nivel 5) y la corrección se aplica en el artefacto propietario de nivel superior numérico
- **AND** ante choque dentro del mismo nivel 2 (dos reglamentos UNEG en conflicto) se abre una ficha `DEC-*` de nivel 3 (`conflict_type = NORMATIVE_ANTINOMY`) dirigida a `UNEG`, sin inventar interpretaciones en código ni dejar la decisión a nivel 5

### Requirement: Matriz RACI de 6 roles, recusación e integración protegida
El archivo `docs/governance.md` MUST distribuir las `11` actividades de gobierno entre `6` roles (`LT`, `DBA`, `AN`, `QA`, `RI` y `UNEG`) garantizando exactamente una `A` por fila, `A != R` en actividades operativas, recusación `author != approver` y protección de rama `up-to-date`.

#### Scenario: Separación estricta de responsabilidades entre construcción, QA, RI y hotfixes
- **GIVEN** un equipo real de `1,5` a `3,0` FTE donde `OP-IA` opera como subfunción integrada dentro de `QA`
- **WHEN** `[MANUAL: LT/RI]` asignan roles en las `11` filas de la matriz RACI
- **THEN** `RI` no edita `docs/normativa/`, `canonical/`, `verification/` ni código de aplicación, y nunca aprueba (`A`) excepciones temporales
- **AND** `RI` ejerce `A/R` exclusivo sobre `sigma-system-specs-holdout/`, cierres `P0_CRITICAL`/`P1_HIGH`, muestreo `OK` y actas `CERT-SPEC`/`CERT-BUILD`
- **AND** `QA` no construye (`R`/`A`) en `docs/normativa/` ni `canonical/` y carece de permisos de lectura sobre el almacén holdout
- **AND** en la fila 8 (hotfixes y CCB), `LT` y `DBA` se alternan de forma mutuamente excluyente según autoría (`LT` es `A` si el autor no es `LT`; `DBA` es `A` si el autor es `LT`), garantizando siempre `1` única `A` y `A != R`

#### Scenario: Bloqueo de autoaprobación y ramas desactualizadas en main
- **GIVEN** un PR hacia `main` cuyo autor intenta aprobar su propio cambio o cuya rama está desactualizada frente al último commit de `main`
- **WHEN** `[AUTOMATIZADO: Git/CI]` evalúa las reglas de protección de rama
- **THEN** impide la fusión por `Require branches to be up to date before merging`, checks de `QA-STAGE-1` y revisión `CODEOWNERS` con `author != approver`
- **AND** resuelve cualquier recusación mediante rotación cruzada entre `LT`, `DBA`, `AN` y `QA` sin depender de `GitHub Merge Queue` Enterprise

### Requirement: Decisiones institucionales DEC-* con bloqueo fail-closed y control anti-rebaja
Toda incertidumbre normativa registrada en `docs/normativa/institutional-decisions.yaml` MUST clasificarse en `CLASS_1_OPERATIONAL_NEUTRAL`, `CLASS_2_PROVISIONAL_APPROVAL` o `CLASS_3_FLOW_BLOCKING`, aplicando bloqueo físico fail-closed en ramas `CLASS_3_FLOW_BLOCKING` no ratificadas e impidiendo rebajas unilaterales de clase.

#### Scenario: Bloqueo fail-closed en dos capas para decisiones CLASS_3_FLOW_BLOCKING sin ratificar
- **GIVEN** una decisión `DEC-*` de `CLASS_3_FLOW_BLOCKING` cuyo `ratification_status` no es `UNEG_RATIFIED`
- **WHEN** `[AUTOMATIZADO: API/PG15]` recibe un intento de ejecutar el flujo afectado en la API o en la base de datos
- **THEN** `blocking_gate_active` permanece en `true`
- **AND** la API responde `422 Unprocessable Content` (`BLOCKED_PENDING_UNEG_RESOLUTION`)
- **AND** la guarda de base de datos o feature flag de compilación impide ejecutar la rama
- **AND** se prohíbe usar valores por defecto, `PROVISIONALLY_ENDORSED` o `ENGINEERING_DEFINED`, confinando cualquier fixture sandbox a `verification/` aislado en compilación

#### Scenario: Control de avales provisionales en CLASS_2 y parámetros neutros en CLASS_1
- **GIVEN** una decisión `CLASS_2_PROVISIONAL_APPROVAL` en `PENDING_UNEG`, `REVOKED` o en `PROVISIONALLY_ENDORSED` con `endorsement_expiry_date` vencida
- **WHEN** `[AUTOMATIZADO: CI]` evalúa las compuertas de liberación
- **THEN** bloquea nuevas liberaciones (`blocking_gate_active = true` en `PENDING_UNEG` y `REVOKED`, y fallo CI al vencer `endorsement_expiry_date`) hasta contar con aval vigente o `UNEG_RATIFIED`
- **AND** las decisiones `CLASS_1_OPERATIONAL_NEUTRAL` (`conflicting_rules: []`) se registran como `ENGINEERING_DEFINED` con `blocking_gate_active = false` y no bloquean ninguna certificación

#### Scenario: Auditoría inmutable contra rebaja unilateral desde CLASS_3_FLOW_BLOCKING
- **GIVEN** una reclasificación de una decisión `DEC-*` desde `CLASS_3_FLOW_BLOCKING` hacia `CLASS_2_PROVISIONAL_APPROVAL` o `CLASS_1_OPERATIONAL_NEUTRAL`
- **WHEN** `[AUTOMATIZADO: CI]` valida `docs/normativa/institutional-decisions.yaml` contra `audit/schemas/institutional-decisions.v1.schema.json` y `verification/validators/check_referential_integrity.py`
- **THEN** exige una entrada en `reclassification_history[]` con `previous_class != new_class`, `normative_justification` (`>= 20` caracteres) y los campos `an_signer`, `qa_signer` y `ri_reviewer` no nulos
- **AND** verifica que las tres firmas correspondan a personas distintas por pares (`an_signer != qa_signer`, `an_signer != ri_reviewer` y `qa_signer != ri_reviewer`)
