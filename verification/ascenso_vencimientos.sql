-- Ensayo de ambos intentos. Los registros de prueba se revierten.
BEGIN;
SET LOCAL search_path=sigma_core,public;
SET LOCAL TIME ZONE 'America/Caracas';
SET CONSTRAINTS ALL DEFERRED;
DO $$
DECLARE a uuid; b uuid; r uuid; pa uuid; f uuid; w uuid; org uuid; act uuid; j uuid; t uuid;
  dep uuid; area uuid; sede_prueba uuid; div uuid; defensa_id uuid; fallo uuid; lapso uuid;
  destino text; estado_nuevo text; ref uuid;
BEGIN
  SELECT id_categoria_escalafon INTO STRICT a FROM categoria_escalafon WHERE codigo='INSTRUCTOR';
  SELECT id_categoria_escalafon INTO STRICT b FROM categoria_escalafon WHERE codigo='ASISTENTE';
  INSERT INTO regla_ascenso(id_categoria_origen,id_categoria_destino,anios_minimos_permanencia,
    vigente_desde,base_normativa) VALUES(a,b,2,current_date-365,'Prueba') RETURNING id_regla_ascenso INTO r;
  SELECT id_instancia INTO STRICT org FROM instancia WHERE tipo='CONSEJO_ACADEMICO';
  INSERT INTO division_territorial(nivel,codigo,nombre) VALUES ('ESTADO','AS','Prueba')
    RETURNING id_division_territorial INTO div;
  INSERT INTO sede(id_division_territorial,codigo,nombre) VALUES(div,'AS','Prueba') RETURNING id_sede INTO sede_prueba;
  INSERT INTO departamento_academico(codigo,nombre) VALUES ('AS','Prueba') RETURNING id_departamento_academico INTO dep;
  INSERT INTO area_conocimiento(id_departamento_academico,codigo,nombre) VALUES(dep,'AS','Prueba')
    RETURNING id_area_conocimiento INTO area;
  FOR intento IN 1..2 LOOP
    INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
      VALUES(org,'ACTA','AS'||intento,current_date-50,'Prueba') RETURNING id_acto_administrativo INTO act;
    FOR i IN 0..5 LOOP
      INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
        VALUES('V','AS'||intento||i,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO f;
      IF i=0 THEN
        pa:=f;
        INSERT INTO personal_academico(id_persona,codigo_ficha,clasificacion_vigente,fecha_ingreso_uneg)
          VALUES(pa,'AS'||intento,'ORDINARIO',current_date-1500);
        INSERT INTO academico_ordinario(id_persona,fecha_ingreso_escalafon,modalidad_ingreso)
          VALUES(pa,current_date-1500,'CONCURSO_OPOSICION');
        INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
          VALUES (pa,'AS'||intento,'SOLICITUD_ASCENSO') RETURNING id_tramite INTO t;
        INSERT INTO solicitud_ascenso(id_tramite,id_academico_ordinario,id_regla_ascenso,id_area_conocimiento,fecha_consignacion)
          VALUES(t,pa,r,area,current_date-55);
        INSERT INTO trabajo_merito(id_tramite,numero_intento,titulo,resumen,modalidad,fecha_consignacion,uri_documento,hash_sha256)
          VALUES(t,intento,'Prueba','Prueba','TRABAJO_ORIGINAL',current_date-55,'urn:test',repeat(intento::text,64))
          RETURNING id_trabajo_merito INTO w;
        INSERT INTO jurado(id_trabajo_merito,id_acto_designacion,regimen)
          VALUES(w,act,'ASCENSO_RPA') RETURNING id_jurado INTO j;
      ELSE
        INSERT INTO miembro_jurado(id_jurado,id_persona,id_categoria_escalafon,tipo,origen_designacion,es_presidente)
          VALUES(j,f,b,(CASE WHEN i>=4 THEN 'SUPLENTE' ELSE 'PRINCIPAL' END)::tipo_miembro_jurado,
            (CASE WHEN i<3 OR i=5 THEN 'CA_DESDE_PROPUESTA_CAD' ELSE 'CA_DESDE_TERNA_ASPIRANTE' END)::origen_designacion_miembro_jurado,i=1);
      END IF;
    END LOOP;
    FOREACH destino IN ARRAY ARRAY['CONSIGNADA','EN_CONSEJO_DEPARTAMENTAL','EN_CONSEJO_ACADEMICO',
      'JURADO_DESIGNADO','EN_REVISION_JURADO','DEFENSA_CONVOCADA'] LOOP
      UPDATE solicitud_ascenso SET estado=destino::estado_solicitud_ascenso WHERE id_tramite=t;
    END LOOP;
    INSERT INTO defensa(id_trabajo_merito,id_sede,fecha_anuncio_publico,fecha_hora_programada,
      fecha_hora_realizacion,lugar,duracion_exposicion_min,estado)
      VALUES(w,sede_prueba,current_date-22,current_date-12,current_date-12,'Prueba',35,'REALIZADA')
      RETURNING id_defensa INTO defensa_id;
    INSERT INTO veredicto(id_defensa,resultado,numero_acta,fecha_acta,razonamiento)
      VALUES(defensa_id,'RECHAZADO','PR'||intento,current_date-11,'Prueba') RETURNING id_veredicto INTO fallo;
    INSERT INTO voto_jurado(id_veredicto,id_miembro_jurado,sentido,firma_digital_hash)
      SELECT fallo,id_miembro_jurado,'RECHAZAR',repeat('a',64) FROM miembro_jurado WHERE id_jurado=j AND tipo='PRINCIPAL';
    IF intento=2 THEN
      INSERT INTO trabajo_merito(id_tramite,numero_intento,titulo,resumen,modalidad,fecha_consignacion,uri_documento,hash_sha256)
        VALUES(t,1,'Anterior','Prueba','TRABAJO_ORIGINAL',current_date-100,'urn:previo',repeat('3',64))
        RETURNING id_trabajo_merito INTO w;
      INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
        VALUES(org,'ACTA','ANT',current_date-95,'Prueba') RETURNING id_acto_administrativo INTO act;
      INSERT INTO jurado(id_trabajo_merito,id_acto_designacion,regimen)
        VALUES(w,act,'ASCENSO_RPA') RETURNING id_jurado INTO org;
      INSERT INTO miembro_jurado(id_jurado,id_persona,id_categoria_escalafon,tipo,origen_designacion,es_presidente)
        SELECT org,id_persona,id_categoria_escalafon,tipo,origen_designacion,es_presidente FROM miembro_jurado WHERE id_jurado=j;
      INSERT INTO defensa(id_trabajo_merito,id_sede,fecha_anuncio_publico,fecha_hora_programada,
        fecha_hora_realizacion,lugar,duracion_exposicion_min,estado)
        VALUES(w,sede_prueba,current_date-89,current_date-76,current_date-76,'Prueba',35,'REALIZADA')
        RETURNING id_defensa INTO defensa_id;
      INSERT INTO veredicto(id_defensa,resultado,numero_acta,fecha_acta,razonamiento)
        VALUES(defensa_id,'RECHAZADO','ANT',current_date-75,'Prueba') RETURNING id_veredicto INTO act;
      INSERT INTO voto_jurado(id_veredicto,id_miembro_jurado,sentido,firma_digital_hash)
        SELECT act,id_miembro_jurado,'RECHAZAR',repeat('a',64) FROM miembro_jurado WHERE id_jurado=org AND tipo='PRINCIPAL';
      SELECT id_instancia INTO STRICT org FROM instancia WHERE tipo='CONSEJO_ACADEMICO';
    END IF;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    UPDATE solicitud_ascenso SET estado='RECHAZADA_POR_JURADO' WHERE id_tramite=t;
    INSERT INTO plazo_tramite(id_tramite,id_regla_plazo,fecha_inicio_computo,fecha_vencimiento)
      SELECT t,id_regla_plazo,current_date-11,current_date-5 FROM regla_plazo
        WHERE codigo='PLAZO_RPA_ART_67_IMPUGNACION_3DH' RETURNING id_plazo_tramite INTO lapso;
    SET LOCAL ROLE sigma_app;
    SELECT referencia INTO ref FROM sigma_sec.fn_abrir_ejecucion('GESTOR_DE_PLAZOS','plazo'||intento,
      t,'PROGRAMADO',jsonb_build_object('idPlazoTramite',lapso,'fechaCorte',current_date),now()+interval '3 minutes');
    PERFORM set_config('app.referencia_ejecucion',ref::text,true);
    SET LOCAL ROLE sigma_agent;
    PERFORM sigma_sec.fn_constatar_vencimiento(lapso);
    SET LOCAL ROLE sigma_app;
    SELECT referencia INTO ref FROM sigma_sec.fn_abrir_ejecucion('ORQUESTADOR','ascenso'||intento,t,'PROGRAMADO',
      jsonb_build_object('idPlazoTramite',lapso,'disparador','PROGRAMADO',
      'transicionSolicitada',CASE WHEN intento=1 THEN 'ASC-T14' ELSE 'ASC-T15' END),now()+interval '3 minutes');
    PERFORM set_config('app.referencia_ejecucion',ref::text,true);
    BEGIN
      INSERT INTO impugnacion_veredicto(id_veredicto,id_instancia_receptora,fecha_presentacion,alegato_vicios)
        VALUES(fallo,org,current_date-10,'Ensayo');
      PERFORM sigma_sec.fn_aplicar_vencimiento();
      RAISE EXCEPTION 'Vencimiento con impugnación registrada';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE 'El intento%' THEN RAISE; END IF;
    END;
    estado_nuevo:=sigma_sec.fn_aplicar_vencimiento();
    IF estado_nuevo IS DISTINCT FROM (CASE WHEN intento=1 THEN 'ESPERANDO_NUEVO_TRABAJO' ELSE 'NEGADA' END)
      THEN RAISE EXCEPTION 'Resultado ajeno al intento'; END IF;
    RESET ROLE;
    IF (SELECT count(*) FROM sigma_audit.evento_tramite WHERE id_tramite=t)<>intento THEN
      RAISE EXCEPTION 'Falta un evento de la transición';
    END IF;
  END LOOP;
END;
$$;
ROLLBACK;
