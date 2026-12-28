-- sigma-migration: id=0012_completeness_schema_and_seeds | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0012_completeness_schema_and_seeds.sql
-- Cierre de brechas P2_MEDIUM y P3_LOW confirmadas en auditoría de completitud PDF 276/276.
BEGIN;
SET LOCAL lock_timeout = '5s';

-- REG-RPA-ART-035: verificación de los 6 recaudos de traslado
ALTER TABLE sigma_core."tramite" ADD COLUMN "recaudos_traslado_completos" boolean NOT NULL DEFAULT false;

-- REG-RPA-ART-099 y REG-RPA-ART-096: compromiso de servicio doble tiempo / resarcimiento y medidas de facilitación
ALTER TABLE sigma_core."plan_formacion" ADD COLUMN "meses_compromiso_servicio" smallint;
ALTER TABLE sigma_core."plan_formacion" ADD COLUMN "requiere_resarcimiento" boolean NOT NULL DEFAULT false;
ALTER TABLE sigma_core."plan_formacion" ADD COLUMN "medidas_facilitacion" text;

-- REG-RPA-ART-179 y REG-RPA-ART-189: acuerdo de apertura y separación cautelar disciplinaria
ALTER TABLE sigma_core."falta_disciplinaria" ADD COLUMN "fecha_acuerdo_apertura" date;
ALTER TABLE sigma_core."falta_disciplinaria" ADD COLUMN "separacion_cautelar_activa" boolean NOT NULL DEFAULT false;
ALTER TABLE sigma_core."falta_disciplinaria" ADD COLUMN "separacion_cautelar_hasta" date;
ALTER TABLE sigma_core."falta_disciplinaria" ADD COLUMN "funciones_reasignadas" varchar(300);

-- REG-RPA-ART-195: circunstancias atenuantes o agravantes estructuradas en sanción
ALTER TABLE sigma_core."sancion_disciplinaria" ADD COLUMN "circunstancias_atenuantes_agravantes" text;

-- REG-RPA-ART-192 y REG-RPA-ART-193: vínculo disciplinario y 3 carteles en notificacion
ALTER TABLE sigma_core."notificacion" ADD COLUMN "id_falta_disciplinaria" uuid;
ALTER TABLE sigma_core."notificacion" ADD COLUMN "numero_cartel" smallint;
ALTER TABLE sigma_core."notificacion" ADD CONSTRAINT "fk_notificacion_falta_disciplinaria" FOREIGN KEY ("id_falta_disciplinaria") REFERENCES sigma_core."falta_disciplinaria" ("id_falta_disciplinaria");
ALTER TABLE sigma_core."notificacion" ADD CONSTRAINT "ck_notificacion_numero_cartel" CHECK (numero_cartel IS NULL OR numero_cartel BETWEEN 1 AND 3);

-- REG-RPA-ART-015: carga académica semanal asignada en evaluacion_desempeno_detalle (DE/TC)
ALTER TABLE sigma_core."evaluacion_desempeno_detalle" ADD COLUMN "horas_carga_semanal" decimal(5,2);
ALTER TABLE sigma_core."evaluacion_desempeno_detalle" ADD CONSTRAINT "ck_eval_det_horas_carga_40" CHECK (horas_carga_semanal IS NULL OR (horas_carga_semanal >= 0 AND horas_carga_semanal <= 40));

-- REG-RPA-ART-072: remuneración en contrato_academico
ALTER TABLE sigma_core."contrato_academico" ADD COLUMN "monto_remuneracion" decimal(12,2);

-- REG-RPA-ART-075: verificación de prestigio universitario para extranjeros
ALTER TABLE sigma_core."experiencia_laboral" ADD COLUMN "prestigio_universitario_verificado" boolean NOT NULL DEFAULT false;

-- REG-RPA-ART-012: control de tope de 40 h semanales totales para labor externa remunerada
ALTER TABLE sigma_core."permiso_licencia" ADD COLUMN "horas_semanales_externas" smallint;
ALTER TABLE sigma_core."permiso_licencia" ADD CONSTRAINT "ck_permiso_horas_externas_40" CHECK (horas_semanales_externas IS NULL OR (horas_semanales_externas >= 0 AND horas_semanales_externas <= 40));

-- Semillas deterministas de plazos EFSM y disciplinarios (REG-RPA-ART-063/068/070/071/179/185/186, ICO, RCO)
INSERT INTO sigma_core.regla_plazo (codigo, descripcion, tipo_tramite, cantidad, unidad, base_normativa, activa)
VALUES
  ('PLAZO_RPA_ART_63', 'Subsanación de mejoras del trabajo de ascenso', 'SOLICITUD_ASCENSO', 30, 'DIAS_CONTINUOS', 'RPA Art. 63', true),
  ('PLAZO_RPA_ART_68', 'Consignación de nuevo trabajo tras primer rechazo', 'SOLICITUD_ASCENSO', 6, 'MESES', 'RPA Art. 68', true),
  ('PLAZO_RPA_ART_70', 'Depósito de ejemplares aprobados en UPP y Departamento', 'SOLICITUD_ASCENSO', 15, 'DIAS_CONTINUOS', 'RPA Art. 70', true),
  ('PLAZO_RPA_ART_71', 'Elevación de acta veredicto del VRA al CU', 'SOLICITUD_ASCENSO', 30, 'DIAS_HABILES', 'RPA Art. 71', true),
  ('PLAZO_ICO_APERTURA', 'Lapso de inscripción de concurso de oposición', 'APERTURA_CONCURSO_OPOSICION', 15, 'DIAS_HABILES', 'ICO Norma 8', true),
  ('PLAZO_RCO_DEFENSA', 'Subsanación y defensa del trabajo de mérito en oposición', 'INSCRIPCION_CONCURSO', 1, 'MESES', 'RCO Art. 26', true),
  ('PLAZO_RPA_ART_179_INICIO_15DH', 'Inicio del expediente disciplinario tras acuerdo de apertura', 'EXPEDIENTE_DISCIPLINARIO', 15, 'DIAS_HABILES', 'RPA Art. 179', true),
  ('PLAZO_RPA_ART_185_PROPUESTA_10DH', 'Elaboración de propuesta de decisión por el Instructor', 'EXPEDIENTE_DISCIPLINARIO', 10, 'DIAS_HABILES', 'RPA Art. 185', true),
  ('PLAZO_RPA_ART_185_INFORME_LEGAL_15DH', 'Emisión de informe legal por Consultoría Jurídica', 'EXPEDIENTE_DISCIPLINARIO', 15, 'DIAS_HABILES', 'RPA Art. 185', true),
  ('PLAZO_RPA_ART_186_RESOLUCION_15DH', 'Resolución sancionadora motivada del Rector', 'EXPEDIENTE_DISCIPLINARIO', 15, 'DIAS_HABILES', 'RPA Art. 186', true)
ON CONFLICT (codigo) DO NOTHING;

COMMIT;
