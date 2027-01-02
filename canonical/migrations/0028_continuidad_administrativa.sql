-- sigma-migration: id=0028_continuidad_administrativa | class=TRANSACTIONAL | backward_compatible=false | loss_risk=LOW | recovery=canonical/migrations/0028_continuidad_administrativa.sql
BEGIN;
SET LOCAL lock_timeout = '5s';

-- HU-TR-01. El mínimo de titulares es un control operativo, sin efecto normativo.
CREATE FUNCTION sigma_sec.fn_texto_administrativo(valor text) RETURNS text
LANGUAGE sql IMMUTABLE STRICT SET search_path=pg_catalog AS $$
  -- White_Space de Unicode también si el clúster usa la configuración regional C.
  SELECT nullif(btrim(valor,U&' \0009\000A\000B\000C\000D\0085\00A0\1680\2000\2001\2002\2003\2004\2005'
    || U&'\2006\2007\2008\2009\200A\2028\2029\202F\205F\3000'),'')
$$;

CREATE FUNCTION sigma_sec.fn_motivo_administrativo(valor text) RETURNS text
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
BEGIN
  valor:=fn_texto_administrativo(valor);
  IF valor IS NULL THEN
    RAISE EXCEPTION 'Falta motivo de la actuación administrativa' USING ERRCODE='23514';
  END IF;
  RETURN valor;
END;
$$;

-- El mismo cerrojo protege el recuento inicial y final, incluida la contingencia.
-- El bloqueo de filas detecta una instantánea anterior a otra baja en aislamiento repetible.
-- Una suplencia depende de otro titular y no constituye una segunda vía autónoma de acceso.
CREATE FUNCTION sigma_sec.fn_titulares_administracion() RETURNS bigint
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE total bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(23001,1);
  IF NOT current_setting('transaction_read_only')::boolean THEN
    PERFORM 1 FROM usuario u JOIN usuario_rol r USING(id_usuario)
      JOIN rol_sistema s USING(id_rol_sistema)
    WHERE s.codigo='ROLE_ADMIN_SISTEMA' AND r.activo
    ORDER BY u.id_usuario,r.id_usuario_rol FOR UPDATE OF u,r;
  END IF;
  SELECT count(DISTINCT u.id_usuario) INTO total
    FROM usuario u JOIN usuario_rol r USING(id_usuario)
      JOIN rol_sistema s USING(id_rol_sistema)
    WHERE s.codigo='ROLE_ADMIN_SISTEMA' AND r.es_principal AND r.activo AND r.fecha_asignacion<=current_date
      AND u.activo AND u.mfa_habilitado AND fn_texto_administrativo(u.mfa_secreto_cifrado) IS NOT NULL
      AND (u.bloqueado_hasta IS NULL OR u.bloqueado_hasta<=statement_timestamp())
      AND (fn_texto_administrativo(u.proveedor_identidad) IS NOT NULL OR
           (u.hash_credencial IS NOT NULL AND (u.credencial_expira_en IS NULL
             OR u.credencial_expira_en>statement_timestamp())));
  RETURN total;
END;
$$;

CREATE FUNCTION sigma_sec.fn_exigir_continuidad() RETURNS void
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
BEGIN
  IF fn_titulares_administracion()<2 THEN
    RAISE EXCEPTION 'Se requieren dos titulares operativos de administración' USING ERRCODE='42501';
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_iniciar_administracion(p_acto uuid, personas uuid[],
  cuentas text[], proveedor text, factores_cifrados text[]) RETURNS SETOF uuid
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE rol uuid; cuenta uuid; asignacion uuid; n int:=cardinality(personas);
BEGIN
  IF current_user<>session_user OR current_user NOT IN ('postgres','sigma_migrator') THEN
    RAISE EXCEPTION 'Se requiere una sesión de migración' USING ERRCODE='42501';
  END IF;
  proveedor:=fn_texto_administrativo(proveedor);
  LOCK TABLE usuario_rol IN SHARE ROW EXCLUSIVE MODE;
  IF EXISTS (SELECT FROM usuario_rol) OR EXISTS (SELECT FROM usuario)
    OR coalesce(n,0)<2 OR cardinality(cuentas) IS DISTINCT FROM n
    OR cardinality(factores_cifrados) IS DISTINCT FROM n OR proveedor IS NULL
    OR NOT EXISTS (SELECT FROM sigma_core.acto_administrativo a JOIN sigma_core.instancia i USING(id_instancia)
       WHERE a.id_acto_administrativo=p_acto AND i.tipo='CONSEJO_UNIVERSITARIO' AND i.activa
         AND a.fecha_emision<=current_date) THEN
    RAISE EXCEPTION 'Arranque inválido, incompleto o ya realizado' USING ERRCODE='23514';
  END IF;
  SELECT id_rol_sistema INTO STRICT rol FROM rol_sistema WHERE codigo='ROLE_ADMIN_SISTEMA';
  FOR k IN 1..n LOOP
    cuentas[k]:=fn_texto_administrativo(cuentas[k]);
    IF fn_texto_administrativo(factores_cifrados[k]) IS NULL OR coalesce(length(cuentas[k]),0)<3 THEN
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
  PERFORM fn_exigir_continuidad();
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_admin_actual() RETURNS uuid LANGUAGE plpgsql
SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE ctx sigma_sec.contexto_sesion;
BEGIN
  PERFORM pg_advisory_xact_lock(23001,1);
  ctx:=fn_contexto_actual();
  IF ctx.tipo_principal IS DISTINCT FROM 'HUMAN' OR ctx.rol_o_agente_activo IS DISTINCT FROM 'ROLE_ADMIN_SISTEMA'
      OR NOT EXISTS (SELECT FROM usuario_rol r JOIN usuario u USING(id_usuario)
         JOIN rol_permiso g USING(id_rol_sistema) JOIN permiso_sistema p USING(id_permiso_sistema)
         WHERE r.id_usuario_rol=ctx.id_usuario_rol AND r.id_usuario=ctx.id_usuario AND r.activo
           AND u.activo AND u.mfa_habilitado AND fn_texto_administrativo(u.mfa_secreto_cifrado) IS NOT NULL
           AND g.activo AND p.codigo='rbac:gestionar_usuarios_roles') THEN
    RAISE EXCEPTION 'Se requiere administrador autenticado con segundo factor' USING ERRCODE='42501';
  END IF;
  PERFORM fn_exigir_continuidad();
  RETURN ctx.id_usuario;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_alta_usuario(persona uuid, cuenta text, correo text,
  proveedor text DEFAULT NULL, credencial_derivada text DEFAULT NULL, factor_cifrado text DEFAULT NULL)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual(); titular uuid;
BEGIN
  cuenta:=fn_texto_administrativo(cuenta);
  proveedor:=fn_texto_administrativo(proveedor);
  correo:=lower(fn_texto_administrativo(correo));
  IF coalesce(length(cuenta),0)<3 OR NOT EXISTS (SELECT FROM sigma_core.persona_correo c
      WHERE c.id_persona=persona AND c.tipo='INSTITUCIONAL' AND lower(c.direccion_correo)=correo) THEN
    RAISE EXCEPTION 'Cuenta o correo institucional incompatible con la persona' USING ERRCODE='23514';
  END IF;
  IF (proveedor IS NULL AND credencial_derivada IS NULL)
     OR (factor_cifrado IS NOT NULL AND fn_texto_administrativo(factor_cifrado) IS NULL) THEN
    RAISE EXCEPTION 'Se requiere un método de autenticación y un factor válido si se indica' USING ERRCODE='23514';
  END IF;
  IF credencial_derivada IS NOT NULL AND credencial_derivada !~ '^[$](argon2id|2[aby])[$]' THEN
    RAISE EXCEPTION 'La credencial debe llegar derivada por el servicio' USING ERRCODE='23514';
  END IF;
  INSERT INTO usuario(id_persona,nombre_usuario,proveedor_identidad,hash_credencial,
    credencial_actualizada_at,mfa_habilitado,mfa_secreto_cifrado)
  VALUES(persona,cuenta,proveedor,credencial_derivada,
    CASE WHEN credencial_derivada IS NOT NULL THEN clock_timestamp() END,
    factor_cifrado IS NOT NULL,factor_cifrado)
  RETURNING id_usuario INTO titular;
  PERFORM fn_bitacora_admin(actor,'usuario',titular,NULL,jsonb_build_object('estado_cuenta','ACTIVA'));
  RETURN titular;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_estado_usuario(titular uuid, estado public.estado_cuenta_usuario,
  motivo text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual(); previo public.estado_cuenta_usuario; total int:=0;
BEGIN
  motivo:=fn_motivo_administrativo(motivo);
  IF actor=titular AND estado<>'ACTIVA' THEN
    RAISE EXCEPTION 'El administrador no puede desactivar su cuenta' USING ERRCODE='42501';
  END IF;
  SELECT estado_cuenta INTO STRICT previo FROM usuario WHERE id_usuario=titular FOR UPDATE;
  UPDATE usuario SET estado_cuenta=estado,activo=estado='ACTIVA',updated_at=clock_timestamp(),
    intentos_fallidos=CASE WHEN estado='ACTIVA' THEN 0 ELSE intentos_fallidos END,
    bloqueado_hasta=CASE WHEN estado='ACTIVA' THEN NULL ELSE bloqueado_hasta END WHERE id_usuario=titular;
  -- El bloqueo del titular tampoco puede anular la propia suplencia.
  PERFORM fn_admin_actual();
  IF estado<>'ACTIVA' THEN
    UPDATE sesion_usuario SET revocada_en=clock_timestamp(),motivo_revocacion=estado::text
      WHERE id_usuario=titular AND revocada_en IS NULL;
    GET DIAGNOSTICS total=ROW_COUNT;
  END IF;
  PERFORM fn_bitacora_admin(actor,'usuario',titular,jsonb_build_object('estado_cuenta',previo),
    jsonb_build_object('estado_cuenta',estado,'motivo',motivo,'sesiones_revocadas',total));
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_revocar_sesion_usuario(titular uuid, sesion uuid, motivo text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual();
BEGIN
  motivo:=fn_motivo_administrativo(motivo);
  UPDATE sesion_usuario SET revocada_en=clock_timestamp(),motivo_revocacion=motivo
    WHERE id_usuario=titular AND id_sesion_usuario=sesion AND revocada_en IS NULL;
  IF NOT FOUND THEN RAISE EXCEPTION 'Sesión ausente o revocada' USING ERRCODE='P0002'; END IF;
  PERFORM fn_bitacora_admin(actor,'sesion_usuario',sesion,jsonb_build_object('vigente',true),
    jsonb_build_object('vigente',false,'motivo',motivo));
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_asignar_rol(titular uuid, rol uuid, motivo text,
  principal boolean DEFAULT true, suplido uuid DEFAULT NULL,
  sede uuid DEFAULT NULL, departamento uuid DEFAULT NULL, area uuid DEFAULT NULL, unidad uuid DEFAULT NULL,
  acto uuid DEFAULT NULL, fecha date DEFAULT current_date)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual(); asignacion usuario_rol;
BEGIN
  motivo:=fn_motivo_administrativo(motivo);
  IF actor=titular THEN RAISE EXCEPTION 'Autoasignación prohibida' USING ERRCODE='42501'; END IF;
  IF length(motivo)<5 OR NOT EXISTS (SELECT FROM usuario WHERE id_usuario=titular AND activo)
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

CREATE OR REPLACE FUNCTION sigma_sec.fn_revocar_rol(titular uuid, asignacion uuid, motivo text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE actor uuid:=fn_admin_actual(); origen usuario_rol; previo usuario_rol; actual usuario_rol;
BEGIN
  motivo:=fn_motivo_administrativo(motivo);
  SELECT * INTO STRICT origen FROM usuario_rol
    WHERE id_usuario=titular AND id_usuario_rol=asignacion AND fecha_revocacion IS NULL FOR UPDATE;
  FOR previo IN SELECT r.* FROM usuario_rol r WHERE r.fecha_revocacion IS NULL AND
      (r.id_usuario_rol=asignacion OR (origen.es_principal AND r.id_usuario_suplido=titular
       AND r.id_rol_sistema=origen.id_rol_sistema AND
       (r.id_sede,r.id_departamento_academico,r.id_area_conocimiento,r.id_unidad_organizativa)
       IS NOT DISTINCT FROM (origen.id_sede,origen.id_departamento_academico,
                             origen.id_area_conocimiento,origen.id_unidad_organizativa))) FOR UPDATE
  LOOP
    IF actor=previo.id_usuario THEN
      RAISE EXCEPTION 'El administrador no puede revocarse ni por suplencia' USING ERRCODE='42501';
    END IF;
    UPDATE usuario_rol SET activo=false,fecha_revocacion=current_date,updated_at=clock_timestamp()
      WHERE id_usuario_rol=previo.id_usuario_rol RETURNING * INTO actual;
    UPDATE sesion_usuario SET revocada_en=clock_timestamp(),motivo_revocacion='REVOCACION_ROL'
      WHERE id_usuario=previo.id_usuario AND revocada_en IS NULL;
    UPDATE usuario SET updated_at=clock_timestamp() WHERE id_usuario=previo.id_usuario;
    PERFORM fn_bitacora_admin(actor,'usuario_rol',previo.id_usuario_rol,to_jsonb(previo),
      to_jsonb(actual)||jsonb_build_object('motivo',motivo));
  END LOOP;
  PERFORM fn_exigir_continuidad();
END;
$$;

-- Sesión directa del operador, tras comprobar documentalmente el acto y su alcance.
-- Solo restituye una cuenta ya autorizada. No concede roles ni aprueba propuestas.
CREATE FUNCTION sigma_sec.fn_recuperar_administracion(titular uuid, acto uuid, motivo text)
RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE previo public.estado_cuenta_usuario; total int;
BEGIN
  IF current_user<>'sigma_migrator' OR session_user<>current_user THEN
    RAISE EXCEPTION 'La contingencia exige sesión directa de migración' USING ERRCODE='42501';
  END IF;
  motivo:=fn_motivo_administrativo(motivo);
  IF fn_titulares_administracion()<>1 THEN
    RAISE EXCEPTION 'La contingencia requiere exactamente un titular operativo' USING ERRCODE='42501';
  END IF;
  PERFORM 1 FROM sigma_core.acto_administrativo a JOIN sigma_core.instancia i USING(id_instancia)
    WHERE a.id_acto_administrativo=acto AND i.tipo='CONSEJO_UNIVERSITARIO' AND i.activa
      AND a.fecha_emision<=current_date FOR SHARE OF a,i;
  IF NOT FOUND OR EXISTS (SELECT FROM usuario_rol WHERE id_acto_autorizacion=acto)
    OR EXISTS (SELECT FROM sigma_audit.auditoria_cambio WHERE tipo_actor='SISTEMA'
      AND nombre_tabla='usuario' AND datos_nuevos->>'acto_contingencia'=acto::text) THEN
    RAISE EXCEPTION 'Se requiere un acto previo del Consejo Universitario para esta contingencia'
      USING ERRCODE='42501';
  END IF;
  SELECT estado_cuenta INTO previo FROM usuario WHERE id_usuario=titular AND mfa_habilitado
    AND (estado_cuenta IN ('BLOQUEADA','SUSPENDIDA') OR (activo AND bloqueado_hasta>statement_timestamp()))
    AND EXISTS (SELECT FROM usuario_rol r JOIN rol_sistema s USING(id_rol_sistema)
      WHERE r.id_usuario=titular AND r.activo AND r.es_principal AND r.fecha_asignacion<=current_date
        AND s.codigo='ROLE_ADMIN_SISTEMA')
    FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Se requiere un titular autorizado y enrolado con cuenta bloqueada o suspendida' USING ERRCODE='42501';
  END IF;
  UPDATE usuario SET estado_cuenta='ACTIVA',activo=true,bloqueado_hasta=NULL,intentos_fallidos=0,
    updated_at=clock_timestamp() WHERE id_usuario=titular;
  -- La cuenta debe aportar el segundo titular con asignación vigente y segundo factor enrolado.
  PERFORM fn_exigir_continuidad();
  UPDATE sesion_usuario SET revocada_en=clock_timestamp(),motivo_revocacion='CONTINGENCIA'
    WHERE id_usuario=titular AND revocada_en IS NULL;
  GET DIAGNOSTICS total=ROW_COUNT;
  PERFORM fn_bitacora_admin(NULL,'usuario',titular,jsonb_build_object('estado_cuenta',previo),
    jsonb_build_object('estado_cuenta','ACTIVA','acto_contingencia',acto,'motivo',motivo,
                       'operador',session_user,'sesiones_revocadas',total));
END;
$$;

-- CREATE OR REPLACE conserva los permisos de las operaciones de la aplicación.
ALTER FUNCTION sigma_sec.fn_texto_administrativo(text) OWNER TO sigma_migrator;
ALTER FUNCTION sigma_sec.fn_motivo_administrativo(text) OWNER TO sigma_migrator;
ALTER FUNCTION sigma_sec.fn_titulares_administracion() OWNER TO sigma_migrator;
ALTER FUNCTION sigma_sec.fn_exigir_continuidad() OWNER TO sigma_migrator;
ALTER FUNCTION sigma_sec.fn_recuperar_administracion(uuid,uuid,text) OWNER TO sigma_migrator;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_texto_administrativo(text),sigma_sec.fn_motivo_administrativo(text),
  sigma_sec.fn_titulares_administracion(),sigma_sec.fn_exigir_continuidad(),
  sigma_sec.fn_recuperar_administracion(uuid,uuid,text) FROM PUBLIC,sigma_app,sigma_agent;

COMMENT ON TABLE sigma_sec.usuario_rol IS $nota$Tabla asociativa N:M en 2FN y 4FN entre usuario y rol_sistema con PK subrogada id_usuario_rol, historial de vigencias, data scoping organizacional exclusivo, suplencia auditada y endurecimiento SoD (H-04). En DDL PostgreSQL 15+ emitir índice único parcial: CREATE UNIQUE INDEX uq_usuario_rol_activo_ambito ON usuario_rol (id_usuario, id_rol_sistema, id_sede, id_departamento_academico, id_area_conocimiento, id_unidad_organizativa) NULLS NOT DISTINCT WHERE fecha_revocacion IS NULL. El arranque de sigma_sec.fn_iniciar_administracion requiere al menos dos titulares distintos de ROLE_ADMIN_SISTEMA con segundo factor y un acto anterior acreditado del Consejo Universitario. Si solo queda un titular operativo, sigma_sec.fn_recuperar_administracion permite al operador restituir otra cuenta ya autorizada con acto específico de contingencia, motivo y auditoría. Trigger PG15+ fn_enforce_rbac_sod_usuario_rol exige: (1) id_usuario_asignador NOT NULL y <> id_usuario en toda operación runtime/API (NULL reservado al arranque autorizado); (2) incompatibilidad SoD exhaustiva entre ROLE_ADMIN_SISTEMA (cuenta técnica dedicada) y los 32 roles restantes del sistema —órganos colegiados/autoridades MVP (ROLE_CONSEJO_UNIVERSITARIO, ROLE_CONSEJO_ACADEMICO, ROLE_RECTOR, ROLE_VICERRECTOR_ACADEMICO, ROLE_CAD, ROLE_COMISION_CLASIFICADORA, ROLE_JURADO, ROLE_PRESIDENTE_JURADO), instancias disciplinarias (ROLE_INSTRUCTOR_AVERIGUACION, ROLE_CONSULTORIA_JURIDICA, ROLE_CONSEJO_APELACIONES), jefaturas y roles académicos (ROLE_JEFE_AREA, ROLE_JEFE_DEPARTAMENTO, ROLE_COORD_PROYECTO_CARRERA, ROLE_UNIDAD_PUBLICACIONES, ROLE_PROFESOR_TUTOR, ROLE_PROFESOR_ORDINARIO, ROLE_PROFESOR_CONTRATADO, ROLE_AUXILIAR_ACADEMICO), presupuesto/RRHH transversales (ROLE_FORMULACION_PRESUPUESTO, ROLE_DIRECCION_PERSONAL), los 9 roles exclusivos de Fase 2 RSI/MDC (ROLE_PERSONAL_ADMINISTRATIVO, ROLE_PERSONAL_OBRERO, ROLE_SUPERVISOR_UNIDAD, ROLE_JEFE_SELECCION_CLASIF, ROLE_ANALISTA_PERSONAL, ROLE_PLANIFICACION_EVALUACION, ROLE_VICERRECTOR_ADMINISTRATIVO, ROLE_SECRETARIO, ROLE_SECRETARIA_ACTAS) e históricos (ROLE_HONORARIO, ROLE_JUBILADO); (3) requiere_doble_aprobacion = true obligatorio en roles críticos, validando que la aprobación recaiga sobre una fila pendiente no revocada (fecha_aprobacion IS NULL AND fecha_revocacion IS NULL) con id_acto_autorizacion válido correspondiente al rol asignado; y (4) bloqueo de asignación operativa de los 9 roles exclusivos de Fase 2 mientras SIGMA_MODULE_RSI_MDC_ENABLED=false. [REG-RPA-ART-064]$nota$;
COMMIT;
