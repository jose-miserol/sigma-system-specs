-- Suite pgTAP: verificación de disparadores Sprint 0, restricciones PG15 (NULLS NOT DISTINCT, parciales, EXCLUDE gist) y semillas regla_plazo de 0014.
BEGIN;
SELECT plan(41);

-- 1. Existencia de las 13 funciones disparadoras Sprint 0 creadas en 0014
SELECT has_function('sigma_core', 'fn_validate_composicion_jurado', 'fn_validate_composicion_jurado existe');
SELECT has_function('sigma_core', 'fn_validate_impedimento_miembro_jurado', 'fn_validate_impedimento_miembro_jurado existe');
SELECT has_function('sigma_core', 'fn_validate_veredicto_oposicion_citas', 'fn_validate_veredicto_oposicion_citas existe');
SELECT has_function('sigma_core', 'fn_validate_veredicto_mayoria_votos', 'fn_validate_veredicto_mayoria_votos existe');
SELECT has_function('sigma_core', 'fn_prevent_mutacion_defensa_o_jurado_con_veredicto', 'fn_prevent_mutacion_defensa_o_jurado_con_veredicto existe');
SELECT has_function('sigma_core', 'fn_validate_transicion_solicitud_ascenso', 'fn_validate_transicion_solicitud_ascenso existe');
SELECT has_function('sigma_core', 'fn_prevent_reuso_trabajo_merito', 'fn_prevent_reuso_trabajo_merito existe');
SELECT has_function('sigma_core', 'fn_validate_computo_antiguedad_situacion', 'fn_validate_computo_antiguedad_situacion existe');
SELECT has_function('sigma_core', 'fn_validate_permiso_licencia_antiguedad', 'fn_validate_permiso_licencia_antiguedad existe');
SELECT has_function('sigma_core', 'fn_enforce_excedencia_pasiva_limit', 'fn_enforce_excedencia_pasiva_limit existe');
SELECT has_function('sigma_core', 'fn_enforce_coleccion_normativa_inmutable', 'fn_enforce_coleccion_normativa_inmutable existe');
SELECT has_function('sigma_core', 'fn_validate_deposito_ejemplares', 'fn_validate_deposito_ejemplares existe');
SELECT has_function('sigma_core', 'fn_validate_tramite_reclasificacion_depositos', 'fn_validate_tramite_reclasificacion_depositos existe');

-- 2. Prueba negativa UNIQUE NULLS NOT DISTINCT en dia_no_habil (feriado nacional con id_sede IS NULL)
INSERT INTO sigma_core.dia_no_habil (fecha, id_sede, tipo, descripcion)
VALUES ('2026-07-05', NULL, 'FERIADO_NACIONAL', 'Día de la Independencia');

SELECT throws_ok(
  $$INSERT INTO sigma_core.dia_no_habil (fecha, id_sede, tipo, descripcion)
    VALUES ('2026-07-05', NULL, 'FERIADO_NACIONAL', 'Duplicado con sede NULL')$$,
  '23505',
  NULL,
  'UNIQUE NULLS NOT DISTINCT impide feriados nacionales duplicados con id_sede IS NULL'
);

-- 3. Prueba negativa de inmutabilidad en coleccion_normativa aprobada
INSERT INTO sigma_core.persona (id_persona, tipo_documento, numero_documento, primer_nombre, primer_apellido, fecha_nacimiento, sexo)
VALUES
  ('11111111-1111-4111-8111-111111111111', 'V', '12345678', 'Ana', 'Perez', '1980-01-01', 'FEMENINO'),
  ('11111111-1111-4111-8111-111111111112', 'V', '12345679', 'Luis', 'Gomez', '1979-02-02', 'MASCULINO');

INSERT INTO sigma_sec.usuario (id_usuario, id_persona, nombre_usuario, hash_credencial)
VALUES
  ('22222222-2222-4222-8222-222222222222', '11111111-1111-4111-8111-111111111111', 'aperez', 'argon2id$fixture_indexador'),
  ('22222222-2222-4222-8222-222222222223', '11111111-1111-4111-8111-111111111112', 'lgomez', 'argon2id$fixture_aprobador');

INSERT INTO sigma_core.coleccion_normativa (
  id_coleccion_normativa, codigo, reglamento_fuente, version_reglamento, modelo_embeddings,
  dimension_vector, hash_sha256, fecha_indexacion, id_usuario_indexador,
  id_usuario_aprobador, fecha_aprobacion, activa
) VALUES (
  '33333333-3333-4333-8333-333333333333', 'COL-RPA-2022', 'RPA', '2022', 'text-embedding',
  768, repeat('a', 64), now(), '22222222-2222-4222-8222-222222222222',
  '22222222-2222-4222-8222-222222222223', now(), false
);

SELECT throws_ok(
  $$UPDATE sigma_core.coleccion_normativa SET hash_sha256 = repeat('b', 64)
    WHERE id_coleccion_normativa = '33333333-3333-4333-8333-333333333333'$$,
  'P0001',
  NULL,
  'fn_enforce_coleccion_normativa_inmutable rechaza mutación de hash tras aprobación'
);

SELECT throws_ok(
  $$UPDATE sigma_core.coleccion_normativa SET id_coleccion_anterior = '33333333-3333-4333-8333-333333333334'
    WHERE id_coleccion_normativa = '33333333-3333-4333-8333-333333333333'$$,
  'P0001',
  NULL,
  'fn_enforce_coleccion_normativa_inmutable rechaza alterar id_coleccion_anterior tras aprobación'
);

SELECT throws_ok(
  $$DELETE FROM sigma_core.coleccion_normativa
    WHERE id_coleccion_normativa = '33333333-3333-4333-8333-333333333333'$$,
  'P0001',
  NULL,
  'fn_enforce_coleccion_normativa_inmutable rechaza DELETE de colección aprobada'
);

INSERT INTO sigma_core.coleccion_normativa (
  id_coleccion_normativa, codigo, reglamento_fuente, version_reglamento, modelo_embeddings,
  dimension_vector, hash_sha256, fecha_indexacion, id_usuario_indexador, activa
) VALUES (
  '33333333-3333-4333-8333-333333333334', 'COL-BORRADOR', 'RPA', '2022', 'text-embedding',
  768, repeat('c', 64), now(), '22222222-2222-4222-8222-222222222222', false
);

DELETE FROM sigma_core.coleccion_normativa
WHERE id_coleccion_normativa = '33333333-3333-4333-8333-333333333334';

SELECT is(
  (SELECT count(*)::integer FROM sigma_core.coleccion_normativa WHERE id_coleccion_normativa = '33333333-3333-4333-8333-333333333334'),
  0,
  'fn_enforce_coleccion_normativa_inmutable permite DELETE de colección en borrador (RETURN OLD)'
);

-- 4. Pruebas negativas de situaciones administrativas: cómputo antigüedad sin CU, solapamiento gist y excedencia pasiva > 12 años
INSERT INTO sigma_core.personal_academico (id_persona, codigo_ficha, clasificacion_vigente, fecha_ingreso_uneg)
VALUES ('11111111-1111-4111-8111-111111111111', 'F-0001', 'ORDINARIO', '2010-01-01');

SELECT throws_ok(
  $$INSERT INTO sigma_core.situacion_administrativa (
      id_persona, tipo, estado, fecha_inicio, fecha_fin_prevista,
      aprobada_consejo_universitario, computa_antiguedad_escalafon
    ) VALUES (
      '11111111-1111-4111-8111-111111111111', 'BECA_POSTGRADO', 'APROBADO',
      '2015-01-01', '2016-01-01', false, true
    )$$,
  'P0001',
  NULL,
  'fn_validate_computo_antiguedad_situacion exige aprobación CU para cómputo de antigüedad'
);

INSERT INTO sigma_core.situacion_administrativa (
  id_situacion_administrativa, id_persona, tipo, estado, fecha_inicio, fecha_fin_real,
  aprobada_consejo_universitario, computa_antiguedad_escalafon
) VALUES (
  '44444444-4444-4444-8444-444444444444', '11111111-1111-4111-8111-111111111111',
  'EXCEDENCIA', 'CULMINADO', '2011-01-01', '2024-06-01', true, false
);

SELECT throws_ok(
  $$INSERT INTO sigma_core.situacion_administrativa (
      id_persona, tipo, estado, fecha_inicio, fecha_fin_real,
      aprobada_consejo_universitario, computa_antiguedad_escalafon
    ) VALUES (
      '11111111-1111-4111-8111-111111111111', 'PERMISO_LICENCIA', 'CULMINADO',
      '2015-01-01', '2015-06-01', true, false
    )$$,
  '23P01',
  NULL,
  'EXCLUDE USING gist rechaza rangos temporales solapados en situacion_administrativa'
);

SELECT throws_ok(
  $$INSERT INTO sigma_core.excedencia (id_situacion_administrativa, tipo_situacion, tipo, causal, cargo_o_actividad)
    VALUES ('44444444-4444-4444-8444-444444444444', 'EXCEDENCIA', 'PASIVA', 'ALTO_CARGO_ADMINISTRACION_PUBLICA', 'Director Nacional')$$,
  'P0001',
  NULL,
  'fn_enforce_excedencia_pasiva_limit rechaza excedencia pasiva > 12 años (RPA Art. 167)'
);

INSERT INTO sigma_core.situacion_administrativa (
  id_situacion_administrativa, id_persona, tipo, estado, fecha_inicio, fecha_fin_real,
  aprobada_consejo_universitario, computa_antiguedad_escalafon
) VALUES (
  '44444444-4444-4444-8444-444444444445', '11111111-1111-4111-8111-111111111111',
  'EXCEDENCIA', 'CULMINADO', '2025-01-01', '2026-01-01', true, false
);
INSERT INTO sigma_core.excedencia (id_situacion_administrativa, tipo_situacion, tipo, causal, cargo_o_actividad)
VALUES ('44444444-4444-4444-8444-444444444445', 'EXCEDENCIA', 'PASIVA', 'ALTO_CARGO_ADMINISTRACION_PUBLICA', 'Cargo Temporal');

SELECT throws_ok(
  $$UPDATE sigma_core.situacion_administrativa SET fecha_fin_real = '2040-01-01'
    WHERE id_situacion_administrativa = '44444444-4444-4444-8444-444444444445'$$,
  'P0001',
  NULL,
  'trg_enforce_excedencia_pasiva_situacion_upd impide bypass vía UPDATE de fecha_fin_real > 12 años'
);

-- 4b. Tope individual de 6 años para ALTO_CARGO_ADMINISTRACION_PUBLICA (RPA Art. 165 b) y prohibición de cómputo en ACTIVIDAD_NO_ACADEMICA (RPA Art. 53)
INSERT INTO sigma_core.personal_academico (id_persona, codigo_ficha, clasificacion_vigente, fecha_ingreso_uneg)
VALUES ('11111111-1111-4111-8111-111111111112', 'F-0002', 'ORDINARIO', '2012-01-01');

INSERT INTO sigma_core.situacion_administrativa (
  id_situacion_administrativa, id_persona, tipo, estado, fecha_inicio, fecha_fin_real,
  aprobada_consejo_universitario, computa_antiguedad_escalafon
) VALUES (
  '44444444-4444-4444-8444-444444444446', '11111111-1111-4111-8111-111111111112',
  'EXCEDENCIA', 'CULMINADO', '2017-01-01', '2024-01-01', true, false
);

SELECT throws_ok(
  $$INSERT INTO sigma_core.excedencia (id_situacion_administrativa, tipo_situacion, tipo, causal, cargo_o_actividad)
    VALUES ('44444444-4444-4444-8444-444444444446', 'EXCEDENCIA', 'PASIVA', 'ALTO_CARGO_ADMINISTRACION_PUBLICA', 'Ministro')$$,
  'P0001',
  NULL,
  'fn_enforce_excedencia_pasiva_limit rechaza alto cargo > 6 años en una sola designación (RPA Art. 165 b)'
);

INSERT INTO sigma_core.situacion_administrativa (
  id_situacion_administrativa, id_persona, tipo, estado, fecha_inicio, fecha_fin_real,
  aprobada_consejo_universitario, computa_antiguedad_escalafon
) VALUES (
  '44444444-4444-4444-8444-444444444447', '11111111-1111-4111-8111-111111111112',
  'PERMISO_LICENCIA', 'APROBADO', '2025-01-01', '2025-06-01', true, true
);

SELECT throws_ok(
  $$INSERT INTO sigma_core.permiso_licencia (
      id_situacion_administrativa, tipo_situacion, finalidad, remunerado, instancia_otorgante
    ) VALUES (
      '44444444-4444-4444-8444-444444444447', 'PERMISO_LICENCIA', 'ACTIVIDAD_NO_ACADEMICA', false, 'CONSEJO_UNIVERSITARIO'
    )$$,
  'P0001',
  NULL,
  'fn_validate_permiso_licencia_antiguedad rechaza ACTIVIDAD_NO_ACADEMICA con computa_antiguedad_escalafon=true'
);

INSERT INTO sigma_core.situacion_administrativa (
  id_situacion_administrativa, id_persona, tipo, estado, fecha_inicio, fecha_fin_real,
  aprobada_consejo_universitario, computa_antiguedad_escalafon
) VALUES (
  '44444444-4444-4444-8444-444444444448', '11111111-1111-4111-8111-111111111112',
  'PERMISO_LICENCIA', 'APROBADO', '2026-01-01', '2026-06-01', true, false
);
INSERT INTO sigma_core.permiso_licencia (
  id_situacion_administrativa, tipo_situacion, finalidad, remunerado, instancia_otorgante
) VALUES (
  '44444444-4444-4444-8444-444444444448', 'PERMISO_LICENCIA', 'ACTIVIDAD_NO_ACADEMICA', false, 'CONSEJO_UNIVERSITARIO'
);

SELECT throws_ok(
  $$UPDATE sigma_core.situacion_administrativa SET computa_antiguedad_escalafon = true
    WHERE id_situacion_administrativa = '44444444-4444-4444-8444-444444444448'$$,
  'P0001',
  NULL,
  'fn_validate_computo_antiguedad_situacion rechaza activar cómputo sobre permiso ACTIVIDAD_NO_ACADEMICA'
);

SELECT throws_ok(
  $$UPDATE sigma_core.situacion_administrativa SET computa_antiguedad_escalafon = true
    WHERE id_situacion_administrativa = '44444444-4444-4444-8444-444444444445'$$,
  'P0001',
  NULL,
  'fn_validate_computo_antiguedad_situacion rechaza activar cómputo sobre excedencia PASIVA (RPA Arts. 165-166)'
);

INSERT INTO sigma_core.situacion_administrativa (
  id_situacion_administrativa, id_persona, tipo, estado, fecha_inicio, fecha_fin_real,
  aprobada_consejo_universitario, computa_antiguedad_escalafon
) VALUES (
  '44444444-4444-4444-8444-444444444449', '11111111-1111-4111-8111-111111111112',
  'EXCEDENCIA', 'APROBADO', '2027-01-01', '2028-01-01', true, true
);

SELECT throws_ok(
  $$INSERT INTO sigma_core.excedencia (id_situacion_administrativa, tipo_situacion, tipo, causal, cargo_o_actividad)
    VALUES ('44444444-4444-4444-8444-444444444449', 'EXCEDENCIA', 'PASIVA', 'ALTO_CARGO_ADMINISTRACION_PUBLICA', 'Director')$$,
  'P0001',
  NULL,
  'fn_enforce_excedencia_pasiva_limit rechaza insertar excedencia PASIVA con computa_antiguedad_escalafon=true'
);

-- 5. Prueba negativa de índice único parcial en persona_correo (solo un correo principal por persona)
INSERT INTO sigma_core.persona_correo (id_persona, tipo, direccion_correo, es_principal)
VALUES ('11111111-1111-4111-8111-111111111111', 'INSTITUCIONAL', 'ana1@uneg.edu.ve', true);

SELECT throws_ok(
  $$INSERT INTO sigma_core.persona_correo (id_persona, tipo, direccion_correo, es_principal)
    VALUES ('11111111-1111-4111-8111-111111111111', 'PERSONAL', 'ana2@uneg.edu.ve', true)$$,
  '23505',
  NULL,
  'Índice único parcial uq_persona_correo_principal impide dos correos principales'
);

-- 6. Prueba negativa de fn_validate_deposito_ejemplares sin jurado previo (RCO Art. 16 / ICO Norma 16)
INSERT INTO sigma_core.instancia (id_instancia, codigo, nombre, tipo)
VALUES ('55555555-5555-4555-8555-555555555551', 'DEP-INF', 'Departamento de Informática', 'CONSEJO_DEPARTAMENTAL');

INSERT INTO sigma_core.tramite (id_tramite, id_persona_solicitante, codigo_expediente, tipo_tramite)
VALUES ('55555555-5555-4555-8555-555555555552', '11111111-1111-4111-8111-111111111111', 'EXP-OPO-2026-001', 'INSCRIPCION_CONCURSO');

INSERT INTO sigma_core.trabajo_merito (
  id_trabajo_merito, id_tramite, titulo, resumen, modalidad,
  fecha_consignacion, uri_documento, hash_sha256
) VALUES (
  '55555555-5555-4555-8555-555555555553', '55555555-5555-4555-8555-555555555552',
  'Trabajo de Mérito Oposición', 'Resumen de prueba', 'TRABAJO_ORIGINAL',
  '2026-06-01', 'https://uneg.edu.ve/trabajos/opo-001.pdf', repeat('d', 64)
);

SELECT throws_ok(
  $$INSERT INTO sigma_core.deposito_trabajo_merito (
      id_trabajo_merito, id_instancia_receptora, ejemplares_impresos, copia_digital, fecha_deposito
    ) VALUES (
      '55555555-5555-4555-8555-555555555553', '55555555-5555-4555-8555-555555555551',
      2, true, '2026-06-02'
    )$$,
  'P0001',
  NULL,
  'fn_validate_deposito_ejemplares rechaza < 3 ejemplares en oposición incluso antes de designar jurado'
);

INSERT INTO sigma_core.tramite (id_tramite, id_persona_solicitante, codigo_expediente, tipo_tramite)
VALUES ('55555555-5555-4555-8555-555555555554', '11111111-1111-4111-8111-111111111111', 'EXP-ASC-2026-002', 'SOLICITUD_ASCENSO');

INSERT INTO sigma_core.trabajo_merito (
  id_trabajo_merito, id_tramite, titulo, resumen, modalidad,
  fecha_consignacion, uri_documento, hash_sha256
) VALUES (
  '55555555-5555-4555-8555-555555555555', '55555555-5555-4555-8555-555555555554',
  'Trabajo Ascenso Reclasificable', 'Resumen', 'TRABAJO_ORIGINAL',
  '2026-06-01', 'https://uneg.edu.ve/trabajos/asc-002.pdf', repeat('e', 64)
);

INSERT INTO sigma_core.deposito_trabajo_merito (
  id_trabajo_merito, id_instancia_receptora, ejemplares_impresos, copia_digital, fecha_deposito
) VALUES (
  '55555555-5555-4555-8555-555555555555', '55555555-5555-4555-8555-555555555551',
  2, true, '2026-06-02'
);

SELECT throws_ok(
  $$UPDATE sigma_core.tramite SET tipo_tramite = 'INSCRIPCION_CONCURSO'
    WHERE id_tramite = '55555555-5555-4555-8555-555555555554'$$,
  'P0001',
  NULL,
  'fn_validate_tramite_reclasificacion_depositos rechaza reclasificar a oposición con < 3 ejemplares previos'
);

SELECT throws_ok(
  $$UPDATE sigma_core.trabajo_merito
    SET id_tramite = '55555555-5555-4555-8555-555555555552', numero_intento = 2, hash_sha256 = repeat('f', 64)
    WHERE id_trabajo_merito = '55555555-5555-4555-8555-555555555555'$$,
  'P0001',
  NULL,
  'trg_validate_trabajo_reasignacion_depositos rechaza reasignar trabajo con < 3 ejemplares a trámite de oposición'
);

-- 7. Verificación de las 10 semillas nuevas de regla_plazo (RPA Arts. 58, 61, 62, 63, 66, 67, 192 PU y RCO Art. 22)
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_58_JURADO_30DH'), '30:DIAS_HABILES', 'PLAZO_RPA_ART_58_JURADO_30DH = 30 DIAS_HABILES');
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_61_AVISO_1SEM'), '1:SEMANAS', 'PLAZO_RPA_ART_61_AVISO_1SEM = 1 SEMANAS');
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_61_DEFENSA_2MES'), '2:MESES', 'PLAZO_RPA_ART_61_DEFENSA_2MES = 2 MESES');
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_62_IMPOSIBILIDAD_15DC'), '15:DIAS_CONTINUOS', 'PLAZO_RPA_ART_62_IMPOSIBILIDAD_15DC = 15 DIAS_CONTINUOS');
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_63_SEGUNDA_CONV_1MES'), '1:MESES', 'PLAZO_RPA_ART_63_SEGUNDA_CONV_1MES = 1 MESES');
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_66_ACTA_VOTO_3DH'), '3:DIAS_HABILES', 'PLAZO_RPA_ART_66_ACTA_VOTO_3DH = 3 DIAS_HABILES');
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_67_RECHAZO_15DC'), '15:DIAS_CONTINUOS', 'PLAZO_RPA_ART_67_RECHAZO_15DC = 15 DIAS_CONTINUOS');
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_67_IMPUGNACION_3DH'), '3:DIAS_HABILES', 'PLAZO_RPA_ART_67_IMPUGNACION_3DH = 3 DIAS_HABILES');
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_192_CARTELES_15DH'), '15:DIAS_HABILES', 'PLAZO_RPA_ART_192_CARTELES_15DH = 15 DIAS_HABILES');
SELECT is((SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RCO_IMPUGNACION'), '3:DIAS_HABILES', 'PLAZO_RCO_IMPUGNACION = 3 DIAS_HABILES');

SELECT * FROM finish();
ROLLBACK;
