-- sigma-migration: id=0030_historia_jurado | class=TRANSACTIONAL | backward_compatible=false | loss_risk=LOW | recovery=canonical/migrations/0030_historia_jurado.sql
BEGIN;
SET LOCAL lock_timeout='5s';

-- El trabajo conserva su número de intento. La reposición identifica el acto
-- impugnado y abre otra versión solo de las actuaciones alcanzadas.
ALTER TABLE sigma_core.impugnacion_veredicto ADD COLUMN id_decision_instancia uuid;
ALTER TABLE sigma_core.impugnacion_veredicto ADD COLUMN estado_reposicion varchar(40);
ALTER TABLE sigma_core.impugnacion_veredicto ADD COLUMN alcance_reposicion varchar(10);
ALTER TABLE sigma_core.impugnacion_veredicto ADD COLUMN reposicion_aplicada_en timestamptz;
ALTER TABLE sigma_core.impugnacion_veredicto ADD CONSTRAINT fk_reposicion_decision
  FOREIGN KEY (id_decision_instancia) REFERENCES sigma_core.decision_instancia(id_decision_instancia)
  ON DELETE RESTRICT ON UPDATE RESTRICT;
CREATE UNIQUE INDEX uq_decision_reposicion ON sigma_core.impugnacion_veredicto(id_decision_instancia)
  WHERE id_decision_instancia IS NOT NULL;
ALTER TABLE sigma_core.impugnacion_veredicto ADD CONSTRAINT ck_alcance_reposicion CHECK (
  num_nonnulls(id_decision_instancia,estado_reposicion,alcance_reposicion,reposicion_aplicada_en)=0
  OR (decision IS NOT DISTINCT FROM 'CON_LUGAR' AND id_acto_resolutorio IS NOT NULL
    AND id_decision_instancia IS NOT NULL AND estado_reposicion IS NOT NULL
    AND alcance_reposicion IS NOT NULL AND alcance_reposicion IN ('DEFENSA','JURADO')));

ALTER TABLE sigma_core.jurado ADD COLUMN id_jurado_anterior uuid;
ALTER TABLE sigma_core.jurado ADD COLUMN id_veredicto_repuesto uuid;
ALTER TABLE sigma_core.jurado ADD COLUMN vigente boolean GENERATED ALWAYS AS (id_veredicto_repuesto IS NULL) STORED NOT NULL;
ALTER TABLE sigma_core.jurado ADD CONSTRAINT fk_jurado_anterior
  FOREIGN KEY (id_jurado_anterior) REFERENCES sigma_core.jurado(id_jurado)
  ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sigma_core.jurado ADD CONSTRAINT fk_jurado_reposicion
  FOREIGN KEY (id_veredicto_repuesto) REFERENCES sigma_core.impugnacion_veredicto(id_veredicto)
  ON DELETE RESTRICT ON UPDATE RESTRICT;
CREATE UNIQUE INDEX uq_jurado_anterior ON sigma_core.jurado(id_jurado_anterior) WHERE id_jurado_anterior IS NOT NULL;
CREATE UNIQUE INDEX uq_jurado_reposicion ON sigma_core.jurado(id_veredicto_repuesto) WHERE id_veredicto_repuesto IS NOT NULL;
CREATE UNIQUE INDEX uq_jurado_trabajo_version ON sigma_core.jurado(id_jurado,id_trabajo_merito);

-- La restricción original aporta la correspondencia inequívoca de las defensas.
-- Si falta un jurado, detener el cambio sin fabricar una designación.
ALTER TABLE sigma_core.defensa ADD COLUMN id_jurado uuid;
UPDATE sigma_core.defensa d SET id_jurado=j.id_jurado FROM sigma_core.jurado j
  WHERE d.id_trabajo_merito=j.id_trabajo_merito;
ALTER TABLE sigma_core.defensa ALTER COLUMN id_jurado SET NOT NULL;
ALTER TABLE sigma_core.defensa ADD COLUMN id_defensa_anterior uuid;
ALTER TABLE sigma_core.defensa ADD COLUMN id_veredicto_repuesto uuid;
ALTER TABLE sigma_core.defensa ADD COLUMN vigente boolean GENERATED ALWAYS AS (id_veredicto_repuesto IS NULL) STORED NOT NULL;
ALTER TABLE sigma_core.defensa ADD CONSTRAINT fk_defensa_jurado_version
  FOREIGN KEY (id_jurado,id_trabajo_merito) REFERENCES sigma_core.jurado(id_jurado,id_trabajo_merito)
  ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sigma_core.defensa ADD CONSTRAINT fk_defensa_anterior
  FOREIGN KEY (id_defensa_anterior) REFERENCES sigma_core.defensa(id_defensa)
  ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE sigma_core.defensa ADD CONSTRAINT fk_defensa_reposicion
  FOREIGN KEY (id_veredicto_repuesto) REFERENCES sigma_core.impugnacion_veredicto(id_veredicto)
  ON DELETE RESTRICT ON UPDATE RESTRICT;
CREATE UNIQUE INDEX uq_defensa_anterior ON sigma_core.defensa(id_defensa_anterior) WHERE id_defensa_anterior IS NOT NULL;
CREATE INDEX ix_defensa_jurado_version ON sigma_core.defensa(id_jurado,id_trabajo_merito);
CREATE INDEX ix_defensa_reposicion ON sigma_core.defensa(id_veredicto_repuesto) WHERE id_veredicto_repuesto IS NOT NULL;

-- Sustituir solo la unicidad global una vez instalada la de las versiones
-- vigentes. Se conservan la clave única del acta por defensa y las dos convocatorias.
CREATE UNIQUE INDEX uq_jurado_trabajo_vigente ON sigma_core.jurado(id_trabajo_merito) WHERE vigente;
CREATE UNIQUE INDEX uq_defensa_convocatoria_vigente ON sigma_core.defensa(id_trabajo_merito,numero_convocatoria) WHERE vigente;
ALTER TABLE sigma_core.jurado DROP CONSTRAINT jurado_id_trabajo_merito_key;
DROP INDEX sigma_core.uq_defensa_trabajo_convocatoria;

COMMENT ON COLUMN sigma_core.jurado.id_jurado_anterior IS 'Designación anterior del mismo trabajo cerrada por resolución estimatoria.';
COMMENT ON COLUMN sigma_core.jurado.id_veredicto_repuesto IS 'Recurso cuyo acto alcanza a esta designación.';
COMMENT ON COLUMN sigma_core.jurado.vigente IS 'Vigencia de la versión por trabajo, independiente del número de intento.';
COMMENT ON COLUMN sigma_core.defensa.id_jurado IS 'Jurado exacto de la convocatoria, también cuando se consulta el historial.';
COMMENT ON COLUMN sigma_core.defensa.id_defensa_anterior IS 'Versión anterior de esta convocatoria del mismo trabajo.';
COMMENT ON COLUMN sigma_core.defensa.id_veredicto_repuesto IS 'Recurso cuyo acto alcanza a esta convocatoria.';
COMMENT ON COLUMN sigma_core.defensa.vigente IS 'Vigencia de la versión por trabajo y número de convocatoria.';
COMMENT ON COLUMN sigma_core.impugnacion_veredicto.id_decision_instancia IS 'Decisión del expediente vinculada al acto y la intervención de reposición.';
COMMENT ON COLUMN sigma_core.impugnacion_veredicto.estado_reposicion IS 'Fase acreditada en la historia del intento y señalada en el acto.';
COMMENT ON COLUMN sigma_core.impugnacion_veredicto.alcance_reposicion IS 'DEFENSA repone la convocatoria recurrida. JURADO alcanza al panel y sus convocatorias.';
COMMENT ON COLUMN sigma_core.impugnacion_veredicto.reposicion_aplicada_en IS 'Instante del evento de retorno en la misma transacción.';

CREATE OR REPLACE FUNCTION sigma_core.fn_jurado_de_defensa(p_defensa uuid) RETURNS uuid
LANGUAGE sql STABLE SET search_path=pg_catalog,sigma_core,pg_temp AS $$
  SELECT id_jurado FROM defensa WHERE id_defensa=p_defensa
$$;

-- Las claves de versión y los cierres se calculan en la base. Ninguna edición
-- de un acto anterior equivale a una nueva designación o convocatoria.
CREATE FUNCTION sigma_core.fn_version_jurado_defensa() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
DECLARE anterior uuid; panel uuid;
BEGIN
  IF TG_OP<>'INSERT' THEN
    IF OLD.id_veredicto_repuesto IS NOT NULL OR (TG_OP='UPDATE' AND
        NEW.id_veredicto_repuesto IS NOT NULL AND current_user<>'sigma_migrator') THEN
      RAISE EXCEPTION 'Una versión histórica solo se consulta' USING ERRCODE='23514';
    END IF;
    IF TG_OP='DELETE' THEN
      IF (TG_TABLE_NAME='jurado' AND to_jsonb(OLD)->>'id_jurado_anterior' IS NOT NULL)
        OR (TG_TABLE_NAME='defensa' AND to_jsonb(OLD)->>'id_defensa_anterior' IS NOT NULL) THEN
        RAISE EXCEPTION 'No se puede borrar el sucesor de una reposición' USING ERRCODE='23514';
      END IF;
      RETURN OLD;
    END IF;
    IF TG_TABLE_NAME='defensa' THEN
      IF (OLD.id_defensa,OLD.id_jurado,OLD.id_trabajo_merito,OLD.numero_convocatoria,OLD.id_defensa_anterior)
          IS DISTINCT FROM (NEW.id_defensa,NEW.id_jurado,NEW.id_trabajo_merito,NEW.numero_convocatoria,NEW.id_defensa_anterior)
        OR (EXISTS (SELECT FROM veredicto WHERE id_defensa=OLD.id_defensa)
          AND to_jsonb(NEW)-ARRAY['id_veredicto_repuesto','vigente','updated_at']
              IS DISTINCT FROM to_jsonb(OLD)-ARRAY['id_veredicto_repuesto','vigente','updated_at']) THEN
        RAISE EXCEPTION 'La defensa y su jurado se conservan con el acta' USING ERRCODE='23514';
      END IF;
    ELSIF (OLD.id_jurado,OLD.id_trabajo_merito,OLD.id_jurado_anterior)
       IS DISTINCT FROM (NEW.id_jurado,NEW.id_trabajo_merito,NEW.id_jurado_anterior) THEN
      RAISE EXCEPTION 'La designación conserva su identidad y su trabajo' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
  END IF;
  IF NEW.id_veredicto_repuesto IS NOT NULL THEN
    RAISE EXCEPTION 'No se admite una versión nacida como histórica' USING ERRCODE='23514';
  END IF;
  IF TG_TABLE_NAME='jurado' THEN
    SELECT j.id_jurado INTO anterior FROM jurado j
      WHERE j.id_trabajo_merito=NEW.id_trabajo_merito AND NOT j.vigente
        AND NOT EXISTS (SELECT FROM jurado h WHERE h.id_jurado_anterior=j.id_jurado);
    IF NEW.id_jurado_anterior IS NOT NULL AND NEW.id_jurado_anterior IS DISTINCT FROM anterior THEN
      RAISE EXCEPTION 'La designación anterior no corresponde al trabajo' USING ERRCODE='23514';
    END IF;
    NEW.id_jurado_anterior:=anterior;
  ELSE
    SELECT id_jurado INTO panel FROM jurado WHERE id_trabajo_merito=NEW.id_trabajo_merito
      AND vigente FOR NO KEY UPDATE;
    IF panel IS NULL OR (NEW.id_jurado IS NOT NULL AND NEW.id_jurado<>panel) THEN
      RAISE EXCEPTION 'La convocatoria requiere el jurado vigente de su trabajo' USING ERRCODE='23514';
    END IF;
    SELECT d.id_defensa INTO anterior FROM defensa d WHERE d.id_trabajo_merito=NEW.id_trabajo_merito
      AND d.numero_convocatoria=NEW.numero_convocatoria AND NOT d.vigente
      AND NOT EXISTS (SELECT FROM defensa h WHERE h.id_defensa_anterior=d.id_defensa);
    IF NEW.id_defensa_anterior IS NOT NULL AND NEW.id_defensa_anterior IS DISTINCT FROM anterior THEN
      RAISE EXCEPTION 'La convocatoria anterior no corresponde al trabajo' USING ERRCODE='23514';
    END IF;
    NEW.id_jurado:=panel;
    NEW.id_defensa_anterior:=anterior;
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_version_jurado_defensa() OWNER TO sigma_migrator;
CREATE TRIGGER version_designacion BEFORE INSERT OR UPDATE OR DELETE ON sigma_core.jurado
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_version_jurado_defensa();
CREATE TRIGGER version_convocatoria BEFORE INSERT OR UPDATE OR DELETE ON sigma_core.defensa
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_version_jurado_defensa();


-- El acto consta en la decisión institucional. La respuesta humana identifica
-- el fallo y el alcance acreditado, sin deducirlos de un resultado académico.
CREATE FUNCTION sigma_core.fn_preparar_reposicion() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_core,sigma_sec,pg_temp AS $$
DECLARE
  ctx sigma_sec.contexto_sesion:=sigma_sec.fn_contexto_actual();
  expediente uuid; trabajo uuid; panel uuid; convocatoria uuid; intento smallint;
  emitido timestamptz; clase public.tipo_tramite; estado_actual text;
BEGIN
  -- DEC-05 exige acreditar por separado la recepción y la competencia para
  -- resolver. Activar la arista por sí sola no concede esa competencia.
  IF EXISTS (SELECT FROM veredicto v JOIN defensa d USING(id_defensa)
      JOIN jurado j USING(id_jurado) WHERE v.id_veredicto=NEW.id_veredicto AND j.regimen='OPOSICION_RCO') THEN
    RAISE EXCEPTION 'DEC-05 pendiente de competencia ratificada para INSC-T12' USING ERRCODE='42501';
  END IF;
  IF ctx.tipo_principal IS DISTINCT FROM 'HUMAN' OR ctx.rol_o_agente_activo IS DISTINCT FROM 'ROLE_CONSEJO_ACADEMICO'
     OR (SELECT count(DISTINCT p.codigo) FROM sigma_sec.usuario_rol r
        JOIN sigma_sec.rol_permiso g USING(id_rol_sistema)
        JOIN sigma_sec.permiso_sistema p USING(id_permiso_sistema)
        WHERE r.id_usuario_rol=ctx.id_usuario_rol AND g.activo
          AND p.codigo IN ('veredicto:resolver_impugnacion','hitl:responder_intervencion'))<>2 THEN
    RAISE EXCEPTION 'La reposición requiere al responsable de la resolución' USING ERRCODE='42501';
  END IF;
  SELECT w.id_tramite INTO expediente FROM veredicto v JOIN defensa d USING(id_defensa)
    JOIN trabajo_merito w USING(id_trabajo_merito) WHERE v.id_veredicto=NEW.id_veredicto;
  PERFORM pg_advisory_xact_lock(hashtextextended(expediente::text,25));
  SELECT t.tipo_tramite,w.id_trabajo_merito,w.numero_intento,d.id_jurado,d.id_defensa,v.created_at
    INTO clase,trabajo,intento,panel,convocatoria,emitido
    FROM veredicto v JOIN defensa d USING(id_defensa)
    JOIN jurado j ON j.id_jurado=d.id_jurado
    JOIN trabajo_merito w ON w.id_trabajo_merito=d.id_trabajo_merito
    JOIN tramite t ON t.id_tramite=w.id_tramite
    WHERE v.id_veredicto=NEW.id_veredicto AND v.resultado='RECHAZADO' AND d.vigente AND j.vigente
      AND t.id_tramite=expediente AND t.fecha_cierre IS NULL
      AND t.tipo_tramite='SOLICITUD_ASCENSO' AND j.regimen='ASCENSO_RPA'
      AND w.numero_intento=(SELECT max(numero_intento) FROM trabajo_merito WHERE id_tramite=expediente)
    FOR UPDATE OF d,j,v FOR SHARE OF w;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'El fallo no pertenece al intento vigente o al ámbito autorizado' USING ERRCODE='42501';
  END IF;
  SELECT estado::text INTO estado_actual FROM solicitud_ascenso WHERE id_tramite=expediente FOR UPDATE;
  IF estado_actual IS DISTINCT FROM 'EN_IMPUGNACION_VEREDICTO' OR NOT EXISTS (
      SELECT FROM transicion_estado_permitida p WHERE p.tipo_tramite=clase AND p.estado_origen=estado_actual
        AND p.estado_destino=NEW.estado_reposicion AND p.activa
        AND split_part(p.base_normativa,' ',1) ~ '^ASC-T16[A-G]?$' FOR SHARE) THEN
    RAISE EXCEPTION 'El destino de reposición no está habilitado para este expediente' USING ERRCODE='23514';
  END IF;
  IF NOT EXISTS (
    SELECT FROM decision_instancia b JOIN acto_administrativo a USING(id_acto_administrativo)
      JOIN solicitud_intervencion_humana i USING(id_intervencion_humana)
      JOIN sigma_sec.ejecucion_agente e USING(id_ejecucion_agente)
      WHERE b.id_decision_instancia=NEW.id_decision_instancia AND b.tipo_decision='DECISION_SOBRE_IMPUGNACION'
        AND b.id_tramite=expediente AND e.id_tramite=expediente AND a.id_acto_administrativo=NEW.id_acto_resolutorio
        AND i.estado='RESPONDIDA' AND i.id_usuario_emisor=ctx.id_usuario AND i.id_usuario_responsable=ctx.id_usuario
        AND NEW.fecha_decision BETWEEN NEW.fecha_presentacion AND current_date
        AND a.fecha_emision BETWEEN NEW.fecha_presentacion AND current_date
        AND EXISTS (SELECT FROM instancia org WHERE org.id_instancia=a.id_instancia
          AND org.tipo='CONSEJO_ACADEMICO')
        AND i.payload_respuesta @> jsonb_build_object('idVeredicto',NEW.id_veredicto,'decision','CON_LUGAR',
          'idActoAdministrativo',NEW.id_acto_resolutorio,'estadoReposicion',NEW.estado_reposicion,
          'alcanceReposicion',NEW.alcance_reposicion)
      FOR SHARE OF a,b,i,e) THEN
    RAISE EXCEPTION 'La resolución, la intervención y el fallo deben corresponder al mismo acto' USING ERRCODE='23514';
  END IF;
  IF NOT EXISTS (
    SELECT FROM sigma_audit.evento_tramite h WHERE h.id_tramite=expediente AND h.fecha_evento<=emitido
      AND NEW.estado_reposicion IN (h.estado_anterior,h.estado_nuevo)
      AND (h.detalle->>'idTrabajoMerito'=trabajo::text OR
        (h.detalle->>'idTrabajoMerito' IS NULL AND (h.detalle->>'numeroIntento'=intento::text OR
          (h.detalle->>'numeroIntento' IS NULL AND intento=1 AND h.estado_anterior IS NULL
           AND h.estado_nuevo='BORRADOR'))))) THEN
    RAISE EXCEPTION 'El intento carece de evidencia anterior del estado de reposición' USING ERRCODE='23514';
  END IF;
  UPDATE defensa SET id_veredicto_repuesto=NEW.id_veredicto
    WHERE id_jurado=panel AND vigente AND (id_defensa=convocatoria OR NEW.alcance_reposicion='JURADO');
  IF NEW.alcance_reposicion='JURADO' THEN
    UPDATE jurado SET id_veredicto_repuesto=NEW.id_veredicto WHERE id_jurado=panel AND vigente;
  END IF;
  RETURN NULL;
END;
$$;
ALTER FUNCTION sigma_core.fn_preparar_reposicion() OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_core.fn_preparar_reposicion() FROM PUBLIC;
CREATE TRIGGER preparar_reposicion AFTER UPDATE OF decision ON sigma_core.impugnacion_veredicto
  FOR EACH ROW WHEN (NEW.decision='CON_LUGAR') EXECUTE FUNCTION sigma_core.fn_preparar_reposicion();

-- El servicio completa el cambio de estado en la misma transacción. Si el
-- alcance requiere otra designación, puede consignarla antes de ese cambio.
CREATE FUNCTION sigma_core.fn_aplicar_reposicion() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_core,sigma_sec,pg_temp AS $$
DECLARE
  ctx sigma_sec.contexto_sesion:=sigma_sec.fn_contexto_actual(); recurso impugnacion_veredicto;
  expediente uuid:=NEW.id_tramite; trabajo uuid; intento smallint; anterior text; instante timestamptz;
  evento uuid:=gen_random_uuid(); nombre text; datos jsonb; huella text;
BEGIN
  IF OLD.estado::text<>'EN_IMPUGNACION_VEREDICTO' OR NEW.estado=OLD.estado
    OR NEW.estado::text IN ('ESPERANDO_NUEVO_TRABAJO','NEGADA','TRABAJO_RECHAZADO') THEN RETURN NULL; END IF;
  IF TG_TABLE_NAME='inscripcion_concurso' THEN
    RAISE EXCEPTION 'DEC-05 pendiente de competencia ratificada para INSC-T12' USING ERRCODE='42501';
  END IF;
  SELECT r.* INTO recurso FROM impugnacion_veredicto r JOIN veredicto v USING(id_veredicto)
    JOIN defensa d USING(id_defensa) JOIN trabajo_merito w USING(id_trabajo_merito)
    JOIN decision_instancia b ON b.id_decision_instancia=r.id_decision_instancia
    JOIN solicitud_intervencion_humana i ON i.id_intervencion_humana=b.id_intervencion_humana
    WHERE w.id_tramite=expediente AND d.id_veredicto_repuesto=r.id_veredicto AND r.decision='CON_LUGAR'
      AND r.estado_reposicion=NEW.estado::text AND r.reposicion_aplicada_en IS NULL
      AND i.id_usuario_emisor=ctx.id_usuario AND ctx.rol_o_agente_activo='ROLE_CONSEJO_ACADEMICO'
    FOR UPDATE OF r;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'El retorno exige la resolución pendiente del mismo intento y destino' USING ERRCODE='23514';
  END IF;
  SELECT w.id_trabajo_merito,w.numero_intento INTO STRICT trabajo,intento FROM veredicto v
    JOIN defensa d USING(id_defensa) JOIN trabajo_merito w USING(id_trabajo_merito)
    WHERE v.id_veredicto=recurso.id_veredicto
      AND w.numero_intento=(SELECT max(numero_intento) FROM trabajo_merito WHERE id_tramite=expediente);
  nombre:='ascenso.impugnacion_con_lugar';
  datos:=jsonb_build_object('idTrabajoMerito',trabajo,'numeroIntento',intento,'idVeredicto',recurso.id_veredicto,
    'idDecisionInstancia',recurso.id_decision_instancia,'idActoAdministrativo',recurso.id_acto_resolutorio,
    'alcanceReposicion',recurso.alcance_reposicion,'estadoReposicion',recurso.estado_reposicion);
  SELECT row_hash,fecha_evento INTO anterior,instante FROM sigma_audit.evento_tramite
    WHERE id_tramite=expediente ORDER BY fecha_evento DESC,id_evento_tramite DESC LIMIT 1;
  instante:=greatest(clock_timestamp(),instante+interval '1 microsecond');
  huella:=encode(sha256(convert_to(jsonb_build_array(anterior,expediente,evento,ctx.id_usuario,nombre,
    OLD.estado,NEW.estado,datos,extract(epoch FROM instante))::text,'UTF8')),'hex');
  INSERT INTO sigma_audit.evento_tramite(id_evento_tramite,id_tramite,tipo_actor,id_usuario,tipo_evento,
    estado_anterior,estado_nuevo,detalle,prev_hash,row_hash,fecha_evento)
  VALUES(evento,expediente,'HUMANO',ctx.id_usuario,nombre,OLD.estado::text,NEW.estado::text,datos,anterior,huella,instante);
  UPDATE impugnacion_veredicto SET reposicion_aplicada_en=instante WHERE id_veredicto=recurso.id_veredicto;
  RETURN NULL;
END;
$$;
ALTER FUNCTION sigma_core.fn_aplicar_reposicion() OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_core.fn_aplicar_reposicion() FROM PUBLIC;
CREATE TRIGGER aplicar_reposicion_asc AFTER UPDATE OF estado ON sigma_core.solicitud_ascenso
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_aplicar_reposicion();
CREATE TRIGGER aplicar_reposicion_insc AFTER UPDATE OF estado ON sigma_core.inscripcion_concurso
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_aplicar_reposicion();

CREATE FUNCTION sigma_core.fn_exigir_reposicion_completa() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
BEGIN
  IF NOT EXISTS (SELECT FROM impugnacion_veredicto WHERE id_veredicto=NEW.id_veredicto
      AND reposicion_aplicada_en IS NOT NULL) THEN
    RAISE EXCEPTION 'La resolución estimatoria y el retorno deben confirmarse juntos' USING ERRCODE='23514';
  END IF;
  RETURN NULL;
END;
$$;
ALTER FUNCTION sigma_core.fn_exigir_reposicion_completa() OWNER TO sigma_migrator;
CREATE CONSTRAINT TRIGGER exigir_reposicion_completa AFTER UPDATE OF decision ON sigma_core.impugnacion_veredicto
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW WHEN (NEW.decision='CON_LUGAR')
  EXECUTE FUNCTION sigma_core.fn_exigir_reposicion_completa();

CREATE FUNCTION sigma_core.fn_conservar_resolucion() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='impugnacion_veredicto' THEN
    IF TG_OP='UPDATE' AND current_user='sigma_migrator' AND OLD.reposicion_aplicada_en IS NULL
       AND NEW.reposicion_aplicada_en IS NOT NULL AND
       to_jsonb(NEW)-'reposicion_aplicada_en'=to_jsonb(OLD)-'reposicion_aplicada_en' THEN RETURN NEW; END IF;
    IF (TG_OP<>'INSERT' AND OLD.decision IS NOT NULL) OR (TG_OP='INSERT' AND NEW.decision='CON_LUGAR')
      OR (TG_OP<>'DELETE' AND NEW.reposicion_aplicada_en IS NOT NULL)
      OR (TG_OP='UPDATE' AND OLD.id_veredicto<>NEW.id_veredicto) THEN
      RAISE EXCEPTION 'Un recurso resuelto conserva el fallo, el acto y su aplicación' USING ERRCODE='23514';
    END IF;
  ELSIF EXISTS (
    SELECT FROM impugnacion_veredicto r JOIN decision_instancia b USING(id_decision_instancia)
      WHERE r.decision='CON_LUGAR' AND CASE TG_TABLE_NAME
        WHEN 'decision_instancia' THEN b.id_decision_instancia=(to_jsonb(OLD)->>'id_decision_instancia')::uuid
        WHEN 'acto_administrativo' THEN b.id_acto_administrativo=(to_jsonb(OLD)->>'id_acto_administrativo')::uuid
        WHEN 'solicitud_intervencion_humana' THEN b.id_intervencion_humana=(to_jsonb(OLD)->>'id_intervencion_humana')::uuid
      END) THEN
    RAISE EXCEPTION 'La evidencia de la reposición se conserva' USING ERRCODE='23514';
  END IF;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_conservar_resolucion() OWNER TO sigma_migrator;
CREATE TRIGGER conservar_recurso BEFORE INSERT OR UPDATE OR DELETE ON sigma_core.impugnacion_veredicto
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_conservar_resolucion();
CREATE TRIGGER conservar_decision BEFORE UPDATE OR DELETE ON sigma_core.decision_instancia
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_conservar_resolucion();
CREATE TRIGGER conservar_acto BEFORE UPDATE OR DELETE ON sigma_core.acto_administrativo
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_conservar_resolucion();
CREATE TRIGGER conservar_respuesta BEFORE UPDATE OR DELETE ON sigma_core.solicitud_intervencion_humana
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_conservar_resolucion();


-- Citas y depósitos de 0014, designación de 0016 y vencimientos de 0025.

CREATE OR REPLACE FUNCTION sigma_core.fn_validate_veredicto_oposicion_citas()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, sigma_core, public, pg_temp
AS $$
DECLARE
  v_es_oposicion boolean;
BEGIN
  IF TG_OP='INSERT' AND NOT EXISTS (
    SELECT FROM sigma_core.defensa d JOIN sigma_core.jurado j USING(id_jurado)
      WHERE d.id_defensa=NEW.id_defensa AND d.vigente AND j.vigente
        AND NOT EXISTS (SELECT FROM sigma_core.defensa anterior JOIN sigma_core.veredicto fallo USING(id_defensa)
          WHERE anterior.id_trabajo_merito=d.id_trabajo_merito AND anterior.vigente)
  ) THEN
    RAISE EXCEPTION 'La versión de la defensa o del jurado no admite otro fallo vigente' USING ERRCODE='23514';
  END IF;
  SELECT (
    EXISTS (
      SELECT 1
      FROM sigma_core.defensa d
      JOIN sigma_core.jurado j ON j.id_jurado = d.id_jurado
      WHERE d.id_defensa = NEW.id_defensa
        AND j.regimen = 'OPOSICION_RCO'
    )
    OR EXISTS (
      SELECT 1
      FROM sigma_core.defensa d
      JOIN sigma_core.trabajo_merito tm ON tm.id_trabajo_merito = d.id_trabajo_merito
      JOIN sigma_core.tramite t ON t.id_tramite = tm.id_tramite
      WHERE d.id_defensa = NEW.id_defensa
        AND (
          t.tipo_tramite = 'INSCRIPCION_CONCURSO'
          OR EXISTS (
            SELECT 1
            FROM sigma_core.inscripcion_concurso ic
            WHERE ic.id_tramite = tm.id_tramite
          )
        )
    )
  ) INTO v_es_oposicion;

  IF v_es_oposicion THEN
    IF NULLIF(btrim(COALESCE(NEW.razonamiento, '')), '') IS NULL
       OR NULLIF(btrim(COALESCE(NEW.articulos_normativos_citados, '')), '') IS NULL THEN
      RAISE EXCEPTION 'RCO Art. 22 / ICO Norma 22: el veredicto en oposición (APROBADO o RECHAZADO) exige razonamiento y artículos normativos citados';
    END IF;
  ELSIF NEW.resultado = 'RECHAZADO'
        AND NULLIF(btrim(COALESCE(NEW.razonamiento, '')), '') IS NULL THEN
    RAISE EXCEPTION 'RPA Art. 67: el veredicto de rechazo en ascenso exige razonamiento no vacío';
  END IF;

  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_core.fn_prevent_mutacion_defensa_o_jurado_con_veredicto()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, sigma_core, public, pg_temp
AS $$
BEGIN
  IF TG_TABLE_NAME = 'defensa' THEN
    IF OLD.id_trabajo_merito IS DISTINCT FROM NEW.id_trabajo_merito
       AND EXISTS (
         SELECT 1 FROM sigma_core.veredicto v WHERE v.id_defensa = OLD.id_defensa
       ) THEN
      RAISE EXCEPTION 'RPA Art. 66 / RCO Art. 23: no se puede reasignar defensa.id_trabajo_merito tras emitir un veredicto';
    END IF;
  ELSIF TG_TABLE_NAME = 'jurado' THEN
    IF (OLD.id_trabajo_merito IS DISTINCT FROM NEW.id_trabajo_merito
        OR OLD.regimen IS DISTINCT FROM NEW.regimen)
       AND EXISTS (
         SELECT 1
         FROM sigma_core.defensa d
         JOIN sigma_core.veredicto v ON v.id_defensa = d.id_defensa
         WHERE d.id_jurado = OLD.id_jurado
       ) THEN
      RAISE EXCEPTION 'RPA Art. 66 / RCO Art. 23: no se puede alterar jurado.id_trabajo_merito ni jurado.regimen tras emitir un veredicto';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_core.fn_validate_deposito_ejemplares()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, sigma_core, public, pg_temp
AS $$
DECLARE
  v_es_oposicion boolean;
BEGIN
  SELECT (
    EXISTS (
      SELECT 1
      FROM sigma_core.jurado j
      WHERE j.id_trabajo_merito = NEW.id_trabajo_merito AND j.vigente
        AND j.regimen = 'OPOSICION_RCO'
    )
    OR EXISTS (
      SELECT 1
      FROM sigma_core.trabajo_merito tm
      JOIN sigma_core.tramite t ON t.id_tramite = tm.id_tramite
      WHERE tm.id_trabajo_merito = NEW.id_trabajo_merito
        AND (
          t.tipo_tramite = 'INSCRIPCION_CONCURSO'
          OR EXISTS (
            SELECT 1
            FROM sigma_core.inscripcion_concurso ic
            WHERE ic.id_tramite = tm.id_tramite
          )
        )
    )
  ) INTO v_es_oposicion;

  IF v_es_oposicion AND NEW.ejemplares_impresos < 3 THEN
    RAISE EXCEPTION 'RCO Art. 16 / ICO Norma 16: el depósito de oposición exige al menos 3 ejemplares impresos';
  END IF;

  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_core.fn_validar_designacion() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog,sigma_core,pg_temp AS $$
DECLARE
  ascenso boolean := TG_TABLE_NAME = 'solicitud_ascenso';
  j uuid; tutor uuid; objetivo smallint; aspirante uuid;
  principales int; cad int; terna int; suplente int; suplencia_cad int; nato int; presidentes int; invalidos int;
BEGIN
  IF NOT ascenso THEN
    IF NEW.id_categoria_ubicacion IS NOT NULL AND NOT EXISTS
      (SELECT FROM categoria_escalafon WHERE id_categoria_escalafon = NEW.id_categoria_ubicacion
       AND codigo IN ('INSTRUCTOR','ASISTENTE')) THEN
      RAISE EXCEPTION 'DEC-23: ubicación no habilitada para ingreso';
    END IF;
    IF NEW.id_categoria_ubicacion IS NOT NULL AND EXISTS (
      SELECT FROM academico_especial a JOIN categoria_escalafon c
        ON c.id_categoria_escalafon=NEW.id_categoria_ubicacion
      WHERE a.id_persona=NEW.id_academico_especial AND a.tipo_especial='AUXILIAR_ACADEMICO'
        AND c.codigo<>'INSTRUCTOR') THEN RAISE EXCEPTION 'RPA 81: máximo Instructor para auxiliares'; END IF;
    IF NEW.estado::text IN ('UBICADA_POR_COMISION','INGRESO_SANCIONADO')
       AND NEW.id_categoria_ubicacion IS NULL THEN RAISE EXCEPTION 'Falta categoría'; END IF;
  END IF;
  IF NEW.estado::text <> 'JURADO_DESIGNADO' OR
     (TG_OP='UPDATE' AND OLD.estado = NEW.estado) THEN RETURN NEW; END IF;
  IF ascenso THEN
    SELECT c.orden INTO STRICT objetivo FROM regla_ascenso r
      JOIN categoria_escalafon c ON c.id_categoria_escalafon=r.id_categoria_destino
      WHERE r.id_regla_ascenso=NEW.id_regla_ascenso;
    aspirante:=NEW.id_academico_ordinario;
  ELSE
    SELECT c.orden INTO STRICT objetivo FROM concurso_oposicion o JOIN categoria_escalafon c
      ON c.id_categoria_escalafon=o.id_categoria_convocada
      OR (o.id_categoria_convocada IS NULL AND c.codigo='INSTRUCTOR')
      WHERE o.id_tramite=NEW.id_tramite_concurso;
    aspirante:=NEW.id_academico_especial;
  END IF;
  SELECT b.id_jurado,t.id_persona_tutor INTO STRICT j,tutor
    FROM trabajo_merito w JOIN jurado b USING(id_trabajo_merito)
    LEFT JOIN tutoria_academica t ON t.id_tutoria_academica=w.id_tutoria_academica
      AND t.id_persona_tutorado=aspirante
    WHERE b.vigente AND w.id_tramite=NEW.id_tramite AND (b.regimen='ASCENSO_RPA')=ascenso
      AND w.numero_intento=(SELECT max(numero_intento) FROM trabajo_merito WHERE id_tramite=NEW.id_tramite);
  SELECT count(*) FILTER (WHERE tipo='PRINCIPAL'),
    count(*) FILTER (WHERE tipo='PRINCIPAL' AND origen_designacion='CA_DESDE_PROPUESTA_CAD'),
    count(*) FILTER (WHERE tipo='PRINCIPAL' AND origen_designacion='CA_DESDE_TERNA_ASPIRANTE'),
    count(*) FILTER (WHERE tipo='SUPLENTE' AND origen_designacion='CA_DESDE_TERNA_ASPIRANTE'),
    count(*) FILTER (WHERE tipo='SUPLENTE' AND origen_designacion='CA_DESDE_PROPUESTA_CAD'),
    count(*) FILTER (WHERE tipo='PRINCIPAL' AND origen_designacion='TUTOR_NATO_OPOSICION'
                     AND m.id_persona=tutor),
    count(*) FILTER (WHERE es_presidente AND tipo='PRINCIPAL'),
    count(*) FILTER (WHERE c.orden<objetivo OR m.id_persona=aspirante
      OR (tipo='SUPLENTE' AND (es_presidente OR origen_designacion='TUTOR_NATO_OPOSICION')))
    INTO principales,cad,terna,suplente,suplencia_cad,nato,presidentes,invalidos
    FROM miembro_jurado m JOIN categoria_escalafon c USING(id_categoria_escalafon)
    WHERE m.id_jurado=j AND m.estado IN ('DESIGNADO','ACEPTADO');
  IF principales<>3 OR cad<>2 OR invalidos<>0
    OR (ascenso AND (terna<>1 OR suplente<>1 OR suplencia_cad=0 OR presidentes<>1))
    OR (NOT ascenso AND (nato<>1 OR presidentes>1)) THEN
    RAISE EXCEPTION 'Composición o categoría de jurado inválida';
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_aplicar_vencimiento() RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,sigma_core,pg_temp
SET timezone='America/Caracas' AS $$
DECLARE
  e ejecucion_agente:=fn_ejecucion_actual(); arista transicion_estado_permitida;
  expediente uuid:=e.id_tramite; plazo plazo_tramite; clave text:=e.entrada->>'transicionSolicitada';
  intento int; fallo uuid; vencimiento date; previa text; huella text; evento text;
  fecha_evento_nueva timestamptz; evento_id uuid:=gen_random_uuid();
BEGIN
  IF (fn_contexto_actual()).tipo_principal IS DISTINCT FROM 'WORKER'
     OR NOT EXISTS (SELECT FROM agente WHERE id_agente=e.id_agente AND tipo='ORQUESTADOR')
     OR clave IS NULL OR clave NOT IN ('ASC-T14','ASC-T15','CONV-T10','INSC-T11B')
     OR NOT EXISTS (SELECT FROM tramite WHERE id_tramite=expediente AND fecha_cierre IS NULL) THEN
    RAISE EXCEPTION 'La ejecución no puede aplicar esta transición' USING ERRCODE='42501';
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(expediente::text,25));
  SELECT * INTO arista FROM transicion_estado_permitida
    WHERE split_part(base_normativa,' ',1)=clave AND activa AND NOT requiere_intervencion_humana FOR SHARE;
  IF NOT FOUND OR clave='INSC-T11B' THEN
    RAISE EXCEPTION 'Transición inactiva o sujeta a ratificación de DEC-05' USING ERRCODE='42501';
  END IF;
  SELECT p.* INTO STRICT plazo FROM plazo_tramite p JOIN regla_plazo r USING(id_regla_plazo)
    JOIN ejecucion_agente g ON g.id_ejecucion_agente=p.id_ejecucion_agente
    JOIN agente a ON a.id_agente=g.id_agente
    WHERE p.id_tramite=expediente AND p.id_plazo_tramite=(e.entrada->>'idPlazoTramite')::uuid
      AND r.activa AND r.tipo_tramite=arista.tipo_tramite
      AND r.codigo=CASE WHEN clave='CONV-T10' THEN 'PLAZO_ICO_APERTURA'
                        ELSE 'PLAZO_RPA_ART_67_IMPUGNACION_3DH' END
      AND p.estado='VENCIDO' AND p.fecha_vencimiento<current_date AND p.fecha_cumplimiento IS NULL
      AND g.id_tramite=expediente AND a.tipo='GESTOR_DE_PLAZOS' AND g.estado='COMPLETADA'
      AND g.entrada->>'idPlazoTramite'=p.id_plazo_tramite::text
      AND g.salida @> jsonb_build_object('vencido',true,'idPlazoTramite',p.id_plazo_tramite,
                                         'fechaVencimiento',p.fecha_vencimiento)
    FOR UPDATE OF p;
  IF clave='CONV-T10' THEN
    UPDATE concurso_oposicion SET estado=arista.estado_destino::public.estado_concurso_oposicion,
      updated_at=clock_timestamp() WHERE id_tramite=expediente AND estado='PUBLICADO'
      AND estado::text=arista.estado_origen AND fecha_fin_inscripcion=plazo.fecha_vencimiento;
    evento:='concurso.inscripciones_cerradas';
  ELSE
    SELECT w.numero_intento,v.id_veredicto,v.fecha_acta INTO STRICT intento,fallo,vencimiento
      FROM trabajo_merito w JOIN defensa d USING(id_trabajo_merito) JOIN veredicto v USING(id_defensa)
      WHERE d.vigente AND w.id_tramite=expediente AND v.resultado='RECHAZADO'
        AND w.numero_intento=(SELECT max(numero_intento) FROM trabajo_merito WHERE id_tramite=expediente)
      ORDER BY d.fecha_hora_realizacion DESC NULLS LAST LIMIT 1 FOR UPDATE OF v;
    IF plazo.fecha_vencimiento<vencimiento
       OR EXISTS (SELECT FROM impugnacion_veredicto WHERE id_veredicto=fallo)
       OR (clave='ASC-T14' AND intento<>1) OR (clave='ASC-T15' AND (intento<>2 OR NOT EXISTS (
          SELECT FROM trabajo_merito anterior JOIN defensa da USING(id_trabajo_merito)
          JOIN veredicto va USING(id_defensa)
          LEFT JOIN impugnacion_veredicto recurso USING(id_veredicto)
          WHERE da.vigente AND anterior.id_tramite=expediente AND anterior.numero_intento=1
            AND va.resultado='RECHAZADO' AND va.fecha_acta<=vencimiento
            AND (recurso.id_veredicto IS NULL OR recurso.decision='SIN_LUGAR')
       ))) THEN
      RAISE EXCEPTION 'El intento, el acta o la impugnación impiden la transición' USING ERRCODE='23514';
    END IF;
    evento:=CASE WHEN intento=1 THEN 'ascenso.habilitado_reintento' ELSE 'ascenso.negado_segundo_rechazo' END;
    UPDATE solicitud_ascenso SET estado=arista.estado_destino::public.estado_solicitud_ascenso,
      updated_at=clock_timestamp() WHERE id_tramite=expediente AND estado='RECHAZADA_POR_JURADO'
      AND estado::text=arista.estado_origen;
  END IF;
  IF NOT FOUND THEN RAISE EXCEPTION 'El estado o la fecha cambiaron' USING ERRCODE='23514'; END IF;
  -- Cada efecto declarado deja su evento. La alerta no impone una sanción.
  FOR k IN 1..(CASE WHEN clave='ASC-T15' THEN 2 ELSE 1 END) LOOP
  IF k=2 THEN
    evento:='ascenso.rechazos_pendientes_revision_disciplinaria';
    evento_id:=gen_random_uuid();
  END IF;
  SELECT row_hash INTO previa FROM sigma_audit.evento_tramite WHERE id_tramite=expediente
    ORDER BY fecha_evento DESC,id_evento_tramite DESC LIMIT 1;
  fecha_evento_nueva:=greatest(clock_timestamp(),fecha_evento_nueva+interval '1 microsecond');
  huella:=encode(sha256(convert_to(jsonb_build_array(previa,expediente,evento_id,e.id_ejecucion_agente,
    evento,arista.estado_origen,arista.estado_destino,plazo.id_plazo_tramite,extract(epoch FROM fecha_evento_nueva))::text,
    'UTF8')),'hex');
  INSERT INTO sigma_audit.evento_tramite(id_evento_tramite,id_tramite,tipo_actor,id_ejecucion_agente,
    tipo_evento,estado_anterior,estado_nuevo,detalle,prev_hash,row_hash,fecha_evento)
  VALUES(evento_id,expediente,'AGENTE',e.id_ejecucion_agente,evento,arista.estado_origen,
    arista.estado_destino,jsonb_build_object('idPlazoTramite',plazo.id_plazo_tramite),previa,huella,fecha_evento_nueva);
  END LOOP;
  PERFORM fn_finalizar_ejecucion(e.id_ejecucion_agente,'COMPLETADA',
    jsonb_build_object('transicion',clave,'idEventoTramite',evento_id,'estado',arista.estado_destino));
  RETURN arista.estado_destino;
END;
$$;

-- El ámbito de 0029 no se hereda por haber integrado una designación anterior.

CREATE OR REPLACE FUNCTION sigma_sec.fn_alcance_tramite(expediente uuid, solicitante uuid,
  clase public.tipo_tramite, escritura boolean) RETURNS boolean
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path=pg_catalog,sigma_core,sigma_sec,pg_temp AS $$
DECLARE ctx sigma_sec.contexto_sesion:=sigma_sec.fn_contexto_actual();
  rol text:=ctx.rol_o_agente_activo; persona uuid; area uuid; fase text; permisos text[];
BEGIN
  IF ctx.tipo_principal IS DISTINCT FROM 'HUMAN' OR clase='SOLICITUD_PERSONAL_ADMINISTRATIVO'
     OR coalesce(nullif(current_setting('role',true),'none'),session_user)<>'sigma_app' THEN
    RETURN false;
  END IF;
  SELECT u.id_persona,array_agg(p.codigo) INTO persona,permisos
    FROM sigma_sec.usuario u JOIN sigma_sec.usuario_rol r USING(id_usuario)
    JOIN sigma_sec.rol_permiso g USING(id_rol_sistema)
    JOIN sigma_sec.permiso_sistema p USING(id_permiso_sistema)
    WHERE r.id_usuario_rol=ctx.id_usuario_rol AND u.id_usuario=ctx.id_usuario AND g.activo
    GROUP BY u.id_persona;
  IF NOT FOUND THEN RETURN false; END IF;
  -- El área del expediente prima sobre la adscripción actual del solicitante.
  IF clase='SOLICITUD_ASCENSO' THEN
    SELECT id_area_conocimiento,estado::text INTO area,fase FROM sigma_core.solicitud_ascenso
      WHERE id_tramite=expediente;
  ELSIF clase='APERTURA_CONCURSO_OPOSICION' THEN
    SELECT id_area_conocimiento,estado::text INTO area,fase FROM sigma_core.concurso_oposicion
      WHERE id_tramite=expediente;
  ELSIF clase='INSCRIPCION_CONCURSO' THEN
    SELECT c.id_area_conocimiento,i.estado::text INTO area,fase FROM sigma_core.inscripcion_concurso i
      JOIN sigma_core.concurso_oposicion c ON c.id_tramite=i.id_tramite_concurso
      WHERE i.id_tramite=expediente;
  END IF;
  IF ctx.ambito_tipo<>'GLOBAL' AND NOT EXISTS (
      SELECT FROM sigma_core.area_conocimiento a JOIN sigma_core.departamento_academico d
        USING(id_departamento_academico)
      WHERE (a.id_area_conocimiento=area OR (area IS NULL AND EXISTS (
        SELECT FROM sigma_core.adscripcion_departamento ad
        WHERE ad.id_area_conocimiento=a.id_area_conocimiento AND ad.id_persona=solicitante
          AND current_date BETWEEN ad.fecha_inicio AND coalesce(ad.fecha_fin,'infinity'::date))))
        AND CASE ctx.ambito_tipo WHEN 'AREA' THEN a.id_area_conocimiento=ctx.ambito_id
          WHEN 'DEPARTAMENTO' THEN d.id_departamento_academico=ctx.ambito_id
          WHEN 'SEDE' THEN d.id_sede=ctx.ambito_id ELSE false END) THEN
    RETURN false;
  END IF;

  IF rol IN ('ROLE_HONORARIO','ROLE_JUBILADO') THEN
    RETURN NOT escritura AND solicitante=persona AND 'expediente:consultar_historico'=ANY(permisos);
  ELSIF rol IN ('ROLE_PROFESOR_ORDINARIO','ROLE_PROFESOR_CONTRATADO','ROLE_AUXILIAR_ACADEMICO') THEN
    IF clase='EXPEDIENTE_DISCIPLINARIO' THEN
      RETURN NOT escritura AND 'disciplina:recibir_aviso_previo'=ANY(permisos) AND EXISTS (
        SELECT FROM sigma_core.falta_disciplinaria WHERE id_tramite=expediente AND id_persona=persona);
    END IF;
    RETURN solicitante=persona AND CASE clase
      WHEN 'SOLICITUD_ASCENSO' THEN 'ascenso:iniciar_solicitud'=ANY(permisos)
      WHEN 'TRASLADO' THEN 'escalafon:solicitar_traslado'=ANY(permisos)
      -- La petición de apertura del contratado no crea una convocatoria.
      WHEN 'INSCRIPCION_CONCURSO' THEN permisos && ARRAY['oposicion:inscribirse','oposicion:postular_auxiliar']
      ELSE false END;
  ELSIF rol IN ('ROLE_JURADO','ROLE_PRESIDENTE_JURADO','ROLE_PROFESOR_TUTOR') THEN
    RETURN NOT escritura AND EXISTS (
      SELECT FROM sigma_core.trabajo_merito t JOIN sigma_core.jurado j USING(id_trabajo_merito)
      JOIN sigma_core.miembro_jurado m USING(id_jurado)
      WHERE j.vigente AND t.id_tramite=expediente
        AND t.numero_intento=(SELECT max(t2.numero_intento) FROM sigma_core.trabajo_merito t2 WHERE t2.id_tramite=expediente)
        AND m.id_persona=persona AND m.estado IN ('DESIGNADO','ACEPTADO')
        AND ((clase='SOLICITUD_ASCENSO' AND j.regimen='ASCENSO_RPA')
          OR (clase='INSCRIPCION_CONCURSO' AND j.regimen='OPOSICION_RCO'))
        AND CASE WHEN rol='ROLE_PROFESOR_TUTOR' THEN
          'oposicion:integrar_jurado_nato'=ANY(permisos) AND j.regimen='OPOSICION_RCO'
          AND m.tipo='PRINCIPAL' AND m.origen_designacion='TUTOR_NATO_OPOSICION'
          AND EXISTS (SELECT FROM sigma_core.tutoria_academica a
            WHERE a.id_tutoria_academica=t.id_tutoria_academica AND a.id_persona_tutor=persona
              AND a.id_persona_tutorado=solicitante AND a.fecha_designacion<=current_date
              AND (a.fecha_fin IS NULL OR a.fecha_fin>=current_date))
        ELSE 'jurado:acceder_trabajo'=ANY(permisos)
          AND (rol<>'ROLE_PRESIDENTE_JURADO' OR m.es_presidente) END);
  ELSIF rol IN ('ROLE_JEFE_AREA','ROLE_JEFE_DEPARTAMENTO','ROLE_CAD') THEN
    IF (rol='ROLE_JEFE_AREA' AND ctx.ambito_tipo<>'AREA')
       OR (rol<>'ROLE_JEFE_AREA' AND ctx.ambito_tipo<>'DEPARTAMENTO') THEN RETURN false; END IF;
    RETURN CASE clase
      WHEN 'SOLICITUD_ASCENSO' THEN permisos && ARRAY['ascenso:recibir_jefatura_area',
        'ascenso:recibir_trabajo','ascenso:emitir_acuerdo']
      WHEN 'APERTURA_CONCURSO_OPOSICION' THEN permisos && ARRAY['oposicion:proponer_apertura',
        'oposicion:autorizar_apertura']
      WHEN 'INSCRIPCION_CONCURSO' THEN permisos && ARRAY['oposicion:recibir_inscripciones',
        'oposicion:recibir_acta_deposito','oposicion:elaborar_cronograma']
      WHEN 'EXPEDIENTE_DISCIPLINARIO' THEN 'disciplina:reportar_falta_leve'=ANY(permisos)
        AND EXISTS (SELECT FROM sigma_core.falta_disciplinaria WHERE id_tramite=expediente AND gravedad='LEVE')
      ELSE false END;
  END IF;

  -- La señal nominativa acredita la remisión del expediente. La respuesta
  -- sigue sujeta a la función que comprueba la competencia y el acto.
  IF NOT escritura AND 'hitl:responder_intervencion'=ANY(permisos) AND EXISTS (
    SELECT FROM sigma_core.solicitud_intervencion_humana i
      JOIN sigma_sec.ejecucion_agente e USING(id_ejecucion_agente)
      WHERE e.id_tramite=expediente AND i.id_usuario_responsable=ctx.id_usuario AND i.estado='PENDIENTE'
        AND (i.nombre_senal NOT IN ('demora_deposito_ascenso','demora_mejoras_oposicion')
             OR rol='ROLE_CONSEJO_UNIVERSITARIO')) THEN RETURN true; END IF;
  RETURN CASE rol
    WHEN 'ROLE_UNIDAD_PUBLICACIONES' THEN 'ascenso:recibir_deposito_upp'=ANY(permisos) AND clase='SOLICITUD_ASCENSO'
      AND fase IN ('APROBADA_POR_JURADO','DEPOSITADA_PUBLICACIONES')
    WHEN 'ROLE_CONSEJO_ACADEMICO' THEN fase IN ('EN_CONSEJO_ACADEMICO','EN_IMPUGNACION_VEREDICTO')
    WHEN 'ROLE_CONSEJO_UNIVERSITARIO' THEN fase IN ('EN_CONSEJO_UNIVERSITARIO','UBICADA_POR_COMISION')
    WHEN 'ROLE_VICERRECTOR_ACADEMICO' THEN clase='SOLICITUD_ASCENSO'
      OR fase IN ('EN_CONSEJO_ACADEMICO','EN_CONSEJO_UNIVERSITARIO','TRABAJO_DEPOSITADO','UBICADA_POR_COMISION')
    WHEN 'ROLE_COMISION_CLASIFICADORA' THEN clase='TRASLADO'
      OR fase IN ('TRABAJO_DEPOSITADO','UBICADA_POR_COMISION')
    WHEN 'ROLE_RECTOR' THEN clase='EXPEDIENTE_DISCIPLINARIO' OR fase IN ('ASCENSO_SANCIONADO','INGRESO_SANCIONADO')
    WHEN 'ROLE_FORMULACION_PRESUPUESTO' THEN NOT escritura AND 'presupuesto:certificar_oposicion'=ANY(permisos)
      AND clase='APERTURA_CONCURSO_OPOSICION'
      AND fase='AVALADO_CONSEJO_DEPARTAMENTAL'
    ELSE false END;
END;
$$;

COMMIT;
