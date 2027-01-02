-- El extremo de regreso no añade otro día de disfrute al aniversario.
-- El control de solapamiento preexistente sí reserva ambos extremos.
BEGIN;
SET LOCAL search_path=sigma_core,public;
DO $$
DECLARE
  persona_id uuid; periodo uuid; otro uuid;
BEGIN
  INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
    VALUES('V','EXT-PRUEBA','ENSAYO','SINTETICO','FEMENINO') RETURNING id_persona INTO persona_id;
  INSERT INTO personal_academico(id_persona,codigo_ficha,clasificacion_vigente,fecha_ingreso_uneg)
    VALUES(persona_id,'EX-PRUEBA','ORDINARIO','1999-01-01');
  INSERT INTO situacion_administrativa(id_persona,tipo,estado,fecha_inicio,fecha_fin_prevista)
    VALUES(persona_id,'EXCEDENCIA','SOLICITADO','2096-03-01','2108-03-02')
    RETURNING id_situacion_administrativa INTO periodo;
  INSERT INTO excedencia(id_situacion_administrativa,tipo,causal,cargo_o_actividad)
    VALUES(periodo,'PASIVA','CARGO_DE_ELECCION_POPULAR','Ensayo');
  BEGIN
    UPDATE situacion_administrativa SET estado='APROBADO' WHERE id_situacion_administrativa=periodo;
    RAISE EXCEPTION 'Se usaron días uniformes al cruzar el año 2100';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE '%aniversario de doce%' THEN RAISE; END IF;
  END;
  UPDATE situacion_administrativa SET estado='APROBADO',fecha_fin_prevista='2108-03-01'
    WHERE id_situacion_administrativa=periodo;
  BEGIN
    INSERT INTO situacion_administrativa(id_persona,tipo,estado,fecha_inicio,fecha_fin_prevista)
      VALUES(persona_id,'EXCEDENCIA','SOLICITADO','2108-03-01','2109-03-01');
    RAISE EXCEPTION 'Se solapó el extremo final';
  EXCEPTION WHEN exclusion_violation THEN NULL;
  END;
  INSERT INTO situacion_administrativa(id_persona,tipo,estado,fecha_inicio,fecha_fin_prevista)
    VALUES(persona_id,'EXCEDENCIA','SOLICITADO','2108-03-02','2109-03-02')
    RETURNING id_situacion_administrativa INTO otro;
  INSERT INTO excedencia(id_situacion_administrativa,tipo,causal,cargo_o_actividad)
    VALUES(otro,'PASIVA','CARGO_DE_ELECCION_POPULAR','Ensayo');
  BEGIN
    UPDATE situacion_administrativa SET estado='EN_CURSO' WHERE id_situacion_administrativa=otro;
    RAISE EXCEPTION 'La aprobación omitió períodos anteriores';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE '%doce aniversarios%' THEN RAISE; END IF;
  END;
  UPDATE situacion_administrativa SET estado='CULMINADO',fecha_fin_real='2107-03-01'
    WHERE id_situacion_administrativa=periodo;
  UPDATE situacion_administrativa SET estado='EN_CURSO' WHERE id_situacion_administrativa=otro;
  UPDATE situacion_administrativa SET estado='SOLICITADO' WHERE id_situacion_administrativa=otro;
  UPDATE situacion_administrativa SET fecha_inicio='2096-02-29',fecha_fin_real='2108-02-29'
    WHERE id_situacion_administrativa=periodo;
  UPDATE situacion_administrativa SET fecha_fin_real='2102-02-28'
    WHERE id_situacion_administrativa=periodo;
  UPDATE excedencia SET causal='ALTO_CARGO_ADMINISTRACION_PUBLICA'
    WHERE id_situacion_administrativa=periodo;
  BEGIN
    UPDATE situacion_administrativa SET fecha_fin_real='2102-03-01' WHERE id_situacion_administrativa=periodo;
    RAISE EXCEPTION 'Se aceptó más de una designación por alto cargo';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE '%165 b)%' THEN RAISE; END IF;
  END;
END;
$$;
ROLLBACK;
