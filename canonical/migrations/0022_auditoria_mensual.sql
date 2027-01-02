-- sigma-migration: id=0022_auditoria_mensual | class=TRANSACTIONAL | backward_compatible=false | loss_risk=LOW | recovery=canonical/migrations/0022_auditoria_mensual.sql
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL TIME ZONE 'UTC';
-- El archivo previo conserva sus valores originales. No se certifican retrospectivamente sus huellas.
CREATE SCHEMA sigma_resguardo AUTHORIZATION sigma_migrator;
REVOKE ALL ON SCHEMA sigma_resguardo FROM PUBLIC;
GRANT USAGE ON SCHEMA sigma_resguardo TO sigma_auditor_ro,sigma_backup;
LOCK TABLE sigma_audit.auditoria_cambio IN ACCESS EXCLUSIVE MODE;
ALTER TABLE sigma_audit.auditoria_cambio SET SCHEMA sigma_resguardo;
ALTER TABLE sigma_resguardo.auditoria_cambio RENAME TO auditoria_previa;
REVOKE ALL ON sigma_resguardo.auditoria_previa FROM PUBLIC,sigma_app,sigma_agent;
GRANT SELECT ON sigma_resguardo.auditoria_previa TO sigma_auditor_ro,sigma_backup;
CREATE TRIGGER archivo_cerrado BEFORE INSERT OR TRUNCATE ON sigma_resguardo.auditoria_previa
  FOR EACH STATEMENT EXECUTE FUNCTION sigma_audit.fn_auditoria_inmutable();

CREATE TABLE sigma_audit.auditoria_cambio (
  LIKE sigma_resguardo.auditoria_previa INCLUDING ALL,
  CONSTRAINT fk_auditoria_usuario FOREIGN KEY (id_usuario)
    REFERENCES sigma_sec.usuario ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE,
  CONSTRAINT fk_auditoria_ejecucion FOREIGN KEY (id_ejecucion_agente)
    REFERENCES sigma_sec.ejecucion_agente ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE
) PARTITION BY RANGE (fecha_operacion);
ALTER TABLE sigma_audit.auditoria_cambio ALTER COLUMN fecha_operacion SET DEFAULT clock_timestamp();
ALTER TABLE sigma_audit.auditoria_cambio OWNER TO sigma_migrator;
COMMENT ON TABLE sigma_audit.auditoria_cambio IS 'Registro inmutable por mes UTC. Evidencia global anterior en sigma_resguardo.auditoria_previa.';
GRANT SELECT ON sigma_audit.auditoria_cambio TO sigma_app,sigma_auditor_ro,sigma_backup;
GRANT INSERT (tipo_actor,id_usuario,id_ejecucion_agente,nombre_tabla,id_registro,
  operacion,datos_anteriores,datos_nuevos,direccion_ip) ON sigma_audit.auditoria_cambio TO sigma_app;

-- La fila de control garantiza un solo escritor por mes incluso al crear el primer eslabón.
CREATE TABLE sigma_resguardo.cabeza_auditoria (
  mes date PRIMARY KEY, ultimo char(64), cantidad bigint NOT NULL DEFAULT 0
);
ALTER TABLE sigma_resguardo.cabeza_auditoria OWNER TO sigma_migrator;
GRANT SELECT ON sigma_resguardo.cabeza_auditoria TO sigma_backup;

CREATE FUNCTION sigma_audit.fn_preparar_mes(p_fecha date) RETURNS void
LANGUAGE plpgsql STRICT SET search_path=pg_catalog,sigma_resguardo,pg_temp SET timezone='UTC' AS $$
DECLARE mes date:=date_trunc('month',p_fecha::timestamp)::date;
  nombre text:='auditoria_'||to_char(mes,'YYYY_MM');
BEGIN
  IF NOT isfinite(mes) THEN RAISE EXCEPTION 'Fecha del periodo inválida'; END IF;
  PERFORM pg_advisory_xact_lock(22101,mes-date '2000-01-01');
  IF to_regclass('sigma_resguardo.'||nombre) IS NULL THEN
    EXECUTE format('CREATE TABLE sigma_resguardo.%I PARTITION OF sigma_audit.auditoria_cambio
                    FOR VALUES FROM (%L) TO (%L)',nombre,mes,(mes+interval '1 month')::date);
    EXECUTE format('ALTER TABLE sigma_resguardo.%I OWNER TO sigma_migrator',nombre);
    EXECUTE format('CREATE UNIQUE INDEX ON sigma_resguardo.%I (prev_hash) NULLS NOT DISTINCT',nombre);
    EXECUTE format('CREATE UNIQUE INDEX ON sigma_resguardo.%I (row_hash)',nombre);
    EXECUTE format('GRANT SELECT ON sigma_resguardo.%I TO sigma_backup',nombre);
  END IF;
END;
$$;
ALTER FUNCTION sigma_audit.fn_preparar_mes(date) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_audit.fn_preparar_mes(date) FROM PUBLIC;

CREATE FUNCTION sigma_audit.fn_huella(p sigma_audit.auditoria_cambio)
RETURNS text LANGUAGE sql IMMUTABLE STRICT SET search_path=pg_catalog,pg_temp AS $$
  SELECT encode(sha256(convert_to(jsonb_build_array(
    'sigma-auditoria-v1',p.id_auditoria_cambio,p.tipo_actor,p.id_usuario,p.id_ejecucion_agente,
    p.nombre_tabla,p.id_registro,p.operacion,p.datos_anteriores,p.datos_nuevos,p.direccion_ip,
    p.prev_hash,extract(epoch FROM p.fecha_operacion))::text,'UTF8')),'hex')
$$;
ALTER FUNCTION sigma_audit.fn_huella(sigma_audit.auditoria_cambio) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_audit.fn_huella(sigma_audit.auditoria_cambio) FROM PUBLIC;

CREATE OR REPLACE FUNCTION sigma_audit.fn_auditoria_hash_chain()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
SET search_path=pg_catalog,sigma_audit,pg_temp SET timezone='UTC' AS $$
DECLARE periodo date:=date_trunc('month',NEW.fecha_operacion)::date;
  previa char(64); calculada text; fila sigma_audit.auditoria_cambio;
BEGIN
  IF jsonb_path_exists(NEW.datos_nuevos, '$.**.hash_credencial')
      OR jsonb_path_exists(NEW.datos_anteriores, '$.**.hash_credencial')
      OR jsonb_path_exists(NEW.datos_nuevos, '$.**.mfa_secreto_cifrado')
      OR jsonb_path_exists(NEW.datos_anteriores, '$.**.mfa_secreto_cifrado') THEN
    RAISE EXCEPTION 'El cambio contiene credenciales' USING ERRCODE='23514';
  END IF;
  INSERT INTO sigma_resguardo.cabeza_auditoria(mes) VALUES(periodo) ON CONFLICT DO NOTHING;
  SELECT ultimo INTO STRICT previa FROM sigma_resguardo.cabeza_auditoria WHERE mes=periodo FOR UPDATE;
  IF NEW.prev_hash IS NOT NULL AND NEW.prev_hash IS DISTINCT FROM previa THEN
    RAISE EXCEPTION 'Predecesor de auditoría incorrecto' USING ERRCODE='23514';
  END IF;
  NEW.prev_hash:=previa;
  fila:=NEW;
  calculada:=sigma_audit.fn_huella(fila);
  IF NEW.row_hash IS NOT NULL AND NEW.row_hash<>calculada THEN
    RAISE EXCEPTION 'Huella de auditoría incorrecta' USING ERRCODE='23514';
  END IF;
  NEW.row_hash:=calculada;
  UPDATE sigma_resguardo.cabeza_auditoria SET ultimo=calculada,cantidad=cantidad+1 WHERE mes=periodo;
  RETURN NEW;
END;
$$;
CREATE TRIGGER trg_auditoria_inmutable BEFORE UPDATE OR DELETE ON sigma_audit.auditoria_cambio
  FOR EACH ROW EXECUTE FUNCTION sigma_audit.fn_auditoria_inmutable();
CREATE TRIGGER bloquear_truncado BEFORE TRUNCATE ON sigma_audit.auditoria_cambio
  FOR EACH STATEMENT EXECUTE FUNCTION sigma_audit.fn_auditoria_inmutable();
CREATE TRIGGER trg_auditoria_hash_chain BEFORE INSERT ON sigma_audit.auditoria_cambio
  FOR EACH ROW EXECUTE FUNCTION sigma_audit.fn_auditoria_hash_chain();

CREATE FUNCTION sigma_audit.fn_verificar_mes(p_fecha date) RETURNS boolean
LANGUAGE sql STABLE STRICT SECURITY DEFINER
SET search_path=pg_catalog,sigma_audit,pg_temp SET timezone='UTC' AS $$
  WITH RECURSIVE periodo AS (SELECT date_trunc('month',p_fecha::timestamp)::date AS mes),
  control AS (SELECT c.* FROM sigma_resguardo.cabeza_auditoria c JOIN periodo USING(mes)),
  cadena AS (
    SELECT a.row_hash,a.prev_hash,1::bigint AS n
    FROM sigma_audit.auditoria_cambio a,control c
    WHERE a.fecha_operacion>=c.mes AND a.fecha_operacion<c.mes+interval '1 month'
      AND a.row_hash=c.ultimo AND a.row_hash=fn_huella(a)
    UNION ALL
    SELECT a.row_hash,a.prev_hash,x.n+1
    FROM cadena x JOIN sigma_audit.auditoria_cambio a ON a.row_hash=x.prev_hash CROSS JOIN control c
    WHERE a.fecha_operacion>=c.mes AND a.fecha_operacion<c.mes+interval '1 month'
      AND x.n<c.cantidad AND a.row_hash=fn_huella(a)
  )
  SELECT EXISTS (SELECT FROM cadena x,control c WHERE x.prev_hash IS NULL AND x.n=c.cantidad
    AND c.cantidad=(SELECT count(*) FROM sigma_audit.auditoria_cambio a
      WHERE a.fecha_operacion>=c.mes AND a.fecha_operacion<c.mes+interval '1 month'))
$$;
ALTER FUNCTION sigma_audit.fn_verificar_mes(date) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_audit.fn_verificar_mes(date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_audit.fn_verificar_mes(date) TO sigma_auditor_ro;

SELECT sigma_audit.fn_preparar_mes((current_date+make_interval(months=>n))::date)
FROM generate_series(0,12) n;
COMMIT;
