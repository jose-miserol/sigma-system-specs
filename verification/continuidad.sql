-- Ejecutar únicamente en una base de prueba tras las migraciones.
BEGIN;
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['sigma_core.decision_instancia','sigma_core.veredicto',
    'sigma_core.voto_jurado','sigma_core.impugnacion_veredicto','sigma_core.acto_administrativo',
    'sigma_core.sancion_disciplinaria','sigma_fase2.punto_cuenta','sigma_fase2.asignacion_cargo',
    'sigma_core.transicion_estado_permitida'] LOOP
    IF has_table_privilege('sigma_agent',t,'INSERT,UPDATE,DELETE,TRUNCATE') THEN
      RAISE EXCEPTION 'Escritura indebida en %', t;
    END IF;
  END LOOP;
END;
$$;
DO $$
DECLARE descritas integer; columnas integer;
BEGIN
  SELECT count(DISTINCT c.oid) FILTER (WHERE obj_description(c.oid,'pg_class') IS NOT NULL),
         count(*) FILTER (WHERE col_description(c.oid,a.attnum) IS NOT NULL)
    INTO descritas,columnas
    FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
    JOIN pg_attribute a ON a.attrelid=c.oid AND a.attnum>0 AND NOT a.attisdropped
    WHERE c.relkind IN ('r','p') AND NOT c.relispartition
      AND n.nspname IN ('sigma_core','sigma_sec','sigma_fase2','sigma_audit');
  IF descritas<>104 OR columnas<>1126 THEN
    RAISE EXCEPTION 'Notas incompletas en % tablas y % columnas',descritas,columnas;
  END IF;
END;
$$;
DO $$
DECLARE persona uuid; titular uuid; emisor uuid; admin uuid; docente uuid; otro uuid; act uuid; org uuid; pend uuid;
BEGIN
  SELECT id_rol_sistema INTO STRICT admin FROM sigma_sec.rol_sistema WHERE codigo='ROLE_ADMIN_SISTEMA';
  SELECT id_rol_sistema INTO STRICT docente FROM sigma_sec.rol_sistema WHERE codigo='ROLE_PROFESOR_ORDINARIO';
  INSERT INTO sigma_core.instancia(codigo,nombre,tipo) VALUES ('CU','Prueba','CONSEJO_UNIVERSITARIO')
    RETURNING id_instancia INTO org;
  INSERT INTO sigma_core.acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    VALUES(org,'ACTA','TEST',current_date,'Prueba') RETURNING id_acto_administrativo INTO act;
  FOR i IN 1..3 LOOP
    INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES ('V','TEST'||i,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO persona;
    INSERT INTO sigma_sec.usuario(id_persona,nombre_usuario,proveedor_identidad)
      VALUES (persona,'prueba'||i,'prueba') RETURNING id_usuario INTO emisor;
    IF i=1 THEN titular:=emisor; ELSIF i=2 THEN otro:=emisor; END IF;
    IF i<>2 THEN
      INSERT INTO sigma_sec.usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_acto_autorizacion)
        VALUES(emisor,admin,current_date,act);
    END IF;
  END LOOP;
  DECLARE expediente uuid; nuevo uuid := gen_random_uuid(); aviso uuid; origen uuid; solicitud uuid; acuerdo uuid; rectorado uuid;
  BEGIN
    INSERT INTO sigma_core.personal_academico(id_persona,codigo_ficha,clasificacion_vigente,fecha_ingreso_uneg)
      VALUES(persona,'PRUEBA_CARTEL','ORDINARIO',current_date);
    INSERT INTO sigma_core.falta_disciplinaria(id_persona,gravedad,causal,descripcion,fecha_conocimiento)
      VALUES(persona,'GRAVE','DATOS_INEXACTOS_O_INICIO_ANTICIPADO_LABOR_EXTERNA','Prueba',current_date)
      RETURNING id_falta_disciplinaria INTO expediente;
    INSERT INTO sigma_core.notificacion(id_persona_destinatario,tipo,canal,asunto,cuerpo,id_falta_disciplinaria,numero_cartel)
      VALUES(persona,'REQUIERE_ACCION_HUMANA','CARTELERA','Prueba','Prueba',expediente,1)
      RETURNING id_notificacion INTO aviso;
    BEGIN
      INSERT INTO sigma_core.notificacion(id_persona_destinatario,tipo,canal,asunto,cuerpo,id_falta_disciplinaria,numero_cartel)
        VALUES(persona,'REQUIERE_ACCION_HUMANA','CARTELERA','Prueba','Prueba',expediente,1);
      RAISE EXCEPTION 'Se duplicó el número del cartel';
    EXCEPTION WHEN unique_violation THEN
      IF SQLERRM NOT LIKE '%uq_cartel_expediente%' THEN RAISE; END IF;
    END;
    BEGIN
      UPDATE sigma_core.notificacion SET canal='SISTEMA' WHERE id_notificacion=aviso;
      RAISE EXCEPTION 'Se aceptó un número de cartel sin cartelera';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%ck_cartel_canal%' THEN RAISE; END IF;
    END;
    BEGIN
      UPDATE sigma_core.notificacion SET id_falta_disciplinaria=NULL WHERE id_notificacion=aviso;
      RAISE EXCEPTION 'Se desvinculó un cartel de un expediente existente';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%requiere expediente%' THEN RAISE; END IF;
    END;
    BEGIN
      UPDATE sigma_core.falta_disciplinaria SET separacion_cautelar_activa=true
        WHERE id_falta_disciplinaria=expediente;
      RAISE EXCEPTION 'Separación activa sin respaldo';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%ck_separacion_soporte%' THEN RAISE; END IF;
    END;
    INSERT INTO sigma_core.instancia(codigo,nombre,tipo) VALUES ('TEST_REC','Prueba','RECTORADO')
      RETURNING id_instancia INTO rectorado;
    INSERT INTO sigma_core.acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
      VALUES(rectorado,'OFICIO','PRUEBA-SOL',current_date,'Prueba') RETURNING id_acto_administrativo INTO solicitud;
    INSERT INTO sigma_core.acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
      VALUES(org,'ACUERDO','PRUEBA-ACU',current_date,'Prueba') RETURNING id_acto_administrativo INTO acuerdo;
    BEGIN
      UPDATE sigma_core.falta_disciplinaria SET id_solicitud_separacion=act WHERE id_falta_disciplinaria=expediente;
      RAISE EXCEPTION 'Se usó un acta del Consejo para solicitar la separación';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%oficio del Rector%' THEN RAISE; END IF;
    END;
    UPDATE sigma_core.falta_disciplinaria SET separacion_cautelar_activa=true,
      id_solicitud_separacion=solicitud, id_acuerdo_separacion=acuerdo,
      separacion_cautelar_desde=current_date,separacion_cautelar_hasta=current_date+3,
      funciones_reasignadas='Otras funciones',motivo_separacion='Actuación documentada'
      WHERE id_falta_disciplinaria=expediente;
    BEGIN
      UPDATE sigma_core.instancia SET tipo='CONSEJO_ACADEMICO' WHERE id_instancia=rectorado;
      RAISE EXCEPTION 'Se cambió el órgano de la solicitud';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%órgano que sustenta%' THEN RAISE; END IF;
    END;
    BEGIN
      UPDATE sigma_core.falta_disciplinaria SET separacion_cautelar_hasta=current_date-1
        WHERE id_falta_disciplinaria=expediente;
      RAISE EXCEPTION 'Se admitieron fechas invertidas';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%ck_separacion_fechas%' THEN RAISE; END IF;
    END;
    UPDATE sigma_core.falta_disciplinaria SET separacion_cautelar_activa=false
      WHERE id_falta_disciplinaria=expediente AND separacion_cautelar_hasta IS NOT NULL;
    IF NOT FOUND THEN RAISE EXCEPTION 'Se perdió el plazo registrado'; END IF;
    INSERT INTO sigma_core.falta_disciplinaria(id_persona,gravedad,causal,descripcion,fecha_conocimiento)
      VALUES(persona,'LEVE','INASISTENCIA_INJUSTIFICADA_ACTOS','Prueba',current_date)
      RETURNING id_falta_disciplinaria INTO origen;
    BEGIN
      UPDATE sigma_core.falta_disciplinaria SET origen_noticia='SOLICITUD_MOTIVADA',
        referencia_noticia='Solicitud' WHERE id_falta_disciplinaria=expediente;
      RAISE EXCEPTION 'Se omitió la fecha de recepción';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%ck_falta_origen%' THEN RAISE; END IF;
    END;
    UPDATE sigma_core.falta_disciplinaria SET origen_noticia='DERIVACION_LEVE',
      referencia_noticia='Comunicación',id_falta_leve_origen=origen WHERE id_falta_disciplinaria=expediente;
    BEGIN
      UPDATE sigma_core.falta_disciplinaria SET id_falta_leve_origen=expediente
        WHERE id_falta_disciplinaria=expediente;
      RAISE EXCEPTION 'Se admitió un antecedente grave';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%antecedente leve%' THEN RAISE; END IF;
    END;
    BEGIN
      UPDATE sigma_core.falta_disciplinaria SET fecha_acuerdo_apertura=current_date
        WHERE id_falta_disciplinaria=expediente;
      RAISE EXCEPTION 'Se registró el auto sin referencia';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%ck_falta_auto%' THEN RAISE; END IF;
    END;
    UPDATE sigma_core.falta_disciplinaria SET referencia_auto='Auto',fecha_acuerdo_apertura=current_date
      WHERE id_falta_disciplinaria=expediente;
    BEGIN
      INSERT INTO sigma_core.tramite(id_persona_solicitante,tipo_tramite,codigo_expediente,fecha_apertura,recaudos_traslado_completos)
        VALUES(persona,'EXPEDIENTE_DISCIPLINARIO','RECAUDOS-PRUEBA',current_date,true);
      RAISE EXCEPTION 'Se aceptaron recaudos de traslado en otro trámite';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%ck_recaudos_solo_traslado%' THEN RAISE; END IF;
    END;
    UPDATE sigma_core.falta_disciplinaria SET id_falta_disciplinaria=nuevo WHERE id_falta_disciplinaria=expediente;
    IF NOT EXISTS (SELECT FROM sigma_core.notificacion WHERE id_notificacion=aviso AND id_falta_disciplinaria=nuevo)
       OR to_regclass('sigma_core.ix_notificacion_falta_disciplinaria') IS NULL THEN
      RAISE EXCEPTION 'Falta la referencia actualizada o su índice';
    END IF;
    BEGIN
      UPDATE sigma_core.notificacion SET numero_cartel=4 WHERE id_notificacion=aviso;
      RAISE EXCEPTION 'Se aceptó un cuarto cartel';
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%ck_notificacion_numero_cartel%' THEN RAISE; END IF;
    END;
    DELETE FROM sigma_core.falta_disciplinaria WHERE id_falta_disciplinaria=nuevo;
    IF NOT EXISTS (SELECT FROM sigma_core.notificacion
                   WHERE id_notificacion=aviso AND id_falta_disciplinaria IS NULL AND numero_cartel=1) THEN
      RAISE EXCEPTION 'La notificación no conservó la evidencia del cartel';
    END IF;
  END;
  UPDATE sigma_sec.usuario SET mfa_habilitado=true,mfa_secreto_cifrado=gen_random_uuid()::text
    WHERE id_usuario IN (emisor,titular);
  INSERT INTO sigma_sec.sesion_usuario(id_usuario,jti_hash,expira_en)
    VALUES(emisor,repeat('c',64),clock_timestamp()+interval '10 minutes');
  PERFORM set_config('app.sesion_jti_hash',repeat('c',64),true);
  pend:=sigma_sec.fn_gestionar_usuario_rol(otro,admin,emisor);
  IF NOT EXISTS (SELECT FROM sigma_sec.usuario_rol WHERE id_usuario_rol=pend
    AND requiere_doble_aprobacion AND NOT activo) THEN RAISE EXCEPTION 'Aprobación omitida'; END IF;
  BEGIN
    UPDATE sigma_sec.usuario_rol SET id_usuario_aprobador=emisor,activo=true,
      id_acto_autorizacion=act,fecha_aprobacion=current_date WHERE id_usuario_rol=pend;
    RAISE EXCEPTION 'Emisor aprobó su propia solicitud';
  EXCEPTION WHEN check_violation THEN
    IF SQLERRM NOT LIKE '%ck_usuario_rol_doble_aprobacion_sod%' THEN RAISE; END IF;
  END;
  UPDATE sigma_sec.usuario_rol SET id_usuario_aprobador=titular,activo=true,
    id_acto_autorizacion=act,fecha_aprobacion=current_date WHERE id_usuario_rol=pend;
  BEGIN
    PERFORM sigma_sec.fn_gestionar_usuario_rol(titular,docente,emisor);
    RAISE EXCEPTION 'Aceptó rol incompatible';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE 'ROLE_ADMIN_SISTEMA incompatible%' THEN RAISE; END IF;
  END;
END;
$$;
ROLLBACK;
-- Tribunal de prueba con relaciones reales y una solicitud transitoria.
BEGIN;
SET LOCAL search_path = pg_temp,sigma_core,public;
CREATE TEMP TABLE solicitud_ascenso(id_tramite uuid,id_regla_ascenso uuid,id_academico_ordinario uuid,estado text);
CREATE TRIGGER comprobar BEFORE INSERT ON solicitud_ascenso
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_designacion();
DO $$
DECLARE a uuid; b uuid; r uuid; pa uuid; f uuid; w uuid; org uuid; act uuid; j uuid; t uuid;
BEGIN
  SELECT id_categoria_escalafon INTO STRICT a FROM categoria_escalafon WHERE codigo='INSTRUCTOR';
  SELECT id_categoria_escalafon INTO STRICT b FROM categoria_escalafon WHERE codigo='ASISTENTE';
  INSERT INTO regla_ascenso(id_categoria_origen,id_categoria_destino,anios_minimos_permanencia,
    vigente_desde,base_normativa) VALUES(a,b,2,current_date,'prueba') RETURNING id_regla_ascenso INTO r;
  INSERT INTO instancia(codigo,nombre,tipo) VALUES ('TEST','Prueba','CONSEJO_ACADEMICO')
    RETURNING id_instancia INTO org;
  INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    VALUES(org,'ACTA','TEST',current_date,'Prueba') RETURNING id_acto_administrativo INTO act;
  FOR i IN 0..5 LOOP
    INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES('V','J'||i,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO f;
    IF i=0 THEN
      pa:=f;
      INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
        VALUES (pa,'TEST','SOLICITUD_ASCENSO') RETURNING id_tramite INTO t;
      INSERT INTO trabajo_merito(id_tramite,titulo,resumen,modalidad,fecha_consignacion,uri_documento,hash_sha256)
        VALUES(t,'Prueba','Prueba','TRABAJO_ORIGINAL',current_date,'urn:test',repeat('0',64))
        RETURNING id_trabajo_merito INTO w;
      INSERT INTO jurado(id_trabajo_merito,id_acto_designacion,regimen)
        VALUES(w,act,'ASCENSO_RPA') RETURNING id_jurado INTO j;
    ELSE
      INSERT INTO miembro_jurado(id_jurado,id_persona,id_categoria_escalafon,tipo,origen_designacion,es_presidente)
        VALUES(j,f,b,(CASE WHEN i>=4 THEN 'SUPLENTE' ELSE 'PRINCIPAL' END)::tipo_miembro_jurado,
          (CASE WHEN i<3 OR i=5 THEN 'CA_DESDE_PROPUESTA_CAD' ELSE 'CA_DESDE_TERNA_ASPIRANTE' END)::origen_designacion_miembro_jurado,i=1);
    END IF;
    IF i=4 THEN
      BEGIN
        INSERT INTO solicitud_ascenso VALUES(t,r,pa,'JURADO_DESIGNADO');
        RAISE EXCEPTION 'Aceptó jurado sin suplencia directa';
      EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE 'Composición o categoría%' THEN RAISE; END IF;
      END;
    END IF;
  END LOOP;
  INSERT INTO solicitud_ascenso VALUES(t,r,pa,'JURADO_DESIGNADO');
  UPDATE miembro_jurado SET id_categoria_escalafon=a WHERE id_jurado=j AND es_presidente;
  BEGIN
    INSERT INTO solicitud_ascenso VALUES(t,r,pa,'JURADO_DESIGNADO');
    RAISE EXCEPTION 'Categoría insuficiente aceptada';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE 'Composición o categoría%' THEN RAISE; END IF;
  END;
END;
$$;
ROLLBACK;
-- Catálogo de prueba sin depender de expedientes reales.
BEGIN;
CREATE TEMP TABLE prueba_estado(tipo_tramite tipo_tramite,estado text);
CREATE TRIGGER probar_arista BEFORE INSERT OR UPDATE ON prueba_estado
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_exigir_arista('BORRADOR');
INSERT INTO prueba_estado VALUES ('SOLICITUD_ASCENSO','BORRADOR');
UPDATE prueba_estado SET estado='CONSIGNADA';
DO $$
BEGIN
  IF EXISTS (SELECT FROM sigma_core.transicion_estado_permitida
      WHERE activa AND estado_origen IN ('APROBADA_POR_JURADO','DEPOSITADA_PUBLICACIONES')
      AND estado_destino='NEGADA') THEN RAISE EXCEPTION 'Negación por retraso'; END IF;
  UPDATE sigma_core.transicion_estado_permitida SET activa=false;
  BEGIN
    UPDATE prueba_estado SET estado='EN_CONSEJO_DEPARTAMENTAL';
    RAISE EXCEPTION 'Catálogo inactivo permitió avanzar';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE 'Transición ausente%' THEN RAISE; END IF;
  END;
END;
$$;
ROLLBACK;
-- Horas por régimen. Los factores de estas filas son solo datos de prueba.
BEGIN;
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT * FROM (VALUES ('DE',38,37),('TC',34,35),('MT',17,16),('TCV',7,8))
    AS datos(codigo,horas,invalido) LOOP
    INSERT INTO sigma_core.dedicacion(codigo,nombre,horas_semanales,anios_permanencia_concurso,
      factor_equivalencia_tiempo,permite_actividad_externa)
      VALUES(r.codigo,r.codigo,r.horas,2,1,r.codigo<>'DE') ON CONFLICT (codigo) DO NOTHING;
    BEGIN
      UPDATE sigma_core.dedicacion SET horas_semanales=r.invalido WHERE codigo=r.codigo;
      RAISE EXCEPTION 'Horas inválidas aceptadas para %',r.codigo;
    EXCEPTION WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%ck_horas_por_dedicacion%' THEN RAISE; END IF;
    END;
  END LOOP;
  UPDATE sigma_core.dedicacion SET horas_semanales=1 WHERE codigo='TCV';
END;
$$;
ROLLBACK;

-- Permisos mínimos del rol común. No efectuar altas de cuentas ni modificar datos reales.
BEGIN;
DO $$
BEGIN
  IF has_table_privilege('sigma_agent','sigma_core.miembro_jurado','INSERT,UPDATE')
    OR has_column_privilege('sigma_agent','sigma_core.trabajo_merito','estado','UPDATE')
    OR has_column_privilege('sigma_agent','sigma_core.falta_disciplinaria','estado_expediente','INSERT')
    OR NOT has_column_privilege('sigma_agent','sigma_core.trabajo_merito','cumple_normas_apa','UPDATE')
    OR NOT has_column_privilege('sigma_agent','sigma_core.falta_disciplinaria','descripcion','INSERT')
    THEN RAISE EXCEPTION 'Límites de agente incorrectos'; END IF;
END;
$$;
SET LOCAL ROLE sigma_agent;
DO $$
BEGIN
  BEGIN
    INSERT INTO sigma_core.solicitud_intervencion_humana(estado,payload_respuesta)
      VALUES ('PENDIENTE','{}'::jsonb);
    RAISE EXCEPTION 'El agente pudo contestar';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE 'El agente solo abre%' THEN RAISE; END IF;
  END;
END;
$$;
ROLLBACK;

-- Prueba de ubicación y categoría en ambos caminos de la comisión.
BEGIN;
SET LOCAL search_path = pg_temp,sigma_core,public;
CREATE TEMP TABLE inscripcion_concurso(id_categoria_ubicacion uuid, estado text, id_academico_especial uuid);
CREATE TRIGGER probar_ubicacion BEFORE INSERT OR UPDATE ON inscripcion_concurso
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_designacion();
DO $$
DECLARE permitido uuid; pendiente uuid;
BEGIN
  SELECT id_categoria_escalafon INTO STRICT permitido FROM categoria_escalafon WHERE codigo='ASISTENTE';
  SELECT id_categoria_escalafon INTO STRICT pendiente FROM categoria_escalafon WHERE codigo='AGREGADO';
  INSERT INTO inscripcion_concurso VALUES(permitido,'UBICADA_POR_COMISION');
  BEGIN
    UPDATE inscripcion_concurso SET id_categoria_ubicacion=pendiente;
    RAISE EXCEPTION 'Aceptó ubicación sin ratificación';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE 'DEC-23:%' THEN RAISE; END IF;
  END;
  BEGIN
    INSERT INTO inscripcion_concurso VALUES(NULL,'INGRESO_SANCIONADO');
    RAISE EXCEPTION 'Sanción sin ubicación';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'Falta categoría' THEN RAISE; END IF;
  END;
END;
$$;
ROLLBACK;
