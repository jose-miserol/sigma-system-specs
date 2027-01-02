-- Solo en una base de ensayo después de 0013. Se prueban expedientes ya abiertos
-- antes del control de aristas, sin activar INSC-T03 ni registrar ratificaciones.
BEGIN;
SET LOCAL search_path=sigma_core,public;
SET LOCAL TIME ZONE 'America/Caracas';
DO $$
DECLARE a uuid; b uuid; r uuid; dep uuid; area uuid; docente uuid; t uuid; conv uuid; tc uuid;
BEGIN
  IF EXISTS (SELECT FROM persona) OR to_regprocedure('sigma_core.fn_exigir_arista()') IS NOT NULL THEN
    RAISE EXCEPTION 'Se esperaba una base vacía de ensayo antes de la migración de aristas';
  END IF;
  INSERT INTO departamento_academico(codigo,nombre) VALUES('DM','Prueba') RETURNING id_departamento_academico INTO dep;
  INSERT INTO area_conocimiento(id_departamento_academico,codigo,nombre)
    VALUES(dep,'DM','Prueba') RETURNING id_area_conocimiento INTO area;
  INSERT INTO categoria_escalafon(codigo,nombre,orden,solo_por_ascenso_o_traslado)
    VALUES('INSTRUCTOR','Instructor',1,false) RETURNING id_categoria_escalafon INTO a;
  INSERT INTO categoria_escalafon(codigo,nombre,orden,solo_por_ascenso_o_traslado)
    VALUES('ASISTENTE','Asistente',2,false) RETURNING id_categoria_escalafon INTO b;
  INSERT INTO regla_ascenso(id_categoria_origen,id_categoria_destino,anios_minimos_permanencia,
    vigente_desde,base_normativa) VALUES(a,b,2,current_date-365,'Prueba') RETURNING id_regla_ascenso INTO r;
  INSERT INTO dedicacion(codigo,nombre,horas_semanales,anios_permanencia_concurso,
    requiere_postgrado_concurso,factor_equivalencia_tiempo,permite_actividad_externa)
    VALUES('TC','Tiempo Completo',34,2,false,1,true) RETURNING id_dedicacion INTO tc;
  FOR k IN 1..2 LOOP
    INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES('V','DM'||k,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO docente;
    INSERT INTO personal_academico(id_persona,codigo_ficha,clasificacion_vigente,fecha_ingreso_uneg)
      VALUES(docente,'DM'||k,(CASE WHEN k=1 THEN 'ORDINARIO' ELSE 'ESPECIAL' END)::clasificacion_personal_academico,
        current_date-1500);
    IF k=1 THEN
      INSERT INTO academico_ordinario(id_persona,fecha_ingreso_escalafon,modalidad_ingreso)
        VALUES(docente,current_date-1500,'CONCURSO_OPOSICION');
      INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
        VALUES(docente,'DM1','SOLICITUD_ASCENSO') RETURNING id_tramite INTO t;
      INSERT INTO solicitud_ascenso(id_tramite,id_academico_ordinario,id_regla_ascenso,id_area_conocimiento,
        fecha_consignacion,estado) VALUES(t,docente,r,area,current_date-55,'APROBADA_POR_JURADO');
    ELSE
      INSERT INTO academico_especial(id_persona,tipo_especial) VALUES(docente,'CONTRATADO');
      INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
        VALUES(docente,'DM0','APERTURA_CONCURSO_OPOSICION') RETURNING id_tramite INTO conv;
      INSERT INTO concurso_oposicion(id_tramite,id_area_conocimiento,id_dedicacion_ofertada,
        anio,numero_convocatoria,justificacion_necesidad) VALUES(conv,area,tc,2026,1,'Prueba');
      INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
        VALUES(docente,'DM2','INSCRIPCION_CONCURSO') RETURNING id_tramite INTO t;
      INSERT INTO inscripcion_concurso(id_tramite,id_tramite_concurso,id_academico_especial,estado)
        VALUES(t,conv,docente,'DEVUELTA_PARA_MEJORAS');
    END IF;
    INSERT INTO plazo_tramite(id_tramite,id_regla_plazo,fecha_inicio_computo,fecha_vencimiento)
      SELECT t,id_regla_plazo,
        CASE WHEN k=1 THEN current_date-16 ELSE (current_date-1-interval '1 month')::date END,current_date-1
        FROM regla_plazo WHERE codigo=CASE WHEN k=1 THEN 'PLAZO_RPA_ART_70' ELSE 'PLAZO_RCO_DEFENSA' END;
  END LOOP;
END;
$$;
COMMIT;
