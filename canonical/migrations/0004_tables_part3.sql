-- sigma-migration: id=0004_tables_part3 | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0004_tables_part3.sql
-- Fuente canónica: canonical/schema.dbml (exportado con @dbml/core 13.1.1 para PostgreSQL 15)

BEGIN;
SET LOCAL lock_timeout = '5s';
CREATE TABLE "funcion_cargo" (
  "id_clase_cargo" uuid NOT NULL,
  "numero_orden" smallint NOT NULL,
  "descripcion" text NOT NULL,
  "es_cardinal" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_funcion_cargo_orden" CHECK (numero_orden > 0),
  PRIMARY KEY ("id_clase_cargo", "numero_orden")
);

CREATE TABLE "requisito_cargo" (
  "id_clase_cargo" uuid NOT NULL,
  "alternativa" alternativa_requisito NOT NULL,
  "nivel_educativo" nivel_titulo NOT NULL,
  "anios_experiencia" smallint NOT NULL,
  "exige_experiencia_en_uneg" boolean NOT NULL DEFAULT false,
  "exige_cursos_capacitacion" boolean NOT NULL DEFAULT false,
  "area_conocimiento_afin" varchar(250),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_requisito_cargo_experiencia" CHECK (anios_experiencia >= 0),
  PRIMARY KEY ("id_clase_cargo", "alternativa")
);

CREATE TABLE "competencia_cargo" (
  "id_competencia_cargo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_clase_cargo" uuid NOT NULL,
  "tipo" tipo_competencia_cargo NOT NULL,
  "descripcion" varchar(300) NOT NULL,
  "obligatoria" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "transicion_cargo" (
  "id_clase_cargo_origen" uuid NOT NULL,
  "id_clase_cargo_destino" uuid NOT NULL,
  "tipo" tipo_transicion_cargo NOT NULL,
  "cambio_escala" boolean NOT NULL DEFAULT false,
  "observacion" varchar(250),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_transicion_no_reflexiva" CHECK (id_clase_cargo_origen <> id_clase_cargo_destino),
  PRIMARY KEY ("id_clase_cargo_origen", "id_clase_cargo_destino")
);

CREATE TABLE "grupo_transferencia" (
  "id_grupo_base" uuid NOT NULL,
  "id_grupo_vinculado" uuid NOT NULL,
  "etiqueta_vinculo" varchar(100) NOT NULL,
  "activo" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_grupo_transferencia_distintos" CHECK (id_grupo_base <> id_grupo_vinculado),
  PRIMARY KEY ("id_grupo_base", "id_grupo_vinculado")
);

CREATE TABLE "empleado_administrativo" (
  "id_persona" uuid PRIMARY KEY,
  "codigo_empleado" varchar(15) UNIQUE NOT NULL,
  "tipo_personal" tipo_personal_administrativo NOT NULL,
  "condicion" condicion_laboral NOT NULL,
  "fecha_ingreso" date NOT NULL,
  "afiliado_parasistemas" boolean NOT NULL DEFAULT false,
  "fecha_egreso" date,
  "causa_egreso" causa_egreso,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_empleado_egreso_consistente" CHECK ((fecha_egreso is null) = (causa_egreso is null)),
  CONSTRAINT "ck_empleado_fechas_validas" CHECK (fecha_egreso is null or fecha_egreso >= fecha_ingreso)
);

CREATE TABLE "plaza_rac" (
  "id_plaza_rac" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_clase_cargo" uuid NOT NULL,
  "id_unidad_organizativa" uuid NOT NULL,
  "codigo_plaza" varchar(25) UNIQUE NOT NULL,
  "estado" estado_plaza NOT NULL DEFAULT 'ACTIVA',
  "fecha_creacion" date NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "asignacion_cargo" (
  "id_asignacion_cargo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_plaza_rac" uuid NOT NULL,
  "id_tramite" uuid,
  "id_acto_administrativo" uuid,
  "tipo_movimiento" tipo_movimiento_cargo NOT NULL,
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date,
  "periodo_prueba_aprobado" boolean,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_asignacion_cargo_fechas" CHECK (fecha_fin is null or fecha_fin >= fecha_inicio)
);

CREATE TABLE "evaluacion_desempeno_administrativo" (
  "id_evaluacion_desempeno_administrativo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_persona_evaluador" uuid NOT NULL,
  "fecha_inicio_periodo" date NOT NULL,
  "fecha_fin_periodo" date NOT NULL,
  "puntuacion" decimal(5,2) NOT NULL,
  "escala_maxima" decimal(5,2) NOT NULL DEFAULT 100,
  "calificacion" calificacion_desempeno_administrativo NOT NULL,
  "observacion" varchar(300),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_eval_adm_puntuacion_escala" CHECK (escala_maxima > 0 and puntuacion >= 0 and puntuacion <= escala_maxima),
  CONSTRAINT "ck_evaluacion_adm_fechas" CHECK (fecha_fin_periodo > fecha_inicio_periodo),
  CONSTRAINT "ck_evaluacion_adm_no_autoevaluacion" CHECK (id_persona <> id_persona_evaluador)
);

CREATE TABLE "solicitud_personal" (
  "id_tramite" uuid PRIMARY KEY,
  "tipo_tramite" tipo_tramite NOT NULL DEFAULT 'SOLICITUD_PERSONAL_ADMINISTRATIVO',
  "id_plaza_rac" uuid NOT NULL,
  "motivo_vacante" motivo_vacante NOT NULL,
  "fecha_comunicacion" date NOT NULL,
  "fecha_recepcion_direccion_personal" date,
  "disponibilidad_presupuestaria_verificada" boolean NOT NULL DEFAULT false,
  "exceptuado_fases_seleccion_rectoral" boolean NOT NULL DEFAULT false,
  "fuente_reclutamiento" fuente_reclutamiento,
  "estado" estado_solicitud_personal NOT NULL DEFAULT 'RECIBIDA',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_solicitud_personal_tipo_tramite" CHECK (tipo_tramite = 'SOLICITUD_PERSONAL_ADMINISTRATIVO')
);

CREATE TABLE "candidatura" (
  "id_candidatura" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_tramite" uuid NOT NULL,
  "id_persona" uuid NOT NULL,
  "origen" origen_candidatura NOT NULL,
  "orden_terna" smallint,
  "fecha_oferta_servicios" date,
  "estado" estado_candidatura NOT NULL DEFAULT 'PRESELECCIONADA',
  "motivo_decision" varchar(300),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_candidatura_terna_1_3" CHECK (orden_terna is null or orden_terna between 1 and 3)
);

CREATE TABLE "etapa_seleccion" (
  "id_etapa_seleccion" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_candidatura" uuid NOT NULL,
  "id_persona_responsable" uuid,
  "tipo_etapa" tipo_etapa_seleccion NOT NULL,
  "fecha" date NOT NULL,
  "resultado" resultado_etapa NOT NULL DEFAULT 'PENDIENTE',
  "puntuacion" decimal(5,2),
  "observacion" varchar(400),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "factor_baremo" (
  "id_factor_baremo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(30) UNIQUE NOT NULL,
  "nombre" varchar(150) NOT NULL,
  "puntaje_maximo" decimal(6,2) NOT NULL,
  "descripcion" varchar(400),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_factor_baremo_puntaje_maximo_0" CHECK (puntaje_maximo > 0)
);

CREATE TABLE "puntaje_baremo" (
  "id_candidatura" uuid NOT NULL,
  "id_factor_baremo" uuid NOT NULL,
  "puntaje" decimal(6,2) NOT NULL,
  "observacion" varchar(300),
  "id_ejecucion_agente" uuid,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_puntaje_baremo_puntaje_0" CHECK (puntaje >= 0),
  PRIMARY KEY ("id_candidatura", "id_factor_baremo")
);

CREATE TABLE "registro_elegible" (
  "id_registro_elegible" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_clase_cargo" uuid NOT NULL,
  "id_candidatura_origen" uuid,
  "tipo" tipo_registro_elegible NOT NULL,
  "fecha_registro" date NOT NULL,
  "vigente_hasta" date,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_registro_elegible_vigencia" CHECK (vigente_hasta is null or vigente_hasta >= fecha_registro)
);

CREATE TABLE "punto_cuenta" (
  "id_punto_cuenta" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_candidatura" uuid UNIQUE NOT NULL,
  "numero" varchar(30) UNIQUE NOT NULL,
  "condicion_ingreso" condicion_laboral NOT NULL,
  "es_autorizacion_pago_suplencia" boolean NOT NULL DEFAULT false,
  "duracion_suplencia_meses" decimal(4,2),
  "organo_aprobador_esperado" tipo_instancia NOT NULL DEFAULT 'RECTORADO',
  "requiere_traspaso_presupuestario" boolean NOT NULL DEFAULT false,
  "requiere_planilla_prima_profesional" boolean NOT NULL DEFAULT false,
  "imputacion_presupuestaria" varchar(60),
  "fecha_elaboracion" date NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_punto_cuenta_enrutamiento_exclusivo" CHECK ((condicion_ingreso = 'FIJO' and es_autorizacion_pago_suplencia = false and duracion_suplencia_meses is null and organo_aprobador_esperado = 'RECTORADO') or (condicion_ingreso = 'SUPLENTE_EVENTUAL' and es_autorizacion_pago_suplencia = true and duracion_suplencia_meses is not null and duracion_suplencia_meses > 0 and duracion_suplencia_meses <= 3 and organo_aprobador_esperado = 'RECTORADO') or (condicion_ingreso = 'SUPLENTE_EVENTUAL' and es_autorizacion_pago_suplencia = false and duracion_suplencia_meses is not null and duracion_suplencia_meses > 3 and organo_aprobador_esperado = 'CONSEJO_UNIVERSITARIO') or (condicion_ingreso = 'CONTRATADO' and es_autorizacion_pago_suplencia = false and duracion_suplencia_meses is null and organo_aprobador_esperado = 'CONSEJO_UNIVERSITARIO'))
);

CREATE TABLE "usuario" (
  "id_usuario" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid UNIQUE NOT NULL,
  "nombre_usuario" varchar(60) UNIQUE NOT NULL,
  "hash_credencial" varchar(255),
  "proveedor_identidad" varchar(40),
  "mfa_habilitado" boolean NOT NULL DEFAULT false,
  "mfa_secreto_cifrado" varchar(255),
  "credencial_actualizada_at" timestamptz,
  "credencial_expira_en" timestamptz,
  "estado_cuenta" estado_cuenta_usuario NOT NULL DEFAULT 'ACTIVA',
  "intentos_fallidos" smallint NOT NULL DEFAULT 0,
  "bloqueado_hasta" timestamptz,
  "activo" boolean NOT NULL DEFAULT true,
  "ultimo_acceso" timestamptz,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_usuario_metodo_auth" CHECK (hash_credencial is not null or proveedor_identidad is not null),
  CONSTRAINT "ck_usuario_intentos_no_neg" CHECK (intentos_fallidos >= 0),
  CONSTRAINT "ck_usuario_estado_activo" CHECK (activo = (estado_cuenta = 'ACTIVA')),
  CONSTRAINT "ck_usuario_mfa_secreto" CHECK (mfa_habilitado = false or mfa_secreto_cifrado is not null),
  CONSTRAINT "ck_usuario_credencial_expira" CHECK (credencial_expira_en is null or credencial_actualizada_at is null or credencial_expira_en > credencial_actualizada_at)
);

CREATE TABLE "sesion_usuario" (
  "id_sesion_usuario" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_usuario" uuid NOT NULL,
  "jti_hash" char(64) UNIQUE NOT NULL,
  "direccion_ip" varchar(45),
  "user_agent" varchar(300),
  "emitida_en" timestamptz NOT NULL DEFAULT (now()),
  "expira_en" timestamptz NOT NULL,
  "revocada_en" timestamptz,
  "motivo_revocacion" varchar(120),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_sesion_expiracion_valida" CHECK (expira_en > emitida_en),
  CONSTRAINT "ck_sesion_revocacion_valida" CHECK (revocada_en is null or revocada_en >= emitida_en)
);

CREATE TABLE "rol_sistema" (
  "id_rol_sistema" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(40) UNIQUE NOT NULL,
  "nombre" varchar(100) NOT NULL,
  "descripcion" varchar(300),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "permiso_sistema" (
  "id_permiso_sistema" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(80) UNIQUE NOT NULL,
  "nombre" varchar(120) NOT NULL,
  "descripcion" varchar(300),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "rol_permiso" (
  "id_rol_sistema" uuid NOT NULL,
  "id_permiso_sistema" uuid NOT NULL,
  "fecha_asignacion" date NOT NULL DEFAULT (current_date),
  "activo" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  PRIMARY KEY ("id_rol_sistema", "id_permiso_sistema")
);

CREATE TABLE "usuario_rol" (
  "id_usuario_rol" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_usuario" uuid NOT NULL,
  "id_rol_sistema" uuid NOT NULL,
  "fecha_asignacion" date NOT NULL,
  "fecha_revocacion" date,
  "activo" boolean NOT NULL DEFAULT true,
  "es_principal" boolean NOT NULL DEFAULT true,
  "id_usuario_suplido" uuid,
  "id_usuario_asignador" uuid,
  "requiere_doble_aprobacion" boolean NOT NULL DEFAULT false,
  "id_usuario_aprobador" uuid,
  "fecha_aprobacion" timestamptz,
  "id_acto_autorizacion" uuid,
  "id_sede" uuid,
  "id_departamento_academico" uuid,
  "id_area_conocimiento" uuid,
  "id_unidad_organizativa" uuid,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_usuario_rol_fechas" CHECK (fecha_revocacion is null or fecha_revocacion >= fecha_asignacion),
  CONSTRAINT "ck_usuario_rol_activo_revocado" CHECK (activo = (fecha_revocacion is null and (requiere_doble_aprobacion = false or fecha_aprobacion is not null))),
  CONSTRAINT "ck_usuario_rol_no_autosuplencia" CHECK (id_usuario_suplido is null or id_usuario_suplido <> id_usuario),
  CONSTRAINT "ck_usuario_rol_suplencia_xor" CHECK ((es_principal = true and id_usuario_suplido is null) or (es_principal = false and id_usuario_suplido is not null)),
  CONSTRAINT "ck_usuario_rol_ambito_unico" CHECK (num_nonnulls(id_sede, id_departamento_academico, id_area_conocimiento, id_unidad_organizativa) <= 1),
  CONSTRAINT "ck_usuario_rol_no_autoasignacion" CHECK (id_usuario_asignador is null or id_usuario_asignador <> id_usuario),
  CONSTRAINT "ck_usuario_rol_aprobacion_completa" CHECK ((id_usuario_aprobador is null) = (fecha_aprobacion is null)),
  CONSTRAINT "ck_usuario_rol_doble_aprobacion_sod" CHECK (id_usuario_aprobador is null or (id_usuario_aprobador <> id_usuario and (id_usuario_asignador is null or id_usuario_aprobador <> id_usuario_asignador))),
  CONSTRAINT "ck_usuario_rol_critico_acto" CHECK (requiere_doble_aprobacion = false or fecha_aprobacion is null or id_acto_autorizacion is not null)
);

CREATE TABLE "agente" (
  "id_agente" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(40) UNIQUE NOT NULL,
  "nombre" varchar(100) NOT NULL,
  "tipo" tipo_agente NOT NULL,
  "modelo_llm" varchar(80),
  "version" varchar(20) NOT NULL,
  "activo" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "ejecucion_agente" (
  "id_ejecucion_agente" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_agente" uuid NOT NULL,
  "id_tramite" uuid,
  "id_ejecucion_padre" uuid,
  "workflow_run_id" varchar(120),
  "disparador" disparador_ejecucion NOT NULL,
  "estado" estado_ejecucion_agente NOT NULL DEFAULT 'PENDIENTE',
  "entrada" jsonb,
  "salida" jsonb,
  "tokens_consumidos" integer,
  "latencia_ms" integer,
  "mensaje_error" text,
  "fecha_inicio" timestamptz NOT NULL DEFAULT (now()),
  "fecha_fin" timestamptz,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_ejec_agente_tokens_no_neg" CHECK (tokens_consumidos is null or tokens_consumidos >= 0),
  CONSTRAINT "ck_ejec_agente_latencia_no_neg" CHECK (latencia_ms is null or latencia_ms >= 0),
  CONSTRAINT "ck_ejecucion_agente_fechas" CHECK (fecha_fin is null or fecha_fin >= fecha_inicio)
);

CREATE TABLE "mensaje_agente" (
  "id_mensaje_agente" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_ejecucion_emisora" uuid NOT NULL,
  "id_agente_receptor" uuid NOT NULL,
  "id_mensaje_respondido" uuid,
  "performativa" performativa_mensaje NOT NULL,
  "contenido" jsonb NOT NULL,
  "fecha_envio" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "coleccion_normativa" (
  "id_coleccion_normativa" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(80) UNIQUE NOT NULL,
  "reglamento_fuente" varchar(150) NOT NULL,
  "version_reglamento" varchar(30) NOT NULL,
  "modelo_embeddings" varchar(100) NOT NULL,
  "dimension_vector" smallint NOT NULL,
  "hash_sha256" char(64) NOT NULL,
  "id_coleccion_anterior" uuid,
  "fecha_indexacion" timestamptz NOT NULL,
  "id_usuario_indexador" uuid,
  "id_usuario_aprobador" uuid,
  "id_acto_aprobacion" uuid,
  "fecha_aprobacion" timestamptz,
  "activa" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_coleccion_normativa_dimension_vector_0" CHECK (dimension_vector > 0),
  CONSTRAINT "ck_coleccion_no_autoreferencia" CHECK (id_coleccion_anterior is null or id_coleccion_anterior <> id_coleccion_normativa),
  CONSTRAINT "ck_coleccion_aprobacion_completa" CHECK ((id_usuario_aprobador is null) = (fecha_aprobacion is null)),
  CONSTRAINT "ck_coleccion_activa_aprobada" CHECK (activa = false or (id_usuario_aprobador is not null and id_acto_aprobacion is not null)),
  CONSTRAINT "ck_coleccion_sod_indexador_aprobador" CHECK (id_usuario_indexador is null or id_usuario_aprobador is null or id_usuario_aprobador <> id_usuario_indexador)
);

CREATE TABLE "evidencia_normativa_ejecucion" (
  "id_evidencia_normativa" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_ejecucion_agente" uuid NOT NULL,
  "id_coleccion_normativa" uuid NOT NULL,
  "articulo_referencia" varchar(60) NOT NULL,
  "fragmento_normativo" text NOT NULL,
  "puntaje_relevancia" decimal(5,4) NOT NULL,
  "fecha_consulta" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "solicitud_intervencion_humana" (
  "id_intervencion_humana" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_ejecucion_agente" uuid NOT NULL,
  "id_usuario_responsable" uuid,
  "id_usuario_emisor" uuid,
  "nombre_senal" varchar(80) NOT NULL,
  "estado" estado_intervencion_humana NOT NULL DEFAULT 'PENDIENTE',
  "payload_requerido" jsonb,
  "payload_respuesta" jsonb,
  "fecha_limite" timestamptz,
  "fecha_respuesta" timestamptz,
  "observacion" varchar(400),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_intervencion_respondida_completa" CHECK (estado <> 'RESPONDIDA' or (id_usuario_emisor is not null and fecha_respuesta is not null and payload_respuesta is not null))
);

CREATE TABLE "regla_plazo" (
  "id_regla_plazo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(50) UNIQUE NOT NULL,
  "descripcion" varchar(300) NOT NULL,
  "tipo_tramite" tipo_tramite NOT NULL,
  "cantidad" smallint NOT NULL,
  "unidad" unidad_plazo NOT NULL,
  "base_normativa" varchar(100) NOT NULL,
  "activa" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_regla_plazo_cantidad_0" CHECK (cantidad > 0)
);

CREATE TABLE "dia_no_habil" (
  "id_dia_no_habil" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "fecha" date NOT NULL,
  "id_sede" uuid,
  "tipo" tipo_dia_no_habil NOT NULL,
  "descripcion" varchar(150) NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "plazo_tramite" (
  "id_plazo_tramite" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_tramite" uuid NOT NULL,
  "id_regla_plazo" uuid NOT NULL,
  "fecha_inicio_computo" date NOT NULL,
  "fecha_vencimiento" date NOT NULL,
  "fecha_cumplimiento" date,
  "estado" estado_plazo NOT NULL DEFAULT 'EN_CURSO',
  "fecha_suspension" date,
  "dias_suspendidos_acumulados" smallint NOT NULL DEFAULT 0,
  "motivo_suspension_prorroga" varchar(300),
  "id_acto_prorroga" uuid,
  "id_ejecucion_agente" uuid,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_plazo_tramite_fechas" CHECK (fecha_vencimiento >= fecha_inicio_computo),
  CONSTRAINT "ck_plazo_dias_susp_no_neg" CHECK (dias_suspendidos_acumulados >= 0),
  CONSTRAINT "ck_plazo_suspension_coherente" CHECK (estado <> 'SUSPENDIDO' or fecha_suspension is not null)
);

CREATE TABLE "notificacion" (
  "id_notificacion" uuid NOT NULL DEFAULT (gen_random_uuid()),
  "id_persona_destinatario" uuid NOT NULL,
  "id_tramite" uuid,
  "id_plazo_tramite" uuid,
  "id_ejecucion_agente" uuid,
  "tipo" tipo_notificacion NOT NULL,
  "canal" canal_notificacion NOT NULL,
  "asunto" varchar(200) NOT NULL,
  "cuerpo" text NOT NULL,
  "fecha_envio" timestamptz NOT NULL DEFAULT (now()),
  "fecha_lectura_o_entrega" timestamptz,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_notificacion_sin_redundancia_tramite" CHECK (num_nonnulls(id_tramite, id_plazo_tramite) <= 1),
  PRIMARY KEY ("id_notificacion", "fecha_envio")
);

CREATE TABLE "auditoria_cambio" (
  "id_auditoria_cambio" uuid NOT NULL DEFAULT (gen_random_uuid()),
  "tipo_actor" tipo_actor_auditoria NOT NULL DEFAULT 'HUMANO',
  "id_usuario" uuid,
  "id_ejecucion_agente" uuid,
  "nombre_tabla" varchar(63) NOT NULL,
  "id_registro" varchar(64) NOT NULL,
  "operacion" operacion_auditoria NOT NULL,
  "datos_anteriores" jsonb,
  "datos_nuevos" jsonb,
  "direccion_ip" varchar(45),
  "prev_hash" char(64),
  "row_hash" char(64) NOT NULL,
  "fecha_operacion" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_auditoria_cambio_actor" CHECK ((tipo_actor = 'HUMANO' and id_usuario is not null and id_ejecucion_agente is null) or (tipo_actor = 'AGENTE' and id_ejecucion_agente is not null and id_usuario is null) or (tipo_actor = 'SISTEMA' and id_usuario is null and id_ejecucion_agente is null)),
  PRIMARY KEY ("id_auditoria_cambio", "fecha_operacion")
);

CREATE TABLE "transicion_estado_permitida" (
  "id_transicion_estado" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "tipo_tramite" tipo_tramite NOT NULL,
  "estado_origen" varchar(40) NOT NULL,
  "estado_destino" varchar(40) NOT NULL,
  "requiere_intervencion_humana" boolean NOT NULL DEFAULT false,
  "base_normativa" varchar(120) NOT NULL,
  "activa" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_transicion_estado_no_reflexiva" CHECK (estado_origen <> estado_destino)
);

COMMIT;
