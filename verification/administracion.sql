-- Ejecutar en una instalación limpia. Los identificadores son sintéticos y se revierten.
BEGIN;
DO $$
BEGIN
  IF (SELECT count(*) FROM sigma_sec.rol_sistema WHERE nullif(btrim(descripcion),'') IS NOT NULL)<>33
     OR NOT EXISTS (SELECT FROM sigma_sec.rol_sistema WHERE codigo='ROLE_ADMIN_SISTEMA'
       AND nombre='Administrador del sistema')
     OR (SELECT count(*) FROM sigma_sec.permiso_sistema WHERE descripcion IS NOT NULL)<>194
     OR (SELECT count(*) FROM sigma_sec.rol_permiso WHERE activo)<>179 THEN
    RAISE EXCEPTION 'El catálogo inicial pierde rótulos, descripciones o concesiones';
  END IF;
END;
$$;

DO $$
DECLARE
  personas uuid[]; administradores uuid[]; persona uuid; titular uuid; reemplazo uuid;
  acto uuid; sede uuid; division uuid; docente uuid; rector uuid; diferido uuid;
  asignacion uuid; suplencia uuid; critica uuid; sesion uuid; sesion2 uuid;
  cuentas text[]:=ARRAY['prueba.a','prueba.b'];
  factores text[]:=ARRAY[gen_random_uuid()::text,gen_random_uuid()::text];
BEGIN
  INSERT INTO sigma_core.division_territorial(nivel,codigo,nombre) VALUES ('ESTADO','TEST','Prueba')
    RETURNING id_division_territorial INTO division;
  INSERT INTO sigma_core.sede(id_division_territorial,codigo,nombre) VALUES(division,'TEST','Prueba')
    RETURNING id_sede INTO sede;
  INSERT INTO sigma_core.acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    SELECT id_instancia,'ACTA','TEST',current_date,'Ensayo' FROM sigma_core.instancia
    WHERE tipo='CONSEJO_UNIVERSITARIO' RETURNING id_acto_administrativo INTO acto;
  FOR i IN 1..4 LOOP
    INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES ('V','TEST'||i,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO persona;
    personas:=array_append(personas,persona);
    INSERT INTO sigma_core.persona_correo(id_persona,tipo,direccion_correo)
      VALUES(persona,'INSTITUCIONAL',format('ensayo%s@example.invalid',i));
  END LOOP;
  BEGIN
    PERFORM sigma_sec.fn_iniciar_administracion(acto,personas[1:1],cuentas[1:1],'prueba',factores[1:1]);
    RAISE EXCEPTION 'Arranque sin dos administradores';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  BEGIN
    PERFORM sigma_sec.fn_iniciar_administracion(acto,ARRAY[personas[1],personas[1]],cuentas,'prueba',factores);
    RAISE EXCEPTION 'Se duplicó el administrador';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;
  IF EXISTS (SELECT FROM sigma_sec.usuario) THEN RAISE EXCEPTION 'Arranque parcial'; END IF;
  administradores:=ARRAY(SELECT sigma_sec.fn_iniciar_administracion(acto,personas[1:2],cuentas,'prueba',factores));
  IF cardinality(administradores)<>2 THEN RAISE EXCEPTION 'Arranque incompleto'; END IF;
  BEGIN
    PERFORM sigma_sec.fn_iniciar_administracion(acto,personas[3:4],cuentas,'prueba',factores);
    RAISE EXCEPTION 'Se permitió repetir el arranque';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  SELECT id_rol_sistema INTO STRICT docente FROM sigma_sec.rol_sistema WHERE codigo='ROLE_PROFESOR_ORDINARIO';
  SELECT id_rol_sistema INTO STRICT rector FROM sigma_sec.rol_sistema WHERE codigo='ROLE_RECTOR';
  SELECT id_rol_sistema INTO STRICT diferido FROM sigma_sec.rol_sistema WHERE codigo='ROLE_SECRETARIO';
  SET LOCAL ROLE sigma_app;
  IF has_table_privilege(current_user,'sigma_sec.usuario','INSERT,UPDATE')
     OR has_table_privilege(current_user,'sigma_sec.usuario_rol','INSERT,UPDATE')
     OR has_function_privilege(current_user,
        'sigma_sec.fn_iniciar_administracion(uuid,uuid[],text[],text,text[])','EXECUTE') THEN
    RAISE EXCEPTION 'La aplicación obtuvo privilegios directos';
  END IF;
  FOR i IN 1..2 LOOP
    PERFORM sigma_sec.fn_crear_sesion(administradores[i],repeat(i::text,64)::char(64),
      clock_timestamp()+interval '10 minutes');
  END LOOP;
  PERFORM set_config('app.sesion_jti_hash','',true);
  BEGIN
    PERFORM sigma_sec.fn_alta_usuario(personas[3],'prueba.c','ensayo3@example.invalid','prueba');
    RAISE EXCEPTION 'Alta sin sesión';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('app.sesion_jti_hash',repeat('1',64),true);
  BEGIN
    PERFORM sigma_sec.fn_alta_usuario(personas[3],'prueba.c','ensayo4@example.invalid','prueba');
    RAISE EXCEPTION 'Se aceptó el correo de otra persona';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  titular:=sigma_sec.fn_alta_usuario(personas[3],'prueba.c','ensayo3@example.invalid','prueba');
  reemplazo:=sigma_sec.fn_alta_usuario(personas[4],'prueba.d','ensayo4@example.invalid','prueba');
  BEGIN
    PERFORM sigma_sec.fn_gestionar_usuario_rol(titular,docente,administradores[2]);
    RAISE EXCEPTION 'Emisor distinto del administrador autenticado';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM sigma_sec.fn_asignar_rol(administradores[1],docente,'Prueba');
    RAISE EXCEPTION 'Autoasignación';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM sigma_sec.fn_asignar_rol(titular,diferido,'Prueba');
    RAISE EXCEPTION 'Se activó el rol diferido';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM sigma_sec.fn_asignar_rol(titular,docente,'Prueba',sede=>sede,area=>gen_random_uuid());
    RAISE EXCEPTION 'Se aceptaron dos ámbitos';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  asignacion:=sigma_sec.fn_asignar_rol(titular,docente,'Prueba',sede=>sede);
  BEGIN
    PERFORM sigma_sec.fn_asignar_rol(reemplazo,docente,'Prueba',false,titular);
    RAISE EXCEPTION 'La suplencia amplió el ámbito';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  suplencia:=sigma_sec.fn_asignar_rol(reemplazo,docente,'Prueba',false,titular,sede);
  critica:=sigma_sec.fn_asignar_rol(titular,rector,'Prueba');
  IF NOT EXISTS (SELECT FROM sigma_sec.fn_asignaciones_usuario(titular) WHERE
       id_usuario_rol=critica AND requiere_doble_aprobacion AND NOT activo) THEN
    RAISE EXCEPTION 'Se concedió un rol crítico antes de la segunda firma';
  END IF;
  BEGIN
    PERFORM sigma_sec.fn_aprobar_rol(titular,critica,acto);
    RAISE EXCEPTION 'El emisor se autoaprobó';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('app.sesion_jti_hash',repeat('2',64),true);
  BEGIN
    PERFORM sigma_sec.fn_aprobar_rol(titular,critica,gen_random_uuid());
    RAISE EXCEPTION 'Se aceptó un acto ausente';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM sigma_sec.fn_aprobar_rol(titular,critica,acto);
  BEGIN
    PERFORM sigma_sec.fn_aprobar_rol(titular,critica,acto);
    RAISE EXCEPTION 'Se aprobó dos veces';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  sesion:=sigma_sec.fn_crear_sesion(titular,repeat('3',64)::char(64),clock_timestamp()+interval '10 minutes');
  sesion2:=sigma_sec.fn_crear_sesion(reemplazo,repeat('4',64)::char(64),clock_timestamp()+interval '10 minutes');
  BEGIN
    PERFORM sigma_sec.fn_revocar_sesion_usuario(reemplazo,sesion,'Prueba');
    RAISE EXCEPTION 'Se revocó una sesión ajena a la ruta';
  EXCEPTION WHEN no_data_found THEN NULL;
  END;
  PERFORM set_config('app.sesion_jti_hash',repeat('3',64),true);
  BEGIN
    PERFORM sigma_sec.fn_asignaciones_usuario(reemplazo);
    RAISE EXCEPTION 'La cuenta ordinaria leyó asignaciones administrativas';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('app.sesion_jti_hash',repeat('2',64),true);
  PERFORM sigma_sec.fn_revocar_sesion_usuario(titular,sesion,'Prueba');
  PERFORM sigma_sec.fn_revocar_rol(titular,asignacion,'Prueba');
  PERFORM sigma_sec.fn_crear_sesion(titular,repeat('5',64)::char(64),clock_timestamp()+interval '10 minutes');
  PERFORM sigma_sec.fn_estado_usuario(titular,'BLOQUEADA','Prueba');
  BEGIN
    PERFORM sigma_sec.fn_crear_sesion(titular,repeat('6',64)::char(64),clock_timestamp()+interval '10 minutes');
    RAISE EXCEPTION 'Sesión en cuenta bloqueada';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM sigma_sec.fn_estado_usuario(titular,'ACTIVA','Prueba');
  PERFORM set_config('app.sesion_jti_hash',repeat('5',64),true);
  IF (sigma_sec.fn_contexto_actual()).id_usuario IS NOT NULL THEN
    RAISE EXCEPTION 'La reactivación recuperó una sesión revocada';
  END IF;
  RESET ROLE;
  IF EXISTS (SELECT FROM sigma_sec.usuario_rol WHERE id_usuario_rol IN (suplencia,asignacion) AND activo)
      OR NOT EXISTS (SELECT FROM sigma_sec.usuario_rol WHERE id_usuario_rol=critica AND activo
         AND id_acto_autorizacion=acto AND id_usuario_aprobador=administradores[2])
      OR EXISTS (SELECT FROM sigma_sec.sesion_usuario WHERE id_sesion_usuario IN (sesion,sesion2)
                 AND revocada_en IS NULL) THEN RAISE EXCEPTION 'Revocación o aprobación inconsistente'; END IF;
  IF NOT sigma_audit.fn_verificar_mes((now() AT TIME ZONE 'UTC')::date)
      OR (SELECT count(*) FROM sigma_audit.auditoria_cambio WHERE tipo_actor='SISTEMA')<>4
      OR EXISTS (SELECT FROM sigma_audit.auditoria_cambio
        WHERE datos_nuevos ?| ARRAY['hash_credencial','mfa_secreto_cifrado','jti_hash']) THEN
    RAISE EXCEPTION 'Auditoría administrativa inconsistente';
  END IF;
END;
$$;
ROLLBACK;
