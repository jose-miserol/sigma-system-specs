-- Aplicar 0031 al ensayo ventana_antes_0031.sql antes de esta prueba.
BEGIN;
SET LOCAL TIME ZONE 'America/Caracas';
DO $$
DECLARE t uuid; plazo uuid; viejo uuid; aviso uuid; ref uuid; ciclo uuid;
BEGIN
  IF nullif(current_setting('app.referencia_ejecucion',true),'') IS NOT NULL THEN
    RAISE EXCEPTION 'La referencia persistió en la conexión';
  END IF;
  SELECT p.id_tramite,p.id_plazo_tramite,p.id_ejecucion_agente INTO STRICT t,plazo,viejo
    FROM sigma_core.plazo_tramite p JOIN sigma_core.tramite m USING(id_tramite)
      JOIN sigma_sec.ejecucion_agente g USING(id_ejecucion_agente)
    WHERE m.codigo_expediente='C1' AND p.estado='VENCIDO' AND g.workflow_run_id='anterior';
  SET LOCAL ROLE sigma_app;
  SELECT e.referencia INTO STRICT ciclo FROM sigma_sec.fn_abrir_ejecucion('ORQUESTADOR','ciclo',t,'PROGRAMADO',
    jsonb_build_object('idPlazoTramite',plazo,'transicionSolicitada','CONV-T10','disparador','PROGRAMADO'),
    now()+interval '3 minutes') e;
  PERFORM set_config('app.referencia_ejecucion',ciclo::text,true);
  BEGIN
    PERFORM sigma_sec.fn_aplicar_vencimiento();
    RAISE EXCEPTION 'La constatación anterior habilitó un cierre sin aviso';
  EXCEPTION WHEN check_violation THEN NULL; END;
  PERFORM set_config('app.referencia_ejecucion','',true);
  PERFORM set_config('app.sesion_jti_hash',repeat('1',64),true);
  aviso:=sigma_sec.fn_acreditar_publicacion(t,plazo,ARRAY['Cartelera']);
  PERFORM set_config('app.sesion_jti_hash','',true);
  PERFORM set_config('app.referencia_ejecucion',ciclo::text,true);
  BEGIN
    PERFORM sigma_sec.fn_aplicar_vencimiento();
    RAISE EXCEPTION 'El aviso sustituyó la comprobación del gestor';
  EXCEPTION WHEN check_violation THEN NULL; END;
  SELECT e.referencia INTO STRICT ref FROM sigma_sec.fn_abrir_ejecucion('GESTOR_DE_PLAZOS','corroborar',
    t,'PROGRAMADO',jsonb_build_object('idPlazoTramite',plazo,'fechaCorte',current_date),now()+interval '3 minutes') e;
  PERFORM set_config('app.referencia_ejecucion',ref::text,true);
  SET LOCAL ROLE sigma_agent;
  PERFORM sigma_sec.fn_constatar_vencimiento(plazo);
  SET LOCAL ROLE sigma_app;
  PERFORM set_config('app.referencia_ejecucion',ciclo::text,true);
  IF sigma_sec.fn_aplicar_vencimiento() IS DISTINCT FROM 'INSCRIPCIONES_CERRADAS' THEN
    RAISE EXCEPTION 'No se cerró después de corroborar el aviso';
  END IF;
  RESET ROLE;
  IF NOT EXISTS (SELECT FROM sigma_core.plazo_tramite WHERE id_plazo_tramite=plazo AND id_ejecucion_agente=viejo)
    OR NOT EXISTS (SELECT FROM sigma_resguardo.ventana_inscripcion v JOIN sigma_sec.ejecucion_agente g USING(id_ejecucion_agente)
      WHERE v.id_evento_tramite=aviso AND g.workflow_run_id='corroborar') THEN
    RAISE EXCEPTION 'Se perdió el historial de constataciones';
  END IF;
END;
$$;
ROLLBACK;
