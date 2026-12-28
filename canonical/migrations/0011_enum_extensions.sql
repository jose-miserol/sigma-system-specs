-- sigma-migration: id=0011_enum_extensions | class=EXPAND_CONTRACT | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0011_enum_extensions.sql
-- Migración no transaccional (regla PG15 split de ALTER TYPE ... ADD VALUE antes de usar los nuevos literales en 0012).
SET lock_timeout = '5s';

-- REG-RPA-ART-035 y REG-RPA-ART-179/185/186: nuevos tipos de trámite activos
ALTER TYPE public."tipo_tramite" ADD VALUE IF NOT EXISTS 'TRASLADO';
ALTER TYPE public."tipo_tramite" ADD VALUE IF NOT EXISTS 'EXPEDIENTE_DISCIPLINARIO';

-- REG-RPA-ART-169: causales taxativas de falta muy grave
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'VIOLACION_PRINCIPIOS_CONSTITUCIONALES';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'ALTERACION_ORDEN_ACADEMICO';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'FALSIFICACION_DOCUMENTAL';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'PLAGIO_ACADEMICO';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'USURPACION_FUNCIONES';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'ACOSO_O_DISCRIMINACION';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'CORRUPCION_O_SOBORNO';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'DANO_INTENCIONAL_PATRIMONIO';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'ABANDONO_INJUSTIFICADO_CARGO';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'CONDENA_PENAL_FIRME';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'REINCIDENCIA_FALTA_GRAVE';

-- REG-RPA-ART-170: causales taxativas faltantes de falta grave
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'TRES_AMONESTACIONES_EN_UN_ANO';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'NEGLIGENCIA_FUNCIONES';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'PERJUICIO_BIENES_INSTITUCIONALES';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'INCUMPLIMIENTO_OBLIGACIONES_ELECTORALES';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'DOS_FALTAS_LEVES';

-- REG-RPA-ART-171: causales taxativas de falta leve (HU-OPO-20A)
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'INASISTENCIA_INJUSTIFICADA_ACTOS';
ALTER TYPE public."causal_falta" ADD VALUE IF NOT EXISTS 'COMPORTAMIENTO_CONTRARIO_DISCIPLINA';

RESET lock_timeout;
