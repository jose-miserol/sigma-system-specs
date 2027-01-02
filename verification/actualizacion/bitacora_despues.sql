-- Tras 0026 en la misma base sintética que bitacora_antes_0019.sql.
BEGIN;
DO $$
BEGIN
  IF (SELECT count(*) FROM sigma_resguardo.auditoria_previa) <> 2
    OR NOT EXISTS (SELECT FROM sigma_resguardo.auditoria_previa
      WHERE id_registro='anterior-1' AND prev_hash IS NULL AND row_hash=repeat('a',64))
    OR NOT EXISTS (SELECT FROM sigma_resguardo.auditoria_previa
      WHERE id_registro='anterior-2' AND prev_hash=repeat('a',64) AND row_hash=repeat('b',64))
    OR EXISTS (SELECT FROM sigma_audit.auditoria_cambio WHERE nombre_tabla='ensayo') THEN
    RAISE EXCEPTION 'La evidencia histórica se alteró o entró en la cadena mensual';
  END IF;
  BEGIN
    UPDATE sigma_resguardo.auditoria_previa SET id_registro='otro' WHERE id_registro='anterior-1';
    RAISE EXCEPTION 'Se admitió la actualización de un registro archivado';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END;
$$;
ROLLBACK;
