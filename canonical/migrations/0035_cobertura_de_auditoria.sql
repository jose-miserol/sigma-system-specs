-- sigma-migration: id=0035_cobertura_de_auditoria | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0035_cobertura_de_auditoria.sql
BEGIN;
SET LOCAL lock_timeout='5s';
-- La pertenencia al padre y el período deben coincidir. Una relación ajena con
-- el mismo nombre no acredita cobertura. La integridad de las filas se comprueba aparte.
CREATE FUNCTION sigma_audit.fn_cobertura_mensual(desde date)
RETURNS TABLE(mes date, preparada boolean)
LANGUAGE sql STABLE STRICT SET search_path=pg_catalog,pg_temp SET timezone='UTC'
SET datestyle='ISO, YMD' AS $$
  WITH meses AS (
    SELECT (date_trunc('month',desde::timestamp)+make_interval(months=>n))::date AS inicio
      FROM generate_series(0,12) n
  )
  SELECT inicio,EXISTS(
    SELECT FROM pg_class c JOIN pg_namespace ns ON ns.oid=c.relnamespace
      JOIN pg_inherits herencia ON herencia.inhrelid=c.oid
      WHERE ns.nspname='sigma_resguardo' AND c.relname='auditoria_'||to_char(inicio,'YYYY_MM')
        AND herencia.inhparent='sigma_audit.auditoria_cambio'::regclass AND NOT herencia.inhdetachpending
        AND c.relispartition AND pg_get_expr(c.relpartbound,c.oid)=
          format('FOR VALUES FROM (%L) TO (%L)',inicio::timestamptz,(inicio+interval '1 month')::timestamptz)
        AND has_table_privilege('sigma_backup',c.oid,'SELECT')
        AND NOT has_table_privilege('sigma_app',c.oid,'INSERT,UPDATE,DELETE,TRUNCATE')
        AND NOT has_table_privilege('sigma_agent',c.oid,'INSERT,UPDATE,DELETE,TRUNCATE')
  ) FROM meses ORDER BY inicio;
$$;
ALTER FUNCTION sigma_audit.fn_cobertura_mensual(date) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_audit.fn_cobertura_mensual(date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_audit.fn_cobertura_mensual(date) TO sigma_auditor_ro;

-- Ejecución preventiva por el propietario, nunca desde un disparador de inserción.
CREATE FUNCTION sigma_audit.fn_extender_cobertura(desde date) RETURNS void
LANGUAGE plpgsql STRICT SET search_path=pg_catalog,pg_temp SET timezone='UTC' AS $$
DECLARE pendiente date;
BEGIN
  IF NOT isfinite(desde) THEN RAISE EXCEPTION 'Fecha de cobertura inválida'; END IF;
  FOR pendiente IN SELECT mes FROM sigma_audit.fn_cobertura_mensual(desde)
                   WHERE NOT preparada ORDER BY mes LOOP
    PERFORM sigma_audit.fn_preparar_mes(pendiente);
  END LOOP;
  IF EXISTS (SELECT FROM sigma_audit.fn_cobertura_mensual(desde) WHERE NOT preparada) THEN
    RAISE EXCEPTION 'Verificar particiones, límites mensuales y privilegios de respaldo';
  END IF;
END;
$$;
ALTER FUNCTION sigma_audit.fn_extender_cobertura(date) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_audit.fn_extender_cobertura(date) FROM PUBLIC;
SET LOCAL timezone='UTC';
SELECT sigma_audit.fn_extender_cobertura(current_date);
COMMENT ON TABLE sigma_audit.evento_tramite IS $nota$Entidad de solo anexado vinculada al trámite. La clave incluye fecha_evento. La tabla actual no está particionada. Bitácora inmutable de estados con hash encadenado SHA-256 por expediente y atribución estricta HUMANO / AGENTE / SISTEMA. [OPERATIONAL_EXTENSION] [ADR-0003] El seguimiento de la demora conserva el estado del expediente. La intervención documenta el pronunciamiento sin denegación automática. [REG-RCO-ART-026] [REG-RPA-ART-041] [REG-RPA-ART-070] [REG-RPA-ART-201]$nota$;
COMMENT ON TABLE sigma_core.notificacion IS $nota$Entidad vinculada a la persona. La clave incluye fecha_envio. La tabla actual no está particionada. Los procesos excluidos y parcialmente excluidos NO generan alertas ni flujos de aprobación en SIGMA. [REG-RPA-ART-179] [REG-RPA-ART-192] [REG-RPA-ART-193]$nota$;
COMMENT ON TABLE sigma_audit.auditoria_cambio IS $nota$Bitácora de solo anexado con cadena SHA-256 por mes civil en UTC y particiones por fecha_operacion. La cobertura y la integridad se comprueban por separado. El registro conserva al actor y excluye hash_credencial y mfa_secreto_cifrado de OLD/NEW y soporta ACCESO_DENEGADO desde middleware. [OPERATIONAL_EXTENSION] [ADR-0003]$nota$;
COMMENT ON TABLE sigma_core.excedencia IS $nota$SUBTIPO parcialmente excluido (RPA Arts. 161-167 [2004: 160-166]). El trigger fn_enforce_excedencia_pasiva_limit valida tanto el tope de 6 años por designación en ALTO_CARGO_ADMINISTRACION_PUBLICA (RPA Art. 165 b) pág. 51) como el máximo acumulado de 12 años en excedencia pasiva (RPA Art. 167 pág. 51). Una solicitud pendiente no consume tiempo. Contrastar los aniversarios civiles y sustituir la previsión por el regreso real cuando conste. El umbral histórico de días sirve para derivar fracciones separadas a revisión, sin decidir la exclusión del profesor. [REG-RPA-ART-161] [REG-RPA-ART-162] [REG-RPA-ART-163] [REG-RPA-ART-164] [REG-RPA-ART-165] [REG-RPA-ART-166] [REG-RPA-ART-167]$nota$;
COMMIT;
