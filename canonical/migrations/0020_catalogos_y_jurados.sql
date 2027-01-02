-- sigma-migration: id=0020_catalogos_y_jurados | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0020_catalogos_y_jurados.sql
BEGIN;
SET LOCAL lock_timeout = '5s';

-- RPA 5 y 31. El catálogo no habilita una ubicación disputada en DEC-23.
INSERT INTO sigma_core.categoria_escalafon (codigo,nombre,orden,solo_por_ascenso_o_traslado)
VALUES ('INSTRUCTOR','Instructor',1,false), ('ASISTENTE','Asistente',2,false),
       ('AGREGADO','Agregado',3,false), ('ASOCIADO','Asociado',4,true), ('TITULAR','Titular',5,true)
ON CONFLICT (codigo) DO NOTHING;

-- RPA 11, 12 y 29. La unidad de tiempo completo es la referencia del cálculo.
-- DEC-22 reserva los factores MT y TCV. El catálogo local también requiere las horas reales de TCV.
INSERT INTO sigma_core.dedicacion (codigo,nombre,horas_semanales,anios_permanencia_concurso,
    requiere_postgrado_concurso,factor_equivalencia_tiempo,permite_actividad_externa)
VALUES ('DE','Dedicación Exclusiva',38,2,false,1,false), ('TC','Tiempo Completo',34,2,false,1,true)
ON CONFLICT (codigo) DO NOTHING;

-- Códigos técnicos de órganos centrales del catálogo. Sin titulares ni divisiones inventadas.
INSERT INTO sigma_core.instancia(codigo,nombre,tipo)
SELECT tipo::text,nombre,tipo::public.tipo_instancia FROM (VALUES
  ('CONSEJO_UNIVERSITARIO','Consejo Universitario'), ('CONSEJO_ACADEMICO','Consejo Académico'),
  ('COMISION_CLASIFICADORA','Comisión Clasificadora'), ('CONSEJO_APELACIONES','Consejo de Apelaciones'),
  ('RECTORADO','Rectorado'), ('VICERRECTORADO_ACADEMICO','Vicerrectorado Académico')
) AS fuente(tipo,nombre)
WHERE NOT EXISTS (SELECT FROM sigma_core.instancia i WHERE i.tipo::text=fuente.tipo)
ON CONFLICT (codigo) DO NOTHING;

-- PLAZO_ICO_APERTURA conserva la corrección de 0014. DEC-11 trata cierres excepcionales.

-- La validación de 0017 cubre tanto el alta como el cambio de estado.
DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_trigger WHERE tgrelid='sigma_core.solicitud_ascenso'::regclass
      AND tgname='exigir_arista' AND tgfoid='sigma_core.fn_exigir_arista()'::regprocedure
      AND tgenabled IN ('O','A')) THEN
    RAISE EXCEPTION 'Falta el control de transiciones de 0017';
  END IF;
  ALTER TABLE sigma_core.solicitud_ascenso DISABLE TRIGGER trg_validate_transicion_solicitud_ascenso;
END;
$$;

-- RPA 60 y RCO 20.3 / ICO 20.c. La causal no se deduce del orden de las personas.
CREATE OR REPLACE FUNCTION sigma_core.fn_validate_impedimento_miembro_jurado()
RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
DECLARE aspirante uuid; regimen_actual public.regimen_jurado;
BEGIN
  IF NEW.estado NOT IN ('DESIGNADO','ACEPTADO') THEN RETURN NEW; END IF;
  SELECT COALESCE(sa.id_academico_ordinario,ic.id_academico_especial,t.id_persona_solicitante), j.regimen
    INTO STRICT aspirante,regimen_actual
    FROM jurado j JOIN trabajo_merito tm USING(id_trabajo_merito)
    JOIN tramite t ON t.id_tramite=tm.id_tramite
    LEFT JOIN solicitud_ascenso sa ON sa.id_tramite=t.id_tramite
    LEFT JOIN inscripcion_concurso ic ON ic.id_tramite=t.id_tramite
    WHERE j.id_jurado=NEW.id_jurado;
  IF NEW.id_persona=aspirante THEN
    RAISE EXCEPTION 'Incompatibilidad absoluta: el aspirante no puede integrar su propio jurado';
  END IF;
  IF EXISTS (
    SELECT FROM impedimento_persona ip
    WHERE (ip.causal<>'AMISTAD_MANIFIESTA' OR regimen_actual='OPOSICION_RCO')
      AND (ip.id_persona_aspirante,ip.id_persona_relacionada)
          IN ((aspirante,NEW.id_persona),(NEW.id_persona,aspirante))
  ) THEN
    RAISE EXCEPTION 'RPA Art. 60 / RCO Art. 20: miembro de jurado con impedimento declarado frente al aspirante';
  END IF;
  RETURN NEW;
END;
$$;
COMMIT;
