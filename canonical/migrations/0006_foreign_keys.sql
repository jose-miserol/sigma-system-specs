-- sigma-migration: id=0006_foreign_keys | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0006_foreign_keys.sql
-- Fuente canónica: canonical/schema.dbml (exportado con @dbml/core 13.1.1 para PostgreSQL 15)

BEGIN;
SET LOCAL lock_timeout = '5s';
ALTER TABLE "division_territorial" ADD CONSTRAINT "fk_division_padre" FOREIGN KEY ("id_division_padre") REFERENCES "division_territorial" ("id_division_territorial") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "sede" ADD CONSTRAINT "fk_sede_division" FOREIGN KEY ("id_division_territorial") REFERENCES "division_territorial" ("id_division_territorial") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "unidad_organizativa" ADD CONSTRAINT "fk_unidad_padre" FOREIGN KEY ("id_unidad_padre") REFERENCES "unidad_organizativa" ("id_unidad_organizativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "unidad_organizativa" ADD CONSTRAINT "fk_unidad_sede" FOREIGN KEY ("id_sede") REFERENCES "sede" ("id_sede") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "departamento_academico" ADD CONSTRAINT "fk_departamento_sede" FOREIGN KEY ("id_sede") REFERENCES "sede" ("id_sede") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "area_conocimiento" ADD CONSTRAINT "fk_area_departamento" FOREIGN KEY ("id_departamento_academico") REFERENCES "departamento_academico" ("id_departamento_academico") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "instancia" ADD CONSTRAINT "fk_instancia_departamento" FOREIGN KEY ("id_departamento_academico") REFERENCES "departamento_academico" ("id_departamento_academico") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "instancia" ADD CONSTRAINT "fk_instancia_area" FOREIGN KEY ("id_area_conocimiento") REFERENCES "area_conocimiento" ("id_area_conocimiento") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "instancia" ADD CONSTRAINT "fk_instancia_unidad" FOREIGN KEY ("id_unidad_organizativa") REFERENCES "unidad_organizativa" ("id_unidad_organizativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "integrante_instancia" ADD CONSTRAINT "fk_integrante_instancia" FOREIGN KEY ("id_instancia") REFERENCES "instancia" ("id_instancia") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "integrante_instancia" ADD CONSTRAINT "fk_integrante_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "integrante_instancia" ADD CONSTRAINT "fk_integrante_acto" FOREIGN KEY ("id_acto_designacion") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "acto_administrativo" ADD CONSTRAINT "fk_acto_instancia" FOREIGN KEY ("id_instancia") REFERENCES "instancia" ("id_instancia") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "persona_telefono" ADD CONSTRAINT "fk_telefono_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE CASCADE ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "persona_correo" ADD CONSTRAINT "fk_correo_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE CASCADE ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "persona_direccion" ADD CONSTRAINT "fk_direccion_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE CASCADE ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "persona_direccion" ADD CONSTRAINT "fk_direccion_parroquia" FOREIGN KEY ("id_parroquia") REFERENCES "division_territorial" ("id_division_territorial") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "titulo_academico" ADD CONSTRAINT "fk_titulo_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "titulo_academico" ADD CONSTRAINT "fk_titulo_institucion" FOREIGN KEY ("id_institucion_educativa") REFERENCES "institucion_educativa" ("id_institucion_educativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "credito_postgrado" ADD CONSTRAINT "fk_credito_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "credito_postgrado" ADD CONSTRAINT "fk_credito_institucion" FOREIGN KEY ("id_institucion_educativa") REFERENCES "institucion_educativa" ("id_institucion_educativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "credencial_investigador" ADD CONSTRAINT "fk_credencial_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "experiencia_laboral" ADD CONSTRAINT "fk_experiencia_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "experiencia_laboral" ADD CONSTRAINT "fk_experiencia_institucion" FOREIGN KEY ("id_institucion_educativa") REFERENCES "institucion_educativa" ("id_institucion_educativa") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "experiencia_laboral" ADD CONSTRAINT "fk_experiencia_dedicacion" FOREIGN KEY ("id_dedicacion") REFERENCES "dedicacion" ("id_dedicacion") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "capacitacion_persona" ADD CONSTRAINT "fk_capacitacion_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "impedimento_persona" ADD CONSTRAINT "fk_impedimento_aspirante" FOREIGN KEY ("id_persona_aspirante") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "impedimento_persona" ADD CONSTRAINT "fk_impedimento_relacionada" FOREIGN KEY ("id_persona_relacionada") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "personal_academico" ADD CONSTRAINT "fk_academico_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "personal_academico" ADD CONSTRAINT "fk_academico_acto_honor_jub" FOREIGN KEY ("id_acto_distincion_o_jubilacion") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "academico_ordinario" ADD CONSTRAINT "fk_ordinario_academico" FOREIGN KEY ("id_persona") REFERENCES "personal_academico" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "academico_ordinario" ADD CONSTRAINT "fk_ordinario_institucion" FOREIGN KEY ("id_institucion_procedencia") REFERENCES "institucion_educativa" ("id_institucion_educativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "academico_ordinario" ADD CONSTRAINT "fk_ordinario_tramite_ingreso" FOREIGN KEY ("id_tramite_ingreso") REFERENCES "inscripcion_concurso" ("id_tramite") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "academico_especial" ADD CONSTRAINT "fk_especial_academico" FOREIGN KEY ("id_persona") REFERENCES "personal_academico" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "academico_especial" ADD CONSTRAINT "fk_especial_supervisor" FOREIGN KEY ("id_persona_supervisor") REFERENCES "personal_academico" ("id_persona") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "regla_ascenso" ADD CONSTRAINT "fk_regla_ascenso_origen" FOREIGN KEY ("id_categoria_origen") REFERENCES "categoria_escalafon" ("id_categoria_escalafon") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "regla_ascenso" ADD CONSTRAINT "fk_regla_ascenso_destino" FOREIGN KEY ("id_categoria_destino") REFERENCES "categoria_escalafon" ("id_categoria_escalafon") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "regla_ingreso_escalafon" ADD CONSTRAINT "fk_regla_ingreso_categoria" FOREIGN KEY ("id_categoria_ingreso") REFERENCES "categoria_escalafon" ("id_categoria_escalafon") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "contrato_academico" ADD CONSTRAINT "fk_contrato_especial" FOREIGN KEY ("id_persona") REFERENCES "academico_especial" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "contrato_academico" ADD CONSTRAINT "fk_contrato_categoria" FOREIGN KEY ("id_categoria_equivalente") REFERENCES "categoria_escalafon" ("id_categoria_escalafon") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "contrato_academico" ADD CONSTRAINT "fk_contrato_dedicacion" FOREIGN KEY ("id_dedicacion") REFERENCES "dedicacion" ("id_dedicacion") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "contrato_academico" ADD CONSTRAINT "fk_contrato_area" FOREIGN KEY ("id_area_conocimiento") REFERENCES "area_conocimiento" ("id_area_conocimiento") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "contrato_academico" ADD CONSTRAINT "fk_contrato_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "historial_categoria" ADD CONSTRAINT "fk_hist_categoria_ordinario" FOREIGN KEY ("id_persona") REFERENCES "academico_ordinario" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "historial_categoria" ADD CONSTRAINT "fk_hist_categoria_escalafon" FOREIGN KEY ("id_categoria_escalafon") REFERENCES "categoria_escalafon" ("id_categoria_escalafon") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "historial_categoria" ADD CONSTRAINT "fk_hist_categoria_tramite" FOREIGN KEY ("id_tramite") REFERENCES "tramite" ("id_tramite") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "historial_categoria" ADD CONSTRAINT "fk_hist_categoria_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "historial_dedicacion" ADD CONSTRAINT "fk_hist_dedicacion_ordinario" FOREIGN KEY ("id_persona") REFERENCES "academico_ordinario" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "historial_dedicacion" ADD CONSTRAINT "fk_hist_dedicacion_catalogo" FOREIGN KEY ("id_dedicacion") REFERENCES "dedicacion" ("id_dedicacion") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "historial_dedicacion" ADD CONSTRAINT "fk_hist_dedicacion_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "adscripcion_departamento" ADD CONSTRAINT "fk_adscripcion_ordinario" FOREIGN KEY ("id_persona") REFERENCES "academico_ordinario" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "adscripcion_departamento" ADD CONSTRAINT "fk_adscripcion_area" FOREIGN KEY ("id_area_conocimiento") REFERENCES "area_conocimiento" ("id_area_conocimiento") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "adscripcion_departamento" ADD CONSTRAINT "fk_adscripcion_sede" FOREIGN KEY ("id_sede") REFERENCES "sede" ("id_sede") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "funcion_administrativa_academico" ADD CONSTRAINT "fk_funcion_adm_ordinario" FOREIGN KEY ("id_persona") REFERENCES "academico_ordinario" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "funcion_administrativa_academico" ADD CONSTRAINT "fk_funcion_adm_unidad" FOREIGN KEY ("id_unidad_organizativa") REFERENCES "unidad_organizativa" ("id_unidad_organizativa") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "funcion_administrativa_academico" ADD CONSTRAINT "fk_funcion_adm_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "plan_formacion" ADD CONSTRAINT "fk_plan_academico" FOREIGN KEY ("id_persona") REFERENCES "personal_academico" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "plan_formacion" ADD CONSTRAINT "fk_plan_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "actividad_plan_formacion" ADD CONSTRAINT "fk_actividad_plan" FOREIGN KEY ("id_plan_formacion") REFERENCES "plan_formacion" ("id_plan_formacion") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "actividad_plan_formacion" ADD CONSTRAINT "fk_actividad_credito" FOREIGN KEY ("id_credito_postgrado") REFERENCES "credito_postgrado" ("id_credito_postgrado") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "tutoria_academica" ADD CONSTRAINT "fk_tutoria_tutorado" FOREIGN KEY ("id_persona_tutorado") REFERENCES "personal_academico" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "tutoria_academica" ADD CONSTRAINT "fk_tutoria_tutor" FOREIGN KEY ("id_persona_tutor") REFERENCES "academico_ordinario" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "tutoria_academica" ADD CONSTRAINT "fk_tutoria_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_desempeno_academico" ADD CONSTRAINT "fk_eval_acad_evaluado" FOREIGN KEY ("id_persona") REFERENCES "personal_academico" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_desempeno_academico" ADD CONSTRAINT "fk_eval_acad_jefe" FOREIGN KEY ("id_persona_jefe_departamento") REFERENCES "academico_ordinario" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_desempeno_academico" ADD CONSTRAINT "fk_eval_acad_tutor" FOREIGN KEY ("id_persona_tutor") REFERENCES "academico_ordinario" ("id_persona") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_desempeno_academico" ADD CONSTRAINT "fk_eval_acad_plan" FOREIGN KEY ("id_plan_formacion") REFERENCES "plan_formacion" ("id_plan_formacion") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_desempeno_academico" ADD CONSTRAINT "fk_eval_acad_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_desempeno_detalle" ADD CONSTRAINT "fk_eval_detalle_eval" FOREIGN KEY ("id_evaluacion_desempeno_academico") REFERENCES "evaluacion_desempeno_academico" ("id_evaluacion_desempeno_academico") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "periodo_observacion_desempeno" ADD CONSTRAINT "fk_observacion_eval" FOREIGN KEY ("id_evaluacion_desempeno_academico") REFERENCES "evaluacion_desempeno_academico" ("id_evaluacion_desempeno_academico") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "periodo_observacion_desempeno" ADD CONSTRAINT "fk_observacion_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "situacion_administrativa" ADD CONSTRAINT "fk_situacion_academico" FOREIGN KEY ("id_persona") REFERENCES "personal_academico" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "situacion_administrativa" ADD CONSTRAINT "fk_situacion_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "permiso_licencia" ADD CONSTRAINT "fk_permiso_situacion_disjunta" FOREIGN KEY ("id_situacion_administrativa", "tipo_situacion") REFERENCES "situacion_administrativa" ("id_situacion_administrativa", "tipo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "comision_servicio" ADD CONSTRAINT "fk_comision_situacion_disjunta" FOREIGN KEY ("id_situacion_administrativa", "tipo_situacion") REFERENCES "situacion_administrativa" ("id_situacion_administrativa", "tipo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "excedencia" ADD CONSTRAINT "fk_excedencia_situacion_disjunta" FOREIGN KEY ("id_situacion_administrativa", "tipo_situacion") REFERENCES "situacion_administrativa" ("id_situacion_administrativa", "tipo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "falta_disciplinaria" ADD CONSTRAINT "fk_falta_academico" FOREIGN KEY ("id_persona") REFERENCES "personal_academico" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "falta_disciplinaria" ADD CONSTRAINT "fk_falta_tramite" FOREIGN KEY ("id_tramite") REFERENCES "tramite" ("id_tramite") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "sancion_disciplinaria" ADD CONSTRAINT "fk_sancion_falta" FOREIGN KEY ("id_falta_disciplinaria") REFERENCES "falta_disciplinaria" ("id_falta_disciplinaria") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "sancion_disciplinaria" ADD CONSTRAINT "fk_sancion_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_elegibilidad" ADD CONSTRAINT "fk_elegibilidad_academico" FOREIGN KEY ("id_persona") REFERENCES "personal_academico" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_elegibilidad" ADD CONSTRAINT "fk_elegibilidad_regla" FOREIGN KEY ("id_regla_ascenso") REFERENCES "regla_ascenso" ("id_regla_ascenso") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_elegibilidad" ADD CONSTRAINT "fk_elegibilidad_regla_ingreso" FOREIGN KEY ("id_regla_ingreso_escalafon") REFERENCES "regla_ingreso_escalafon" ("id_regla_ingreso_escalafon") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_elegibilidad" ADD CONSTRAINT "fk_elegibilidad_ejecucion" FOREIGN KEY ("id_ejecucion_agente") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "tramite" ADD CONSTRAINT "fk_tramite_solicitante" FOREIGN KEY ("id_persona_solicitante") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "decision_instancia" ADD CONSTRAINT "fk_decision_tramite" FOREIGN KEY ("id_tramite") REFERENCES "tramite" ("id_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "decision_instancia" ADD CONSTRAINT "fk_decision_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "requisito_recaudo" ADD CONSTRAINT "fk_requisito_tipo_recaudo" FOREIGN KEY ("id_tipo_recaudo") REFERENCES "tipo_recaudo" ("id_tipo_recaudo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "recaudo_tramite" ADD CONSTRAINT "fk_recaudo_tramite" FOREIGN KEY ("id_tramite") REFERENCES "tramite" ("id_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "recaudo_tramite" ADD CONSTRAINT "fk_recaudo_tipo" FOREIGN KEY ("id_tipo_recaudo") REFERENCES "tipo_recaudo" ("id_tipo_recaudo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "recaudo_tramite" ADD CONSTRAINT "fk_recaudo_verificador" FOREIGN KEY ("id_usuario_verificador") REFERENCES "usuario" ("id_usuario") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "recaudo_tramite" ADD CONSTRAINT "fk_recaudo_agente" FOREIGN KEY ("id_ejecucion_agente_auditor") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evento_tramite" ADD CONSTRAINT "fk_evento_tramite" FOREIGN KEY ("id_tramite") REFERENCES "tramite" ("id_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evento_tramite" ADD CONSTRAINT "fk_evento_usuario" FOREIGN KEY ("id_usuario") REFERENCES "usuario" ("id_usuario") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evento_tramite" ADD CONSTRAINT "fk_evento_ejecucion" FOREIGN KEY ("id_ejecucion_agente") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_ascenso" ADD CONSTRAINT "fk_solicitud_ascenso_ordinario" FOREIGN KEY ("id_academico_ordinario") REFERENCES "academico_ordinario" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_ascenso" ADD CONSTRAINT "fk_solicitud_ascenso_regla" FOREIGN KEY ("id_regla_ascenso") REFERENCES "regla_ascenso" ("id_regla_ascenso") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_ascenso" ADD CONSTRAINT "fk_solicitud_ascenso_area" FOREIGN KEY ("id_area_conocimiento") REFERENCES "area_conocimiento" ("id_area_conocimiento") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_ascenso" ADD CONSTRAINT "fk_solicitud_ascenso_elegibilidad" FOREIGN KEY ("id_evaluacion_elegibilidad") REFERENCES "evaluacion_elegibilidad" ("id_evaluacion_elegibilidad") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "concurso_oposicion" ADD CONSTRAINT "fk_concurso_area" FOREIGN KEY ("id_area_conocimiento") REFERENCES "area_conocimiento" ("id_area_conocimiento") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "concurso_oposicion" ADD CONSTRAINT "fk_concurso_categoria" FOREIGN KEY ("id_categoria_convocada") REFERENCES "categoria_escalafon" ("id_categoria_escalafon") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "concurso_oposicion" ADD CONSTRAINT "fk_concurso_dedicacion" FOREIGN KEY ("id_dedicacion_ofertada") REFERENCES "dedicacion" ("id_dedicacion") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "inscripcion_concurso" ADD CONSTRAINT "fk_inscripcion_concurso" FOREIGN KEY ("id_tramite_concurso") REFERENCES "concurso_oposicion" ("id_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "inscripcion_concurso" ADD CONSTRAINT "fk_inscripcion_especial" FOREIGN KEY ("id_academico_especial") REFERENCES "academico_especial" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "inscripcion_concurso" ADD CONSTRAINT "fk_inscripcion_regla" FOREIGN KEY ("id_regla_ingreso_aplicada") REFERENCES "regla_ingreso_escalafon" ("id_regla_ingreso_escalafon") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "inscripcion_concurso" ADD CONSTRAINT "fk_inscripcion_elegibilidad" FOREIGN KEY ("id_evaluacion_elegibilidad") REFERENCES "evaluacion_elegibilidad" ("id_evaluacion_elegibilidad") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "inscripcion_concurso" ADD CONSTRAINT "fk_inscripcion_categoria" FOREIGN KEY ("id_categoria_ubicacion") REFERENCES "categoria_escalafon" ("id_categoria_escalafon") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "inscripcion_concurso" ADD CONSTRAINT "fk_inscripcion_titulo_exon" FOREIGN KEY ("id_titulo_exoneracion") REFERENCES "titulo_academico" ("id_titulo_academico") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "inscripcion_concurso" ADD CONSTRAINT "fk_inscripcion_credencial_exon" FOREIGN KEY ("id_credencial_exoneracion") REFERENCES "credencial_investigador" ("id_credencial_investigador") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "trabajo_merito" ADD CONSTRAINT "fk_trabajo_tramite" FOREIGN KEY ("id_tramite") REFERENCES "tramite" ("id_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "trabajo_merito" ADD CONSTRAINT "fk_trabajo_titulo" FOREIGN KEY ("id_titulo_academico") REFERENCES "titulo_academico" ("id_titulo_academico") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "trabajo_merito" ADD CONSTRAINT "fk_trabajo_tutoria" FOREIGN KEY ("id_tutoria_academica") REFERENCES "tutoria_academica" ("id_tutoria_academica") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "deposito_trabajo_merito" ADD CONSTRAINT "fk_deposito_trabajo" FOREIGN KEY ("id_trabajo_merito") REFERENCES "trabajo_merito" ("id_trabajo_merito") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "deposito_trabajo_merito" ADD CONSTRAINT "fk_deposito_instancia" FOREIGN KEY ("id_instancia_receptora") REFERENCES "instancia" ("id_instancia") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "coautor_trabajo_merito" ADD CONSTRAINT "fk_coautor_trabajo" FOREIGN KEY ("id_trabajo_merito") REFERENCES "trabajo_merito" ("id_trabajo_merito") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "coautor_trabajo_merito" ADD CONSTRAINT "fk_coautor_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "postulacion_jurado" ADD CONSTRAINT "fk_postulacion_trabajo" FOREIGN KEY ("id_trabajo_merito") REFERENCES "trabajo_merito" ("id_trabajo_merito") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "postulacion_jurado" ADD CONSTRAINT "fk_postulacion_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "jurado" ADD CONSTRAINT "fk_jurado_trabajo" FOREIGN KEY ("id_trabajo_merito") REFERENCES "trabajo_merito" ("id_trabajo_merito") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "jurado" ADD CONSTRAINT "fk_jurado_acto" FOREIGN KEY ("id_acto_designacion") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "miembro_jurado" ADD CONSTRAINT "fk_miembro_jurado" FOREIGN KEY ("id_jurado") REFERENCES "jurado" ("id_jurado") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "miembro_jurado" ADD CONSTRAINT "fk_miembro_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "miembro_jurado" ADD CONSTRAINT "fk_miembro_categoria" FOREIGN KEY ("id_categoria_escalafon") REFERENCES "categoria_escalafon" ("id_categoria_escalafon") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "miembro_jurado" ADD CONSTRAINT "fk_miembro_institucion" FOREIGN KEY ("id_institucion_procedencia") REFERENCES "institucion_educativa" ("id_institucion_educativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "miembro_jurado" ADD CONSTRAINT "fk_miembro_sustituido" FOREIGN KEY ("id_miembro_sustituido") REFERENCES "miembro_jurado" ("id_miembro_jurado") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "miembro_jurado" ADD CONSTRAINT "fk_miembro_acto_reasignacion" FOREIGN KEY ("id_acto_reasignacion_presidencia") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "devolucion_mejora" ADD CONSTRAINT "fk_devolucion_trabajo" FOREIGN KEY ("id_trabajo_merito") REFERENCES "trabajo_merito" ("id_trabajo_merito") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "devolucion_mejora" ADD CONSTRAINT "fk_devolucion_miembro" FOREIGN KEY ("id_miembro_jurado") REFERENCES "miembro_jurado" ("id_miembro_jurado") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "defensa" ADD CONSTRAINT "fk_defensa_trabajo" FOREIGN KEY ("id_trabajo_merito") REFERENCES "trabajo_merito" ("id_trabajo_merito") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "defensa" ADD CONSTRAINT "fk_defensa_sede" FOREIGN KEY ("id_sede") REFERENCES "sede" ("id_sede") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "veredicto" ADD CONSTRAINT "fk_veredicto_defensa" FOREIGN KEY ("id_defensa") REFERENCES "defensa" ("id_defensa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "voto_jurado" ADD CONSTRAINT "fk_voto_veredicto" FOREIGN KEY ("id_veredicto") REFERENCES "veredicto" ("id_veredicto") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "voto_jurado" ADD CONSTRAINT "fk_voto_miembro" FOREIGN KEY ("id_miembro_jurado") REFERENCES "miembro_jurado" ("id_miembro_jurado") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "distribucion_acta_veredicto" ADD CONSTRAINT "fk_distribucion_veredicto" FOREIGN KEY ("id_veredicto") REFERENCES "veredicto" ("id_veredicto") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "impugnacion_veredicto" ADD CONSTRAINT "fk_impugnacion_veredicto" FOREIGN KEY ("id_veredicto") REFERENCES "veredicto" ("id_veredicto") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "impugnacion_veredicto" ADD CONSTRAINT "fk_impugnacion_instancia" FOREIGN KEY ("id_instancia_receptora") REFERENCES "instancia" ("id_instancia") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "impugnacion_veredicto" ADD CONSTRAINT "fk_impugnacion_acto" FOREIGN KEY ("id_acto_resolutorio") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "serie_ocupacional" ADD CONSTRAINT "fk_serie_grupo" FOREIGN KEY ("id_grupo_ocupacional") REFERENCES "grupo_ocupacional" ("id_grupo_ocupacional") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "clase_cargo" ADD CONSTRAINT "fk_clase_serie" FOREIGN KEY ("id_serie_ocupacional") REFERENCES "serie_ocupacional" ("id_serie_ocupacional") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "clase_cargo" ADD CONSTRAINT "fk_clase_grupo_origen" FOREIGN KEY ("id_grupo_origen") REFERENCES "grupo_ocupacional" ("id_grupo_ocupacional") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "clase_cargo" ADD CONSTRAINT "fk_clase_supervisor" FOREIGN KEY ("id_clase_cargo_supervisor") REFERENCES "clase_cargo" ("id_clase_cargo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "clase_cargo" ADD CONSTRAINT "fk_clase_tabulador" FOREIGN KEY ("nivel_salarial") REFERENCES "nivel_tabulador_salarial" ("nivel_salarial") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "funcion_cargo" ADD CONSTRAINT "fk_funcion_clase" FOREIGN KEY ("id_clase_cargo") REFERENCES "clase_cargo" ("id_clase_cargo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "requisito_cargo" ADD CONSTRAINT "fk_requisito_clase" FOREIGN KEY ("id_clase_cargo") REFERENCES "clase_cargo" ("id_clase_cargo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "competencia_cargo" ADD CONSTRAINT "fk_competencia_clase" FOREIGN KEY ("id_clase_cargo") REFERENCES "clase_cargo" ("id_clase_cargo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "transicion_cargo" ADD CONSTRAINT "fk_transicion_origen" FOREIGN KEY ("id_clase_cargo_origen") REFERENCES "clase_cargo" ("id_clase_cargo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "transicion_cargo" ADD CONSTRAINT "fk_transicion_destino" FOREIGN KEY ("id_clase_cargo_destino") REFERENCES "clase_cargo" ("id_clase_cargo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "grupo_transferencia" ADD CONSTRAINT "fk_grupo_transf_base" FOREIGN KEY ("id_grupo_base") REFERENCES "grupo_ocupacional" ("id_grupo_ocupacional") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "grupo_transferencia" ADD CONSTRAINT "fk_grupo_transf_vinculado" FOREIGN KEY ("id_grupo_vinculado") REFERENCES "grupo_ocupacional" ("id_grupo_ocupacional") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "empleado_administrativo" ADD CONSTRAINT "fk_empleado_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "plaza_rac" ADD CONSTRAINT "fk_plaza_clase" FOREIGN KEY ("id_clase_cargo") REFERENCES "clase_cargo" ("id_clase_cargo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "plaza_rac" ADD CONSTRAINT "fk_plaza_unidad" FOREIGN KEY ("id_unidad_organizativa") REFERENCES "unidad_organizativa" ("id_unidad_organizativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "asignacion_cargo" ADD CONSTRAINT "fk_asignacion_empleado" FOREIGN KEY ("id_persona") REFERENCES "empleado_administrativo" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "asignacion_cargo" ADD CONSTRAINT "fk_asignacion_plaza" FOREIGN KEY ("id_plaza_rac") REFERENCES "plaza_rac" ("id_plaza_rac") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "asignacion_cargo" ADD CONSTRAINT "fk_asignacion_solicitud" FOREIGN KEY ("id_tramite") REFERENCES "solicitud_personal" ("id_tramite") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "asignacion_cargo" ADD CONSTRAINT "fk_asignacion_acto" FOREIGN KEY ("id_acto_administrativo") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_desempeno_administrativo" ADD CONSTRAINT "fk_eval_adm_empleado" FOREIGN KEY ("id_persona") REFERENCES "empleado_administrativo" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evaluacion_desempeno_administrativo" ADD CONSTRAINT "fk_eval_adm_evaluador" FOREIGN KEY ("id_persona_evaluador") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_personal" ADD CONSTRAINT "fk_solicitud_personal_plaza" FOREIGN KEY ("id_plaza_rac") REFERENCES "plaza_rac" ("id_plaza_rac") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "candidatura" ADD CONSTRAINT "fk_candidatura_solicitud" FOREIGN KEY ("id_tramite") REFERENCES "solicitud_personal" ("id_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "candidatura" ADD CONSTRAINT "fk_candidatura_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "etapa_seleccion" ADD CONSTRAINT "fk_etapa_candidatura" FOREIGN KEY ("id_candidatura") REFERENCES "candidatura" ("id_candidatura") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "etapa_seleccion" ADD CONSTRAINT "fk_etapa_responsable" FOREIGN KEY ("id_persona_responsable") REFERENCES "persona" ("id_persona") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "puntaje_baremo" ADD CONSTRAINT "fk_puntaje_candidatura" FOREIGN KEY ("id_candidatura") REFERENCES "candidatura" ("id_candidatura") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "puntaje_baremo" ADD CONSTRAINT "fk_puntaje_factor" FOREIGN KEY ("id_factor_baremo") REFERENCES "factor_baremo" ("id_factor_baremo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "registro_elegible" ADD CONSTRAINT "fk_elegible_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "registro_elegible" ADD CONSTRAINT "fk_elegible_clase" FOREIGN KEY ("id_clase_cargo") REFERENCES "clase_cargo" ("id_clase_cargo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "registro_elegible" ADD CONSTRAINT "fk_elegible_candidatura" FOREIGN KEY ("id_candidatura_origen") REFERENCES "candidatura" ("id_candidatura") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "punto_cuenta" ADD CONSTRAINT "fk_punto_cuenta_candidatura" FOREIGN KEY ("id_candidatura") REFERENCES "candidatura" ("id_candidatura") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario" ADD CONSTRAINT "fk_usuario_persona" FOREIGN KEY ("id_persona") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "rol_permiso" ADD CONSTRAINT "fk_rol_permiso_rol" FOREIGN KEY ("id_rol_sistema") REFERENCES "rol_sistema" ("id_rol_sistema") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "rol_permiso" ADD CONSTRAINT "fk_rol_permiso_permiso" FOREIGN KEY ("id_permiso_sistema") REFERENCES "permiso_sistema" ("id_permiso_sistema") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_usuario" FOREIGN KEY ("id_usuario") REFERENCES "usuario" ("id_usuario") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_rol" FOREIGN KEY ("id_rol_sistema") REFERENCES "rol_sistema" ("id_rol_sistema") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "ejecucion_agente" ADD CONSTRAINT "fk_ejecucion_agente" FOREIGN KEY ("id_agente") REFERENCES "agente" ("id_agente") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "ejecucion_agente" ADD CONSTRAINT "fk_ejecucion_tramite" FOREIGN KEY ("id_tramite") REFERENCES "tramite" ("id_tramite") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "ejecucion_agente" ADD CONSTRAINT "fk_ejecucion_padre" FOREIGN KEY ("id_ejecucion_padre") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "mensaje_agente" ADD CONSTRAINT "fk_mensaje_ejecucion" FOREIGN KEY ("id_ejecucion_emisora") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "mensaje_agente" ADD CONSTRAINT "fk_mensaje_receptor" FOREIGN KEY ("id_agente_receptor") REFERENCES "agente" ("id_agente") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "mensaje_agente" ADD CONSTRAINT "fk_mensaje_respondido" FOREIGN KEY ("id_mensaje_respondido") REFERENCES "mensaje_agente" ("id_mensaje_agente") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evidencia_normativa_ejecucion" ADD CONSTRAINT "fk_evidencia_ejecucion" FOREIGN KEY ("id_ejecucion_agente") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "evidencia_normativa_ejecucion" ADD CONSTRAINT "fk_evidencia_coleccion" FOREIGN KEY ("id_coleccion_normativa") REFERENCES "coleccion_normativa" ("id_coleccion_normativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_intervencion_humana" ADD CONSTRAINT "fk_intervencion_ejecucion" FOREIGN KEY ("id_ejecucion_agente") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_intervencion_humana" ADD CONSTRAINT "fk_intervencion_responsable" FOREIGN KEY ("id_usuario_responsable") REFERENCES "usuario" ("id_usuario") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_intervencion_humana" ADD CONSTRAINT "fk_intervencion_emisor" FOREIGN KEY ("id_usuario_emisor") REFERENCES "usuario" ("id_usuario") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "dia_no_habil" ADD CONSTRAINT "fk_dia_no_habil_sede" FOREIGN KEY ("id_sede") REFERENCES "sede" ("id_sede") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "plazo_tramite" ADD CONSTRAINT "fk_plazo_tramite" FOREIGN KEY ("id_tramite") REFERENCES "tramite" ("id_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "plazo_tramite" ADD CONSTRAINT "fk_plazo_regla" FOREIGN KEY ("id_regla_plazo") REFERENCES "regla_plazo" ("id_regla_plazo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "notificacion" ADD CONSTRAINT "fk_notificacion_destinatario" FOREIGN KEY ("id_persona_destinatario") REFERENCES "persona" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "notificacion" ADD CONSTRAINT "fk_notificacion_tramite" FOREIGN KEY ("id_tramite") REFERENCES "tramite" ("id_tramite") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "notificacion" ADD CONSTRAINT "fk_notificacion_plazo" FOREIGN KEY ("id_plazo_tramite") REFERENCES "plazo_tramite" ("id_plazo_tramite") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "notificacion" ADD CONSTRAINT "fk_notificacion_ejecucion" FOREIGN KEY ("id_ejecucion_agente") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "auditoria_cambio" ADD CONSTRAINT "fk_auditoria_usuario" FOREIGN KEY ("id_usuario") REFERENCES "usuario" ("id_usuario") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "auditoria_cambio" ADD CONSTRAINT "fk_auditoria_ejecucion" FOREIGN KEY ("id_ejecucion_agente") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "actividad_auxiliar_academico" ADD CONSTRAINT "fk_actividad_auxiliar_persona" FOREIGN KEY ("id_persona_auxiliar") REFERENCES "academico_especial" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "actividad_auxiliar_academico" ADD CONSTRAINT "fk_actividad_auxiliar_supervisor" FOREIGN KEY ("id_persona_supervisor") REFERENCES "personal_academico" ("id_persona") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "decision_instancia" ADD CONSTRAINT "fk_decision_intervencion_hitl" FOREIGN KEY ("id_intervencion_humana") REFERENCES "solicitud_intervencion_humana" ("id_intervencion_humana") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "recaudo_tramite" ADD CONSTRAINT "fk_recaudo_anterior" FOREIGN KEY ("id_recaudo_anterior") REFERENCES "recaudo_tramite" ("id_recaudo_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "nivel_tabulador_salarial" ADD CONSTRAINT "fk_tabulador_acto_sancion" FOREIGN KEY ("id_acto_sancion") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "puntaje_baremo" ADD CONSTRAINT "fk_puntaje_baremo_ejecucion" FOREIGN KEY ("id_ejecucion_agente") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "sesion_usuario" ADD CONSTRAINT "fk_sesion_usuario" FOREIGN KEY ("id_usuario") REFERENCES "usuario" ("id_usuario") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_suplido" FOREIGN KEY ("id_usuario_suplido") REFERENCES "usuario" ("id_usuario") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_asignador" FOREIGN KEY ("id_usuario_asignador") REFERENCES "usuario" ("id_usuario") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_aprobador" FOREIGN KEY ("id_usuario_aprobador") REFERENCES "usuario" ("id_usuario") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_acto_autorizacion" FOREIGN KEY ("id_acto_autorizacion") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "coleccion_normativa" ADD CONSTRAINT "fk_coleccion_indexador" FOREIGN KEY ("id_usuario_indexador") REFERENCES "usuario" ("id_usuario") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "coleccion_normativa" ADD CONSTRAINT "fk_coleccion_aprobador" FOREIGN KEY ("id_usuario_aprobador") REFERENCES "usuario" ("id_usuario") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "coleccion_normativa" ADD CONSTRAINT "fk_coleccion_acto_aprobacion" FOREIGN KEY ("id_acto_aprobacion") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "coleccion_normativa" ADD CONSTRAINT "fk_coleccion_anterior" FOREIGN KEY ("id_coleccion_anterior") REFERENCES "coleccion_normativa" ("id_coleccion_normativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_sede" FOREIGN KEY ("id_sede") REFERENCES "sede" ("id_sede") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_departamento" FOREIGN KEY ("id_departamento_academico") REFERENCES "departamento_academico" ("id_departamento_academico") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_area" FOREIGN KEY ("id_area_conocimiento") REFERENCES "area_conocimiento" ("id_area_conocimiento") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "usuario_rol" ADD CONSTRAINT "fk_usuario_rol_unidad" FOREIGN KEY ("id_unidad_organizativa") REFERENCES "unidad_organizativa" ("id_unidad_organizativa") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "plazo_tramite" ADD CONSTRAINT "fk_plazo_acto_prorroga" FOREIGN KEY ("id_acto_prorroga") REFERENCES "acto_administrativo" ("id_acto_administrativo") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "plazo_tramite" ADD CONSTRAINT "fk_plazo_ejecucion_agente" FOREIGN KEY ("id_ejecucion_agente") REFERENCES "ejecucion_agente" ("id_ejecucion_agente") ON DELETE SET NULL ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_ascenso" ADD CONSTRAINT "fk_solicitud_ascenso_tramite_disjunto" FOREIGN KEY ("id_tramite", "tipo_tramite") REFERENCES "tramite" ("id_tramite", "tipo_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "concurso_oposicion" ADD CONSTRAINT "fk_concurso_oposicion_tramite_disjunto" FOREIGN KEY ("id_tramite", "tipo_tramite") REFERENCES "tramite" ("id_tramite", "tipo_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "inscripcion_concurso" ADD CONSTRAINT "fk_inscripcion_concurso_tramite_disjunto" FOREIGN KEY ("id_tramite", "tipo_tramite") REFERENCES "tramite" ("id_tramite", "tipo_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "solicitud_personal" ADD CONSTRAINT "fk_solicitud_personal_tramite_disjunto" FOREIGN KEY ("id_tramite", "tipo_tramite") REFERENCES "tramite" ("id_tramite", "tipo_tramite") ON DELETE RESTRICT ON UPDATE CASCADE DEFERRABLE INITIALLY IMMEDIATE;

COMMIT;
