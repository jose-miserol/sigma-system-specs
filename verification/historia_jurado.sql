-- Solo datos sintéticos en una base recién migrada. Ningún cambio se confirma.
BEGIN;
SET LOCAL search_path=pg_catalog,sigma_core,sigma_sec,pg_temp;
SET LOCAL TIME ZONE 'America/Caracas';
DO $$
DECLARE
  org uuid; acto uuid; titular uuid; administradores uuid[]; personas uuid[]; cuenta uuid; area uuid;
  sede_prueba uuid; cat uuid; regla uuid; t uuid; obra uuid; panel uuid; primer_panel uuid; nueva uuid;
  anterior uuid; fallo uuid; primer_fallo uuid; nueva_acta uuid; ejecucion uuid; humana uuid; decision_id uuid;
  destino text; fase text; alcance text; datos jsonb; hash_sesion text:=repeat('b',64);
BEGIN
  IF EXISTS (SELECT FROM persona) THEN RAISE EXCEPTION 'Se requiere una base de ensayo vacía'; END IF;
  SELECT id_instancia INTO STRICT org FROM instancia WHERE tipo='CONSEJO_ACADEMICO';
  INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    SELECT id_instancia,'ACTA','INICIO',current_date-60,'Ensayo' FROM instancia
      WHERE tipo='CONSEJO_UNIVERSITARIO' RETURNING id_acto_administrativo INTO acto;
  FOR n IN 1..10 LOOP
    INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES('V','HIS'||n,'ENSAYO','SINTETICO','FEMENINO') RETURNING id_persona INTO titular;
    personas:=array_append(personas,titular);
  END LOOP;
  administradores:=ARRAY(SELECT fn_iniciar_administracion(acto,personas[1:2],
    ARRAY['historia.1','historia.2'],'ensayo',ARRAY[gen_random_uuid()::text,gen_random_uuid()::text]));
  INSERT INTO usuario(id_persona,nombre_usuario,proveedor_identidad)
    VALUES(personas[3],'historia.3','ensayo') RETURNING id_usuario INTO cuenta;
  INSERT INTO usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_usuario_asignador)
    SELECT cuenta,id_rol_sistema,current_date,administradores[1] FROM rol_sistema WHERE codigo='ROLE_CONSEJO_ACADEMICO';
  UPDATE usuario_rol SET activo=true,id_usuario_aprobador=administradores[2],fecha_aprobacion=clock_timestamp(),
    id_acto_autorizacion=acto WHERE id_usuario=cuenta;
  INSERT INTO sesion_usuario(id_usuario,jti_hash,expira_en) VALUES(cuenta,hash_sesion,now()+interval '5 minutes');
  SELECT id_categoria_escalafon INTO STRICT cat FROM categoria_escalafon WHERE codigo='ASISTENTE';
  INSERT INTO regla_ascenso(id_categoria_origen,id_categoria_destino,anios_minimos_permanencia,vigente_desde,base_normativa)
    SELECT id_categoria_escalafon,cat,2,current_date-365,'Ensayo' FROM categoria_escalafon
    WHERE codigo='INSTRUCTOR' RETURNING id_regla_ascenso INTO regla;
  INSERT INTO division_territorial(nivel,codigo,nombre) VALUES('ESTADO','HIS','Ensayo')
    RETURNING id_division_territorial INTO titular;
  INSERT INTO sede(id_division_territorial,codigo,nombre) VALUES(titular,'HIS','Ensayo') RETURNING id_sede INTO sede_prueba;
  INSERT INTO departamento_academico(codigo,nombre) VALUES('HIS','Ensayo') RETURNING id_departamento_academico INTO titular;
  INSERT INTO area_conocimiento(id_departamento_academico,codigo,nombre)
    VALUES(titular,'HIS','Ensayo') RETURNING id_area_conocimiento INTO area;
  INSERT INTO personal_academico(id_persona,codigo_ficha,clasificacion_vigente,fecha_ingreso_uneg)
    VALUES(personas[4],'HIS','ORDINARIO',current_date-1500);
  INSERT INTO academico_ordinario(id_persona,fecha_ingreso_escalafon,modalidad_ingreso)
    VALUES(personas[4],current_date-1500,'CONCURSO_OPOSICION');
  INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
    VALUES(personas[4],'HIS','SOLICITUD_ASCENSO') RETURNING id_tramite INTO t;
  INSERT INTO solicitud_ascenso(id_tramite,id_academico_ordinario,id_regla_ascenso,id_area_conocimiento,fecha_consignacion)
    VALUES(t,personas[4],regla,area,current_date-55);
  INSERT INTO trabajo_merito(id_tramite,titulo,resumen,modalidad,fecha_consignacion,uri_documento,hash_sha256)
    VALUES(t,'Prueba','Prueba','TRABAJO_ORIGINAL',current_date-55,'urn:ensayo',repeat('1',64))
    RETURNING id_trabajo_merito INTO obra;
  INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    VALUES(org,'ACTA','HIS',current_date-50,'Ensayo') RETURNING id_acto_administrativo INTO acto;
  INSERT INTO jurado(id_trabajo_merito,id_acto_designacion,regimen)
    VALUES(obra,acto,'ASCENSO_RPA') RETURNING id_jurado INTO panel;
  primer_panel:=panel;
  FOR n IN 1..5 LOOP
    INSERT INTO miembro_jurado(id_jurado,id_persona,id_categoria_escalafon,tipo,origen_designacion,es_presidente)
      VALUES(panel,personas[n+4],cat,(CASE WHEN n>3 THEN 'SUPLENTE' ELSE 'PRINCIPAL' END)::public.tipo_miembro_jurado,
        (CASE WHEN n IN (3,4) THEN 'CA_DESDE_TERNA_ASPIRANTE'
          ELSE 'CA_DESDE_PROPUESTA_CAD' END)::public.origen_designacion_miembro_jurado,n=1);
  END LOOP;
  FOREACH fase IN ARRAY ARRAY['CONSIGNADA','EN_CONSEJO_DEPARTAMENTAL','EN_CONSEJO_ACADEMICO',
    'JURADO_DESIGNADO','EN_REVISION_JURADO','DEVUELTA_PARA_MEJORAS','DEFENSA_CONVOCADA'] LOOP
    UPDATE solicitud_ascenso SET estado=fase::public.estado_solicitud_ascenso WHERE id_tramite=t;
    INSERT INTO sigma_audit.evento_tramite(id_tramite,tipo_actor,tipo_evento,estado_nuevo,detalle,row_hash,fecha_evento)
      VALUES(t,'SISTEMA','ensayo.historia',fase,jsonb_build_object('idTrabajoMerito',obra),
        repeat('0',64),now()-interval '30 days');
  END LOOP;
  INSERT INTO defensa(id_trabajo_merito,id_sede,fecha_anuncio_publico,fecha_hora_programada,lugar,estado)
    VALUES(obra,sede_prueba,current_date-40,current_date-30,'Ensayo','DIFERIDA');
  FOR ronda IN 1..3 LOOP
    INSERT INTO defensa(id_trabajo_merito,id_sede,numero_convocatoria,fecha_anuncio_publico,
      fecha_hora_programada,fecha_hora_realizacion,lugar,duracion_exposicion_min,estado)
      VALUES(obra,sede_prueba,2,current_date-30+ronda,current_date-20+ronda,current_date-20+ronda,
        'Ensayo',35,'REALIZADA') RETURNING id_defensa INTO nueva;
    IF fn_jurado_de_defensa(nueva)<>panel OR (SELECT id_defensa_anterior FROM defensa
        WHERE id_defensa=nueva) IS DISTINCT FROM anterior THEN RAISE EXCEPTION 'Versión sin vínculo'; END IF;
    INSERT INTO veredicto(id_defensa,resultado,numero_acta,fecha_acta,razonamiento)
      VALUES(nueva,'RECHAZADO','HIS'||ronda,current_date-19+ronda,'Ensayo') RETURNING id_veredicto INTO fallo;
    IF ronda=3 THEN
      BEGIN
        INSERT INTO voto_jurado(id_veredicto,id_miembro_jurado,sentido,firma_digital_hash)
          SELECT fallo,id_miembro_jurado,'RECHAZAR',repeat('a',64) FROM miembro_jurado
          WHERE id_jurado=primer_panel AND tipo='PRINCIPAL';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Votos emitidos por el panel anterior';
      EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE '%principales efectivos%' THEN RAISE; END IF;
      END;
    END IF;
    BEGIN
      INSERT INTO voto_jurado(id_veredicto,id_miembro_jurado,sentido)
        SELECT fallo,id_miembro_jurado,'RECHAZAR' FROM miembro_jurado WHERE id_jurado=panel AND tipo='PRINCIPAL';
      RAISE EXCEPTION 'Se aceptó un voto sin firma';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%huella de la firma%' THEN RAISE; END IF;
    END;
    INSERT INTO voto_jurado(id_veredicto,id_miembro_jurado,sentido,firma_digital_hash)
      SELECT fallo,id_miembro_jurado,'RECHAZAR',repeat('a',64) FROM miembro_jurado WHERE id_jurado=panel AND tipo='PRINCIPAL';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    UPDATE solicitud_ascenso SET estado='RECHAZADA_POR_JURADO' WHERE id_tramite=t;
    EXIT WHEN ronda=3;
    IF ronda=1 THEN primer_fallo:=fallo; END IF;
    anterior:=nueva;
    destino:=CASE WHEN ronda=1 THEN 'DEFENSA_CONVOCADA' ELSE 'EN_CONSEJO_ACADEMICO' END;
    alcance:=CASE WHEN ronda=1 THEN 'DEFENSA' ELSE 'JURADO' END;
    INSERT INTO impugnacion_veredicto(id_veredicto,id_instancia_receptora,fecha_presentacion,alegato_vicios)
      VALUES(fallo,org,current_date-18+ronda,'Ensayo');
    UPDATE solicitud_ascenso SET estado='EN_IMPUGNACION_VEREDICTO' WHERE id_tramite=t;
    INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
      VALUES(org,'ACTA','REP'||ronda,current_date-17+ronda,'Reposición') RETURNING id_acto_administrativo INTO acto;
    datos:=jsonb_build_object('idVeredicto',fallo,'decision','CON_LUGAR','idActoAdministrativo',acto,
      'estadoReposicion',destino,'alcanceReposicion',alcance);
    INSERT INTO ejecucion_agente(id_agente,id_tramite,disparador,estado)
      SELECT id_agente,t,'EVENTO','ESCALADA_A_HUMANO' FROM agente WHERE tipo='ORQUESTADOR'
      RETURNING id_ejecucion_agente INTO ejecucion;
    INSERT INTO solicitud_intervencion_humana(id_ejecucion_agente,id_usuario_responsable,id_usuario_emisor,
      nombre_senal,estado,payload_respuesta,fecha_respuesta)
      VALUES(ejecucion,cuenta,cuenta,'resolver_impugnacion','RESPONDIDA',datos,now())
      RETURNING id_intervencion_humana INTO humana;
    INSERT INTO decision_instancia(id_tramite,id_acto_administrativo,id_intervencion_humana,secuencia,tipo_decision,resultado)
      VALUES(t,acto,humana,ronda,'DECISION_SOBRE_IMPUGNACION','APROBADO') RETURNING id_decision_instancia INTO decision_id;
    SET LOCAL ROLE sigma_app;
    PERFORM set_config('app.sesion_jti_hash','',true);
    BEGIN
      UPDATE impugnacion_veredicto SET decision='CON_LUGAR',fecha_decision=current_date-17+ronda,
        id_acto_resolutorio=acto,id_decision_instancia=decision_id,estado_reposicion=destino,
        alcance_reposicion=alcance WHERE id_veredicto=fallo;
      RAISE EXCEPTION 'Reposición sin sesión';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
    PERFORM set_config('app.sesion_jti_hash',hash_sesion,true);
    BEGIN
      UPDATE solicitud_ascenso SET estado='DEFENSA_CONVOCADA' WHERE id_tramite=t;
      RAISE EXCEPTION 'Retorno sin acto';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE 'El retorno%' THEN RAISE; END IF;
    END;
    BEGIN
      UPDATE defensa SET id_veredicto_repuesto=fallo WHERE id_defensa=nueva;
      RAISE EXCEPTION 'Cierre directo';
    EXCEPTION WHEN check_violation THEN NULL; END;
    BEGIN
      UPDATE impugnacion_veredicto SET decision='CON_LUGAR',fecha_decision=current_date-17+ronda,
        id_acto_resolutorio=acto,id_decision_instancia=decision_id,estado_reposicion='CONSIGNADA',
        alcance_reposicion=alcance WHERE id_veredicto=fallo;
      RAISE EXCEPTION 'Destino distinto del acto';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE 'La resolución%' THEN RAISE; END IF;
    END;
    BEGIN
      UPDATE impugnacion_veredicto SET decision='CON_LUGAR',fecha_decision=current_date-17+ronda,
        id_acto_resolutorio=acto,id_decision_instancia=decision_id,estado_reposicion=destino,
        alcance_reposicion=alcance WHERE id_veredicto=fallo;
      SET CONSTRAINTS ALL IMMEDIATE;
      RAISE EXCEPTION 'Resolución sin transición';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE 'La resolución estimatoria%' THEN RAISE; END IF;
    END;
    UPDATE impugnacion_veredicto SET decision='CON_LUGAR',fecha_decision=current_date-17+ronda,
      id_acto_resolutorio=acto,id_decision_instancia=decision_id,estado_reposicion=destino,
      alcance_reposicion=alcance WHERE id_veredicto=fallo;
    UPDATE solicitud_ascenso SET estado=destino::public.estado_solicitud_ascenso WHERE id_tramite=t;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    RESET ROLE;
    IF ronda=1 THEN
      IF NOT EXISTS (SELECT FROM jurado WHERE id_jurado=panel AND vigente)
        OR NOT EXISTS (SELECT FROM defensa WHERE id_jurado=panel AND numero_convocatoria=1 AND vigente)
        THEN RAISE EXCEPTION 'Alcance excedido'; END IF;
    ELSE
      IF EXISTS (SELECT FROM jurado WHERE id_jurado=panel AND vigente) OR EXISTS (
        SELECT FROM defensa WHERE id_jurado=panel AND vigente) THEN RAISE EXCEPTION 'Cierre incompleto'; END IF;
      INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
        VALUES(org,'ACTA','NUEVO',current_date-12,'Ensayo') RETURNING id_acto_administrativo INTO nueva_acta;
      INSERT INTO jurado(id_trabajo_merito,id_acto_designacion,regimen)
        VALUES(obra,nueva_acta,'ASCENSO_RPA') RETURNING id_jurado INTO panel;
      INSERT INTO miembro_jurado(id_jurado,id_persona,id_categoria_escalafon,tipo,origen_designacion,es_presidente)
        SELECT panel,CASE WHEN es_presidente THEN personas[10] ELSE id_persona END,
          cat,tipo,origen_designacion,es_presidente FROM miembro_jurado WHERE id_jurado=primer_panel;
      FOREACH fase IN ARRAY ARRAY['JURADO_DESIGNADO','EN_REVISION_JURADO','DEFENSA_CONVOCADA'] LOOP
        UPDATE solicitud_ascenso SET estado=fase::public.estado_solicitud_ascenso WHERE id_tramite=t;
      END LOOP;
    END IF;
  END LOOP;
  PERFORM fn_check_veredicto_mayoria_votos(primer_fallo);
  IF (SELECT count(*) FROM trabajo_merito WHERE id_tramite=t)<>1
    OR (SELECT count(*) FROM jurado WHERE id_trabajo_merito=obra)<>2
    OR (SELECT count(*) FROM defensa WHERE id_trabajo_merito=obra)<>4
    OR (SELECT count(*) FROM voto_jurado)<>9
    OR (SELECT count(*) FROM sigma_audit.evento_tramite WHERE id_tramite=t
      AND tipo_evento='ascenso.impugnacion_con_lugar')<>2 THEN RAISE EXCEPTION 'Historia incompleta'; END IF;
  BEGIN
    UPDATE defensa SET lugar='Otro' WHERE id_defensa=anterior;
    RAISE EXCEPTION 'Mutación histórica';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    UPDATE impugnacion_veredicto SET decision='SIN_LUGAR' WHERE id_veredicto=primer_fallo;
    RAISE EXCEPTION 'Recurso reescrito';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    DELETE FROM decision_instancia WHERE id_decision_instancia=decision_id;
    RAISE EXCEPTION 'Desapareció la decisión';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    UPDATE acto_administrativo SET asunto='Otro' WHERE id_acto_administrativo=acto;
    RAISE EXCEPTION 'Acto reescrito';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    UPDATE solicitud_intervencion_humana SET payload_respuesta='{}' WHERE id_intervencion_humana=humana;
    RAISE EXCEPTION 'Respuesta reescrita';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    INSERT INTO defensa(id_trabajo_merito,id_sede,numero_convocatoria,fecha_anuncio_publico,fecha_hora_programada,lugar)
      VALUES(obra,sede_prueba,3,current_date,current_date+10,'Ensayo');
    RAISE EXCEPTION 'Tercera convocatoria sin reposición';
  EXCEPTION WHEN check_violation THEN
    IF SQLERRM NOT LIKE '%ck_defensa_convocatoria_1_2%' THEN RAISE; END IF;
  END;
END;
$$;
ROLLBACK;
