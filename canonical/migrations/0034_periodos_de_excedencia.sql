-- sigma-migration: id=0034_periodos_de_excedencia | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0034_periodos_de_excedencia.sql
BEGIN;
SET LOCAL lock_timeout='5s';
-- Arts. 165 b), 166 y 167. El registro de una solicitud no acredita disfrute.
-- Comparar los aniversarios de cada período en el calendario. Una fecha prevista
-- se usa para el control prospectivo, sin acreditar la duración efectivamente servida.
CREATE OR REPLACE FUNCTION sigma_core.fn_enforce_excedencia_pasiva_limit()
RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,public,pg_temp AS $$
DECLARE
  periodo sigma_core.situacion_administrativa%ROWTYPE;
  motivo public.causal_excedencia;
  fin date;
  anios integer;
  parcial boolean;
  dias bigint;
  tramos integer;
BEGIN
  IF TG_TABLE_NAME='excedencia' THEN
    IF NEW.tipo<>'PASIVA' THEN RETURN NEW; END IF;
    motivo:=NEW.causal;
    SELECT * INTO STRICT periodo FROM sigma_core.situacion_administrativa
      WHERE id_situacion_administrativa=NEW.id_situacion_administrativa;
  ELSE
    SELECT causal INTO motivo FROM sigma_core.excedencia
      WHERE id_situacion_administrativa=NEW.id_situacion_administrativa AND tipo='PASIVA';
    IF NOT FOUND THEN RETURN NEW; END IF;
    periodo:=NEW;
  END IF;

  IF periodo.computa_antiguedad_escalafon THEN
    RAISE EXCEPTION 'La excedencia pasiva requiere excluir el cómputo automático de antigüedad';
  END IF;
  IF periodo.estado='SOLICITADO' THEN RETURN NEW; END IF;
  fin:=coalesce(periodo.fecha_fin_real,periodo.fecha_fin_prevista,current_date);
  IF motivo='ALTO_CARGO_ADMINISTRACION_PUBLICA'
     AND fin>(periodo.fecha_inicio+interval '6 years')::date THEN
    RAISE EXCEPTION 'Revisar la designación por alto cargo según el artículo 165 b)';
  END IF;
  IF fin>(periodo.fecha_inicio+interval '12 years')::date THEN
    RAISE EXCEPTION 'El período supera el aniversario de doce años del artículo 167';
  END IF;

  WITH periodos(inicio,termino) AS (
    SELECT s.fecha_inicio,coalesce(s.fecha_fin_real,s.fecha_fin_prevista,current_date)
    FROM sigma_core.situacion_administrativa s JOIN sigma_core.excedencia e USING (id_situacion_administrativa)
    WHERE s.id_persona=periodo.id_persona AND s.estado<>'SOLICITADO' AND e.tipo='PASIVA'
      AND s.id_situacion_administrativa<>periodo.id_situacion_administrativa
    UNION ALL SELECT periodo.fecha_inicio,fin
  ), fechas AS (
    SELECT inicio,termino,extract(year FROM termino)::integer-extract(year FROM inicio)::integer AS diferencia
      FROM periodos WHERE termino>inicio
  ), completos AS (
    SELECT inicio,termino,diferencia-
      CASE WHEN (inicio+make_interval(years=>diferencia))::date>termino THEN 1 ELSE 0 END AS anos
      FROM fechas
  )
  SELECT count(*),coalesce(sum(anos),0),bool_or(termino>(inicio+make_interval(years=>anos))::date),
         coalesce(sum(termino-inicio),0)
    INTO tramos,anios,parcial,dias FROM completos;

  IF anios>12 OR (anios=12 AND parcial) THEN
    RAISE EXCEPTION 'Revisar períodos que superan doce aniversarios completos del artículo 167';
  END IF;
  -- Para fracciones separadas el reglamento no fija un algoritmo de conversión.
  -- Conservar el umbral técnico de 0014 como alerta de revisión y no como
  -- definición legal de año ni como decisión sobre la situación del profesor.
  IF tramos>1 AND parcial AND dias>4383 THEN
    RAISE EXCEPTION 'Se requiere revisión humana de las fracciones de excedencia separadas';
  END IF;
  RETURN NEW;
END;
$$;

-- Evitar que dos solicitudes cambien simultáneamente a un estado computable
-- sin el mismo bloqueo y control que una modificación de las fechas.
CREATE TRIGGER serializar_estado_excedencia BEFORE UPDATE OF estado
  ON sigma_core.situacion_administrativa FOR EACH ROW
  WHEN (OLD.estado IS DISTINCT FROM NEW.estado AND NEW.tipo='EXCEDENCIA')
  EXECUTE FUNCTION sigma_core.fn_serializar_excedencia();
CREATE TRIGGER revisar_estado_excedencia AFTER UPDATE OF estado
  ON sigma_core.situacion_administrativa FOR EACH ROW
  WHEN (OLD.estado IS DISTINCT FROM NEW.estado AND NEW.tipo='EXCEDENCIA')
  EXECUTE FUNCTION sigma_core.fn_enforce_excedencia_pasiva_limit();
COMMIT;
