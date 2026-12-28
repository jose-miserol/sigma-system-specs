-- sigma-migration: id=0013_hard_parameters_corrections | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0013_hard_parameters_corrections.sql
-- Remediación de discrepancias confirmadas en auditoría quirúrgica dual de parámetros duros (FND-2026-0060, FND-2026-0061, FND-2026-0063).
BEGIN;
SET LOCAL lock_timeout = '5s';

-- FND-2026-0060 y FND-2026-0061: actualización idempotente sobre filas precargadas por 0012 (ON CONFLICT DO UPDATE).
INSERT INTO sigma_core.regla_plazo (codigo, descripcion, tipo_tramite, cantidad, unidad, base_normativa, activa)
VALUES
  (
    'PLAZO_ICO_APERTURA',
    'Lapso operativo de inscripción de concurso de oposición (extensión operativa DEC-11; sin plazo en ICO/RCO)',
    'APERTURA_CONCURSO_OPOSICION',
    15,
    'DIAS_HABILES',
    'DEC-11 (extensión operativa; sin plazo en ICO/RCO)',
    true
  ),
  (
    'PLAZO_RCO_DEFENSA',
    'Defensa del trabajo de mérito en concurso de oposición (un mes después de las observaciones)',
    'INSCRIPCION_CONCURSO',
    1,
    'MESES',
    'RPA Art. 41',
    true
  )
ON CONFLICT (codigo) DO UPDATE SET
  descripcion = EXCLUDED.descripcion,
  tipo_tramite = EXCLUDED.tipo_tramite,
  cantidad = EXCLUDED.cantidad,
  unidad = EXCLUDED.unidad,
  base_normativa = EXCLUDED.base_normativa,
  activa = EXCLUDED.activa;

-- FND-2026-0063: precisión normativa de restricciones de 40 h semanales (RPA Art. 12 Párrafo Tercero, no Art. 15).
COMMENT ON CONSTRAINT "ck_eval_det_horas_carga_40" ON sigma_core."evaluacion_desempeno_detalle" IS
  'Tope operativo <= 40 h semanales derivado de RPA Art. 12 Párrafo Tercero (carga combinada TC; prohibición externa en DE por RPA Art. 11).';

COMMENT ON CONSTRAINT "ck_permiso_horas_externas_40" ON sigma_core."permiso_licencia" IS
  'Cota local <= 40 h semanales (RPA Art. 12 Párrafo Tercero); la validación de aplicación/negocio exige además suma(carga_uneg + horas_semanales_externas) <= 40 en TC y prohibición en DE (RPA Art. 11).';

COMMIT;
