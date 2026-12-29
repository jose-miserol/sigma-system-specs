-- Suite pgTAP: verificación de semillas de parámetros duros tras 0013_hard_parameters_corrections.sql
BEGIN;
SELECT plan(10);

SELECT is(
  (SELECT base_normativa FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_ICO_APERTURA'),
  'Extensión operativa sin plazo en ICO/RCO (pendiente UNEG)',
  'FND-2026-0060/DATA-03: PLAZO_ICO_APERTURA sin atribución errónea a DEC-11 ni a ICO Norma 8'
);

SELECT is(
  (SELECT base_normativa FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RCO_DEFENSA'),
  'RPA Art. 41',
  'FND-2026-0061: PLAZO_RCO_DEFENSA apunta a RPA Art. 41 tras ON CONFLICT DO UPDATE'
);

SELECT is(
  (SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_63'),
  '30:DIAS_CONTINUOS',
  'PLAZO_RPA_ART_63 = 30 DIAS_CONTINUOS'
);

SELECT is(
  (SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_68'),
  '6:MESES',
  'PLAZO_RPA_ART_68 = 6 MESES'
);

SELECT is(
  (SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_70'),
  '15:DIAS_CONTINUOS',
  'PLAZO_RPA_ART_70 = 15 DIAS_CONTINUOS'
);

SELECT is(
  (SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_71'),
  '30:DIAS_HABILES',
  'PLAZO_RPA_ART_71 = 30 DIAS_HABILES'
);

SELECT is(
  (SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_179_INICIO_15DH'),
  '15:DIAS_HABILES',
  'PLAZO_RPA_ART_179_INICIO_15DH = 15 DIAS_HABILES'
);

SELECT is(
  (SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_185_PROPUESTA_10DH'),
  '10:DIAS_HABILES',
  'PLAZO_RPA_ART_185_PROPUESTA_10DH = 10 DIAS_HABILES'
);

SELECT is(
  (SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_185_INFORME_LEGAL_15DH'),
  '15:DIAS_HABILES',
  'PLAZO_RPA_ART_185_INFORME_LEGAL_15DH = 15 DIAS_HABILES'
);

SELECT is(
  (SELECT cantidad::text || ':' || unidad FROM sigma_core.regla_plazo WHERE codigo = 'PLAZO_RPA_ART_186_RESOLUCION_15DH'),
  '15:DIAS_HABILES',
  'PLAZO_RPA_ART_186_RESOLUCION_15DH = 15 DIAS_HABILES'
);

SELECT * FROM finish();
ROLLBACK;
