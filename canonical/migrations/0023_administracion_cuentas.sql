-- sigma-migration: id=0023_administracion_cuentas | class=TRANSACTIONAL | backward_compatible=false | loss_risk=LOW | recovery=canonical/migrations/0023_administracion_cuentas.sql
BEGIN;
SET LOCAL lock_timeout = '5s';
-- Las funciones aceptan referencias, material ya transformado por el servicio y ningún acto en línea.
CREATE FUNCTION sigma_sec.fn_bitacora_admin(actor uuid, tabla text, clave uuid,
  antes jsonb, despues jsonb) RETURNS void
LANGUAGE sql SET search_path=pg_catalog,pg_temp AS $$
  INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,id_usuario,nombre_tabla,id_registro,
    operacion,datos_anteriores,datos_nuevos)
  VALUES (CASE WHEN actor IS NULL THEN 'SISTEMA' ELSE 'HUMANO' END::public.tipo_actor_auditoria,
    actor,tabla,clave::text,(CASE WHEN antes IS NULL THEN 'INSERT' ELSE 'UPDATE' END)::public.operacion_auditoria,
    antes,despues)
$$;

-- Solo el operador de migración, con las personas y el acto del Consejo previamente registrados.
-- Los factores se reciben cifrados del enrolamiento. No hay usuarios ni claves predeterminados.
CREATE FUNCTION sigma_sec.fn_iniciar_administracion(p_acto uuid, personas uuid[],
  cuentas text[], proveedor text, factores_cifrados text[]) RETURNS SETOF uuid
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE rol uuid; cuenta uuid; asignacion uuid; n int:=cardinality(personas);
BEGIN
  IF current_user<>session_user OR current_user NOT IN ('postgres','sigma_migrator') THEN
    RAISE EXCEPTION 'Se requiere una sesión de migración' USING ERRCODE='42501';
  END IF;
  LOCK TABLE usuario_rol IN SHARE ROW EXCLUSIVE MODE;
  IF EXISTS (SELECT FROM usuario_rol) OR EXISTS (SELECT FROM usuario)
    OR coalesce(n,0)<2 OR cardinality(cuentas) IS DISTINCT FROM n
    OR cardinality(factores_cifrados) IS DISTINCT FROM n OR nullif(btrim(proveedor),'') IS NULL
    OR NOT EXISTS (SELECT FROM sigma_core.acto_administrativo a JOIN sigma_core.instancia i USING(id_instancia)
       WHERE a.id_acto_administrativo=p_acto AND i.tipo='CONSEJO_UNIVERSITARIO' AND i.activa
         AND a.fecha_emision<=current_date) THEN
    RAISE EXCEPTION 'Arranque inválido, incompleto o ya realizado' USING ERRCODE='23514';
  END IF;
  SELECT id_rol_sistema INTO STRICT rol FROM rol_sistema WHERE codigo='ROLE_ADMIN_SISTEMA';
  FOR k IN 1..n LOOP
    IF nullif(btrim(factores_cifrados[k]),'') IS NULL OR length(btrim(cuentas[k]))<3 THEN
      RAISE EXCEPTION 'Falta cuenta o enrolamiento' USING ERRCODE='23514';
    END IF;
    INSERT INTO usuario(id_persona,nombre_usuario,proveedor_identidad,mfa_habilitado,mfa_secreto_cifrado)
      VALUES(personas[k],cuentas[k],proveedor,true,factores_cifrados[k]) RETURNING id_usuario INTO cuenta;
    INSERT INTO usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_acto_autorizacion)
      VALUES(cuenta,rol,current_date,p_acto) RETURNING id_usuario_rol INTO asignacion;
    PERFORM fn_bitacora_admin(NULL,'usuario',cuenta,NULL,jsonb_build_object('arranque',true));
    PERFORM fn_bitacora_admin(NULL,'usuario_rol',asignacion,NULL,
      jsonb_build_object('id_usuario',cuenta,'id_rol_sistema',rol,'id_acto_autorizacion',p_acto));
    RETURN NEXT cuenta;
  END LOOP;
END;
$$;

CREATE FUNCTION sigma_sec.fn_admin_actual() RETURNS uuid LANGUAGE plpgsql
SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE ctx sigma_sec.contexto_sesion;
BEGIN
  PERFORM pg_advisory_xact_lock(23001,1);
  ctx:=fn_contexto_actual();
  IF ctx.tipo_principal IS DISTINCT FROM 'HUMAN' OR ctx.rol_o_agente_activo IS DISTINCT FROM 'ROLE_ADMIN_SISTEMA'
      OR NOT EXISTS (SELECT FROM usuario_rol r JOIN usuario u USING(id_usuario)
         JOIN rol_permiso g USING(id_rol_sistema) JOIN permiso_sistema p USING(id_permiso_sistema)
         WHERE r.id_usuario_rol=ctx.id_usuario_rol AND r.id_usuario=ctx.id_usuario AND r.activo
           AND u.activo AND u.mfa_habilitado AND g.activo AND p.codigo='rbac:gestionar_usuarios_roles') THEN
    RAISE EXCEPTION 'Se requiere administrador autenticado con segundo factor' USING ERRCODE='42501';
  END IF;
  RETURN ctx.id_usuario;
END;
$$;

CREATE FUNCTION sigma_sec.fn_alta_usuario(persona uuid, cuenta text, correo text,
  proveedor text DEFAULT NULL, credencial_derivada text DEFAULT NULL, factor_cifrado text DEFAULT NULL)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual(); titular uuid;
BEGIN
  IF length(btrim(cuenta))<3 OR NOT EXISTS (SELECT FROM sigma_core.persona_correo c
      WHERE c.id_persona=persona AND c.tipo='INSTITUCIONAL' AND lower(c.direccion_correo)=lower(correo)) THEN
    RAISE EXCEPTION 'Cuenta o correo institucional incompatible con la persona' USING ERRCODE='23514';
  END IF;
  IF credencial_derivada IS NOT NULL AND credencial_derivada !~ '^[$](argon2id|2[aby])[$]' THEN
    RAISE EXCEPTION 'La credencial debe llegar derivada por el servicio' USING ERRCODE='23514';
  END IF;
  INSERT INTO usuario(id_persona,nombre_usuario,proveedor_identidad,hash_credencial,
    credencial_actualizada_at,mfa_habilitado,mfa_secreto_cifrado)
  VALUES(persona,cuenta,nullif(btrim(proveedor),''),credencial_derivada,
    CASE WHEN credencial_derivada IS NOT NULL THEN clock_timestamp() END,
    nullif(factor_cifrado,'') IS NOT NULL,nullif(factor_cifrado,''))
  RETURNING id_usuario INTO titular;
  PERFORM fn_bitacora_admin(actor,'usuario',titular,NULL,jsonb_build_object('estado_cuenta','ACTIVA'));
  RETURN titular;
END;
$$;

CREATE FUNCTION sigma_sec.fn_estado_usuario(titular uuid, estado public.estado_cuenta_usuario,
  motivo text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual(); previo public.estado_cuenta_usuario; total int:=0;
BEGIN
  SELECT estado_cuenta INTO STRICT previo FROM usuario WHERE id_usuario=titular FOR UPDATE;
  UPDATE usuario SET estado_cuenta=estado,activo=estado='ACTIVA',updated_at=clock_timestamp(),
    intentos_fallidos=CASE WHEN estado='ACTIVA' THEN 0 ELSE intentos_fallidos END,
    bloqueado_hasta=CASE WHEN estado='ACTIVA' THEN NULL ELSE bloqueado_hasta END WHERE id_usuario=titular;
  IF estado<>'ACTIVA' THEN
    UPDATE sesion_usuario SET revocada_en=clock_timestamp(),motivo_revocacion=estado::text
      WHERE id_usuario=titular AND revocada_en IS NULL;
    GET DIAGNOSTICS total=ROW_COUNT;
  END IF;
  PERFORM fn_bitacora_admin(actor,'usuario',titular,jsonb_build_object('estado_cuenta',previo),
    jsonb_build_object('estado_cuenta',estado,'motivo',motivo,'sesiones_revocadas',total));
END;
$$;

CREATE FUNCTION sigma_sec.fn_revocar_sesion_usuario(titular uuid, sesion uuid, motivo text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual();
BEGIN
  UPDATE sesion_usuario SET revocada_en=clock_timestamp(),motivo_revocacion=motivo
    WHERE id_usuario=titular AND id_sesion_usuario=sesion AND revocada_en IS NULL;
  IF NOT FOUND THEN RAISE EXCEPTION 'Sesión ausente o revocada' USING ERRCODE='P0002'; END IF;
  PERFORM fn_bitacora_admin(actor,'sesion_usuario',sesion,jsonb_build_object('vigente',true),
    jsonb_build_object('vigente',false,'motivo',motivo));
END;
$$;
-- El servicio autentica al titular antes de pedir una sesión. Una cuenta bloqueada
-- tampoco puede conservar una sesión creada concurrentemente con el bloqueo.
CREATE OR REPLACE FUNCTION sigma_sec.fn_crear_sesion(
  p_id_usuario uuid,p_jti_hash char(64),p_expira_en timestamptz,
  p_direccion_ip varchar(45) DEFAULT NULL,p_user_agent varchar(300) DEFAULT NULL
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE nueva uuid;
BEGIN
  PERFORM 1 FROM usuario WHERE id_usuario=p_id_usuario AND activo
    AND (bloqueado_hasta IS NULL OR bloqueado_hasta<=clock_timestamp()) FOR SHARE;
  IF NOT FOUND OR p_expira_en<=clock_timestamp() THEN
    RAISE EXCEPTION 'Cuenta inactiva o sesión vencida' USING ERRCODE='42501';
  END IF;
  INSERT INTO sesion_usuario(id_usuario,jti_hash,expira_en,direccion_ip,user_agent)
    VALUES(p_id_usuario,p_jti_hash,p_expira_en,p_direccion_ip,p_user_agent)
    RETURNING id_sesion_usuario INTO nueva;
  RETURN nueva;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_revocar_sesion(p_jti_hash char(64),p_motivo varchar(120) DEFAULT 'REVOCADA')
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE ctx contexto_sesion:=fn_contexto_actual(); sesion uuid;
BEGIN
  UPDATE sesion_usuario SET revocada_en=clock_timestamp(),motivo_revocacion=p_motivo
    WHERE jti_hash=p_jti_hash AND id_usuario=ctx.id_usuario AND revocada_en IS NULL
    RETURNING id_sesion_usuario INTO sesion;
  IF NOT FOUND THEN RETURN false; END IF;
  PERFORM fn_bitacora_admin(ctx.id_usuario,'sesion_usuario',sesion,jsonb_build_object('vigente',true),
    jsonb_build_object('vigente',false,'motivo',p_motivo));
  RETURN true;
END;
$$;

CREATE FUNCTION sigma_sec.fn_asignar_rol(titular uuid, rol uuid, motivo text,
  principal boolean DEFAULT true, suplido uuid DEFAULT NULL,
  sede uuid DEFAULT NULL, departamento uuid DEFAULT NULL, area uuid DEFAULT NULL, unidad uuid DEFAULT NULL,
  acto uuid DEFAULT NULL, fecha date DEFAULT current_date)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual(); asignacion usuario_rol;
BEGIN
  IF actor=titular THEN RAISE EXCEPTION 'Autoasignación prohibida' USING ERRCODE='42501'; END IF;
  IF coalesce(length(btrim(motivo)),0)<5 OR NOT EXISTS (SELECT FROM usuario WHERE id_usuario=titular AND activo)
    OR (NOT principal AND NOT EXISTS (
        SELECT FROM usuario_rol r JOIN usuario u USING(id_usuario)
        WHERE r.id_usuario=suplido AND r.id_rol_sistema=rol AND r.activo AND r.es_principal AND u.activo
          AND (r.id_sede,r.id_departamento_academico,r.id_area_conocimiento,r.id_unidad_organizativa)
              IS NOT DISTINCT FROM (sede,departamento,area,unidad))) THEN
    RAISE EXCEPTION 'Comprobar titular, motivo y alcance de la suplencia' USING ERRCODE='23514';
  END IF;
  INSERT INTO usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_usuario_asignador,
    es_principal,id_usuario_suplido,id_sede,id_departamento_academico,id_area_conocimiento,
    id_unidad_organizativa,id_acto_autorizacion)
    VALUES(titular,rol,fecha,actor,principal,suplido,sede,departamento,area,unidad,acto)
    RETURNING * INTO asignacion;
  PERFORM fn_bitacora_admin(actor,'usuario_rol',asignacion.id_usuario_rol,NULL,
    to_jsonb(asignacion)||jsonb_build_object('motivo',motivo));
  -- La lectura de versión de la cuenta incluye sus asignaciones.
  UPDATE usuario SET updated_at=clock_timestamp() WHERE id_usuario=titular;
  RETURN asignacion.id_usuario_rol;
END;
$$;

-- Compatibilidad con la firma inicial. El emisor aportado solo se contrasta con la sesión.
CREATE OR REPLACE FUNCTION sigma_sec.fn_gestionar_usuario_rol(p_id_usuario uuid,p_id_rol_sistema uuid,
  p_id_asignador uuid,p_fecha_asignacion date DEFAULT current_date) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
BEGIN
  IF p_id_asignador IS DISTINCT FROM fn_admin_actual() THEN
    RAISE EXCEPTION 'El asignador no coincide con la sesión' USING ERRCODE='42501';
  END IF;
  RETURN fn_asignar_rol(p_id_usuario,p_id_rol_sistema,'Asignación mediante la interfaz anterior',
    fecha=>p_fecha_asignacion);
END;
$$;

CREATE FUNCTION sigma_sec.fn_aprobar_rol(titular uuid, asignacion uuid, acto uuid)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual(); previo usuario_rol; actual usuario_rol;
BEGIN
  SELECT * INTO STRICT previo FROM usuario_rol WHERE id_usuario=titular AND id_usuario_rol=asignacion FOR UPDATE;
  IF actor IN (titular,previo.id_usuario_asignador)
     OR NOT previo.requiere_doble_aprobacion OR previo.fecha_aprobacion IS NOT NULL
     OR previo.fecha_revocacion IS NOT NULL OR previo.id_usuario_asignador IS NULL
     OR (previo.id_acto_autorizacion IS NOT NULL AND previo.id_acto_autorizacion<>acto)
     OR NOT EXISTS (SELECT FROM usuario WHERE id_usuario=titular AND activo)
     OR NOT EXISTS (SELECT FROM sigma_core.acto_administrativo a JOIN sigma_core.instancia i USING(id_instancia)
         WHERE a.id_acto_administrativo=acto AND i.activa AND a.fecha_emision<=current_date) THEN
    RAISE EXCEPTION 'Se requiere propuesta pendiente, revisor distinto y acto previo' USING ERRCODE='42501';
  END IF;
  UPDATE usuario_rol SET activo=true,id_usuario_aprobador=actor,fecha_aprobacion=clock_timestamp(),
    id_acto_autorizacion=acto,updated_at=clock_timestamp() WHERE id_usuario_rol=asignacion RETURNING * INTO actual;
  UPDATE usuario SET updated_at=clock_timestamp() WHERE id_usuario=titular;
  PERFORM fn_bitacora_admin(actor,'usuario_rol',asignacion,to_jsonb(previo),to_jsonb(actual));
END;
$$;

CREATE FUNCTION sigma_sec.fn_revocar_rol(titular uuid, asignacion uuid, motivo text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual(); origen usuario_rol; previo usuario_rol; actual usuario_rol;
BEGIN
  SELECT * INTO STRICT origen FROM usuario_rol
    WHERE id_usuario=titular AND id_usuario_rol=asignacion AND fecha_revocacion IS NULL FOR UPDATE;
  FOR previo IN SELECT r.* FROM usuario_rol r WHERE r.fecha_revocacion IS NULL AND
      (r.id_usuario_rol=asignacion OR (origen.es_principal AND r.id_usuario_suplido=titular
       AND r.id_rol_sistema=origen.id_rol_sistema AND
       (r.id_sede,r.id_departamento_academico,r.id_area_conocimiento,r.id_unidad_organizativa)
       IS NOT DISTINCT FROM (origen.id_sede,origen.id_departamento_academico,
                             origen.id_area_conocimiento,origen.id_unidad_organizativa))) FOR UPDATE
  LOOP
    UPDATE usuario_rol SET activo=false,fecha_revocacion=current_date,updated_at=clock_timestamp()
      WHERE id_usuario_rol=previo.id_usuario_rol RETURNING * INTO actual;
    UPDATE sesion_usuario SET revocada_en=clock_timestamp(),motivo_revocacion='REVOCACION_ROL'
      WHERE id_usuario=previo.id_usuario AND revocada_en IS NULL;
    UPDATE usuario SET updated_at=clock_timestamp() WHERE id_usuario=previo.id_usuario;
    PERFORM fn_bitacora_admin(actor,'usuario_rol',previo.id_usuario_rol,to_jsonb(previo),
      to_jsonb(actual)||jsonb_build_object('motivo',motivo));
  END LOOP;
END;
$$;

CREATE FUNCTION sigma_sec.fn_asignaciones_usuario(titular uuid)
RETURNS SETOF sigma_sec.usuario_rol LANGUAGE plpgsql SECURITY DEFINER
SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
BEGIN
  PERFORM fn_admin_actual();
  RETURN QUERY SELECT * FROM usuario_rol WHERE id_usuario=titular ORDER BY fecha_asignacion,id_usuario_rol;
END;
$$;

-- Los nombres forman un conjunto cerrado de funciones recién creadas.
DO $$
DECLARE f record;
BEGIN
  FOR f IN SELECT oid::regprocedure AS firma,proname FROM pg_proc
    WHERE pronamespace='sigma_sec'::regnamespace AND proname IN
      ('fn_asignaciones_usuario','fn_bitacora_admin','fn_iniciar_administracion','fn_admin_actual','fn_alta_usuario',
       'fn_estado_usuario','fn_revocar_sesion_usuario','fn_asignar_rol','fn_aprobar_rol','fn_revocar_rol')
  LOOP
    EXECUTE format('ALTER FUNCTION %s OWNER TO sigma_migrator',f.firma);
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, sigma_app, sigma_agent',f.firma);
    IF f.proname NOT IN ('fn_bitacora_admin','fn_admin_actual','fn_iniciar_administracion') THEN
      EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO sigma_app',f.firma);
    END IF;
  END LOOP;
END;
$$;
COMMIT;
