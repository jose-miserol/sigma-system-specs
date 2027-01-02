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

-- REG-RPA-ART-012 y artículos 169 a 171. Se valida la pareja declarada, nunca se infiere una falta de un hecho.
-- Los dos códigos históricos se conservan para consultar expedientes previos sin reclasificarlos.
CREATE FUNCTION sigma_core.fn_validar_tipificacion() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND (OLD.causal, OLD.gravedad) IS NOT DISTINCT FROM (NEW.causal, NEW.gravedad) THEN
    RETURN NEW;
  END IF;
  IF NOT (
    (NEW.gravedad = 'MUY_GRAVE' AND NEW.causal IN (
      'PRINCIPIOS_DDHH_Y_CONSTITUCION',
      'INVIOLABILIDAD_INTEGRIDAD_O_DIGNIDAD',
      'NOTORIA_MALA_CONDUCTA',
      'HECHOS_CONSTITUTIVOS_DE_DELITO',
      'CESE_INJUSTIFICADO_DE_FUNCIONES',
      'INASISTENCIA_CLASES_O_INCUMPLIMIENTO_INVESTIGACION_EXTENSION',
      'FALTA_PROBIDAD_VIAS_HECHO_OFENSA_INJURIA_O_INSUBORDINACION',
      'PERJUICIO_GRAVE_AL_PATRIMONIO',
      'INSTIGACION_O_PROPAGANDA_VIOLENTA',
      'LESION_MORAL_Y_ETICA_UNIVERSITARIA',
      'REPROBACION_CONCURSO_OPOSICION',
      'DOS_FALTAS_GRAVES'
    ))
    OR
    (NEW.gravedad = 'GRAVE' AND NEW.causal IN (
      'PERMANENCIA_MAYOR_AL_DOBLE',
      'INDICE_ACADEMICO_INSUFICIENTE',
      'TRES_AMONESTACIONES_EN_UN_ANO',
      'NEGLIGENCIA_FUNCIONES',
      'FALTA_TOMA_POSESION',
      'PERJUICIO_BIENES_INSTITUCIONALES',
      'DATOS_INEXACTOS_O_INICIO_ANTICIPADO_LABOR_EXTERNA',
      'USO_INDEBIDO_PERMISO',
      'INCUMPLIMIENTO_OBLIGACIONES_ELECTORALES',
      'RECHAZO_TRABAJO_ASCENSO',
      'RECHAZO_TRABAJO_MERITO_INGRESO',
      'DOS_FALTAS_LEVES'
    ))
    OR
    (NEW.gravedad = 'LEVE' AND NEW.causal IN (
      'INASISTENCIA_INJUSTIFICADA_ACTOS',
      'COMPORTAMIENTO_CONTRARIO_DISCIPLINA'
    ))
  ) THEN
    RAISE EXCEPTION 'Tipificación sin correspondencia entre causal y gravedad'
      USING ERRCODE = '23514', CONSTRAINT = 'tipificacion_falta';
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_validar_tipificacion() OWNER TO sigma_migrator;
CREATE TRIGGER validar_tipificacion BEFORE INSERT OR UPDATE OF causal, gravedad ON sigma_core.falta_disciplinaria
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_validar_tipificacion();

-- REG-RPA-ART-195: circunstancias atenuantes o agravantes estructuradas en sanción
ALTER TABLE sigma_core."sancion_disciplinaria" ADD COLUMN "circunstancias_atenuantes_agravantes" text;

-- REG-RPA-ART-192 y REG-RPA-ART-193: vínculo disciplinario y 3 carteles en notificacion
ALTER TABLE sigma_core."notificacion" ADD COLUMN "id_falta_disciplinaria" uuid;
ALTER TABLE sigma_core."notificacion" ADD COLUMN "numero_cartel" smallint;
ALTER TABLE sigma_core."notificacion" ADD CONSTRAINT "fk_notificacion_falta_disciplinaria" FOREIGN KEY ("id_falta_disciplinaria") REFERENCES sigma_core."falta_disciplinaria" ("id_falta_disciplinaria") ON DELETE SET NULL ON UPDATE CASCADE;
CREATE INDEX "ix_notificacion_falta_disciplinaria" ON sigma_core."notificacion" ("id_falta_disciplinaria");
ALTER TABLE sigma_core."notificacion" ADD CONSTRAINT "ck_notificacion_numero_cartel" CHECK (numero_cartel IS NULL OR numero_cartel BETWEEN 1 AND 3);

-- REG-RPA-ART-015: carga académica semanal asignada en evaluacion_desempeno_detalle (DE/TC)
ALTER TABLE sigma_core."evaluacion_desempeno_detalle" ADD COLUMN "horas_carga_semanal" decimal(5,2);
ALTER TABLE sigma_core."evaluacion_desempeno_detalle" ADD CONSTRAINT "ck_eval_det_horas_carga_40" CHECK (horas_carga_semanal IS NULL OR (horas_carga_semanal >= 0 AND horas_carga_semanal <= 40));

-- REG-RPA-ART-074. El objetivo de la asesoría debe poder persistirse.
ALTER TABLE sigma_core."contrato_academico" ADD COLUMN "objetivos" text;
ALTER TABLE sigma_core."contrato_academico" ADD CONSTRAINT ck_contrato_objetivos_asesoria
  CHECK (via <> 'ASESORIA_SIN_CONCURSO' OR nullif(btrim(objetivos), '') IS NOT NULL);
-- REG-RPA-ART-072: remuneración en contrato_academico
ALTER TABLE sigma_core."contrato_academico" ADD COLUMN "monto_remuneracion" decimal(12,2);

-- REG-RPA-ART-075: verificación de prestigio universitario para extranjeros
ALTER TABLE sigma_core."experiencia_laboral" ADD COLUMN "prestigio_universitario_verificado" boolean NOT NULL DEFAULT false;

-- REG-RPA-ART-012. El tope conjunto solo abarca el componente académico en tiempo completo.
ALTER TABLE sigma_core."permiso_licencia" ADD COLUMN "horas_semanales_externas" decimal(5,2);
ALTER TABLE sigma_core."permiso_licencia" ADD COLUMN "horas_academicas_externas" decimal(5,2);
ALTER TABLE sigma_core."permiso_licencia" ADD COLUMN "carga_academica_asignada" decimal(5,2);
ALTER TABLE sigma_core."permiso_licencia" ADD COLUMN "compromisos_academicos" text;
ALTER TABLE sigma_core."permiso_licencia" ADD COLUMN "compromisos_administrativos" text;
ALTER TABLE sigma_core."permiso_licencia" ADD COLUMN "compromisos_profesionales" text;
ALTER TABLE sigma_core."permiso_licencia" ADD CONSTRAINT "ck_permiso_horas_externas_40" CHECK (
  (horas_semanales_externas is null OR horas_semanales_externas >= 0)
  AND (horas_academicas_externas is null OR (horas_semanales_externas is not null AND horas_academicas_externas between 0 AND horas_semanales_externas
  AND (horas_academicas_externas = 0 OR (carga_academica_asignada is not null AND carga_academica_asignada >= 0 AND carga_academica_asignada + horas_academicas_externas <= 40))))
  AND (compromisos_academicos is null OR horas_academicas_externas is not null)
);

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

-- Notas de las columnas incorporadas en esta migración.
COMMENT ON COLUMN sigma_core."tramite"."recaudos_traslado_completos" IS 'Verificación de los 6 recaudos de traslado (RPA Art. 35)';
COMMENT ON COLUMN sigma_core."plan_formacion"."meses_compromiso_servicio" IS 'Compromiso de servicio por el doble del tiempo financiado (RPA Art. 99 PU)';
COMMENT ON COLUMN sigma_core."plan_formacion"."requiere_resarcimiento" IS 'Obligación de resarcimiento si incumple compromiso (RPA Art. 99 PU)';
COMMENT ON COLUMN sigma_core."plan_formacion"."medidas_facilitacion" IS 'Medidas institucionales de facilitación y aplicación posterior (RPA Art. 96)';
COMMENT ON COLUMN sigma_core."falta_disciplinaria"."fecha_acuerdo_apertura" IS 'Fecha del acuerdo de apertura del expediente disciplinario (RPA Art. 179)';
COMMENT ON COLUMN sigma_core."falta_disciplinaria"."separacion_cautelar_activa" IS 'Indica separación cautelar vigente (RPA Art. 189)';
COMMENT ON COLUMN sigma_core."falta_disciplinaria"."separacion_cautelar_hasta" IS 'Fecha tope de duración estrictamente necesaria (RPA Art. 189)';
COMMENT ON COLUMN sigma_core."falta_disciplinaria"."funciones_reasignadas" IS 'Funciones administrativas o académicas reasignadas (RPA Art. 189)';
COMMENT ON COLUMN sigma_core."sancion_disciplinaria"."circunstancias_atenuantes_agravantes" IS 'Circunstancias atenuantes o agravantes valoradas (RPA Art. 195)';
COMMENT ON COLUMN sigma_core."notificacion"."id_falta_disciplinaria" IS 'FK opcional hacia falta_disciplinaria para boletas y carteles (RPA Arts. 192-193)';
COMMENT ON COLUMN sigma_core."notificacion"."numero_cartel" IS 'Número de cartel publicado (1..3 en 15 d.h., RPA Art. 192 PU)';
COMMENT ON COLUMN sigma_core."evaluacion_desempeno_detalle"."horas_carga_semanal" IS 'Horas semanales asignadas en carga académica DE/TC (RPA Art. 12 Párrafo Tercero)';
COMMENT ON COLUMN sigma_core."contrato_academico"."objetivos" IS 'Objetivos concretos para asesoría académica (RPA Art. 74)';
COMMENT ON COLUMN sigma_core."contrato_academico"."monto_remuneracion" IS 'Remuneración fijada conforme a categoría y dedicación (RPA Art. 72)';
COMMENT ON COLUMN sigma_core."experiencia_laboral"."prestigio_universitario_verificado" IS 'Verificación de institución universitaria de reconocido prestigio para extranjeros (RPA Art. 75)';
COMMENT ON COLUMN sigma_core."permiso_licencia"."horas_semanales_externas" IS 'Tiempo externo total declarado, incluidas actividades administrativas y profesionales (RPA Art. 12 P2)';
COMMENT ON COLUMN sigma_core."permiso_licencia"."horas_academicas_externas" IS 'Componente académico de los compromisos externos en tiempo completo (RPA Art. 12 P3)';
COMMENT ON COLUMN sigma_core."permiso_licencia"."carga_academica_asignada" IS 'Carga vigente verificada por la institución al evaluar la compatibilidad. No se deriva de las horas de dedicación';
COMMENT ON COLUMN sigma_core."permiso_licencia"."compromisos_academicos" IS 'Declaración académica externa';
COMMENT ON COLUMN sigma_core."permiso_licencia"."compromisos_administrativos" IS 'Declaración administrativa externa';
COMMENT ON COLUMN sigma_core."permiso_licencia"."compromisos_profesionales" IS 'Declaración profesional externa';

COMMIT;
