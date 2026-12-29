# Lista de tareas: Convergencia Normativa Integral de Artefactos Canónicos

## Fase 1 — RBAC, Matriz Atómica, EFSM y Trazabilidad

- [ ] 1.1 Extender `verification/validators/rbac.v1.schema.json` para aceptar `normative_refs`, `decision_refs` y `adr_refs` en `roles[]` y `grants[]`, corregir las diez `normative_refs` desplazadas de permisos Sprint 0, reclasificar `REG-RPA-ART-017` y `REG-RPA-ART-018` a `IN_SCOPE_S0`, conceder `desempeno:conocer_ponderar` a `ROLE_CONSEJO_UNIVERSITARIO`, poblar `normative_refs` en los `24` roles y `grants[]` Sprint 0, documentar sujetos externos (`RPA Arts. 29.b/c, 34, 35`) y `CONSEJO_INVESTIGACION_POSTGRADO` (`Art. 95`), propagar `decision_refs: [DEC-11]` en `canonical/fsm.yaml`, corregir `MAT-B03`/`B04`/`B05` en `canonical/rule-matrix.yaml`, regenerar `docs/generated/` y resincronizar `canonical/traceability.yaml` con pruebas unitarias y negativas en verde.

## Fase 2 — Base de datos PostgreSQL 15 y `pgTAP`

- [ ] 2.1 Crear `canonical/migrations/0014_triggers_pg15_constraints_and_seeds.sql` con los nueve disparadores PL/pgSQL de Sprint 0 (`fn_*`), `UNIQUE NULLS NOT DISTINCT`, índices únicos parciales, `EXCLUDE USING gist (daterange)` en tablas temporales de Sprint 0, semillas faltantes de `regla_plazo` (`RPA Arts. 58, 61, 62, 63, 66, 67, 192`), ajuste de `PLAZO_ICO_APERTURA` y endurecimiento de `deposito_trabajo_merito`, acompañado de `verification/pgtap/04_triggers_and_pg15_constraints.sql` (casos positivos y negativos) conectado a `verification/pgtap/run_pgtap.sh` y actualización de `audit/hard-parameters-expected.yaml` y `docs/architecture.md`.

## Fase 3 — Flujos Sprint 0 y Contratos OpenAPI 3.1.0 Tipados

- [ ] 3.1 Corregir la trazabilidad y autorización de notificaciones disciplinarias y carteles (`RPA Arts. 192–193`) en `canonical/openapi.yaml`, `canonical/stories.yaml` (`HU-OPO-20E`) y `canonical/rule-matrix.yaml`, incorporar el flujo de reincorporación (`REG-RPA-ART-034`), conectar el permiso huérfano `oposicion:postular_auxiliar` (`REG-RPA-ART-081`), mapear `postAuthMfaVerificacion` en `canonical/ux-routes.yaml`, subsanar los seis `x-source-line: 0` y resincronizar `canonical/traceability.yaml` y `docs/generated/`.
- [ ] 3.2 Tipificar `components.schemas`, `requestBody` para las `166` operaciones de escritura de Sprint 0 y esquemas de respuesta `2xx` para las `207` operaciones activas de Sprint 0 en `canonical/openapi.yaml`, validando `0` errores y `0` advertencias en Redocly CLI, paridad con `check_rule_matrix` y pruebas de contrato.

## Fase 4 — Iteración Dual de Convergencia y Recertificación

- [ ] 4.1 Ejecutar olas iterativas del enjambre dual (Familia A `Nemotron` + Familia B `Gemini Helium`) sobre `canonical/*` frente a los PDFs oficiales, remediando en PRs acotados cualquier hallazgo técnico verdadero confirmado hasta alcanzar `0` hallazgos `P0`/`P1`/`P2` reales pendientes.
- [ ] 4.2 Cerrar los hallazgos del enjambre en `audit/findings-ledger.yaml`, actualizar `docs/certification/CERT-SPEC-MANIFEST.sha256`, `audit/runs-manifest.sha256` y `docs/certification/technical-certification-report.md` para emitir `CERT-SPEC v1.3.0` con evidencia firmada y todos los checks de CI en verde.
