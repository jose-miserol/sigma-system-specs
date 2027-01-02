-- Solo en una base sintética tras la migración 0018. Las dos huellas son ficticias.
BEGIN;
DO $$
BEGIN
  IF EXISTS (SELECT FROM sigma_audit.auditoria_cambio) OR to_regnamespace('sigma_resguardo') IS NOT NULL THEN
    RAISE EXCEPTION 'Se espera una instalación de ensayo sin auditoría previa';
  END IF;
END;
$$;
INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,nombre_tabla,id_registro,operacion,row_hash)
VALUES ('SISTEMA','ensayo','anterior-1','INSERT',repeat('a',64));
INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,nombre_tabla,id_registro,operacion,prev_hash,row_hash)
VALUES ('SISTEMA','ensayo','anterior-2','INSERT',repeat('a',64),repeat('b',64));
COMMIT;
