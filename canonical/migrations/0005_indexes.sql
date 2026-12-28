-- sigma-migration: id=0005_indexes | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0005_indexes.sql
-- Fuente canónica: canonical/schema.dbml (exportado con @dbml/core 13.1.1 para PostgreSQL 15)

BEGIN;
SET LOCAL lock_timeout = '5s';
CREATE UNIQUE INDEX "uq_division_padre_nombre" ON "division_territorial" ("id_division_padre", "nombre");

CREATE UNIQUE INDEX "uq_area_departamento_codigo" ON "area_conocimiento" ("id_departamento_academico", "codigo");

CREATE UNIQUE INDEX "uq_area_departamento_nombre" ON "area_conocimiento" ("id_departamento_academico", "nombre");

CREATE UNIQUE INDEX "uq_integrante_instancia_periodo" ON "integrante_instancia" ("id_instancia", "id_persona", "rol", "fecha_inicio");

CREATE UNIQUE INDEX "uq_acto_instancia_tipo_numero" ON "acto_administrativo" ("id_instancia", "tipo_acto", "numero");

CREATE INDEX "ix_acto_fecha_emision" ON "acto_administrativo" ("fecha_emision");

CREATE UNIQUE INDEX "uq_persona_documento" ON "persona" ("tipo_documento", "numero_documento");

CREATE INDEX "ix_persona_nombre_completo" ON "persona" ("primer_apellido", "primer_nombre");

CREATE UNIQUE INDEX "uq_persona_telefono" ON "persona_telefono" ("id_persona", "codigo_pais", "codigo_area", "numero");

CREATE INDEX "ix_correo_persona_tipo" ON "persona_correo" ("id_persona", "tipo");

CREATE INDEX "ix_direccion_persona_tipo" ON "persona_direccion" ("id_persona", "tipo");

CREATE UNIQUE INDEX "uq_institucion_nombre_pais" ON "institucion_educativa" ("nombre", "codigo_pais");

CREATE UNIQUE INDEX "uq_titulo_persona_institucion" ON "titulo_academico" ("id_persona", "nivel", "denominacion", "id_institucion_educativa");

CREATE UNIQUE INDEX "uq_credito_postgrado_persona" ON "credito_postgrado" ("id_persona", "id_institucion_educativa", "nombre_asignatura", "fecha_aprobacion");

CREATE UNIQUE INDEX "uq_regla_ascenso_origen_vigencia" ON "regla_ascenso" ("id_categoria_origen", "vigente_desde");

CREATE UNIQUE INDEX "uq_regla_ingreso_variante" ON "regla_ingreso_escalafon" ("id_categoria_ingreso", "tipo_especial_aplicable", "orden_categoria_contratado_requerida", "vigente_desde");

CREATE UNIQUE INDEX "uq_contrato_persona_inicio" ON "contrato_academico" ("id_persona", "fecha_inicio");

CREATE INDEX "ix_contrato_area" ON "contrato_academico" ("id_area_conocimiento");

CREATE INDEX "ix_contrato_dedicacion" ON "contrato_academico" ("id_dedicacion");

CREATE INDEX "ix_contrato_categoria" ON "contrato_academico" ("id_categoria_equivalente");

CREATE UNIQUE INDEX "uq_historial_categoria_inicio" ON "historial_categoria" ("id_persona", "fecha_inicio");

CREATE INDEX "ix_historial_categoria_vigente" ON "historial_categoria" ("id_persona", "fecha_fin");

CREATE INDEX "ix_historial_categoria_escalafon" ON "historial_categoria" ("id_categoria_escalafon");

CREATE INDEX "ix_historial_categoria_tramite" ON "historial_categoria" ("id_tramite");

CREATE UNIQUE INDEX "uq_historial_dedicacion_inicio" ON "historial_dedicacion" ("id_persona", "fecha_inicio");

CREATE INDEX "ix_historial_dedicacion_catalogo" ON "historial_dedicacion" ("id_dedicacion");

CREATE UNIQUE INDEX "uq_adscripcion_area_inicio" ON "adscripcion_departamento" ("id_persona", "id_area_conocimiento", "fecha_inicio");

CREATE INDEX "ix_adscripcion_area" ON "adscripcion_departamento" ("id_area_conocimiento");

CREATE INDEX "ix_funcion_adm_docente_persona" ON "funcion_administrativa_academico" ("id_persona");

CREATE UNIQUE INDEX "uq_plan_formacion_inicio" ON "plan_formacion" ("id_persona", "fecha_inicio");

CREATE INDEX "ix_actividad_plan_formacion_plan" ON "actividad_plan_formacion" ("id_plan_formacion");

CREATE INDEX "ix_actividad_plan_formacion_credito" ON "actividad_plan_formacion" ("id_credito_postgrado");

CREATE UNIQUE INDEX "uq_tutoria_tutorado_fecha" ON "tutoria_academica" ("id_persona_tutorado", "fecha_designacion");

CREATE INDEX "ix_tutoria_tutor" ON "tutoria_academica" ("id_persona_tutor");

CREATE UNIQUE INDEX "uq_evaluacion_academica_anual" ON "evaluacion_desempeno_academico" ("id_persona", "anio_evaluado");

CREATE INDEX "ix_eval_acad_jefe" ON "evaluacion_desempeno_academico" ("id_persona_jefe_departamento");

CREATE INDEX "ix_eval_acad_tutor" ON "evaluacion_desempeno_academico" ("id_persona_tutor");

CREATE INDEX "ix_actividad_auxiliar_fecha" ON "actividad_auxiliar_academico" ("id_persona_auxiliar", "fecha_actividad");

CREATE UNIQUE INDEX "uq_situacion_admin_id_tipo" ON "situacion_administrativa" ("id_situacion_administrativa", "tipo");

CREATE INDEX "ix_situacion_persona_inicio" ON "situacion_administrativa" ("id_persona", "fecha_inicio");

CREATE INDEX "ix_situacion_tipo_estado" ON "situacion_administrativa" ("tipo", "estado");

CREATE INDEX "ix_situacion_acto" ON "situacion_administrativa" ("id_acto_administrativo");

CREATE INDEX "ix_falta_persona_fecha" ON "falta_disciplinaria" ("id_persona", "fecha_conocimiento");

CREATE INDEX "ix_falta_tramite" ON "falta_disciplinaria" ("id_tramite");

CREATE INDEX "ix_sancion_acto_admin" ON "sancion_disciplinaria" ("id_acto_administrativo");

CREATE UNIQUE INDEX "uq_elegibilidad_persona_proceso_corte" ON "evaluacion_elegibilidad" ("id_persona", "tipo_proceso", "fecha_corte", "secuencia_corte");

CREATE INDEX "ix_elegibilidad_regla_ascenso" ON "evaluacion_elegibilidad" ("id_regla_ascenso");

CREATE INDEX "ix_elegibilidad_regla_ingreso" ON "evaluacion_elegibilidad" ("id_regla_ingreso_escalafon");

CREATE INDEX "ix_elegibilidad_ejecucion" ON "evaluacion_elegibilidad" ("id_ejecucion_agente");

CREATE UNIQUE INDEX "uq_tramite_id_tipo" ON "tramite" ("id_tramite", "tipo_tramite");

CREATE INDEX "ix_tramite_tipo_fecha" ON "tramite" ("tipo_tramite", "fecha_apertura");

CREATE INDEX "ix_tramite_solicitante" ON "tramite" ("id_persona_solicitante");

CREATE UNIQUE INDEX "uq_decision_tramite_secuencia" ON "decision_instancia" ("id_tramite", "secuencia");

CREATE INDEX "ix_decision_acto" ON "decision_instancia" ("id_acto_administrativo");

CREATE INDEX "ix_decision_intervencion_hitl" ON "decision_instancia" ("id_intervencion_humana");

CREATE INDEX "ix_recaudo_tramite_tipo" ON "recaudo_tramite" ("id_tramite", "id_tipo_recaudo");

CREATE UNIQUE INDEX "uq_recaudo_tramite_version" ON "recaudo_tramite" ("id_tramite", "id_tipo_recaudo", "numero_item", "numero_version");

CREATE INDEX "ix_recaudo_tipo" ON "recaudo_tramite" ("id_tipo_recaudo");

CREATE INDEX "ix_recaudo_verificador" ON "recaudo_tramite" ("id_usuario_verificador");

CREATE INDEX "ix_recaudo_agente_auditor" ON "recaudo_tramite" ("id_ejecucion_agente_auditor");

CREATE INDEX "ix_recaudo_anterior" ON "recaudo_tramite" ("id_recaudo_anterior");

CREATE INDEX "ix_evento_tramite_cronologico" ON "evento_tramite" ("id_tramite", "fecha_evento");

CREATE INDEX "ix_evento_tramite_usuario" ON "evento_tramite" ("id_usuario");

CREATE INDEX "ix_evento_tramite_ejecucion" ON "evento_tramite" ("id_ejecucion_agente");

CREATE INDEX "ix_solicitud_ascenso_intento" ON "solicitud_ascenso" ("id_academico_ordinario", "id_regla_ascenso", "fecha_consignacion");

CREATE INDEX "ix_solicitud_ascenso_estado" ON "solicitud_ascenso" ("estado");

CREATE INDEX "ix_solicitud_ascenso_regla" ON "solicitud_ascenso" ("id_regla_ascenso");

CREATE INDEX "ix_solicitud_ascenso_area" ON "solicitud_ascenso" ("id_area_conocimiento");

CREATE INDEX "ix_solicitud_ascenso_elegibilidad" ON "solicitud_ascenso" ("id_evaluacion_elegibilidad");

CREATE INDEX "ix_concurso_periodo_area_dedic_cat" ON "concurso_oposicion" ("anio", "numero_convocatoria", "id_area_conocimiento", "id_dedicacion_ofertada", "id_categoria_convocada");

CREATE INDEX "ix_concurso_area" ON "concurso_oposicion" ("id_area_conocimiento");

CREATE INDEX "ix_concurso_categoria" ON "concurso_oposicion" ("id_categoria_convocada");

CREATE INDEX "ix_concurso_dedicacion" ON "concurso_oposicion" ("id_dedicacion_ofertada");

CREATE UNIQUE INDEX "uq_inscripcion_concurso_aspirante" ON "inscripcion_concurso" ("id_tramite_concurso", "id_academico_especial");

CREATE INDEX "ix_inscripcion_academico_especial" ON "inscripcion_concurso" ("id_academico_especial");

CREATE INDEX "ix_inscripcion_regla_ingreso" ON "inscripcion_concurso" ("id_regla_ingreso_aplicada");

CREATE INDEX "ix_inscripcion_elegibilidad" ON "inscripcion_concurso" ("id_evaluacion_elegibilidad");

CREATE INDEX "ix_inscripcion_categoria_ubicacion" ON "inscripcion_concurso" ("id_categoria_ubicacion");

CREATE UNIQUE INDEX "uq_trabajo_tramite_intento" ON "trabajo_merito" ("id_tramite", "numero_intento");

CREATE INDEX "ix_trabajo_merito_titulo" ON "trabajo_merito" ("id_titulo_academico");

CREATE INDEX "ix_trabajo_merito_tutoria" ON "trabajo_merito" ("id_tutoria_academica");

CREATE UNIQUE INDEX "uq_deposito_trabajo_instancia" ON "deposito_trabajo_merito" ("id_trabajo_merito", "id_instancia_receptora");

CREATE INDEX "ix_coautor_persona" ON "coautor_trabajo_merito" ("id_persona");

CREATE INDEX "ix_postulacion_jurado_persona" ON "postulacion_jurado" ("id_persona");

CREATE INDEX "ix_jurado_acto_designacion" ON "jurado" ("id_acto_designacion");

CREATE UNIQUE INDEX "uq_miembro_jurado_persona" ON "miembro_jurado" ("id_jurado", "id_persona");

CREATE INDEX "ix_miembro_jurado_persona" ON "miembro_jurado" ("id_persona");

CREATE INDEX "ix_devolucion_mejora_trabajo" ON "devolucion_mejora" ("id_trabajo_merito");

CREATE INDEX "ix_devolucion_mejora_miembro" ON "devolucion_mejora" ("id_miembro_jurado");

CREATE UNIQUE INDEX "uq_defensa_trabajo_convocatoria" ON "defensa" ("id_trabajo_merito", "numero_convocatoria");

CREATE INDEX "ix_defensa_sede" ON "defensa" ("id_sede");

CREATE INDEX "ix_voto_jurado_miembro" ON "voto_jurado" ("id_miembro_jurado");

CREATE INDEX "ix_impugnacion_instancia_receptora" ON "impugnacion_veredicto" ("id_instancia_receptora");

CREATE UNIQUE INDEX "uq_serie_grupo_codigo" ON "serie_ocupacional" ("id_grupo_ocupacional", "codigo");

CREATE UNIQUE INDEX "uq_clase_cargo_serie_grado" ON "clase_cargo" ("id_serie_ocupacional", "grado_correlativo");

CREATE UNIQUE INDEX "uq_competencia_clase_tipo_desc" ON "competencia_cargo" ("id_clase_cargo", "tipo", "descripcion");

CREATE INDEX "ix_plaza_rac_clase_cargo" ON "plaza_rac" ("id_clase_cargo");

CREATE INDEX "ix_plaza_rac_unidad" ON "plaza_rac" ("id_unidad_organizativa");

CREATE UNIQUE INDEX "uq_asignacion_empleado_plaza_inicio" ON "asignacion_cargo" ("id_persona", "id_plaza_rac", "fecha_inicio");

CREATE INDEX "ix_asignacion_plaza_vigente" ON "asignacion_cargo" ("id_plaza_rac", "fecha_fin");

CREATE INDEX "ix_asignacion_tramite" ON "asignacion_cargo" ("id_tramite");

CREATE UNIQUE INDEX "uq_evaluacion_adm_periodo" ON "evaluacion_desempeno_administrativo" ("id_persona", "fecha_inicio_periodo");

CREATE UNIQUE INDEX "uq_solicitud_personal_plaza_fecha" ON "solicitud_personal" ("id_plaza_rac", "fecha_comunicacion");

CREATE UNIQUE INDEX "uq_candidatura_solicitud_persona" ON "candidatura" ("id_tramite", "id_persona");

CREATE INDEX "ix_candidatura_persona" ON "candidatura" ("id_persona");

CREATE UNIQUE INDEX "uq_etapa_candidatura_tipo" ON "etapa_seleccion" ("id_candidatura", "tipo_etapa");

CREATE INDEX "ix_puntaje_baremo_factor" ON "puntaje_baremo" ("id_factor_baremo");

CREATE INDEX "ix_puntaje_baremo_ejecucion" ON "puntaje_baremo" ("id_ejecucion_agente");

CREATE UNIQUE INDEX "uq_registro_elegible_persona_cargo" ON "registro_elegible" ("id_persona", "id_clase_cargo", "tipo", "fecha_registro");

CREATE INDEX "ix_sesion_usuario_vigencia" ON "sesion_usuario" ("id_usuario", "expira_en");

CREATE INDEX "ix_usuario_rol_usuario_rol_fecha" ON "usuario_rol" ("id_usuario", "id_rol_sistema", "fecha_asignacion");

CREATE INDEX "ix_usuario_rol_rol_sistema" ON "usuario_rol" ("id_rol_sistema");

CREATE INDEX "ix_usuario_rol_asignador" ON "usuario_rol" ("id_usuario_asignador");

CREATE INDEX "ix_usuario_rol_aprobador" ON "usuario_rol" ("id_usuario_aprobador");

CREATE INDEX "ix_usuario_rol_suplido" ON "usuario_rol" ("id_usuario_suplido");

CREATE INDEX "ix_usuario_rol_acto" ON "usuario_rol" ("id_acto_autorizacion");

CREATE INDEX "ix_usuario_rol_sede" ON "usuario_rol" ("id_sede");

CREATE INDEX "ix_usuario_rol_departamento" ON "usuario_rol" ("id_departamento_academico");

CREATE INDEX "ix_usuario_rol_area" ON "usuario_rol" ("id_area_conocimiento");

CREATE INDEX "ix_usuario_rol_unidad" ON "usuario_rol" ("id_unidad_organizativa");

CREATE INDEX "ix_ejecucion_tramite_fecha" ON "ejecucion_agente" ("id_tramite", "fecha_inicio");

CREATE INDEX "ix_ejecucion_agente_estado" ON "ejecucion_agente" ("id_agente", "estado");

CREATE INDEX "ix_ejecucion_agente_padre" ON "ejecucion_agente" ("id_ejecucion_padre");

CREATE INDEX "ix_mensaje_receptor_fecha" ON "mensaje_agente" ("id_agente_receptor", "fecha_envio");

CREATE INDEX "ix_mensaje_ejecucion_emisora" ON "mensaje_agente" ("id_ejecucion_emisora");

CREATE INDEX "ix_coleccion_activa_aprobacion" ON "coleccion_normativa" ("activa", "fecha_aprobacion");

CREATE INDEX "ix_coleccion_anterior" ON "coleccion_normativa" ("id_coleccion_anterior");

CREATE INDEX "ix_evidencia_ejecucion_articulo" ON "evidencia_normativa_ejecucion" ("id_ejecucion_agente", "articulo_referencia");

CREATE INDEX "ix_evidencia_coleccion" ON "evidencia_normativa_ejecucion" ("id_coleccion_normativa");

CREATE INDEX "ix_intervencion_estado_limite" ON "solicitud_intervencion_humana" ("estado", "fecha_limite");

CREATE INDEX "ix_intervencion_ejecucion" ON "solicitud_intervencion_humana" ("id_ejecucion_agente");

CREATE INDEX "ix_intervencion_responsable" ON "solicitud_intervencion_humana" ("id_usuario_responsable");

CREATE INDEX "ix_intervencion_emisor" ON "solicitud_intervencion_humana" ("id_usuario_emisor");

CREATE UNIQUE INDEX "uq_dia_no_habil_fecha_sede" ON "dia_no_habil" ("fecha", "id_sede");

CREATE UNIQUE INDEX "uq_plazo_tramite_regla_inicio" ON "plazo_tramite" ("id_tramite", "id_regla_plazo", "fecha_inicio_computo");

CREATE INDEX "ix_plazo_estado_vencimiento" ON "plazo_tramite" ("estado", "fecha_vencimiento");

CREATE INDEX "ix_plazo_regla" ON "plazo_tramite" ("id_regla_plazo");

CREATE INDEX "ix_plazo_acto_prorroga" ON "plazo_tramite" ("id_acto_prorroga");

CREATE INDEX "ix_plazo_ejecucion_agente" ON "plazo_tramite" ("id_ejecucion_agente");

CREATE INDEX "ix_notificacion_destinatario_fecha" ON "notificacion" ("id_persona_destinatario", "fecha_envio");

CREATE INDEX "ix_notificacion_tramite" ON "notificacion" ("id_tramite");

CREATE INDEX "ix_notificacion_plazo" ON "notificacion" ("id_plazo_tramite");

CREATE INDEX "ix_notificacion_ejecucion" ON "notificacion" ("id_ejecucion_agente");

CREATE INDEX "ix_auditoria_tabla_registro" ON "auditoria_cambio" ("nombre_tabla", "id_registro");

CREATE INDEX "ix_auditoria_fecha_operacion" ON "auditoria_cambio" ("fecha_operacion");

CREATE INDEX "ix_auditoria_usuario" ON "auditoria_cambio" ("id_usuario");

CREATE INDEX "ix_auditoria_ejecucion" ON "auditoria_cambio" ("id_ejecucion_agente");

CREATE UNIQUE INDEX "uq_transicion_tramite_orig_dest" ON "transicion_estado_permitida" ("tipo_tramite", "estado_origen", "estado_destino");

COMMIT;
