# Especificación: Convergencia Física PostgreSQL 15 (Disparadores, Restricciones y Semillas)

## ADDED Requirements

### Requirement: Materialización de disparadores de negocio e invariantes nativas PostgreSQL 15 en Sprint 0

The canonical migration suite `canonical/migrations/0001..0014.sql` SHALL implement in PostgreSQL 15 all nine Sprint 0 PL/pgSQL trigger functions documented in `canonical/schema.dbml`, the `UNIQUE NULLS NOT DISTINCT` indexes, the partial unique indexes, the `EXCLUDE USING gist (daterange)` temporal exclusion constraints for Sprint 0 tables, and the complete Sprint 0 `regla_plazo` deadline seeds.

#### Scenario: Aplicación limpia de migraciones y ejecución de pruebas pgTAP positivas y negativas
- GIVEN una instancia PostgreSQL 15 limpia con la extensión `pgtap`
- WHEN se aplican `canonical/migrations/0001..0014.sql` y se ejecuta `verification/pgtap/run_pgtap.sh`
- THEN la suite `04_triggers_and_pg15_constraints.sql` verifica la existencia y ejecución real de los nueve disparadores Sprint 0, rechaza inserciones con rangos temporales solapados o llaves duplicadas con `NULL`, rechaza excedencias pasivas superiores a doce años y comprueba las semillas de `regla_plazo` para RPA Arts. 58, 61, 62, 63, 66, 67 y 192.

#### Scenario: Preservación de seguridad RLS y aislamiento de Fase 2
- GIVEN las políticas de seguridad a nivel de fila (RLS) de `0008..0010` y el catálogo de mutaciones de seguridad
- WHEN se añade la migración `0014`
- THEN `100 %` de las pruebas `01_roles_and_schemas.sql`, `02_rls_and_exploits.sql`, `03_hard_parameters_seeds.sql` y `04_triggers_and_pg15_constraints.sql` pasan y `100 %` de las mutaciones de seguridad siguen siendo detectadas.
