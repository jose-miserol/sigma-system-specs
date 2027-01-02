-- Instalación de prueba con 0001 a 0030. Ejecutar únicamente en una base de ensayo vacía.
BEGIN;
SET LOCAL TIME ZONE 'America/Caracas';
DO $$
DECLARE t uuid; dep uuid; area uuid; plazo uuid; sesion uuid; codigo text; solicitante uuid;
  acto uuid; personas uuid[]; admins uuid[]; jefe uuid;
BEGIN
  INSERT INTO sigma_core.departamento_academico(codigo,nombre) VALUES ('TEST','Prueba')
    RETURNING id_departamento_academico INTO dep;
  INSERT INTO sigma_core.area_conocimiento(id_departamento_academico,codigo,nombre)
    VALUES(dep,'TE','Prueba') RETURNING id_area_conocimiento INTO area;
  INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
    VALUES ('V','TEC2','PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO solicitante;
  INSERT INTO sigma_core.acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    SELECT id_instancia,'RESOLUCION','TC1',current_date-30,'Ensayo' FROM sigma_core.instancia
    WHERE tipo='CONSEJO_UNIVERSITARIO' RETURNING id_acto_administrativo INTO acto;
  FOR k IN 1..2 LOOP
    INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES('V','PC'||k,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO jefe;
    personas:=array_append(personas,jefe);
  END LOOP;
  admins:=ARRAY(SELECT sigma_sec.fn_iniciar_administracion(acto,personas,ARRAY['prueba.1','prueba.2'],
      'ensayo',ARRAY[gen_random_uuid()::text,gen_random_uuid()::text]));
  INSERT INTO sigma_sec.usuario(id_persona,nombre_usuario,proveedor_identidad)
    VALUES(solicitante,'prueba.3','ensayo') RETURNING id_usuario INTO jefe;
  INSERT INTO sigma_sec.usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_usuario_asignador,id_departamento_academico)
    SELECT jefe,id_rol_sistema,current_date,admins[1],dep FROM sigma_sec.rol_sistema r WHERE r.codigo='ROLE_JEFE_DEPARTAMENTO';
  PERFORM sigma_sec.fn_crear_sesion(jefe,repeat('1',64)::char(64),now()+interval '10 minutes');
  INSERT INTO sigma_core.tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
    VALUES(solicitante,'C1','APERTURA_CONCURSO_OPOSICION') RETURNING id_tramite INTO t;
  INSERT INTO sigma_core.concurso_oposicion(id_tramite,id_area_conocimiento,id_dedicacion_ofertada,
    anio,numero_convocatoria,justificacion_necesidad,fecha_publicacion,
    fecha_inicio_inscripcion,fecha_fin_inscripcion)
    SELECT t,area,id_dedicacion,2026,1,'Prueba',current_date-3,current_date-2,current_date-1
      FROM sigma_core.dedicacion d WHERE d.codigo='TC';
  FOREACH codigo IN ARRAY ARRAY['AVALADO_CONSEJO_DEPARTAMENTAL','EN_CONSEJO_ACADEMICO',
                                'EN_CONSEJO_UNIVERSITARIO','PUBLICADO'] LOOP
    UPDATE sigma_core.concurso_oposicion SET estado=codigo::public.estado_concurso_oposicion WHERE id_tramite=t;
  END LOOP;
  INSERT INTO sigma_core.plazo_tramite(id_tramite,id_regla_plazo,fecha_inicio_computo,fecha_vencimiento)
    SELECT t,id_regla_plazo,current_date-2,current_date-1 FROM sigma_core.regla_plazo r
      WHERE r.codigo='PLAZO_ICO_APERTURA' RETURNING id_plazo_tramite INTO plazo;
  INSERT INTO sigma_core.decision_instancia(id_tramite,id_acto_administrativo,secuencia,tipo_decision,resultado)
    VALUES(t,acto,1,'SANCION_CONSEJO_UNIVERSITARIO','APROBADO');
  SET LOCAL ROLE sigma_app;
  SELECT e.referencia INTO STRICT sesion FROM sigma_sec.fn_abrir_ejecucion('GESTOR_DE_PLAZOS','anterior',
    t,'PROGRAMADO',jsonb_build_object('idPlazoTramite',plazo,'fechaCorte',current_date),now()+interval '3 minutes') e;
  PERFORM set_config('app.referencia_ejecucion',sesion::text,true);
  SET LOCAL ROLE sigma_agent;
  PERFORM sigma_sec.fn_constatar_vencimiento(plazo);
END;
$$;
COMMIT;
