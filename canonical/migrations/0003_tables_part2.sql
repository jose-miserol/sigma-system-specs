-- sigma-migration: id=0003_tables_part2 | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0003_tables_part2.sql
-- Fuente canónica: canonical/schema.dbml (exportado con @dbml/core 13.1.1 para PostgreSQL 15)

BEGIN;
SET LOCAL lock_timeout = '5s';
CREATE TABLE "actividad_auxiliar_academico" (
  "id_actividad_auxiliar" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona_auxiliar" uuid NOT NULL,
  "id_persona_supervisor" uuid NOT NULL,
  "tipo_actividad" tipo_actividad_auxiliar NOT NULL,
  "descripcion" varchar(300) NOT NULL,
  "fecha_actividad" date NOT NULL,
  "horas_dedicadas" decimal(5,2) NOT NULL,
  "validado_por_supervisor" boolean NOT NULL DEFAULT false,
  "fecha_validacion" timestamptz,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_actividad_auxiliar_horas_pos" CHECK (horas_dedicadas > 0),
  CONSTRAINT "ck_actividad_auxiliar_sup_dist" CHECK (id_persona_auxiliar <> id_persona_supervisor),
  CONSTRAINT "ck_actividad_auxiliar_val_fecha" CHECK (validado_por_supervisor = false or fecha_validacion is not null)
);

CREATE TABLE "evaluacion_desempeno_detalle" (
  "id_evaluacion_desempeno_academico" uuid NOT NULL,
  "dimension" dimension_evaluacion_academica NOT NULL,
  "calificacion" decimal(4,2) NOT NULL,
  "ponderacion" decimal(5,2) NOT NULL,
  "observacion" varchar(300),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_eval_det_calificacion_1_10" CHECK (calificacion between 1 and 10),
  CONSTRAINT "ck_eval_det_ponderacion_100" CHECK (ponderacion > 0 and ponderacion <= 100),
  PRIMARY KEY ("id_evaluacion_desempeno_academico", "dimension")
);

CREATE TABLE "periodo_observacion_desempeno" (
  "id_evaluacion_desempeno_academico" uuid PRIMARY KEY,
  "id_acto_administrativo" uuid,
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date NOT NULL,
  "plan_especial_trabajo" text NOT NULL,
  "resultado" resultado_observacion_desempeno NOT NULL DEFAULT 'EN_CURSO',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_observacion_desempeno_fechas" CHECK (fecha_fin > fecha_inicio)
);

CREATE TABLE "situacion_administrativa" (
  "id_situacion_administrativa" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_acto_administrativo" uuid,
  "tipo" tipo_situacion_administrativa NOT NULL,
  "estado" estado_situacion_administrativa NOT NULL DEFAULT 'SOLICITADO',
  "fecha_inicio" date NOT NULL,
  "fecha_fin_prevista" date,
  "fecha_fin_real" date,
  "aprobada_consejo_universitario" boolean NOT NULL DEFAULT false,
  "es_evento_internacional" boolean NOT NULL DEFAULT false,
  "computa_antiguedad_escalafon" boolean NOT NULL DEFAULT false,
  "observacion" varchar(300),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_situacion_fin_prevista" CHECK (fecha_fin_prevista is null or fecha_fin_prevista >= fecha_inicio),
  CONSTRAINT "ck_situacion_fin_real" CHECK (fecha_fin_real is null or fecha_fin_real >= fecha_inicio),
  CONSTRAINT "ck_situacion_evento_internacional" CHECK (tipo = 'EVENTO_ESTANCIA_ACADEMICA' or es_evento_internacional = false),
  CONSTRAINT "ck_situacion_antiguedad_cu_art56" CHECK (computa_antiguedad_escalafon = false or aprobada_consejo_universitario = true or (tipo = 'EVENTO_ESTANCIA_ACADEMICA' and es_evento_internacional = false))
);

CREATE TABLE "permiso_licencia" (
  "id_situacion_administrativa" uuid PRIMARY KEY,
  "tipo_situacion" tipo_situacion_administrativa NOT NULL DEFAULT 'PERMISO_LICENCIA',
  "finalidad" finalidad_permiso NOT NULL,
  "remunerado" boolean NOT NULL,
  "instancia_otorgante" instancia_otorgante_permiso NOT NULL,
  "tiene_visto_bueno_unidad" boolean,
  "es_prorroga" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_permiso_licencia_tipo" CHECK (tipo_situacion = 'PERMISO_LICENCIA')
);

CREATE TABLE "comision_servicio" (
  "id_situacion_administrativa" uuid PRIMARY KEY,
  "tipo_situacion" tipo_situacion_administrativa NOT NULL DEFAULT 'COMISION_SERVICIO',
  "organismo_receptor" varchar(200) NOT NULL,
  "objeto" varchar(300) NOT NULL,
  "lugar" varchar(150) NOT NULL,
  "cargo_o_funcion" varchar(150) NOT NULL,
  "es_prorroga" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_comision_servicio_tipo" CHECK (tipo_situacion = 'COMISION_SERVICIO')
);

CREATE TABLE "excedencia" (
  "id_situacion_administrativa" uuid PRIMARY KEY,
  "tipo_situacion" tipo_situacion_administrativa NOT NULL DEFAULT 'EXCEDENCIA',
  "tipo" tipo_excedencia NOT NULL,
  "causal" causal_excedencia NOT NULL,
  "cargo_o_actividad" varchar(200) NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_excedencia_tipo_situacion" CHECK (tipo_situacion = 'EXCEDENCIA'),
  CONSTRAINT "ck_excedencia_tipo_causal" CHECK ((tipo = 'ACTIVA' and causal in ('INVESTIGACION_EXCEPCIONAL', 'DOCENCIA_CONDICIONES_ESPECIALES', 'MISION_OFICIAL_EDUCACION')) or (tipo = 'PASIVA' and causal in ('CARGO_DE_ELECCION_POPULAR', 'ALTO_CARGO_ADMINISTRACION_PUBLICA')))
);

CREATE TABLE "falta_disciplinaria" (
  "id_falta_disciplinaria" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_tramite" uuid,
  "gravedad" gravedad_falta NOT NULL,
  "causal" causal_falta NOT NULL,
  "descripcion" varchar(400) NOT NULL,
  "fecha_conocimiento" date NOT NULL,
  "contra_patrimonio_nacional" boolean NOT NULL DEFAULT false,
  "estado_expediente" estado_expediente_disciplinario NOT NULL DEFAULT 'DETECTADA',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "sancion_disciplinaria" (
  "id_falta_disciplinaria" uuid PRIMARY KEY,
  "id_acto_administrativo" uuid,
  "tipo" tipo_sancion NOT NULL,
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date,
  "notificada_otras_ies" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_sancion_suspension_fin" CHECK (tipo <> 'SUSPENSION' or fecha_fin is not null),
  CONSTRAINT "ck_sancion_fechas" CHECK (fecha_fin is null or fecha_fin > fecha_inicio)
);

CREATE TABLE "evaluacion_elegibilidad" (
  "id_evaluacion_elegibilidad" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "tipo_proceso" tipo_proceso_elegibilidad NOT NULL DEFAULT 'ASCENSO',
  "id_regla_ascenso" uuid,
  "id_regla_ingreso_escalafon" uuid,
  "id_ejecucion_agente" uuid,
  "fecha_corte" date NOT NULL,
  "secuencia_corte" smallint NOT NULL DEFAULT 1,
  "dias_permanencia_bruta" integer NOT NULL,
  "dias_no_computables" integer NOT NULL,
  "dias_efectivos_equivalentes" integer NOT NULL,
  "cumple_tiempo_minimo" boolean NOT NULL,
  "cumple_titulo" boolean NOT NULL,
  "cumple_desempeno" boolean NOT NULL,
  "cumple_plan_formacion" boolean NOT NULL,
  "cumple_postgrado_o_exoneracion" boolean,
  "cumple_tutoria" boolean,
  "excede_doble_del_tiempo" boolean NOT NULL DEFAULT false,
  "fecha_elegibilidad_estimada" date,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_elegibilidad_secuencia_pos" CHECK (secuencia_corte >= 1),
  CONSTRAINT "ck_elegibilidad_dias_no_negativos" CHECK (dias_permanencia_bruta >= 0 and dias_no_computables >= 0 and dias_efectivos_equivalentes >= 0),
  CONSTRAINT "ck_elegibilidad_descuento_valido" CHECK (dias_no_computables <= dias_permanencia_bruta),
  CONSTRAINT "ck_elegibilidad_regla_excluyente" CHECK ((tipo_proceso = 'ASCENSO' and id_regla_ascenso is not null and id_regla_ingreso_escalafon is null) or (tipo_proceso = 'OPOSICION' and id_regla_ingreso_escalafon is not null and id_regla_ascenso is null)),
  CONSTRAINT "ck_elegibilidad_campos_oposicion" CHECK ((tipo_proceso = 'ASCENSO' and cumple_postgrado_o_exoneracion is null and cumple_tutoria is null) or (tipo_proceso = 'OPOSICION' and cumple_postgrado_o_exoneracion is not null and cumple_tutoria is not null))
);

CREATE TABLE "tramite" (
  "id_tramite" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona_solicitante" uuid NOT NULL,
  "codigo_expediente" varchar(30) UNIQUE NOT NULL,
  "tipo_tramite" tipo_tramite NOT NULL,
  "fecha_apertura" timestamptz NOT NULL DEFAULT (now()),
  "fecha_cierre" timestamptz,
  "observacion" varchar(400),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_tramite_fechas" CHECK (fecha_cierre is null or fecha_cierre >= fecha_apertura)
);

CREATE TABLE "decision_instancia" (
  "id_decision_instancia" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_tramite" uuid NOT NULL,
  "id_acto_administrativo" uuid NOT NULL,
  "id_intervencion_humana" uuid,
  "secuencia" smallint NOT NULL,
  "tipo_decision" tipo_decision NOT NULL,
  "resultado" resultado_decision NOT NULL,
  "observacion" varchar(400),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_decision_secuencia_positiva" CHECK (secuencia > 0)
);

CREATE TABLE "tipo_recaudo" (
  "id_tipo_recaudo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(40) UNIQUE NOT NULL,
  "nombre" varchar(150) NOT NULL,
  "descripcion" varchar(400),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "requisito_recaudo" (
  "tipo_tramite" tipo_tramite NOT NULL,
  "id_tipo_recaudo" uuid NOT NULL,
  "obligatorio" boolean NOT NULL DEFAULT true,
  "base_normativa" varchar(100) NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  PRIMARY KEY ("tipo_tramite", "id_tipo_recaudo")
);

CREATE TABLE "recaudo_tramite" (
  "id_recaudo_tramite" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_tramite" uuid NOT NULL,
  "id_tipo_recaudo" uuid NOT NULL,
  "id_usuario_verificador" uuid,
  "id_ejecucion_agente_auditor" uuid,
  "nombre_archivo" varchar(250) NOT NULL,
  "uri_archivo" varchar(500) NOT NULL,
  "hash_sha256" char(64) NOT NULL,
  "fecha_consignacion" timestamptz NOT NULL DEFAULT (now()),
  "verificado" boolean,
  "fecha_verificacion" timestamptz,
  "observacion" varchar(400),
  "numero_item" smallint NOT NULL DEFAULT 1,
  "numero_version" smallint NOT NULL DEFAULT 1,
  "id_recaudo_anterior" uuid,
  "es_vigente" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_recaudo_item_positivo" CHECK (numero_item >= 1),
  CONSTRAINT "ck_recaudo_version_positiva" CHECK (numero_version >= 1),
  CONSTRAINT "ck_recaudo_no_autosubsanacion" CHECK (id_recaudo_anterior is null or id_recaudo_anterior <> id_recaudo_tramite),
  CONSTRAINT "ck_recaudo_cadena_version" CHECK ((numero_version = 1) = (id_recaudo_anterior is null)),
  CONSTRAINT "ck_recaudo_verificacion_fecha" CHECK (verificado is null or fecha_verificacion is not null)
);

CREATE TABLE "evento_tramite" (
  "id_evento_tramite" uuid NOT NULL DEFAULT (gen_random_uuid()),
  "id_tramite" uuid NOT NULL,
  "tipo_actor" tipo_actor_auditoria NOT NULL DEFAULT 'HUMANO',
  "id_usuario" uuid,
  "id_ejecucion_agente" uuid,
  "tipo_evento" varchar(60) NOT NULL,
  "estado_anterior" varchar(40),
  "estado_nuevo" varchar(40) NOT NULL,
  "detalle" jsonb,
  "prev_hash" char(64),
  "row_hash" char(64) NOT NULL,
  "fecha_evento" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_evento_tramite_actor" CHECK ((tipo_actor = 'HUMANO' and id_usuario is not null and id_ejecucion_agente is null) or (tipo_actor = 'AGENTE' and id_ejecucion_agente is not null and id_usuario is null) or (tipo_actor = 'SISTEMA' and id_usuario is null and id_ejecucion_agente is null)),
  PRIMARY KEY ("id_evento_tramite", "fecha_evento")
);

CREATE TABLE "solicitud_ascenso" (
  "id_tramite" uuid PRIMARY KEY,
  "tipo_tramite" tipo_tramite NOT NULL DEFAULT 'SOLICITUD_ASCENSO',
  "id_academico_ordinario" uuid NOT NULL,
  "id_regla_ascenso" uuid NOT NULL,
  "id_area_conocimiento" uuid NOT NULL,
  "id_evaluacion_elegibilidad" uuid,
  "fecha_consignacion" date,
  "estado" estado_solicitud_ascenso NOT NULL DEFAULT 'BORRADOR',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_solicitud_ascenso_tipo_tramite" CHECK (tipo_tramite = 'SOLICITUD_ASCENSO'),
  CONSTRAINT "ck_solicitud_ascenso_consignacion" CHECK (estado in ('BORRADOR', 'DESISTIDA') or fecha_consignacion is not null)
);

CREATE TABLE "concurso_oposicion" (
  "id_tramite" uuid PRIMARY KEY,
  "tipo_tramite" tipo_tramite NOT NULL DEFAULT 'APERTURA_CONCURSO_OPOSICION',
  "id_area_conocimiento" uuid NOT NULL,
  "id_categoria_convocada" uuid,
  "id_dedicacion_ofertada" uuid NOT NULL,
  "anio" smallint NOT NULL,
  "numero_convocatoria" smallint NOT NULL,
  "numero_cargos" smallint NOT NULL DEFAULT 1,
  "justificacion_necesidad" text NOT NULL,
  "disponibilidad_presupuestaria" boolean NOT NULL DEFAULT false,
  "fecha_publicacion" date,
  "fecha_inicio_inscripcion" date,
  "fecha_fin_inscripcion" date,
  "estado" estado_concurso_oposicion NOT NULL DEFAULT 'PROPUESTO',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_concurso_dos_anuales" CHECK (numero_convocatoria in (1, 2)),
  CONSTRAINT "ck_concurso_cargos_positivos" CHECK (numero_cargos > 0),
  CONSTRAINT "ck_concurso_tipo_tramite" CHECK (tipo_tramite = 'APERTURA_CONCURSO_OPOSICION'),
  CONSTRAINT "ck_concurso_lapso_inscripcion" CHECK (fecha_fin_inscripcion is null or (fecha_inicio_inscripcion is not null and fecha_fin_inscripcion >= fecha_inicio_inscripcion))
);

CREATE TABLE "inscripcion_concurso" (
  "id_tramite" uuid PRIMARY KEY,
  "tipo_tramite" tipo_tramite NOT NULL DEFAULT 'INSCRIPCION_CONCURSO',
  "id_tramite_concurso" uuid NOT NULL,
  "id_academico_especial" uuid NOT NULL,
  "id_regla_ingreso_aplicada" uuid,
  "id_evaluacion_elegibilidad" uuid,
  "id_categoria_ubicacion" uuid,
  "exonerado_requisito_postgrado" boolean NOT NULL DEFAULT false,
  "causal_exoneracion" causal_exoneracion_postgrado NOT NULL DEFAULT 'NINGUNA',
  "id_titulo_exoneracion" uuid,
  "id_credencial_exoneracion" uuid,
  "fecha_cumplimiento_requisitos" date,
  "estado" estado_inscripcion_concurso NOT NULL DEFAULT 'INSCRITA',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_inscripcion_tipo_tramite" CHECK (tipo_tramite = 'INSCRIPCION_CONCURSO'),
  CONSTRAINT "ck_inscripcion_exoneracion_coherente" CHECK ((exonerado_requisito_postgrado = false and causal_exoneracion = 'NINGUNA' and id_titulo_exoneracion is null and id_credencial_exoneracion is null) or (exonerado_requisito_postgrado = true and causal_exoneracion = 'PPI_PEII_NIVEL_I_O_SUPERIOR' and id_credencial_exoneracion is not null and id_titulo_exoneracion is null) or (exonerado_requisito_postgrado = true and causal_exoneracion not in ('NINGUNA', 'PPI_PEII_NIVEL_I_O_SUPERIOR') and id_titulo_exoneracion is not null and id_credencial_exoneracion is null))
);

CREATE TABLE "trabajo_merito" (
  "id_trabajo_merito" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_tramite" uuid NOT NULL,
  "id_titulo_academico" uuid,
  "id_tutoria_academica" uuid,
  "numero_intento" smallint NOT NULL DEFAULT 1,
  "titulo" varchar(400) NOT NULL,
  "resumen" text NOT NULL,
  "modalidad" modalidad_trabajo_merito NOT NULL,
  "enfoque" enfoque_metodologico,
  "producido_en_categoria_vigente" boolean NOT NULL DEFAULT true,
  "cumple_normas_apa" boolean NOT NULL DEFAULT true,
  "declaracion_originalidad" boolean NOT NULL DEFAULT true,
  "es_reproduccion_publicacion_previa" boolean NOT NULL DEFAULT false,
  "es_producto_proyecto_institucional_obligatorio" boolean NOT NULL DEFAULT false,
  "es_derivado_autonomo_proyecto_institucional" boolean NOT NULL DEFAULT false,
  "fecha_consignacion" date NOT NULL,
  "uri_documento" varchar(500) NOT NULL,
  "hash_sha256" char(64) NOT NULL,
  "estado" estado_trabajo_merito NOT NULL DEFAULT 'CONSIGNADO',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_trabajo_max_dos_intentos" CHECK (numero_intento in (1, 2)),
  CONSTRAINT "ck_trabajo_modalidad_titulo" CHECK ((modalidad = 'TRABAJO_ORIGINAL') = (id_titulo_academico is null)),
  CONSTRAINT "ck_trabajo_proyecto_derivado_excluyente" CHECK (not (es_producto_proyecto_institucional_obligatorio and es_derivado_autonomo_proyecto_institucional))
);

CREATE TABLE "deposito_trabajo_merito" (
  "id_deposito_trabajo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_trabajo_merito" uuid NOT NULL,
  "id_instancia_receptora" uuid NOT NULL,
  "ejemplares_impresos" smallint NOT NULL DEFAULT 1,
  "copia_digital" boolean NOT NULL DEFAULT true,
  "fecha_deposito" date NOT NULL,
  "uri_constancia" varchar(500),
  "verificado_jefe_departamento" boolean NOT NULL DEFAULT false,
  "fecha_verificacion" date,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_deposito_ejemplares_positivos" CHECK (ejemplares_impresos >= 1),
  CONSTRAINT "ck_deposito_fecha_verificacion" CHECK (fecha_verificacion is null or fecha_verificacion >= fecha_deposito)
);

CREATE TABLE "coautor_trabajo_merito" (
  "id_trabajo_merito" uuid NOT NULL,
  "id_persona" uuid NOT NULL,
  "porcentaje_participacion" decimal(5,2) NOT NULL,
  "descripcion_aporte" varchar(400) NOT NULL,
  "uri_documento_deslinde" varchar(500) NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_coautor_pct_0_100" CHECK (porcentaje_participacion > 0 and porcentaje_participacion < 100),
  PRIMARY KEY ("id_trabajo_merito", "id_persona")
);

CREATE TABLE "postulacion_jurado" (
  "id_trabajo_merito" uuid NOT NULL,
  "id_persona" uuid NOT NULL,
  "origen" origen_postulacion_jurado NOT NULL,
  "orden_terna" smallint,
  "sintesis_curricular" text NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_postulacion_orden_terna" CHECK ((origen = 'TERNA_ASPIRANTE' and orden_terna is not null and orden_terna between 1 and 3) or (origen <> 'TERNA_ASPIRANTE' and orden_terna is null)),
  PRIMARY KEY ("id_trabajo_merito", "id_persona")
);

CREATE TABLE "jurado" (
  "id_jurado" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_trabajo_merito" uuid UNIQUE NOT NULL,
  "id_acto_designacion" uuid NOT NULL,
  "regimen" regimen_jurado NOT NULL,
  "fecha_entrega_trabajo" date,
  "fecha_fijacion_cronograma" date,
  "fecha_remision_expediente_vra" date,
  "es_ratificacion" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_jurado_cronograma_post_entrega" CHECK (fecha_fijacion_cronograma is null or fecha_entrega_trabajo is null or fecha_fijacion_cronograma >= fecha_entrega_trabajo),
  CONSTRAINT "ck_jurado_remision_post_entrega" CHECK (fecha_remision_expediente_vra is null or fecha_entrega_trabajo is null or fecha_remision_expediente_vra >= fecha_entrega_trabajo)
);

CREATE TABLE "miembro_jurado" (
  "id_miembro_jurado" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_jurado" uuid NOT NULL,
  "id_persona" uuid NOT NULL,
  "id_categoria_escalafon" uuid NOT NULL,
  "id_institucion_procedencia" uuid,
  "tipo" tipo_miembro_jurado NOT NULL,
  "origen_designacion" origen_designacion_miembro_jurado NOT NULL,
  "es_presidente" boolean NOT NULL DEFAULT false,
  "estado" estado_miembro_jurado NOT NULL DEFAULT 'DESIGNADO',
  "causa_inasistencia" causa_inasistencia_jurado,
  "motivo_excusa_o_impedimento" varchar(300),
  "fecha_notificacion_imposibilidad" date,
  "destinatario_notificacion_imposibilidad" destinatario_notificacion_imposibilidad,
  "id_miembro_sustituido" uuid,
  "id_acto_reasignacion_presidencia" uuid,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_presidente_es_principal" CHECK (es_presidente = false or tipo = 'PRINCIPAL'),
  CONSTRAINT "ck_miembro_no_autosustitucion" CHECK (id_miembro_sustituido is null or id_miembro_sustituido <> id_miembro_jurado),
  CONSTRAINT "ck_miembro_imposibilidad_fecha" CHECK (destinatario_notificacion_imposibilidad is null or fecha_notificacion_imposibilidad is not null),
  CONSTRAINT "ck_miembro_reasignacion_presidente" CHECK (id_acto_reasignacion_presidencia is null or es_presidente = true)
);

CREATE TABLE "devolucion_mejora" (
  "id_devolucion_mejora" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_trabajo_merito" uuid NOT NULL,
  "id_miembro_jurado" uuid NOT NULL,
  "fecha_entrega_observaciones" date NOT NULL,
  "observaciones" text NOT NULL,
  "fecha_consignacion_correccion" date,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_devolucion_fechas" CHECK (fecha_consignacion_correccion is null or fecha_consignacion_correccion >= fecha_entrega_observaciones)
);

CREATE TABLE "defensa" (
  "id_defensa" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_trabajo_merito" uuid NOT NULL,
  "id_sede" uuid NOT NULL,
  "numero_convocatoria" smallint NOT NULL DEFAULT 1,
  "fecha_anuncio_publico" date NOT NULL,
  "fecha_hora_programada" timestamptz NOT NULL,
  "lugar" varchar(150) NOT NULL,
  "fecha_hora_realizacion" timestamptz,
  "duracion_exposicion_min" smallint,
  "estado" estado_defensa NOT NULL DEFAULT 'CONVOCADA',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_defensa_duracion_1_45" CHECK (duracion_exposicion_min between 1 and 45),
  CONSTRAINT "ck_defensa_convocatoria_1_2" CHECK (numero_convocatoria in (1, 2)),
  CONSTRAINT "ck_defensa_post_anuncio_7d" CHECK ((fecha_hora_programada at time zone 'America/Caracas')::date >= fecha_anuncio_publico + 7),
  CONSTRAINT "ck_defensa_realizada_completa" CHECK (estado <> 'REALIZADA' or (fecha_hora_realizacion is not null and duracion_exposicion_min is not null))
);

CREATE TABLE "veredicto" (
  "id_veredicto" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_defensa" uuid UNIQUE NOT NULL,
  "resultado" resultado_veredicto NOT NULL,
  "numero_acta" varchar(30) UNIQUE NOT NULL,
  "fecha_acta" date NOT NULL,
  "razonamiento" text,
  "articulos_normativos_citados" varchar(200),
  "uri_acta" varchar(500),
  "fecha_consignacion_instancia_superior" date,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_veredicto_rechazo_motivado" CHECK (resultado = 'APROBADO' or razonamiento is not null)
);

CREATE TABLE "voto_jurado" (
  "id_veredicto" uuid NOT NULL,
  "id_miembro_jurado" uuid NOT NULL,
  "sentido" sentido_voto NOT NULL,
  "voto_salvado" boolean NOT NULL DEFAULT false,
  "razonamiento_voto_salvado" text,
  "fecha_consignacion_voto_salvado" date,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_voto_salvado_motivado" CHECK ((voto_salvado = false and razonamiento_voto_salvado is null and fecha_consignacion_voto_salvado is null) or (voto_salvado = true and (razonamiento_voto_salvado is null) = (fecha_consignacion_voto_salvado is null))),
  PRIMARY KEY ("id_veredicto", "id_miembro_jurado")
);

CREATE TABLE "distribucion_acta_veredicto" (
  "id_veredicto" uuid NOT NULL,
  "destinatario" destinatario_acta_veredicto NOT NULL,
  "es_original" boolean NOT NULL DEFAULT false,
  "fecha_entrega" timestamptz NOT NULL DEFAULT (now()),
  "uri_acuse_recibo" varchar(500),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  PRIMARY KEY ("id_veredicto", "destinatario")
);

CREATE TABLE "impugnacion_veredicto" (
  "id_veredicto" uuid PRIMARY KEY,
  "id_instancia_receptora" uuid NOT NULL,
  "id_acto_resolutorio" uuid,
  "fecha_presentacion" date NOT NULL,
  "alegato_vicios" text NOT NULL,
  "decision" decision_impugnacion,
  "fecha_decision" date,
  "criterio_normativo_aplicado" criterio_normativo_impugnacion NOT NULL DEFAULT 'RPA_ART_67',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_impugnacion_resolucion_completa" CHECK ((decision is null) = (fecha_decision is null))
);

CREATE TABLE "grupo_ocupacional" (
  "id_grupo_ocupacional" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" char(2) UNIQUE NOT NULL,
  "nombre" varchar(150) UNIQUE NOT NULL,
  "ruta_publicada" boolean NOT NULL DEFAULT true,
  "observacion_ruta" varchar(250),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "serie_ocupacional" (
  "id_serie_ocupacional" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_grupo_ocupacional" uuid NOT NULL,
  "codigo" char(2) NOT NULL,
  "nombre" varchar(150) NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "nivel_tabulador_salarial" (
  "nivel_salarial" smallint PRIMARY KEY,
  "codigo_escala_ccu" varchar(5) UNIQUE NOT NULL,
  "tramo" tramo_tabulador_ccu NOT NULL,
  "descripcion" varchar(150) NOT NULL,
  "estado_vigencia" estado_vigencia_normativa NOT NULL DEFAULT 'BORRADOR',
  "id_acto_sancion" uuid,
  "nivel_equivalente_cuadro" smallint,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_tabulador_nivel_1_15" CHECK (nivel_salarial between 1 and 15),
  CONSTRAINT "ck_tabulador_nivel_cuadro_1_9" CHECK (nivel_equivalente_cuadro is null or nivel_equivalente_cuadro between 1 and 9)
);

CREATE TABLE "clase_cargo" (
  "id_clase_cargo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_serie_ocupacional" uuid NOT NULL,
  "id_grupo_origen" uuid,
  "id_clase_cargo_supervisor" uuid,
  "nivel_salarial" smallint NOT NULL,
  "grado_correlativo" char(1) NOT NULL,
  "titulo_oficial_opsu" varchar(150) UNIQUE NOT NULL,
  "denominacion_funcional_uneg" varchar(150),
  "puntos_valoracion" smallint NOT NULL,
  "es_transitorio" boolean NOT NULL DEFAULT false,
  "es_libre_nombramiento" boolean NOT NULL DEFAULT false,
  "objetivo_general" text,
  "responsabilidad_materiales" grado_responsabilidad,
  "responsabilidad_dinero" responsabilidad_dinero,
  "confidencialidad" nivel_confidencialidad,
  "autonomia" grado_autonomia,
  "supervision_recibida" supervision_recibida,
  "supervision_ejercida" supervision_ejercida,
  "alcance_supervision_ejercida" varchar(250),
  "relaciones_internas" varchar(300),
  "relaciones_externas" varchar(300),
  "ambiente_fisico" varchar(300),
  "factores_riesgo" varchar(400),
  "exigencia_esfuerzo" varchar(300),
  "estado_ficha_tecnica" estado_ficha_cargo NOT NULL DEFAULT 'BORRADOR',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_clase_cargo_puntos_positivos" CHECK (puntos_valoracion > 0),
  CONSTRAINT "ck_clase_cargo_grado_digito_1_9" CHECK (grado_correlativo ~ '^[1-9]$'),
  CONSTRAINT "ck_clase_cargo_transitorio_grupo" CHECK (es_transitorio = (id_grupo_origen is not null))
);

COMMIT;
