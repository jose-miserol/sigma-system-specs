-- Ensayo íntegramente reversible de un horizonte fuera de la ventana inicial.
BEGIN;
SET LOCAL TIME ZONE 'America/Caracas';
SET LOCAL ROLE sigma_migrator;
DO $$
DECLARE
  corte date:=(date_trunc('month',current_date::timestamp)+interval '30 months')::date;
BEGIN
  IF EXISTS (SELECT FROM sigma_audit.fn_cobertura_mensual(corte) WHERE preparada) THEN
    RAISE EXCEPTION 'La prueba necesita un período sintético todavía sin preparar';
  END IF;
  BEGIN
    INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,nombre_tabla,id_registro,operacion,fecha_operacion)
      VALUES('SISTEMA','ensayo','faltante','INSERT',corte::timestamp AT TIME ZONE 'UTC');
    RAISE EXCEPTION 'Se aceptó un mes sin partición';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  PERFORM sigma_audit.fn_extender_cobertura(corte);
  PERFORM sigma_audit.fn_extender_cobertura(corte+3);
  IF (SELECT count(*) FROM sigma_audit.fn_cobertura_mensual(corte) WHERE preparada)<>13
     OR sigma_audit.fn_verificar_mes(corte) THEN
    RAISE EXCEPTION 'Se confundieron una partición preparada y una cadena con evidencia';
  END IF;
  INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,nombre_tabla,id_registro,operacion,fecha_operacion)
    VALUES('SISTEMA','ensayo','prueba','INSERT',corte::timestamp AT TIME ZONE 'UTC');
  IF NOT sigma_audit.fn_verificar_mes(corte) THEN RAISE EXCEPTION 'Cadena mensual inválida'; END IF;
  IF has_function_privilege('sigma_app','sigma_audit.fn_extender_cobertura(date)','EXECUTE')
    OR has_function_privilege('sigma_agent','sigma_audit.fn_extender_cobertura(date)','EXECUTE')
    OR has_function_privilege('sigma_auditor_ro','sigma_audit.fn_extender_cobertura(date)','EXECUTE') THEN
    RAISE EXCEPTION 'Permiso para crear particiones fuera del propietario';
  END IF;
END;
$$;
RESET ROLE;
SET LOCAL ROLE sigma_auditor_ro;
DO $$
BEGIN
  IF EXISTS (SELECT FROM sigma_audit.fn_cobertura_mensual((now() AT TIME ZONE 'UTC')::date) WHERE NOT preparada)
    THEN RAISE EXCEPTION 'Falta cobertura de auditoría para el año siguiente'; END IF;
END;
$$;
RESET ROLE;
DO $$
DECLARE persona_id uuid; titular uuid; tarea uuid;
BEGIN
  INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
    VALUES ('V','AUD-ENSAYO','DATOS','SINTETICOS','FEMENINO') RETURNING id_persona INTO persona_id;
  INSERT INTO sigma_sec.usuario(id_persona,nombre_usuario,proveedor_identidad)
    VALUES(persona_id,'prueba.actor','simulado') RETURNING id_usuario INTO titular;
  INSERT INTO sigma_sec.ejecucion_agente(id_agente,disparador)
    SELECT id_agente,'EVENTO' FROM sigma_sec.agente LIMIT 1 RETURNING id_ejecucion_agente INTO STRICT tarea;
  INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,id_usuario,id_ejecucion_agente,nombre_tabla,id_registro,operacion)
    VALUES('HUMANO',titular,NULL,'ensayo','titular','INSERT'), ('AGENTE',NULL,tarea,'ensayo','ejecución','INSERT');
  BEGIN
    DELETE FROM sigma_sec.usuario WHERE id_usuario=titular;
    RAISE EXCEPTION 'Borrado de un actor de la bitácora';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    DELETE FROM sigma_sec.ejecucion_agente WHERE id_ejecucion_agente=tarea;
    RAISE EXCEPTION 'Borrado de una ejecución de la bitácora';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  IF (SELECT count(*) FROM sigma_audit.auditoria_cambio WHERE id_usuario=titular OR id_ejecucion_agente=tarea)<>2
     OR NOT sigma_audit.fn_verificar_mes((now() AT TIME ZONE 'UTC')::date)
    THEN RAISE EXCEPTION 'No se conservaron ambos actores y la cadena del mes'; END IF;
END;
$$;
ROLLBACK;
