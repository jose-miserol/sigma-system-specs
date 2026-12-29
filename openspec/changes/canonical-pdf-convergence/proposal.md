# Propuesta: Convergencia Normativa Integral de Artefactos Canónicos frente a los PDFs Oficiales

## Resumen ejecutivo (5W1H)

Tras la emisión de la certificación técnica v1.2.0 (`CERT-SPEC v1.2.0`), un enjambre dual independiente de ocho agentes en dos familias distintas (`NVIDIA Nemotron 3.5 Super VL` como auditor y `Google Gemini Helium` como refutador adversarial) auditó cada archivo bajo `canonical/` frente a los cinco documentos oficiales en formato de documento portátil (PDF) verificados criptográficamente en `docs/normativa/pdfs/`. El dictamen confirmó cero hallazgos críticos de seguridad o fuga de Fase 2, pero identificó siete defectos de prioridad alta (`P1_HIGH`) y doce de prioridad media (`P2_MEDIUM`) que impiden declarar los artefactos canónicos listos para generar código de producción sin ambigüedad.

Este cambio formaliza, en entregas acotadas y verificables, la remediación de todos los defectos confirmados sobre el control de acceso basado en roles (RBAC), la matriz normativa atómica, la base de datos PostgreSQL 15, los flujos de máquina de estados finitos extendida (EFSM), el contrato de interfaz de programación de aplicaciones OpenAPI 3.1.0, las historias de usuario y las rutas de experiencia de usuario (UX), junto con un bucle iterativo dual que repetirá las olas de auditoría y refutación hasta alcanzar cero hallazgos verdaderos pendientes antes de recertificar.

## Qué cambia

1. **Alineación normativa del control de acceso y la matriz atómica:** se corrigen las referencias normativas desplazadas en diez permisos activos de Sprint 0 de `canonical/rbac.yaml`, se reclasifican los artículos 17 y 18 del Reglamento del Personal Académico (RPA) como vigentes en Sprint 0 por sus funciones sobre concursos de oposición y escalafón, se concede al Consejo Universitario la competencia anual de evaluación de desempeño de los artículos 83 y 84 del RPA, se habilita el anclaje `normative_refs` en `roles[]` y `grants[]`, y se depuran falsos verdes y referencias de `canonical/rule-matrix.yaml`, `canonical/fsm.yaml` y `canonical/traceability.yaml`.
2. **Convergencia física PostgreSQL 15 (`0014` y `pgTAP`):** se materializan en migración incremental aditiva los nueve disparadores de negocio de Sprint 0 (`fn_*`), los índices únicos con `NULLS NOT DISTINCT`, los índices únicos parciales, las restricciones de exclusión temporal (`EXCLUDE USING gist`) y las semillas faltantes de `regla_plazo`, respaldados por pruebas automatizadas `pgTAP`.
3. **Cierre de flujos Sprint 0 y contratos OpenAPI 3.1.0 tipados:** se corrige la trazabilidad de notificaciones disciplinarias y tres carteles (RPA Arts. 192 y 193), se modela el flujo de reincorporación (RPA Art. 34), se vincula el permiso huérfano del auxiliar académico (RPA Art. 81), se completa la cobertura de rutas UX y se tipifican `requestBody` y respuestas `2xx` para todas las operaciones activas de Sprint 0 en `canonical/openapi.yaml`.
4. **Iteración de convergencia dual y recertificación:** se ejecutan nuevas olas de auditoría y refutación dual sobre los artefactos corregidos hasta confirmar cero hallazgos técnicos verdaderos y emitir la certificación técnica v1.3.0 (`CERT-SPEC v1.3.0`).

## Fuera de alcance (Non-goals)

- No se modifica código de aplicación en `src/` ni se activan permisos, tablas o rutas de Fase 2 (Reglamento de Selección e Ingreso y Manual Descriptivo de Cargos).
- No se resuelven unilateralmente las trece decisiones institucionales bloqueantes pendientes de ratificación por la Universidad Nacional Experimental de Guayana (`PENDING_UNEG`).
- No se alteran archivos protegidos de integración continua ni políticas de seguridad sin aprobación explícita.

## Impacto en áreas sensibles y plan de reversión

El cambio impacta esquemas de control de acceso (`rbac.v1.schema.json`), migraciones PostgreSQL 15 (`0014`), contratos HTTP (`openapi.yaml`) y trazabilidad criptográfica (`traceability.yaml`). Cada etapa entra en un pull request (PR) independiente y reversible mediante `git revert` sin migraciones destructivas; las migraciones nuevas son estrictamente aditivas e idempotentes.
