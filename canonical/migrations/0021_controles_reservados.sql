-- sigma-migration: id=0021_controles_reservados | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0021_controles_reservados.sql
BEGIN;
SET LOCAL lock_timeout = '5s';
-- Invariantes de las dos tablas reservadas. No se conceden accesos a la fase.
CREATE UNIQUE INDEX uq_plaza_sin_cese ON sigma_fase2.asignacion_cargo(id_plaza_rac)
  WHERE fecha_fin IS NULL;
CREATE FUNCTION sigma_fase2.fn_enforce_unica_asignacion_activa_plaza() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_fase2,pg_temp AS $$
BEGIN
  IF NEW.fecha_fin IS NULL AND EXISTS (
    SELECT FROM asignacion_cargo a WHERE a.id_plaza_rac=NEW.id_plaza_rac AND a.fecha_fin IS NULL
    AND a.id_asignacion_cargo IS DISTINCT FROM NEW.id_asignacion_cargo
  ) THEN
    RAISE EXCEPTION 'La plaza ya tiene ocupante activo' USING ERRCODE='23505';
  END IF;
  RETURN NEW;
END;
$$;
CREATE TRIGGER vigencia_plaza BEFORE INSERT OR UPDATE OF id_plaza_rac,fecha_fin
  ON sigma_fase2.asignacion_cargo FOR EACH ROW
  EXECUTE FUNCTION sigma_fase2.fn_enforce_unica_asignacion_activa_plaza();

CREATE FUNCTION sigma_fase2.fn_validate_puntaje_baremo_maximo() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_fase2,pg_temp AS $$
DECLARE maximo numeric;
BEGIN
  IF TG_TABLE_NAME='factor_baremo' THEN
    IF NOT EXISTS (SELECT FROM puntaje_baremo WHERE id_factor_baremo=OLD.id_factor_baremo
                   AND puntaje>NEW.puntaje_maximo) THEN RETURN NEW; END IF;
  ELSE
    SELECT puntaje_maximo INTO STRICT maximo FROM factor_baremo
      WHERE id_factor_baremo=NEW.id_factor_baremo FOR SHARE;
    IF NEW.puntaje<=maximo THEN RETURN NEW; END IF;
  END IF;
  RAISE EXCEPTION 'El puntaje supera el máximo del factor' USING ERRCODE='23514';
END;
$$;
CREATE TRIGGER maximo_baremo BEFORE INSERT OR UPDATE OF id_factor_baremo,puntaje
  ON sigma_fase2.puntaje_baremo FOR EACH ROW
  EXECUTE FUNCTION sigma_fase2.fn_validate_puntaje_baremo_maximo();
CREATE TRIGGER conservar_maximo BEFORE UPDATE OF puntaje_maximo
  ON sigma_fase2.factor_baremo FOR EACH ROW
  EXECUTE FUNCTION sigma_fase2.fn_validate_puntaje_baremo_maximo();
ALTER FUNCTION sigma_fase2.fn_enforce_unica_asignacion_activa_plaza() OWNER TO sigma_migrator;
ALTER FUNCTION sigma_fase2.fn_validate_puntaje_baremo_maximo() OWNER TO sigma_migrator;
REVOKE EXECUTE ON FUNCTION sigma_fase2.fn_enforce_unica_asignacion_activa_plaza(),
  sigma_fase2.fn_validate_puntaje_baremo_maximo() FROM PUBLIC;
COMMIT;
