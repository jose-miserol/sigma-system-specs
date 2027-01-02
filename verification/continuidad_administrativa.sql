-- Instalación limpia de prueba. Todos los actos, personas y sesiones sintéticos se revierten.
BEGIN;
SET LOCAL search_path=sigma_core,sigma_sec,public;
DO $$
DECLARE
  personas uuid[]; cuentas uuid[]; persona uuid; factores text[]; acto uuid; actos uuid[];
  asignaciones uuid[]; admin uuid; profesor uuid; rector uuid; titular uuid; suplente uuid;
  docencia uuid; autoridad uuid; suplencia uuid; sesion uuid; i int;
BEGIN
  FOR i IN 1..4 LOOP
    INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
      SELECT id_instancia,'ACTA','CONT'||i,current_date+(i=4)::integer,'Ensayo' FROM instancia
      WHERE tipo::text=CASE WHEN i=3 THEN 'CONSEJO_ACADEMICO' ELSE 'CONSEJO_UNIVERSITARIO' END
      RETURNING id_acto_administrativo INTO STRICT acto;
    actos:=array_append(actos,acto);
  END LOOP;
  FOR i IN 1..5 LOOP
    INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES('V','CONT'||i,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO persona;
    INSERT INTO persona_correo(id_persona,tipo,direccion_correo)
      VALUES(persona,'INSTITUCIONAL',format('cont%s@example.invalid',i));
    personas:=array_append(personas,persona);
    factores:=array_append(factores,gen_random_uuid()::text);
  END LOOP;
  BEGIN
    PERFORM fn_iniciar_administracion(actos[1],personas[1:2],ARRAY['adm.a','adm.b'],'prueba',
      ARRAY[factores[1],E' \t ']);
    RAISE EXCEPTION 'Arranque sin segundo factor';
  EXCEPTION WHEN check_violation THEN NULL; END;
  cuentas:=ARRAY(SELECT fn_iniciar_administracion(actos[1],personas[1:3],
    ARRAY[' adm.a ','adm.b','adm.c'],' prueba ',factores[1:3]));
  SELECT id_rol_sistema INTO STRICT admin FROM rol_sistema WHERE codigo='ROLE_ADMIN_SISTEMA';
  SELECT id_rol_sistema INTO STRICT profesor FROM rol_sistema WHERE codigo='ROLE_PROFESOR_ORDINARIO';
  SELECT id_rol_sistema INTO STRICT rector FROM rol_sistema WHERE codigo='ROLE_RECTOR';
  FOR i IN 1..3 LOOP
    asignaciones:=array_append(asignaciones,(SELECT id_usuario_rol FROM usuario_rol WHERE id_usuario=cuentas[i]));
    sesion:=fn_crear_sesion(cuentas[i],repeat(i::text,64)::char(64),now()+interval '10 minutes');
  END LOOP;
  SET LOCAL ROLE sigma_app;
  IF has_function_privilege(current_user,'sigma_sec.fn_recuperar_administracion(uuid,uuid,text)','EXECUTE')
      OR has_function_privilege('sigma_agent','sigma_sec.fn_recuperar_administracion(uuid,uuid,text)','EXECUTE') THEN
    RAISE EXCEPTION 'La contingencia quedó expuesta';
  END IF;
  PERFORM set_config('app.sesion_jti_hash',repeat('1',64),true);
  BEGIN
    PERFORM fn_alta_usuario(personas[4],'prueba.d','cont4@example.invalid',E' \t');
    RAISE EXCEPTION 'Alta sin método de autenticación';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    PERFORM fn_alta_usuario(personas[4],'prueba.d','cont4@example.invalid','prueba',NULL,E'\t  ');
    RAISE EXCEPTION 'Segundo factor de solo espacios';
  EXCEPTION WHEN check_violation THEN NULL; END;
  suplente:=fn_alta_usuario(personas[4],' prueba.d ',' CONT4@example.invalid ',' prueba ',NULL,factores[4]);
  titular:=fn_alta_usuario(personas[5],'prueba.e','cont5@example.invalid','prueba');
  BEGIN
    PERFORM fn_estado_usuario(cuentas[1],'SUSPENDIDA','Prueba');
    RAISE EXCEPTION 'Autosuspensión';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN
    PERFORM fn_revocar_rol(cuentas[1],asignaciones[1],'Prueba');
    RAISE EXCEPTION 'Autorrevocación';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN
    PERFORM fn_revocar_rol(cuentas[3],asignaciones[3],NULL);
    RAISE EXCEPTION 'Revocación de rol sin motivo';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    PERFORM fn_revocar_sesion_usuario(cuentas[3],sesion,U&' \00A0\3000');
    RAISE EXCEPTION 'Revocación de sesión sin motivo';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    PERFORM fn_estado_usuario(cuentas[3],'BLOQUEADA',E'\n');
    RAISE EXCEPTION 'Bloqueo sin motivo';
  EXCEPTION WHEN check_violation THEN NULL; END;
  suplencia:=fn_asignar_rol(suplente,admin,'Prueba',false,cuentas[2]);
  docencia:=fn_asignar_rol(titular,profesor,'Prueba');
  autoridad:=fn_asignar_rol(titular,rector,'Prueba');
  PERFORM set_config('app.sesion_jti_hash',repeat('2',64),true);
  PERFORM fn_aprobar_rol(suplente,suplencia,actos[1]);
  PERFORM fn_aprobar_rol(titular,autoridad,actos[1]);
  PERFORM fn_crear_sesion(suplente,repeat('4',64)::char(64),now()+interval '10 minutes');
  PERFORM set_config('app.sesion_jti_hash',repeat('4',64),true);
  PERFORM fn_asignaciones_usuario(cuentas[2]);
  BEGIN
    PERFORM fn_estado_usuario(cuentas[2],'BLOQUEADA','Prueba');
    RAISE EXCEPTION 'Autobloqueo por suplencia';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN
    PERFORM fn_revocar_rol(cuentas[2],asignaciones[2],'Prueba');
    RAISE EXCEPTION 'Autorrevocación en cascada';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  PERFORM fn_crear_sesion(titular,repeat('5',64)::char(64),now()+interval '10 minutes');
  PERFORM set_config('app.sesion_jti_hash',repeat('5',64),true);
  PERFORM set_config('app.usuario_rol','',true);
  IF (fn_contexto_actual()).id_usuario IS NOT NULL THEN RAISE EXCEPTION 'Se eligió un rol ambiguo'; END IF;
  PERFORM set_config('app.usuario_rol',docencia::text,true);
  IF (fn_contexto_actual()).id_usuario_rol IS DISTINCT FROM docencia THEN RAISE EXCEPTION 'Sin docencia'; END IF;
  PERFORM set_config('app.usuario_rol',autoridad::text,true);
  IF (fn_contexto_actual()).id_usuario_rol IS DISTINCT FROM autoridad THEN RAISE EXCEPTION 'Sin autoridad'; END IF;
  PERFORM set_config('app.usuario_rol',asignaciones[1]::text,true);
  IF (fn_contexto_actual()).id_usuario IS NOT NULL THEN RAISE EXCEPTION 'Se aceptó un rol ajeno'; END IF;
  PERFORM set_config('app.usuario_rol','',true);
  PERFORM set_config('app.sesion_jti_hash',repeat('1',64),true);
  PERFORM fn_estado_usuario(cuentas[3],'SUSPENDIDA',' Prueba ');
  BEGIN
    PERFORM fn_estado_usuario(cuentas[2],'BLOQUEADA','Prueba');
    RAISE EXCEPTION 'El bloqueo dejó un único titular operativo';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN
    PERFORM fn_revocar_rol(cuentas[2],asignaciones[2],'Prueba');
    RAISE EXCEPTION 'La revocación dejó un único titular operativo';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  RESET ROLE;
  IF fn_titulares_administracion()<>2 OR NOT EXISTS (SELECT FROM usuario_rol WHERE id_usuario_rol=suplencia AND activo)
     OR NOT EXISTS (SELECT FROM usuario WHERE id_usuario=cuentas[1] AND nombre_usuario='adm.a' AND proveedor_identidad='prueba')
     OR NOT EXISTS (SELECT FROM usuario WHERE id_usuario=suplente AND nombre_usuario='prueba.d' AND proveedor_identidad='prueba') THEN
    RAISE EXCEPTION 'Inconsistencia tras la gestión ordinaria';
  END IF;
  SET LOCAL SESSION AUTHORIZATION sigma_migrator;
  BEGIN
    PERFORM fn_recuperar_administracion(cuentas[3],actos[2],'Prueba');
    RAISE EXCEPTION 'Se permitió la contingencia con dos titulares';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  RESET SESSION AUTHORIZATION;
  -- Indisponibilidad externa al circuito ordinario. La cuenta bloqueada aún tiene una sesión antigua.
  UPDATE usuario SET estado_cuenta='BLOQUEADA',activo=false WHERE id_usuario=cuentas[2];
  SET LOCAL ROLE sigma_app;
  BEGIN
    PERFORM fn_estado_usuario(cuentas[2],'ACTIVA','Prueba');
    RAISE EXCEPTION 'El único administrador eludió la contingencia';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  RESET ROLE;
  UPDATE usuario SET estado_cuenta='SUSPENDIDA',activo=false WHERE id_usuario=suplente;
  SET LOCAL SESSION AUTHORIZATION sigma_migrator;
  BEGIN
    PERFORM fn_recuperar_administracion(suplente,actos[2],'Prueba');
    RAISE EXCEPTION 'Se convirtió una suplencia en titularidad';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  FOREACH acto IN ARRAY ARRAY[gen_random_uuid(),actos[1],actos[3],actos[4]] LOOP
    BEGIN
      PERFORM fn_recuperar_administracion(cuentas[2],acto,'Prueba');
      RAISE EXCEPTION 'Se admitió un acto inexistente, de arranque, ajeno o futuro';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  END LOOP;
  PERFORM fn_recuperar_administracion(cuentas[2],actos[2],' Contingencia de prueba ');
  RESET SESSION AUTHORIZATION;
  IF fn_titulares_administracion()<>2
    OR EXISTS (SELECT FROM sesion_usuario WHERE id_usuario=cuentas[2] AND revocada_en IS NULL)
    OR NOT EXISTS (SELECT FROM sigma_audit.auditoria_cambio WHERE id_registro=cuentas[2]::text
       AND datos_nuevos->>'acto_contingencia'=actos[2]::text AND datos_nuevos->>'operador'='sigma_migrator'
       AND datos_nuevos->>'motivo'='Contingencia de prueba' AND datos_nuevos->>'sesiones_revocadas'='1')
    OR NOT sigma_audit.fn_verificar_mes((now() AT TIME ZONE 'UTC')::date) THEN
    RAISE EXCEPTION 'Recuperación o auditoría incompleta';
  END IF;
  UPDATE usuario SET bloqueado_hasta=now()+interval '1 hour' WHERE id_usuario=cuentas[2];
  SET LOCAL SESSION AUTHORIZATION sigma_migrator;
  BEGIN
    PERFORM fn_recuperar_administracion(cuentas[2],actos[2],'Prueba');
    RAISE EXCEPTION 'Se reutilizó el acto de contingencia';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  RESET SESSION AUTHORIZATION;
END;
$$;
ROLLBACK;
