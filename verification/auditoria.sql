-- Ensayo reversible sobre particiones mensuales, incluidos meses y zonas distintas.
BEGIN;
SET LOCAL TIME ZONE 'America/Caracas';
SELECT sigma_audit.fn_preparar_mes(date '2024-01-01');
SELECT sigma_audit.fn_preparar_mes(date '2024-02-01');
INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,nombre_tabla,id_registro,operacion,fecha_operacion)
VALUES ('SISTEMA','ensayo','a','INSERT','2024-01-31 23:59:59+00'),
       ('SISTEMA','ensayo','b','INSERT','2024-02-01 00:00:00+00'),
       ('SISTEMA','ensayo','c','INSERT','2024-02-01 00:00:00+00'),
       ('SISTEMA','ensayo','d','INSERT','2024-01-20 10:00:00+00');
SET LOCAL TIME ZONE 'Asia/Tokyo';
DO $$
BEGIN
  IF (SELECT count(DISTINCT tableoid) FROM sigma_audit.auditoria_cambio)<>2
     OR (SELECT count(*) FROM sigma_audit.auditoria_cambio WHERE prev_hash IS NULL)<>2
     OR NOT sigma_audit.fn_verificar_mes('2024-01-06')
     OR NOT sigma_audit.fn_verificar_mes('2024-02-01')
     OR sigma_audit.fn_verificar_mes('2024-03-01') THEN
    RAISE EXCEPTION 'Cadenas mensuales incorrectas';
  END IF;
  BEGIN
    INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,nombre_tabla,id_registro,operacion,row_hash)
      VALUES ('SISTEMA','ensayo','falso','INSERT',repeat('0',64));
    RAISE EXCEPTION 'Huella externa aceptada';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  BEGIN
    INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,nombre_tabla,id_registro,operacion,datos_nuevos)
      VALUES ('SISTEMA','ensayo','reservado','INSERT','{"anidado":{"hash_credencial":null}}');
    RAISE EXCEPTION 'Campo reservado aceptado';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  -- Variar la posición de control solo dentro del ensayo y verificar que se detecta.
  UPDATE sigma_resguardo.cabeza_auditoria SET cantidad=cantidad+1 WHERE mes='2024-02-01';
  IF sigma_audit.fn_verificar_mes('2024-02-01') OR NOT sigma_audit.fn_verificar_mes('2024-01-01') THEN
    RAISE EXCEPTION 'Fallo de detección o cruce de meses';
  END IF;
END;
$$;
SET LOCAL ROLE sigma_app;
INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,nombre_tabla,id_registro,operacion)
  VALUES ('SISTEMA','ensayo','e','INSERT');
DO $$
BEGIN
  IF has_function_privilege(current_user,'sigma_audit.fn_preparar_mes(date)','EXECUTE')
    OR has_column_privilege(current_user,'sigma_audit.auditoria_cambio','prev_hash','INSERT')
    OR has_schema_privilege(current_user,'sigma_resguardo','USAGE') THEN
    RAISE EXCEPTION 'La aplicación controla la cadena';
  END IF;
END;
$$;
RESET ROLE;
SET LOCAL ROLE sigma_auditor_ro;
DO $$
BEGIN
  IF NOT sigma_audit.fn_verificar_mes((now() AT TIME ZONE 'UTC')::date) THEN
    RAISE EXCEPTION 'El auditor no puede verificar el mes';
  END IF;
END;
$$;
ROLLBACK;
