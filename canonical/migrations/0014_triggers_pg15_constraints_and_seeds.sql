-- sigma-migration: id=0014_triggers_pg15_constraints_and_seeds | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0014_triggers_pg15_constraints_and_seeds.sql
-- Convergencia física PostgreSQL 15: 10 disparadores de negocio Sprint 0 (fn_*),
-- validación de depósito de ejemplares (DATA-04), UNIQUE NULLS NOT DISTINCT,
-- índices únicos parciales, EXCLUDE USING gist (daterange) y semillas regla_plazo faltantes.
BEGIN;
SET LOCAL lock_timeout = '5s';

CREATE EXTENSION IF NOT EXISTS btree_gist;

-- =====================================================================
-- 1. Disparadores PL/pgSQL de dominio Sprint 0 (documentados en schema.dbml)
-- =====================================================================

-- 1.1 Composición de jurado (RPA Art. 58 vs RCO Art. 19 / ICO Norma 19)
CREATE OR REPLACE FUNCTION sigma_core.fn_validate_composicion_jurado()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_regimen public.regimen_jurado;
  v_presidentes integer;
BEGIN
  SELECT j.regimen INTO v_regimen
  FROM sigma_core.jurado j
  WHERE j.id_jurado = NEW.id_jurado;

  IF v_regimen = 'ASCENSO_RPA' AND NEW.origen_designacion = 'TUTOR_NATO_OPOSICION' THEN
    RAISE EXCEPTION 'RPA Art. 58: la composición del jurado de ascenso no admite origen TUTOR_NATO_OPOSICION (propio de oposición RCO Art. 19)';
  END IF;

  IF v_regimen = 'OPOSICION_RCO' AND NEW.origen_designacion = 'CA_DESDE_TERNA_ASPIRANTE' THEN
    RAISE EXCEPTION 'RCO Art. 19 / ICO Norma 19: en oposición no existe terna propuesta por el aspirante';
  END IF;

  IF NEW.es_presidente AND NEW.estado IN ('DESIGNADO', 'ACEPTADO') THEN
    SELECT count(*) INTO v_presidentes
    FROM sigma_core.miembro_jurado mj
    WHERE mj.id_jurado = NEW.id_jurado
      AND mj.es_presidente = true
      AND mj.estado IN ('DESIGNADO', 'ACEPTADO')
      AND mj.id_miembro_jurado IS DISTINCT FROM NEW.id_miembro_jurado;
    IF v_presidentes > 0 THEN
      RAISE EXCEPTION 'Solo puede existir un Presidente de Jurado activo por jurado';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_validate_composicion_jurado() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_validate_composicion_jurado ON sigma_core.miembro_jurado;
CREATE TRIGGER trg_validate_composicion_jurado
  BEFORE INSERT OR UPDATE ON sigma_core.miembro_jurado
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_composicion_jurado();

-- 1.2 Impedimentos e incompatibilidades del jurado (RPA Arts. 59-60 / RCO Art. 20)
CREATE OR REPLACE FUNCTION sigma_core.fn_validate_impedimento_miembro_jurado()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_aspirante uuid;
  v_impedido boolean;
BEGIN
  IF NEW.estado NOT IN ('DESIGNADO', 'ACEPTADO') THEN
    RETURN NEW;
  END IF;

  SELECT COALESCE(sa.id_academico_ordinario, ic.id_academico_especial, t.id_persona_solicitante)
  INTO v_aspirante
  FROM sigma_core.jurado j
  JOIN sigma_core.trabajo_merito tm ON tm.id_trabajo_merito = j.id_trabajo_merito
  JOIN sigma_core.tramite t ON t.id_tramite = tm.id_tramite
  LEFT JOIN sigma_core.solicitud_ascenso sa ON sa.id_tramite = t.id_tramite
  LEFT JOIN sigma_core.inscripcion_concurso ic ON ic.id_tramite = t.id_tramite
  WHERE j.id_jurado = NEW.id_jurado;

  IF v_aspirante IS NOT NULL AND NEW.id_persona = v_aspirante THEN
    RAISE EXCEPTION 'Incompatibilidad absoluta: el aspirante no puede integrar su propio jurado';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM sigma_core.impedimento_persona ip
    WHERE (ip.id_persona_aspirante = v_aspirante AND ip.id_persona_relacionada = NEW.id_persona)
       OR (ip.id_persona_aspirante = NEW.id_persona AND ip.id_persona_relacionada = v_aspirante)
  ) INTO v_impedido;

  IF v_impedido THEN
    RAISE EXCEPTION 'RPA Art. 60 / Art. 59 / RCO Art. 20: miembro de jurado con impedimento declarado frente al aspirante';
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_validate_impedimento_miembro_jurado() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_validate_impedimento_miembro_jurado ON sigma_core.miembro_jurado;
CREATE TRIGGER trg_validate_impedimento_miembro_jurado
  BEFORE INSERT OR UPDATE ON sigma_core.miembro_jurado
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_impedimento_miembro_jurado();

-- 1.3 Veredicto: oposición exige razonamiento y citas en APROBADO y RECHAZADO (RCO Art. 22); ascenso exige razonamiento efectivo en RECHAZADO (RPA Art. 67)
CREATE OR REPLACE FUNCTION sigma_core.fn_validate_veredicto_oposicion_citas()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_es_oposicion boolean;
BEGIN
  SELECT (
    EXISTS (
      SELECT 1
      FROM sigma_core.defensa d
      JOIN sigma_core.jurado j ON j.id_trabajo_merito = d.id_trabajo_merito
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
ALTER FUNCTION sigma_core.fn_validate_veredicto_oposicion_citas() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_validate_veredicto_oposicion_citas ON sigma_core.veredicto;
CREATE TRIGGER trg_validate_veredicto_oposicion_citas
  BEFORE INSERT OR UPDATE ON sigma_core.veredicto
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_veredicto_oposicion_citas();

-- 1.4 Mayoría de votos de 3 miembros PRINCIPALES acorde con resultado del veredicto (RPA Arts. 58, 66 / RCO Arts. 19, 23)
-- Implementado como CONSTRAINT TRIGGER DEFERRABLE INITIALLY DEFERRED cubriendo voto_jurado (INSERT/UPDATE/DELETE,
-- incluido OLD.id_veredicto en UPDATE), veredicto (INSERT y UPDATE OF resultado, id_defensa) y miembro_jurado
-- (UPDATE OF tipo, id_jurado, origen_designacion), exigiendo jurado existente y composición completa por régimen.
CREATE OR REPLACE FUNCTION sigma_core.fn_check_veredicto_mayoria_votos(p_id_veredicto uuid)
RETURNS void
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_total integer;
  v_no_principales integer;
  v_ajenos integer;
  v_aprobar integer;
  v_rechazar integer;
  v_tutores integer;
  v_terna integer;
  v_resultado public.resultado_veredicto;
  v_id_jurado uuid;
  v_regimen public.regimen_jurado;
BEGIN
  IF p_id_veredicto IS NULL THEN
    RETURN;
  END IF;

  SELECT v.resultado, j.id_jurado, j.regimen INTO v_resultado, v_id_jurado, v_regimen
  FROM sigma_core.veredicto v
  JOIN sigma_core.defensa d ON d.id_defensa = v.id_defensa
  LEFT JOIN sigma_core.jurado j ON j.id_trabajo_merito = d.id_trabajo_merito
  WHERE v.id_veredicto = p_id_veredicto;

  IF NOT FOUND THEN
    RETURN;
  END IF;

  IF v_id_jurado IS NULL THEN
    RAISE EXCEPTION 'RPA Art. 66 / RCO Art. 23: no se puede emitir un veredicto sin jurado designado para la defensa';
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE mj.tipo <> 'PRINCIPAL'),
         count(*) FILTER (WHERE mj.id_jurado IS DISTINCT FROM v_id_jurado),
         count(*) FILTER (WHERE vj.sentido = 'APROBAR'),
         count(*) FILTER (WHERE vj.sentido = 'RECHAZAR'),
         count(*) FILTER (WHERE mj.tipo = 'PRINCIPAL' AND mj.origen_designacion = 'TUTOR_NATO_OPOSICION'),
         count(*) FILTER (WHERE mj.tipo = 'PRINCIPAL' AND mj.origen_designacion = 'CA_DESDE_TERNA_ASPIRANTE')
  INTO v_total, v_no_principales, v_ajenos, v_aprobar, v_rechazar, v_tutores, v_terna
  FROM sigma_core.voto_jurado vj
  JOIN sigma_core.miembro_jurado mj ON mj.id_miembro_jurado = vj.id_miembro_jurado
  WHERE vj.id_veredicto = p_id_veredicto;

  IF v_ajenos > 0 THEN
    RAISE EXCEPTION 'RPA Art. 66 / RCO Art. 23: todos los votos deben provenir de miembros del jurado designado para la defensa del veredicto';
  END IF;

  IF v_no_principales > 0 THEN
    RAISE EXCEPTION 'RPA Art. 66 / RCO Art. 23: solo miembros PRINCIPALES del jurado pueden emitir voto en el veredicto';
  END IF;

  IF v_total <> 3 THEN
    RAISE EXCEPTION 'RPA Art. 66 / RCO Art. 23: el veredicto debe registrar exactamente 3 votos de miembros principales (actual: %)', v_total;
  END IF;

  IF v_regimen = 'OPOSICION_RCO' AND v_tutores < 1 THEN
    RAISE EXCEPTION 'RCO Art. 19: el jurado de oposición que emite veredicto debe incluir al tutor del trabajo de mérito (TUTOR_NATO_OPOSICION)';
  END IF;

  IF v_regimen = 'ASCENSO_RPA' AND v_terna < 1 THEN
    RAISE EXCEPTION 'RPA Art. 58: el jurado de ascenso que emite veredicto debe incluir un miembro principal de la terna del aspirante (CA_DESDE_TERNA_ASPIRANTE)';
  END IF;

  IF (v_resultado = 'APROBADO' AND v_aprobar < 2)
     OR (v_resultado = 'RECHAZADO' AND v_rechazar < 2) THEN
    RAISE EXCEPTION 'RPA Art. 66 / RCO Art. 23: el resultado del veredicto debe coincidir con la mayoría de votos (>= 2 de 3)';
  END IF;
END;
$$;
ALTER FUNCTION sigma_core.fn_check_veredicto_mayoria_votos(uuid) OWNER TO sigma_migrator;

CREATE OR REPLACE FUNCTION sigma_core.fn_validate_veredicto_mayoria_votos()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_rec record;
BEGIN
  IF TG_TABLE_NAME = 'veredicto' THEN
    PERFORM sigma_core.fn_check_veredicto_mayoria_votos(NEW.id_veredicto);
  ELSIF TG_TABLE_NAME = 'miembro_jurado' THEN
    FOR v_rec IN
      SELECT DISTINCT vj.id_veredicto
      FROM sigma_core.voto_jurado vj
      WHERE vj.id_miembro_jurado = NEW.id_miembro_jurado
    LOOP
      PERFORM sigma_core.fn_check_veredicto_mayoria_votos(v_rec.id_veredicto);
    END LOOP;
  ELSIF TG_OP = 'DELETE' THEN
    PERFORM sigma_core.fn_check_veredicto_mayoria_votos(OLD.id_veredicto);
  ELSIF TG_OP = 'UPDATE' AND OLD.id_veredicto IS DISTINCT FROM NEW.id_veredicto THEN
    PERFORM sigma_core.fn_check_veredicto_mayoria_votos(OLD.id_veredicto);
    PERFORM sigma_core.fn_check_veredicto_mayoria_votos(NEW.id_veredicto);
  ELSE
    PERFORM sigma_core.fn_check_veredicto_mayoria_votos(NEW.id_veredicto);
  END IF;
  RETURN NULL;
END;
$$;
ALTER FUNCTION sigma_core.fn_validate_veredicto_mayoria_votos() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_validate_veredicto_mayoria_votos ON sigma_core.voto_jurado;
CREATE CONSTRAINT TRIGGER trg_validate_veredicto_mayoria_votos
  AFTER INSERT OR UPDATE OR DELETE ON sigma_core.voto_jurado
  DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_veredicto_mayoria_votos();

DROP TRIGGER IF EXISTS trg_validate_veredicto_resultado_mayoria ON sigma_core.veredicto;
CREATE CONSTRAINT TRIGGER trg_validate_veredicto_resultado_mayoria
  AFTER INSERT OR UPDATE OF resultado, id_defensa ON sigma_core.veredicto
  DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_veredicto_mayoria_votos();

DROP TRIGGER IF EXISTS trg_validate_miembro_jurado_votos ON sigma_core.miembro_jurado;
CREATE CONSTRAINT TRIGGER trg_validate_miembro_jurado_votos
  AFTER UPDATE OF tipo, id_jurado, origen_designacion ON sigma_core.miembro_jurado
  DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_veredicto_mayoria_votos();

CREATE OR REPLACE FUNCTION sigma_core.fn_prevent_mutacion_defensa_o_jurado_con_veredicto()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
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
         WHERE d.id_trabajo_merito = OLD.id_trabajo_merito
       ) THEN
      RAISE EXCEPTION 'RPA Art. 66 / RCO Art. 23: no se puede alterar jurado.id_trabajo_merito ni jurado.regimen tras emitir un veredicto';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_prevent_mutacion_defensa_o_jurado_con_veredicto() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_prevent_mutacion_defensa_con_veredicto ON sigma_core.defensa;
CREATE TRIGGER trg_prevent_mutacion_defensa_con_veredicto
  BEFORE UPDATE OF id_trabajo_merito ON sigma_core.defensa
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_prevent_mutacion_defensa_o_jurado_con_veredicto();

DROP TRIGGER IF EXISTS trg_prevent_mutacion_jurado_con_veredicto ON sigma_core.jurado;
CREATE TRIGGER trg_prevent_mutacion_jurado_con_veredicto
  BEFORE UPDATE OF id_trabajo_merito, regimen ON sigma_core.jurado
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_prevent_mutacion_defensa_o_jurado_con_veredicto();

-- 1.5 Transiciones de solicitud_ascenso gobernadas por tabla transicion_estado_permitida
CREATE OR REPLACE FUNCTION sigma_core.fn_validate_transicion_solicitud_ascenso()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_catalogo_activo boolean;
  v_permitida boolean;
BEGIN
  IF OLD.estado IS NOT DISTINCT FROM NEW.estado THEN
    RETURN NEW;
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM sigma_core.transicion_estado_permitida
    WHERE tipo_tramite = 'SOLICITUD_ASCENSO' AND activa = true
  ) INTO v_catalogo_activo;

  IF v_catalogo_activo THEN
    SELECT EXISTS (
      SELECT 1 FROM sigma_core.transicion_estado_permitida
      WHERE tipo_tramite = 'SOLICITUD_ASCENSO'
        AND estado_origen = OLD.estado::text
        AND estado_destino = NEW.estado::text
        AND activa = true
    ) INTO v_permitida;

    IF NOT v_permitida THEN
      RAISE EXCEPTION 'Transición de solicitud_ascenso no permitida: % -> %', OLD.estado, NEW.estado;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_validate_transicion_solicitud_ascenso() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_validate_transicion_solicitud_ascenso ON sigma_core.solicitud_ascenso;
CREATE TRIGGER trg_validate_transicion_solicitud_ascenso
  BEFORE UPDATE OF estado ON sigma_core.solicitud_ascenso
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_transicion_solicitud_ascenso();

-- 1.6 Prohibición de reúso de trabajo de mérito y exigencia de originalidad (RPA Art. 54, RCO Art. 17, ICO Norma 13)
CREATE OR REPLACE FUNCTION sigma_core.fn_prevent_reuso_trabajo_merito()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_duplicado boolean;
BEGIN
  IF NEW.es_reproduccion_publicacion_previa OR NOT NEW.declaracion_originalidad THEN
    RAISE EXCEPTION 'RPA Art. 54 / RCO Art. 17 / ICO Norma 13: el trabajo de mérito debe ser original y no reproducción de publicación previa';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM sigma_core.trabajo_merito tm
    WHERE tm.hash_sha256 = NEW.hash_sha256
      AND tm.id_tramite <> NEW.id_tramite
  ) INTO v_duplicado;

  IF v_duplicado THEN
    RAISE EXCEPTION 'RPA Art. 54 / RCO Art. 17: no puede reutilizarse un trabajo de mérito ya consignado en otro trámite';
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_prevent_reuso_trabajo_merito() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_prevent_reuso_trabajo_merito ON sigma_core.trabajo_merito;
CREATE TRIGGER trg_prevent_reuso_trabajo_merito
  BEFORE INSERT OR UPDATE ON sigma_core.trabajo_merito
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_prevent_reuso_trabajo_merito();

-- 1.7 Cómputo de antigüedad en situaciones administrativas (RPA Arts. 53, 100-167)
CREATE OR REPLACE FUNCTION sigma_core.fn_validate_computo_antiguedad_situacion()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
BEGIN
  IF NEW.computa_antiguedad_escalafon
     AND NEW.tipo IN ('BECA_POSTGRADO', 'ANIO_SABATICO', 'COMISION_SERVICIO')
     AND NOT NEW.aprobada_consejo_universitario THEN
    RAISE EXCEPTION 'RPA: % solo computa antigüedad en el escalafón con aprobación del Consejo Universitario', NEW.tipo;
  END IF;

  IF NEW.computa_antiguedad_escalafon
     AND EXISTS (
       SELECT 1
       FROM sigma_core.permiso_licencia pl
       WHERE pl.id_situacion_administrativa = NEW.id_situacion_administrativa
         AND pl.finalidad = 'ACTIVIDAD_NO_ACADEMICA'
     ) THEN
    RAISE EXCEPTION 'RPA Art. 53 Parágrafo Segundo: la separación por ACTIVIDAD_NO_ACADEMICA no computa antigüedad en el escalafón';
  END IF;

  IF NEW.computa_antiguedad_escalafon
     AND EXISTS (
       SELECT 1
       FROM sigma_core.excedencia ex
       WHERE ex.id_situacion_administrativa = NEW.id_situacion_administrativa
         AND ex.tipo = 'PASIVA'
     ) THEN
    RAISE EXCEPTION 'RPA Arts. 165-166: la excedencia PASIVA no computa antigüedad en el escalafón';
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_validate_computo_antiguedad_situacion() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_validate_computo_antiguedad_situacion ON sigma_core.situacion_administrativa;
CREATE TRIGGER trg_validate_computo_antiguedad_situacion
  BEFORE INSERT OR UPDATE ON sigma_core.situacion_administrativa
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_computo_antiguedad_situacion();

CREATE OR REPLACE FUNCTION sigma_core.fn_validate_permiso_licencia_antiguedad()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_computa boolean;
BEGIN
  IF NEW.finalidad = 'ACTIVIDAD_NO_ACADEMICA' THEN
    SELECT sa.computa_antiguedad_escalafon INTO v_computa
    FROM sigma_core.situacion_administrativa sa
    WHERE sa.id_situacion_administrativa = NEW.id_situacion_administrativa;

    IF COALESCE(v_computa, false) THEN
      RAISE EXCEPTION 'RPA Art. 53 Parágrafo Segundo: permiso_licencia con finalidad ACTIVIDAD_NO_ACADEMICA no puede computar antigüedad';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_validate_permiso_licencia_antiguedad() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_validate_permiso_licencia_antiguedad ON sigma_core.permiso_licencia;
CREATE TRIGGER trg_validate_permiso_licencia_antiguedad
  BEFORE INSERT OR UPDATE ON sigma_core.permiso_licencia
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_permiso_licencia_antiguedad();

-- 1.8 Límite de 6 años por alto cargo (RPA Art. 165 b) y 12 años acumulados en excedencia pasiva (RPA Art. 167)
CREATE OR REPLACE FUNCTION sigma_core.fn_enforce_excedencia_pasiva_limit()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_persona uuid;
  v_dias_acumulados integer;
  v_es_pasiva boolean;
  v_computa boolean;
  v_causal public.causal_excedencia;
  v_inicio date;
  v_fin date;
BEGIN
  IF TG_TABLE_NAME = 'excedencia' THEN
    IF NEW.tipo <> 'PASIVA' THEN
      RETURN NEW;
    END IF;
    v_causal := NEW.causal;
    SELECT sa.id_persona, sa.fecha_inicio, COALESCE(sa.fecha_fin_real, sa.fecha_fin_prevista, CURRENT_DATE), sa.computa_antiguedad_escalafon
    INTO v_persona, v_inicio, v_fin, v_computa
    FROM sigma_core.situacion_administrativa sa
    WHERE sa.id_situacion_administrativa = NEW.id_situacion_administrativa;

    IF COALESCE(v_computa, false) THEN
      RAISE EXCEPTION 'RPA Arts. 165-166: la excedencia PASIVA no puede computar antigüedad en el escalafón';
    END IF;
  ELSE
    SELECT ex.tipo = 'PASIVA', ex.causal INTO v_es_pasiva, v_causal
    FROM sigma_core.excedencia ex
    WHERE ex.id_situacion_administrativa = NEW.id_situacion_administrativa;
    IF NOT COALESCE(v_es_pasiva, false) THEN
      RETURN NEW;
    END IF;
    v_persona := NEW.id_persona;
    v_inicio := NEW.fecha_inicio;
    v_fin := COALESCE(NEW.fecha_fin_real, NEW.fecha_fin_prevista, CURRENT_DATE);
  END IF;

  IF v_causal = 'ALTO_CARGO_ADMINISTRACION_PUBLICA'
     AND v_inicio IS NOT NULL
     AND v_fin > (v_inicio + INTERVAL '6 years')::date THEN
    RAISE EXCEPTION 'RPA Art. 165 b): la excedencia pasiva por ALTO_CARGO_ADMINISTRACION_PUBLICA no puede exceder 6 años por designación';
  END IF;

  SELECT COALESCE(SUM(
    GREATEST(
      0,
      COALESCE(sa.fecha_fin_real, sa.fecha_fin_prevista, CURRENT_DATE) - sa.fecha_inicio
    )
  ), 0) INTO v_dias_acumulados
  FROM sigma_core.situacion_administrativa sa
  JOIN sigma_core.excedencia ex ON ex.id_situacion_administrativa = sa.id_situacion_administrativa
  WHERE sa.id_persona = v_persona
    AND ex.tipo = 'PASIVA'
    AND sa.id_situacion_administrativa <> NEW.id_situacion_administrativa;

  SELECT v_dias_acumulados + COALESCE(
    GREATEST(
      0,
      COALESCE(sa.fecha_fin_real, sa.fecha_fin_prevista, CURRENT_DATE) - sa.fecha_inicio
    ), 0
  ) INTO v_dias_acumulados
  FROM sigma_core.situacion_administrativa sa
  WHERE sa.id_situacion_administrativa = NEW.id_situacion_administrativa;

  -- 12 años calendario (incluye 3 años bisiestos = 4383 días)
  IF v_dias_acumulados > 4383 THEN
    RAISE EXCEPTION 'RPA Art. 167: la excedencia pasiva acumulada (% días) excede el máximo de 12 años', v_dias_acumulados;
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_enforce_excedencia_pasiva_limit() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_enforce_excedencia_pasiva_limit ON sigma_core.excedencia;
CREATE TRIGGER trg_enforce_excedencia_pasiva_limit
  BEFORE INSERT OR UPDATE ON sigma_core.excedencia
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_enforce_excedencia_pasiva_limit();

DROP TRIGGER IF EXISTS trg_enforce_excedencia_pasiva_situacion_upd ON sigma_core.situacion_administrativa;
CREATE TRIGGER trg_enforce_excedencia_pasiva_situacion_upd
  AFTER UPDATE OF id_persona, fecha_inicio, fecha_fin_prevista, fecha_fin_real ON sigma_core.situacion_administrativa
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_enforce_excedencia_pasiva_limit();

-- 1.9 Inmutabilidad de colección normativa RAG tras aprobación institucional
CREATE OR REPLACE FUNCTION sigma_core.fn_enforce_coleccion_normativa_inmutable()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
BEGIN
  IF OLD.fecha_aprobacion IS NOT NULL THEN
    IF TG_OP = 'DELETE' THEN
      RAISE EXCEPTION 'No se permite eliminar una coleccion_normativa aprobada';
    END IF;
    IF NEW.codigo IS DISTINCT FROM OLD.codigo
       OR NEW.reglamento_fuente IS DISTINCT FROM OLD.reglamento_fuente
       OR NEW.version_reglamento IS DISTINCT FROM OLD.version_reglamento
       OR NEW.modelo_embeddings IS DISTINCT FROM OLD.modelo_embeddings
       OR NEW.dimension_vector IS DISTINCT FROM OLD.dimension_vector
       OR NEW.hash_sha256 IS DISTINCT FROM OLD.hash_sha256
       OR NEW.id_coleccion_anterior IS DISTINCT FROM OLD.id_coleccion_anterior
       OR NEW.fecha_indexacion IS DISTINCT FROM OLD.fecha_indexacion
       OR NEW.id_usuario_indexador IS DISTINCT FROM OLD.id_usuario_indexador
       OR NEW.id_usuario_aprobador IS DISTINCT FROM OLD.id_usuario_aprobador
       OR NEW.id_acto_aprobacion IS DISTINCT FROM OLD.id_acto_aprobacion
       OR NEW.fecha_aprobacion IS DISTINCT FROM OLD.fecha_aprobacion THEN
      RAISE EXCEPTION 'Una coleccion_normativa aprobada es inmutable; cree una nueva versión en cadena';
    END IF;
  END IF;
  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_enforce_coleccion_normativa_inmutable() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_enforce_coleccion_normativa_inmutable ON sigma_core.coleccion_normativa;
CREATE TRIGGER trg_enforce_coleccion_normativa_inmutable
  BEFORE UPDATE OR DELETE ON sigma_core.coleccion_normativa
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_enforce_coleccion_normativa_inmutable();

-- 1.10 Depósito de trabajo de mérito: >= 3 ejemplares impresos en Oposición (RCO Art. 16) y >= 1 en Ascenso (RPA Art. 70, reforzado con ck_deposito_ejemplares_positivos en 0003)
ALTER TABLE sigma_core.deposito_trabajo_merito
  DROP CONSTRAINT IF EXISTS ck_deposito_copia_digital_obligatoria;
ALTER TABLE sigma_core.deposito_trabajo_merito
  ADD CONSTRAINT ck_deposito_copia_digital_obligatoria CHECK (copia_digital = true);

CREATE OR REPLACE FUNCTION sigma_core.fn_validate_deposito_ejemplares()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
DECLARE
  v_es_oposicion boolean;
BEGIN
  SELECT (
    EXISTS (
      SELECT 1
      FROM sigma_core.jurado j
      WHERE j.id_trabajo_merito = NEW.id_trabajo_merito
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
ALTER FUNCTION sigma_core.fn_validate_deposito_ejemplares() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_validate_deposito_ejemplares ON sigma_core.deposito_trabajo_merito;
CREATE TRIGGER trg_validate_deposito_ejemplares
  BEFORE INSERT OR UPDATE ON sigma_core.deposito_trabajo_merito
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_deposito_ejemplares();

-- 1.11 Revalidación de depósitos ante reclasificación de trámite a oposición (RCO Art. 16 / ICO Norma 16)
CREATE OR REPLACE FUNCTION sigma_core.fn_validate_tramite_reclasificacion_depositos()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, sigma_core
AS $$
BEGIN
  IF TG_TABLE_NAME = 'tramite' THEN
    IF NEW.tipo_tramite = 'INSCRIPCION_CONCURSO' THEN
      IF EXISTS (
        SELECT 1
        FROM sigma_core.trabajo_merito tm
        JOIN sigma_core.deposito_trabajo_merito dtm ON dtm.id_trabajo_merito = tm.id_trabajo_merito
        WHERE tm.id_tramite = NEW.id_tramite
          AND dtm.ejemplares_impresos < 3
      ) THEN
        RAISE EXCEPTION 'RCO Art. 16 / ICO Norma 16: no se puede clasificar el trámite como oposición con depósitos previos de menos de 3 ejemplares impresos';
      END IF;
    END IF;
  ELSIF TG_TABLE_NAME = 'inscripcion_concurso' THEN
    IF EXISTS (
      SELECT 1
      FROM sigma_core.trabajo_merito tm
      JOIN sigma_core.deposito_trabajo_merito dtm ON dtm.id_trabajo_merito = tm.id_trabajo_merito
      WHERE tm.id_tramite = NEW.id_tramite
        AND dtm.ejemplares_impresos < 3
    ) THEN
      RAISE EXCEPTION 'RCO Art. 16 / ICO Norma 16: no se puede clasificar el trámite como oposición con depósitos previos de menos de 3 ejemplares impresos';
    END IF;
  ELSIF TG_TABLE_NAME = 'trabajo_merito' THEN
    IF EXISTS (
      SELECT 1
      FROM sigma_core.tramite t
      WHERE t.id_tramite = NEW.id_tramite
        AND (
          t.tipo_tramite = 'INSCRIPCION_CONCURSO'
          OR EXISTS (
            SELECT 1 FROM sigma_core.inscripcion_concurso ic WHERE ic.id_tramite = t.id_tramite
          )
        )
    ) AND EXISTS (
      SELECT 1
      FROM sigma_core.deposito_trabajo_merito dtm
      WHERE dtm.id_trabajo_merito = NEW.id_trabajo_merito
        AND dtm.ejemplares_impresos < 3
    ) THEN
      RAISE EXCEPTION 'RCO Art. 16 / ICO Norma 16: no se puede reasignar un trabajo con depósitos menores a 3 ejemplares a un trámite de oposición';
    END IF;
  ELSIF TG_TABLE_NAME = 'jurado' THEN
    IF NEW.regimen = 'OPOSICION_RCO' THEN
      IF EXISTS (
        SELECT 1
        FROM sigma_core.deposito_trabajo_merito dtm
        WHERE dtm.id_trabajo_merito = NEW.id_trabajo_merito
          AND dtm.ejemplares_impresos < 3
      ) THEN
        RAISE EXCEPTION 'RCO Art. 16 / ICO Norma 16: no se puede designar jurado de oposición sobre trabajo con depósitos menores a 3 ejemplares';
      END IF;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_validate_tramite_reclasificacion_depositos() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_validate_tramite_reclasificacion_depositos ON sigma_core.tramite;
CREATE TRIGGER trg_validate_tramite_reclasificacion_depositos
  AFTER UPDATE OF tipo_tramite ON sigma_core.tramite
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_tramite_reclasificacion_depositos();

DROP TRIGGER IF EXISTS trg_validate_inscripcion_depositos ON sigma_core.inscripcion_concurso;
CREATE TRIGGER trg_validate_inscripcion_depositos
  AFTER INSERT OR UPDATE OF id_tramite ON sigma_core.inscripcion_concurso
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_tramite_reclasificacion_depositos();

DROP TRIGGER IF EXISTS trg_validate_trabajo_reasignacion_depositos ON sigma_core.trabajo_merito;
CREATE TRIGGER trg_validate_trabajo_reasignacion_depositos
  AFTER UPDATE OF id_tramite ON sigma_core.trabajo_merito
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_tramite_reclasificacion_depositos();

DROP TRIGGER IF EXISTS trg_validate_jurado_oposicion_depositos ON sigma_core.jurado;
CREATE TRIGGER trg_validate_jurado_oposicion_depositos
  AFTER INSERT OR UPDATE OF id_trabajo_merito, regimen ON sigma_core.jurado
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validate_tramite_reclasificacion_depositos();

-- 1.12 Estado intermedio recurrible para impugnación de veredicto en oposición (RCO Art. 22)
ALTER TYPE public.estado_inscripcion_concurso ADD VALUE IF NOT EXISTS 'RECHAZADO_IMPUGNABLE';

-- =====================================================================
-- 2. Restricciones e índices nativos PostgreSQL 15 (DATA-B01)
-- =====================================================================

-- 2.1 Reemplazo de índices únicos simples por UNIQUE NULLS NOT DISTINCT
DROP INDEX IF EXISTS sigma_core.uq_dia_no_habil_fecha_sede;
CREATE UNIQUE INDEX uq_dia_no_habil_fecha_sede
  ON sigma_core.dia_no_habil (fecha, id_sede) NULLS NOT DISTINCT;

DROP INDEX IF EXISTS sigma_core.uq_division_padre_nombre;
CREATE UNIQUE INDEX uq_division_padre_nombre
  ON sigma_core.division_territorial (id_division_padre, nombre) NULLS NOT DISTINCT;

DROP INDEX IF EXISTS sigma_core.uq_regla_ingreso_variante;
CREATE UNIQUE INDEX uq_regla_ingreso_variante
  ON sigma_core.regla_ingreso_escalafon (
    id_categoria_ingreso,
    tipo_especial_aplicable,
    orden_categoria_contratado_requerida,
    vigente_desde
  ) NULLS NOT DISTINCT;

-- 2.2 Índices únicos parciales de Sprint 0
CREATE UNIQUE INDEX IF NOT EXISTS uq_persona_direccion_notificacion
  ON sigma_core.persona_direccion (id_persona)
  WHERE es_domicilio_notificacion = true;

CREATE UNIQUE INDEX IF NOT EXISTS uq_persona_telefono_principal
  ON sigma_core.persona_telefono (id_persona)
  WHERE es_principal = true;

CREATE UNIQUE INDEX IF NOT EXISTS uq_persona_correo_principal
  ON sigma_core.persona_correo (id_persona)
  WHERE es_principal = true;

CREATE UNIQUE INDEX IF NOT EXISTS uq_distribucion_acta_original
  ON sigma_core.distribucion_acta_veredicto (id_veredicto)
  WHERE es_original = true;

CREATE UNIQUE INDEX IF NOT EXISTS uq_historial_categoria_vigente
  ON sigma_core.historial_categoria (id_persona)
  WHERE fecha_fin IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_historial_dedicacion_vigente
  ON sigma_core.historial_dedicacion (id_persona)
  WHERE fecha_fin IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_adscripcion_departamento_vigente
  ON sigma_core.adscripcion_departamento (id_persona)
  WHERE fecha_fin IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_tutoria_academica_vigente
  ON sigma_core.tutoria_academica (id_persona_tutorado)
  WHERE fecha_fin IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_solicitud_ascenso_consignacion_activa
  ON sigma_core.solicitud_ascenso (id_academico_ordinario, id_regla_ascenso, fecha_consignacion)
  WHERE fecha_consignacion IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_recaudo_tramite_vigente
  ON sigma_core.recaudo_tramite (id_tramite, id_tipo_recaudo, numero_item)
  WHERE es_vigente = true;

CREATE UNIQUE INDEX IF NOT EXISTS uq_concurso_oposicion_activo
  ON sigma_core.concurso_oposicion (
    anio,
    numero_convocatoria,
    id_area_conocimiento,
    id_dedicacion_ofertada,
    id_categoria_convocada
  ) NULLS NOT DISTINCT
  WHERE estado NOT IN ('NEGADO', 'DECLARADO_DESIERTO');

CREATE UNIQUE INDEX IF NOT EXISTS uq_usuario_rol_activo
  ON sigma_sec.usuario_rol (
    id_usuario,
    id_rol_sistema,
    id_sede,
    id_departamento_academico,
    id_area_conocimiento,
    id_unidad_organizativa
  ) NULLS NOT DISTINCT
  WHERE fecha_revocacion IS NULL;

-- 2.3 Exclusión temporal EXCLUDE USING gist (daterange) en 6 tablas temporales de Sprint 0
ALTER TABLE sigma_core.historial_categoria
  DROP CONSTRAINT IF EXISTS ex_historial_categoria_rango;
ALTER TABLE sigma_core.historial_categoria
  ADD CONSTRAINT ex_historial_categoria_rango
  EXCLUDE USING gist (
    id_persona WITH =,
    daterange(fecha_inicio, COALESCE(fecha_fin, 'infinity'::date), '[]') WITH &&
  );

ALTER TABLE sigma_core.historial_dedicacion
  DROP CONSTRAINT IF EXISTS ex_historial_dedicacion_rango;
ALTER TABLE sigma_core.historial_dedicacion
  ADD CONSTRAINT ex_historial_dedicacion_rango
  EXCLUDE USING gist (
    id_persona WITH =,
    daterange(fecha_inicio, COALESCE(fecha_fin, 'infinity'::date), '[]') WITH &&
  );

ALTER TABLE sigma_core.contrato_academico
  DROP CONSTRAINT IF EXISTS ex_contrato_academico_rango;
ALTER TABLE sigma_core.contrato_academico
  ADD CONSTRAINT ex_contrato_academico_rango
  EXCLUDE USING gist (
    id_persona WITH =,
    daterange(fecha_inicio, COALESCE(fecha_fin, 'infinity'::date), '[]') WITH &&
  );

ALTER TABLE sigma_core.tutoria_academica
  DROP CONSTRAINT IF EXISTS ex_tutoria_academica_rango;
ALTER TABLE sigma_core.tutoria_academica
  ADD CONSTRAINT ex_tutoria_academica_rango
  EXCLUDE USING gist (
    id_persona_tutorado WITH =,
    daterange(fecha_designacion, COALESCE(fecha_fin, 'infinity'::date), '[]') WITH &&
  );

ALTER TABLE sigma_core.situacion_administrativa
  DROP CONSTRAINT IF EXISTS ex_situacion_administrativa_rango;
ALTER TABLE sigma_core.situacion_administrativa
  ADD CONSTRAINT ex_situacion_administrativa_rango
  EXCLUDE USING gist (
    id_persona WITH =,
    daterange(fecha_inicio, COALESCE(fecha_fin_real, fecha_fin_prevista, 'infinity'::date), '[]') WITH &&
  );

ALTER TABLE sigma_core.funcion_administrativa_academico
  DROP CONSTRAINT IF EXISTS ex_funcion_administrativa_rango;
ALTER TABLE sigma_core.funcion_administrativa_academico
  ADD CONSTRAINT ex_funcion_administrativa_rango
  EXCLUDE USING gist (
    id_persona WITH =,
    daterange(fecha_inicio, COALESCE(fecha_fin, 'infinity'::date), '[]') WITH &&
  );

-- =====================================================================
-- 3. Semillas faltantes de regla_plazo y precisión de PLAZO_ICO_APERTURA (DATA-02/B02/03)
-- =====================================================================

INSERT INTO sigma_core.regla_plazo (codigo, descripcion, tipo_tramite, cantidad, unidad, base_normativa, activa)
VALUES
  (
    'PLAZO_ICO_APERTURA',
    'Lapso operativo de inscripción de concurso de oposición (extensión operativa; sin plazo en ICO/RCO)',
    'APERTURA_CONCURSO_OPOSICION',
    15,
    'DIAS_HABILES',
    'Extensión operativa sin plazo en ICO/RCO (pendiente UNEG)',
    true
  ),
  (
    'PLAZO_RPA_ART_58_JURADO_30DH',
    'Designación del jurado de ascenso tras consignación del trabajo de mérito',
    'SOLICITUD_ASCENSO',
    30,
    'DIAS_HABILES',
    'RPA Art. 58',
    true
  ),
  (
    'PLAZO_RPA_ART_61_AVISO_1SEM',
    'Antelación mínima del aviso público de defensa del trabajo de ascenso',
    'SOLICITUD_ASCENSO',
    1,
    'SEMANAS',
    'RPA Art. 61',
    true
  ),
  (
    'PLAZO_RPA_ART_61_DEFENSA_2MES',
    'Lapso máximo para fijar y celebrar la defensa siguientes a la entrega del trabajo al jurado',
    'SOLICITUD_ASCENSO',
    2,
    'MESES',
    'RPA Art. 61',
    true
  ),
  (
    'PLAZO_RPA_ART_62_IMPOSIBILIDAD_15DC',
    'Antelación para notificar imposibilidad justificada de asistir a la defensa',
    'SOLICITUD_ASCENSO',
    15,
    'DIAS_CONTINUOS',
    'RPA Art. 62',
    true
  ),
  (
    'PLAZO_RPA_ART_63_SEGUNDA_CONV_1MES',
    'Lapso máximo para nueva convocatoria pública tras incorporación de observaciones',
    'SOLICITUD_ASCENSO',
    1,
    'MESES',
    'RPA Art. 63',
    true
  ),
  (
    'PLAZO_RPA_ART_66_ACTA_VOTO_3DH',
    'Emisión del acta por triplicado y consignación de voto salvado razonado',
    'SOLICITUD_ASCENSO',
    3,
    'DIAS_HABILES',
    'RPA Art. 66',
    true
  ),
  (
    'PLAZO_RPA_ART_67_RECHAZO_15DC',
    'Consignación del razonamiento escrito en caso de rechazo del trabajo',
    'SOLICITUD_ASCENSO',
    15,
    'DIAS_CONTINUOS',
    'RPA Art. 67',
    true
  ),
  (
    'PLAZO_RPA_ART_67_IMPUGNACION_3DH',
    'Lapso para impugnar vicios de forma ante el Consejo Académico',
    'SOLICITUD_ASCENSO',
    3,
    'DIAS_HABILES',
    'RPA Art. 67',
    true
  ),
  (
    'PLAZO_RPA_ART_192_CARTELES_15DH',
    'Término para publicar tres carteles de notificación disciplinaria en carteleras UNEG',
    'EXPEDIENTE_DISCIPLINARIO',
    15,
    'DIAS_HABILES',
    'RPA Art. 192 PU',
    true
  ),
  (
    'PLAZO_RCO_IMPUGNACION',
    'Lapso máximo para impugnar por vicios de forma el veredicto de oposición tras el acto público de defensa',
    'INSCRIPCION_CONCURSO',
    3,
    'DIAS_HABILES',
    'RCO Art. 22 / ICO Norma 22 Nota',
    true
  )
ON CONFLICT (codigo) DO UPDATE SET
  descripcion = EXCLUDED.descripcion,
  tipo_tramite = EXCLUDED.tipo_tramite,
  cantidad = EXCLUDED.cantidad,
  unidad = EXCLUDED.unidad,
  base_normativa = EXCLUDED.base_normativa,
  activa = EXCLUDED.activa;

COMMIT;
