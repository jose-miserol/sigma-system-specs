# Matriz de Trazabilidad SIGMA

Vista derivada de solo lectura generada automáticamente por `verification/validators/generate_docs.py`.
No editar manualmente; regenerar tras cualquier cambio en `canonical/traceability.yaml`.

| record_type | record_id | source_artifact | target_artifact | criticality_or_type | status | author_or_requester | reviewer_or_approver | source_hash | target_hash | test_ids | rejection_finding_id | rationale |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| LINK | TRC-001 | docs/normativa/rule-catalog.yaml | canonical/schema.dbml | CRITICAL | UNREVIEWED | jose-miserol |  | f517d4c59f36383dfe8fe748b267a2c3e98e94cff678815c4a18002bdd9775b7 | 35f59d2e41407c73084a95adcf410c0f72509475ef573f75d82a0360590ecb71 |  |  | Reglas RPA/RCO/ICO mapeadas al modelo relacional DBML |
| LINK | TRC-002 | docs/normativa/institutional-decisions.yaml | canonical/rbac.yaml | CRITICAL | UNREVIEWED | jose-miserol |  | 0f19f05c9158427cd7c92e12ab56d28b364e63db84cd1cf46601bac3b5db570f | f93c13f248bab17ba0a54d371b776ec215935eea3b437f54401a0334ee33e45f |  |  | Decisiones DEC-* y aislamiento Fase 2 reflejados en permisos RBAC |
| LINK | TRC-003 | canonical/schema.dbml | canonical/migrations/0001_enums.sql | CRITICAL | UNREVIEWED | jose-miserol |  | 35f59d2e41407c73084a95adcf410c0f72509475ef573f75d82a0360590ecb71 | ebaa62b19aa5da936ad12467449305e4631ae9cab472b52decd0547bb3cdbe01 |  |  | Paridad de tipos enumerados DBML hacia DDL PostgreSQL 15 |
| LINK | TRC-004 | canonical/rbac.yaml | canonical/fsm.yaml | CRITICAL | UNREVIEWED | jose-miserol |  | f93c13f248bab17ba0a54d371b776ec215935eea3b437f54401a0334ee33e45f | 7dd0e412e85edd90f6a63f51e22bfbf7817d9e4155aa8603cc06813e3288ddde |  |  | Permisos requeridos por transiciones EFSM ASC/CONV/INSC |
| LINK | TRC-005 | canonical/rbac.yaml | canonical/openapi.yaml | CRITICAL | UNREVIEWED | jose-miserol |  | f93c13f248bab17ba0a54d371b776ec215935eea3b437f54401a0334ee33e45f | 26236f36366bf6c95b777fc7a9aa81ed74c3831953497897b1d617471740d286 |  |  | Permisos x-required-permission de endpoints /api/v1/* |
| LINK | TRC-006 | canonical/openapi.yaml | canonical/ux-routes.yaml | ROUTINE | UNREVIEWED | jose-miserol |  | 26236f36366bf6c95b777fc7a9aa81ed74c3831953497897b1d617471740d286 | a0d16d0072eb1dc253b09d0d00279e304c945ef5b145df70720dd4bdb3c9a95e |  |  | Consumo de operationId de OpenAPI en rutas frontend |
| LINK | TRC-007 | canonical/ux-routes.yaml | canonical/stories.yaml | ROUTINE | UNREVIEWED | jose-miserol |  | a0d16d0072eb1dc253b09d0d00279e304c945ef5b145df70720dd4bdb3c9a95e | bea01f526d42cf81b7e010aa90fb4248c304eb3ac820a201b1790ee1c64393e5 |  |  | Cobertura de rutas de interfaz frente a las 54 historias de usuario |
