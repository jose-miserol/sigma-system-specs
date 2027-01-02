-- sigma-migration: id=0027_integridad_jurados | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0027_integridad_jurados.sql
BEGIN;
SET LOCAL lock_timeout='5s';

-- Los controles de 0014 conservan sus diagnósticos. Los índices arbitran las
-- escrituras simultáneas aunque las transacciones aún no se vean entre sí.
CREATE UNIQUE INDEX uq_presidencia_jurado_activa ON sigma_core.miembro_jurado(id_jurado)
  WHERE es_presidente AND estado IN ('DESIGNADO','ACEPTADO');
ALTER TABLE sigma_core.trabajo_merito ADD CONSTRAINT ex_huella_entre_tramites
  EXCLUDE USING gist (hash_sha256 WITH =,id_tramite WITH <>);

-- La defensa identifica el jurado del acta, incluso al consultar el historial.
CREATE FUNCTION sigma_core.fn_jurado_de_defensa(p_defensa uuid) RETURNS uuid
LANGUAGE sql STABLE SET search_path=pg_catalog,sigma_core,pg_temp AS $$
  SELECT (SELECT j.id_jurado FROM defensa d JOIN jurado j USING(id_trabajo_merito)
           WHERE d.id_defensa=p_defensa)
$$;
ALTER FUNCTION sigma_core.fn_jurado_de_defensa(uuid) OWNER TO sigma_migrator;

-- El control diferido de 0014 se ejecuta también al confirmar la transacción.
-- La clave de voto_jurado impide contar dos veces al mismo integrante.
CREATE OR REPLACE FUNCTION sigma_core.fn_check_veredicto_mayoria_votos(p_id_veredicto uuid)
RETURNS void LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
DECLARE
  fallo public.resultado_veredicto;
  regimen_acta public.regimen_jurado;
  jurado_acta uuid;
  efectivos integer; total integer; validos integer; cad integer; terna integer; nato integer;
  a_favor integer;
BEGIN
  SELECT v.resultado,j.regimen,j.id_jurado INTO fallo,regimen_acta,jurado_acta
    FROM veredicto v LEFT JOIN jurado j ON j.id_jurado=fn_jurado_de_defensa(v.id_defensa)
    WHERE v.id_veredicto=p_id_veredicto;
  IF NOT FOUND THEN RETURN; END IF;

  SELECT count(*) INTO efectivos FROM miembro_jurado
    WHERE id_jurado=jurado_acta AND tipo='PRINCIPAL' AND estado IN ('DESIGNADO','ACEPTADO');
  SELECT count(*),
    count(*) FILTER (WHERE m.id_jurado=jurado_acta AND m.tipo='PRINCIPAL'
                     AND m.estado IN ('DESIGNADO','ACEPTADO')),
    count(*) FILTER (WHERE m.origen_designacion='CA_DESDE_PROPUESTA_CAD'),
    count(*) FILTER (WHERE m.origen_designacion='CA_DESDE_TERNA_ASPIRANTE'),
    count(*) FILTER (WHERE m.origen_designacion='TUTOR_NATO_OPOSICION'),
    count(*) FILTER (WHERE v.sentido='APROBAR')
    INTO total,validos,cad,terna,nato,a_favor
    FROM voto_jurado v JOIN miembro_jurado m USING(id_miembro_jurado)
    WHERE v.id_veredicto=p_id_veredicto;
  IF efectivos<>3 OR total<>3 OR validos<>3 OR cad<>2
     OR (regimen_acta='ASCENSO_RPA' AND terna<>1)
     OR (regimen_acta='OPOSICION_RCO' AND nato<>1) THEN
    RAISE EXCEPTION 'El veredicto % requiere los tres principales efectivos de su jurado',p_id_veredicto
      USING ERRCODE='23514';
  END IF;
  IF (fallo='APROBADO') IS DISTINCT FROM (a_favor>=2) THEN
    RAISE EXCEPTION 'El resultado del veredicto % debe coincidir con la mayoría',p_id_veredicto
      USING ERRCODE='23514';
  END IF;
END;
$$;

-- El disparador diferido corre con la identidad de quien consigna el acta.
GRANT EXECUTE ON FUNCTION sigma_core.fn_jurado_de_defensa(uuid),
  sigma_core.fn_check_veredicto_mayoria_votos(uuid) TO sigma_app;

-- El cambio de versión física de la fila común serializa también instantáneas
-- repetibles sin modificar la fecha de negocio. La emisión y la composición
-- compiten por la misma fila de jurado, incluso para un cuarto integrante.
CREATE FUNCTION sigma_core.fn_conservar_composicion() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
DECLARE j uuid;
BEGIN
  IF TG_TABLE_NAME='veredicto' THEN
    UPDATE defensa SET updated_at=updated_at WHERE id_defensa=NEW.id_defensa;
    UPDATE jurado SET updated_at=updated_at WHERE id_jurado=fn_jurado_de_defensa(NEW.id_defensa);
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Falta el jurado de la defensa' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
  END IF;
  FOR j IN SELECT DISTINCT id FROM unnest(ARRAY[OLD.id_jurado,NEW.id_jurado]) AS ids(id)
             WHERE id IS NOT NULL ORDER BY id LOOP
    IF TG_TABLE_NAME<>'jurado' THEN
      UPDATE jurado SET updated_at=updated_at WHERE id_jurado=j;
    END IF;
    IF EXISTS (SELECT FROM miembro_jurado m JOIN voto_jurado v USING(id_miembro_jurado)
               WHERE m.id_jurado=j) THEN
      RAISE EXCEPTION 'La composición de un jurado que ya votó es histórica' USING ERRCODE='23514';
    END IF;
  END LOOP;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_conservar_composicion() OWNER TO sigma_migrator;
CREATE TRIGGER reservar_jurado_acta BEFORE INSERT ON sigma_core.veredicto
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_conservar_composicion();
CREATE TRIGGER preservar_designacion BEFORE UPDATE OF id_jurado,id_acto_designacion,es_ratificacion
  ON sigma_core.jurado FOR EACH ROW WHEN (
    (OLD.id_jurado,OLD.id_acto_designacion,OLD.es_ratificacion) IS DISTINCT FROM
    (NEW.id_jurado,NEW.id_acto_designacion,NEW.es_ratificacion))
  EXECUTE FUNCTION sigma_core.fn_conservar_composicion();
CREATE TRIGGER preservar_composicion BEFORE INSERT OR UPDATE OF id_miembro_jurado,id_jurado,
  id_persona,id_categoria_escalafon,id_institucion_procedencia,tipo,origen_designacion,
  es_presidente,estado,id_miembro_sustituido,id_acto_reasignacion_presidencia
  OR DELETE ON sigma_core.miembro_jurado FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_conservar_composicion();

-- Se puede anexar la copia, registrar la entrega o completar el escrito de un
-- voto salvado. El contenido firmado y los anexos ya consignados se conservan.
CREATE FUNCTION sigma_core.fn_conservar_acta_y_voto() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
DECLARE campos text[]:=ARRAY['updated_at']; campo text;
BEGIN
  IF TG_OP='DELETE' THEN
    RAISE EXCEPTION 'No se puede borrar un acta o voto emitido' USING ERRCODE='23514';
  END IF;
  FOREACH campo IN ARRAY (CASE WHEN TG_TABLE_NAME='veredicto'
      THEN ARRAY['uri_acta','fecha_consignacion_instancia_superior']
      ELSE ARRAY['razonamiento_voto_salvado','fecha_consignacion_voto_salvado'] END) LOOP
    IF to_jsonb(OLD)->>campo IS NULL THEN campos:=array_append(campos,campo); END IF;
  END LOOP;
  IF to_jsonb(NEW)-campos IS DISTINCT FROM to_jsonb(OLD)-campos THEN
    RAISE EXCEPTION 'El contenido del acta o voto emitido se conserva' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_conservar_acta_y_voto() OWNER TO sigma_migrator;
CREATE TRIGGER preservar_acta BEFORE UPDATE OR DELETE ON sigma_core.veredicto
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_conservar_acta_y_voto();
CREATE TRIGGER preservar_voto BEFORE UPDATE OR DELETE ON sigma_core.voto_jurado
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_conservar_acta_y_voto();

-- Serializar antes de trg_enforce_excedencia_pasiva_limit y antes del control
-- AFTER de 0014. Se mantiene su cómputo de años y sus criterios de inclusión.
CREATE FUNCTION sigma_core.fn_serializar_excedencia() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
DECLARE titular uuid;
BEGIN
  IF TG_TABLE_NAME='excedencia' THEN
    SELECT id_persona INTO STRICT titular FROM situacion_administrativa
      WHERE id_situacion_administrativa=NEW.id_situacion_administrativa FOR NO KEY UPDATE;
  ELSE
    titular:=NEW.id_persona;
  END IF;
  UPDATE personal_academico SET updated_at=updated_at WHERE id_persona=titular;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Falta el titular de la excedencia' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_serializar_excedencia() OWNER TO sigma_migrator;
CREATE TRIGGER serializar_excedencia BEFORE INSERT OR UPDATE ON sigma_core.excedencia
  FOR EACH ROW WHEN (NEW.tipo='PASIVA') EXECUTE FUNCTION sigma_core.fn_serializar_excedencia();
CREATE TRIGGER serializar_situacion BEFORE UPDATE OF id_persona,fecha_inicio,fecha_fin_prevista,fecha_fin_real
  ON sigma_core.situacion_administrativa FOR EACH ROW WHEN (OLD.tipo='EXCEDENCIA' OR NEW.tipo='EXCEDENCIA')
  EXECUTE FUNCTION sigma_core.fn_serializar_excedencia();

-- Si un acta anterior es incompatible, detener el despliegue sin reescribir votos.
DO $$
BEGIN
  PERFORM sigma_core.fn_check_veredicto_mayoria_votos(id_veredicto) FROM sigma_core.veredicto;
END;
$$;
COMMIT;
