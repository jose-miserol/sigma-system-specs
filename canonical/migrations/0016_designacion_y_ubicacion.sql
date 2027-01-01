-- sigma-migration: id=0016_designacion_y_ubicacion | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0016_designacion_y_ubicacion.sql
BEGIN;
SET LOCAL lock_timeout = '5s';
-- RPA 58 exige suplencia directa sin fijar su número. No imponer por analogía la presidencia en oposición (DEC-15/18).
CREATE FUNCTION sigma_core.fn_validar_designacion() RETURNS trigger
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
    WHERE w.id_tramite=NEW.id_tramite AND (b.regimen='ASCENSO_RPA')=ascenso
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
ALTER FUNCTION sigma_core.fn_validar_designacion() OWNER TO sigma_migrator;
CREATE TRIGGER validar_designacion_asc BEFORE INSERT OR UPDATE OF estado ON sigma_core.solicitud_ascenso
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_designacion();
CREATE TRIGGER validar_designacion_insc BEFORE INSERT OR UPDATE OF estado,id_categoria_ubicacion,id_academico_especial
  ON sigma_core.inscripcion_concurso FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_designacion();
COMMIT;
