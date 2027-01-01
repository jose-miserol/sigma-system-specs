-- sigma-migration: id=0018_horas_dedicacion | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0018_horas_dedicacion.sql
BEGIN;
SET LOCAL lock_timeout = '5s';
-- RPA 11-14. Sin asignar factores de equivalencia pendientes de DEC-22.
ALTER TABLE sigma_core.dedicacion ADD CONSTRAINT ck_horas_por_dedicacion CHECK (
  (codigo='DE' AND horas_semanales=38 AND NOT permite_actividad_externa)
  OR (codigo='TC' AND horas_semanales=34)
  OR (codigo='MT' AND horas_semanales=17)
  OR (codigo='TCV' AND horas_semanales BETWEEN 1 AND 7)
);
COMMIT;
