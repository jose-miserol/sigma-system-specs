-- sigma-migration: id=0032_constancias_y_soportes | class=TRANSACTIONAL | backward_compatible=false | loss_risk=LOW | recovery=canonical/migrations/0032_constancias_y_soportes.sql
BEGIN;
SET LOCAL lock_timeout='5s';
-- Extiende las tablas sin reemplazar evidencia anterior ni fabricar firmas.
-- Si hay carteles duplicados o medidas activas sin respaldo, revisar las
-- constancias con el órgano competente antes de reintentar la transacción.
ALTER TABLE sigma_core.voto_jurado ADD COLUMN firma_digital_hash varchar(64);
COMMENT ON COLUMN sigma_core.voto_jurado.firma_digital_hash IS 'Huella de la firma individual enviada con el voto. Los votos históricos permanecen sin firma si no consta el dato.';
ALTER TABLE sigma_core.voto_jurado ADD CONSTRAINT ck_voto_firma_formato CHECK (
  firma_digital_hash is null or firma_digital_hash ~ '^[a-f0-9]{64}$');
ALTER TABLE sigma_core.tramite ADD CONSTRAINT ck_recaudos_solo_traslado CHECK (
  tipo_tramite = 'TRASLADO' or not recaudos_traslado_completos);
ALTER TABLE sigma_core.notificacion ADD CONSTRAINT ck_cartel_canal CHECK (
  numero_cartel is null or canal = 'CARTELERA');
CREATE UNIQUE INDEX uq_cartel_expediente ON sigma_core.notificacion (id_falta_disciplinaria, numero_cartel);
ALTER TABLE sigma_core.falta_disciplinaria ADD COLUMN origen_noticia varchar(30);
COMMENT ON COLUMN sigma_core.falta_disciplinaria.origen_noticia IS 'Procedencia documental de los hechos, distinta del auto de oficio del Rector.';
ALTER TABLE sigma_core.falta_disciplinaria ADD COLUMN referencia_noticia text;
COMMENT ON COLUMN sigma_core.falta_disciplinaria.referencia_noticia IS 'Referencia a la noticia o a la fuente de recepción original.';
ALTER TABLE sigma_core.falta_disciplinaria ADD COLUMN fecha_recepcion_solicitud date;
COMMENT ON COLUMN sigma_core.falta_disciplinaria.fecha_recepcion_solicitud IS 'Recepción de la solicitud motivada para el cómputo del artículo 179.';
ALTER TABLE sigma_core.falta_disciplinaria ADD COLUMN id_falta_leve_origen uuid;
COMMENT ON COLUMN sigma_core.falta_disciplinaria.id_falta_leve_origen IS 'Antecedente de la derivación tras oír al profesor según el artículo 178.';
ALTER TABLE sigma_core.falta_disciplinaria ADD COLUMN referencia_auto text;
COMMENT ON COLUMN sigma_core.falta_disciplinaria.referencia_auto IS 'Soporte del auto del Rector separado de la noticia inicial.';
ALTER TABLE sigma_core.falta_disciplinaria ADD COLUMN id_solicitud_separacion uuid;
COMMENT ON COLUMN sigma_core.falta_disciplinaria.id_solicitud_separacion IS 'Referencia de la solicitud del Rector que sustenta la medida.';
ALTER TABLE sigma_core.falta_disciplinaria ADD COLUMN id_acuerdo_separacion uuid;
COMMENT ON COLUMN sigma_core.falta_disciplinaria.id_acuerdo_separacion IS 'Referencia del acuerdo del Consejo Universitario sobre la separación.';
ALTER TABLE sigma_core.falta_disciplinaria ADD COLUMN separacion_cautelar_desde date;
COMMENT ON COLUMN sigma_core.falta_disciplinaria.separacion_cautelar_desde IS 'Fecha de inicio acreditada de la separación durante la investigación.';
ALTER TABLE sigma_core.falta_disciplinaria ADD COLUMN motivo_separacion text;
COMMENT ON COLUMN sigma_core.falta_disciplinaria.motivo_separacion IS 'Justificación del tiempo estrictamente necesario. Incluye el supuesto de auto de detención cuando proceda.';
ALTER TABLE sigma_core.falta_disciplinaria ADD CONSTRAINT ck_falta_origen CHECK (
  (origen_noticia is null and referencia_noticia is null and fecha_recepcion_solicitud is null and id_falta_leve_origen is null) or (origen_noticia is not null and origen_noticia in ('DE_OFICIO','DENUNCIA','SOLICITUD_MOTIVADA','DERIVACION_LEVE') and gravedad in ('GRAVE','MUY_GRAVE') and nullif(btrim(referencia_noticia),'') is not null and (origen_noticia = 'SOLICITUD_MOTIVADA') = (fecha_recepcion_solicitud is not null) and (origen_noticia = 'DERIVACION_LEVE') = (id_falta_leve_origen is not null) and id_falta_leve_origen is distinct from id_falta_disciplinaria));
ALTER TABLE sigma_core.falta_disciplinaria ADD CONSTRAINT ck_falta_auto CHECK (
  (referencia_auto is null and (origen_noticia is null or fecha_acuerdo_apertura is null)) or (nullif(btrim(referencia_auto),'') is not null and fecha_acuerdo_apertura is not null and fecha_acuerdo_apertura >= coalesce(fecha_recepcion_solicitud,fecha_conocimiento)));
ALTER TABLE sigma_core.falta_disciplinaria ADD CONSTRAINT ck_separacion_soporte CHECK (
  not separacion_cautelar_activa or (id_solicitud_separacion is not null and id_acuerdo_separacion is not null and nullif(btrim(motivo_separacion),'') is not null and nullif(btrim(funciones_reasignadas),'') is not null and separacion_cautelar_desde is not null and separacion_cautelar_hasta is not null));
ALTER TABLE sigma_core.falta_disciplinaria ADD CONSTRAINT ck_separacion_fechas CHECK (
  separacion_cautelar_hasta is null or separacion_cautelar_desde is null or separacion_cautelar_hasta >= separacion_cautelar_desde);
CREATE INDEX ix_falta_leve_origen ON sigma_core.falta_disciplinaria (id_falta_leve_origen);

ALTER TABLE sigma_core.falta_disciplinaria ADD CONSTRAINT fk_falta_leve_origen
  FOREIGN KEY (id_falta_leve_origen) REFERENCES sigma_core.falta_disciplinaria(id_falta_disciplinaria)
  ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE sigma_core.falta_disciplinaria ADD CONSTRAINT fk_acuerdo_separacion
  FOREIGN KEY (id_acuerdo_separacion) REFERENCES sigma_core.acto_administrativo(id_acto_administrativo)
  ON DELETE RESTRICT ON UPDATE RESTRICT;
CREATE INDEX ix_acuerdo_separacion ON sigma_core.falta_disciplinaria (id_acuerdo_separacion);

ALTER TABLE sigma_core.falta_disciplinaria ADD CONSTRAINT fk_solicitud_separacion
  FOREIGN KEY (id_solicitud_separacion) REFERENCES sigma_core.acto_administrativo(id_acto_administrativo)
  ON DELETE RESTRICT ON UPDATE RESTRICT;
CREATE INDEX ix_solicitud_separacion ON sigma_core.falta_disciplinaria (id_solicitud_separacion);

CREATE FUNCTION sigma_core.fn_validar_constancia() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='voto_jurado' THEN
    IF NEW.firma_digital_hash IS NULL THEN
      RAISE EXCEPTION 'Falta la huella de la firma del voto' USING ERRCODE='23514';
    END IF;
  ELSIF TG_TABLE_NAME='notificacion' THEN
    IF NEW.numero_cartel IS NOT NULL AND NEW.id_falta_disciplinaria IS NULL THEN
      -- Una eliminación referencial conserva la constancia original sin vínculo.
      IF TG_OP='INSERT' OR NEW.numero_cartel IS DISTINCT FROM OLD.numero_cartel OR
          EXISTS (SELECT FROM sigma_core.falta_disciplinaria WHERE id_falta_disciplinaria=OLD.id_falta_disciplinaria) THEN
        RAISE EXCEPTION 'Cada cartel nuevo requiere expediente' USING ERRCODE='23514';
      END IF;
    END IF;
  ELSIF TG_TABLE_NAME='acto_administrativo' THEN
    IF (NEW.tipo_acto,NEW.id_instancia,NEW.fecha_emision) IS DISTINCT FROM
       (OLD.tipo_acto,OLD.id_instancia,OLD.fecha_emision)
       AND EXISTS (SELECT FROM sigma_core.falta_disciplinaria WHERE
         OLD.id_acto_administrativo IN (id_acuerdo_separacion,id_solicitud_separacion)) THEN
      RAISE EXCEPTION 'Conservar el acto que sustenta la separación' USING ERRCODE='23514';
    END IF;
  ELSIF TG_TABLE_NAME='instancia' THEN
    IF NEW.tipo IS DISTINCT FROM OLD.tipo AND EXISTS (
       SELECT FROM sigma_core.falta_disciplinaria f JOIN sigma_core.acto_administrativo a
         ON a.id_acto_administrativo IN (f.id_acuerdo_separacion,f.id_solicitud_separacion)
         WHERE a.id_instancia=OLD.id_instancia) THEN
      RAISE EXCEPTION 'Conservar el órgano que sustenta la separación' USING ERRCODE='23514';
    END IF;
  ELSIF TG_TABLE_NAME='falta_disciplinaria' THEN
    IF NEW.id_solicitud_separacion IS NOT NULL THEN
      PERFORM FROM sigma_core.acto_administrativo a JOIN sigma_core.instancia i USING(id_instancia)
        WHERE a.id_acto_administrativo=NEW.id_solicitud_separacion
          AND a.tipo_acto='OFICIO' AND i.tipo='RECTORADO' FOR SHARE OF a,i;
      IF NOT FOUND THEN
        RAISE EXCEPTION 'Se requiere oficio del Rector' USING ERRCODE='23514';
      END IF;
    END IF;
    IF NEW.id_acuerdo_separacion IS NOT NULL THEN
      PERFORM FROM sigma_core.acto_administrativo a JOIN sigma_core.instancia i USING(id_instancia)
        JOIN sigma_core.acto_administrativo o ON o.id_acto_administrativo=NEW.id_solicitud_separacion
        WHERE a.id_acto_administrativo=NEW.id_acuerdo_separacion
          AND a.tipo_acto='ACUERDO' AND i.tipo='CONSEJO_UNIVERSITARIO'
          AND a.fecha_emision>=o.fecha_emision FOR SHARE OF a,i;
      IF NOT FOUND THEN
        RAISE EXCEPTION 'Se requiere acuerdo del Consejo Universitario y oficio previo' USING ERRCODE='23514';
      END IF;
    END IF;
    IF NEW.id_falta_leve_origen IS NOT NULL THEN
      PERFORM FROM sigma_core.falta_disciplinaria
        WHERE id_falta_disciplinaria=NEW.id_falta_leve_origen
          AND gravedad='LEVE' AND id_persona=NEW.id_persona FOR SHARE;
      IF NOT FOUND THEN
        RAISE EXCEPTION 'La derivación requiere un antecedente leve de la misma persona' USING ERRCODE='23514';
      END IF;
    END IF;
    IF TG_OP='UPDATE' AND (NEW.gravedad,NEW.id_persona) IS DISTINCT FROM (OLD.gravedad,OLD.id_persona)
        AND EXISTS (SELECT FROM sigma_core.falta_disciplinaria WHERE id_falta_leve_origen=OLD.id_falta_disciplinaria) THEN
      RAISE EXCEPTION 'Conservar el antecedente de la derivación' USING ERRCODE='23514';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_validar_constancia() OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_core.fn_validar_constancia() FROM PUBLIC;
CREATE TRIGGER firma_del_voto BEFORE INSERT ON sigma_core.voto_jurado
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_constancia();
CREATE TRIGGER expediente_del_cartel BEFORE INSERT OR UPDATE OF id_falta_disciplinaria,numero_cartel
  ON sigma_core.notificacion FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_constancia();
CREATE TRIGGER derivacion_de_falta_leve BEFORE INSERT OR UPDATE OF id_persona,gravedad,id_falta_leve_origen,
  id_solicitud_separacion,id_acuerdo_separacion,separacion_cautelar_activa
  ON sigma_core.falta_disciplinaria FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_constancia();
CREATE TRIGGER acto_de_separacion BEFORE UPDATE OF tipo_acto,id_instancia,fecha_emision
  ON sigma_core.acto_administrativo FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_constancia();
CREATE TRIGGER organo_de_separacion BEFORE UPDATE OF tipo
  ON sigma_core.instancia FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_constancia();
COMMIT;
