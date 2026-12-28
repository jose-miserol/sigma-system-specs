-- sigma-migration: id=0002_tables_part1 | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0002_tables_part1.sql
-- Fuente canónica: canonical/schema.dbml (exportado con @dbml/core 13.1.1 para PostgreSQL 15)

BEGIN;
SET LOCAL lock_timeout = '5s';
CREATE TABLE "division_territorial" (
  "id_division_territorial" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_division_padre" uuid,
  "nivel" nivel_territorial NOT NULL,
  "codigo" varchar(10) UNIQUE NOT NULL,
  "nombre" varchar(100) NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_division_no_ciclo_propio" CHECK (id_division_padre is null or id_division_padre <> id_division_territorial)
);

CREATE TABLE "sede" (
  "id_sede" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_division_territorial" uuid NOT NULL,
  "codigo" varchar(10) UNIQUE NOT NULL,
  "nombre" varchar(100) UNIQUE NOT NULL,
  "activa" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "unidad_organizativa" (
  "id_unidad_organizativa" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_unidad_padre" uuid,
  "id_sede" uuid NOT NULL,
  "codigo" varchar(20) UNIQUE NOT NULL,
  "nombre" varchar(150) NOT NULL,
  "tipo" tipo_unidad_organizativa NOT NULL,
  "activa" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_unidad_no_auto_padre" CHECK (id_unidad_padre is null or id_unidad_padre <> id_unidad_organizativa)
);

CREATE TABLE "departamento_academico" (
  "id_departamento_academico" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_sede" uuid,
  "codigo" varchar(15) UNIQUE NOT NULL,
  "nombre" varchar(150) UNIQUE NOT NULL,
  "activo" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "area_conocimiento" (
  "id_area_conocimiento" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_departamento_academico" uuid NOT NULL,
  "codigo" varchar(15) NOT NULL,
  "nombre" varchar(150) NOT NULL,
  "activa" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "instancia" (
  "id_instancia" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(64) UNIQUE NOT NULL,
  "nombre" varchar(150) NOT NULL,
  "tipo" tipo_instancia NOT NULL,
  "id_departamento_academico" uuid,
  "id_area_conocimiento" uuid,
  "id_unidad_organizativa" uuid,
  "activa" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_instancia_un_solo_ambito" CHECK (num_nonnulls(id_departamento_academico, id_area_conocimiento, id_unidad_organizativa) <= 1)
);

CREATE TABLE "integrante_instancia" (
  "id_integrante_instancia" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_instancia" uuid NOT NULL,
  "id_persona" uuid NOT NULL,
  "id_acto_designacion" uuid,
  "rol" rol_integrante_instancia NOT NULL,
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date,
  "es_ratificacion" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_integrante_fechas_validas" CHECK (fecha_fin is null or fecha_fin >= fecha_inicio)
);

CREATE TABLE "acto_administrativo" (
  "id_acto_administrativo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_instancia" uuid NOT NULL,
  "tipo_acto" tipo_acto_administrativo NOT NULL,
  "numero" varchar(50) NOT NULL,
  "numero_acta_sesion" varchar(25),
  "fecha_emision" date NOT NULL,
  "asunto" varchar(350) NOT NULL,
  "uri_documento" varchar(500),
  "hash_sha256" char(64),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "persona" (
  "id_persona" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "tipo_documento" tipo_documento_identidad NOT NULL,
  "numero_documento" varchar(15) NOT NULL,
  "primer_nombre" varchar(60) NOT NULL,
  "segundo_nombre" varchar(60),
  "primer_apellido" varchar(60) NOT NULL,
  "segundo_apellido" varchar(60),
  "sexo" sexo_biologico NOT NULL,
  "fecha_nacimiento" date,
  "nacionalidad" varchar(60) NOT NULL DEFAULT 'Venezolana',
  "gaceta_naturalizacion" varchar(40),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "persona_telefono" (
  "id_persona_telefono" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "tipo" tipo_telefono NOT NULL,
  "codigo_pais" varchar(5) NOT NULL DEFAULT '+58',
  "codigo_area" varchar(5) NOT NULL,
  "numero" varchar(12) NOT NULL,
  "es_principal" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "persona_correo" (
  "id_persona_correo" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "tipo" tipo_correo NOT NULL,
  "direccion_correo" varchar(254) UNIQUE NOT NULL,
  "es_principal" boolean NOT NULL DEFAULT false,
  "verificado" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "persona_direccion" (
  "id_persona_direccion" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "tipo" tipo_direccion NOT NULL,
  "id_parroquia" uuid,
  "urbanizacion_sector" varchar(100) NOT NULL,
  "avenida_calle" varchar(100) NOT NULL,
  "inmueble" varchar(100) NOT NULL,
  "punto_referencia" varchar(200),
  "codigo_postal" varchar(10),
  "es_domicilio_notificacion" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "institucion_educativa" (
  "id_institucion_educativa" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "nombre" varchar(200) NOT NULL,
  "tipo" tipo_institucion_educativa NOT NULL,
  "codigo_pais" char(2) NOT NULL DEFAULT 'VE',
  "autorizada_cnu" boolean NOT NULL DEFAULT false,
  "tiene_convenio_uneg" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "titulo_academico" (
  "id_titulo_academico" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_institucion_educativa" uuid NOT NULL,
  "nivel" nivel_titulo NOT NULL,
  "denominacion" varchar(200) NOT NULL,
  "fecha_grado" date NOT NULL,
  "con_trabajo_grado" boolean NOT NULL DEFAULT false,
  "fecha_aprobacion_trabajo_grado" date,
  "promedio_calificaciones" decimal(5,2),
  "escala_maxima" decimal(5,2),
  "mencion" mencion_honorifica NOT NULL DEFAULT 'NINGUNA',
  "porcentaje_reprobadas" decimal(5,2),
  "reprobadas_en_area" smallint,
  "registrado_legalizado" boolean NOT NULL DEFAULT true,
  "uri_documento" varchar(500),
  "verificado" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_titulo_fecha_requiere_tg" CHECK (fecha_aprobacion_trabajo_grado is null or con_trabajo_grado = true),
  CONSTRAINT "ck_titulo_promedio_escala" CHECK (promedio_calificaciones is null or (escala_maxima is not null and promedio_calificaciones > 0 and promedio_calificaciones <= escala_maxima)),
  CONSTRAINT "ck_titulo_pct_reprobadas" CHECK (porcentaje_reprobadas is null or porcentaje_reprobadas between 0 and 100),
  CONSTRAINT "ck_titulo_reprobadas_area" CHECK (reprobadas_en_area is null or reprobadas_en_area >= 0)
);

CREATE TABLE "credito_postgrado" (
  "id_credito_postgrado" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_institucion_educativa" uuid NOT NULL,
  "nombre_programa" varchar(200) NOT NULL,
  "nombre_asignatura" varchar(200) NOT NULL,
  "unidades_credito" smallint NOT NULL,
  "calificacion_obtenida" decimal(5,2) NOT NULL,
  "escala_maxima" smallint NOT NULL DEFAULT 10,
  "es_metodologia_investigacion" boolean NOT NULL DEFAULT false,
  "fecha_aprobacion" date NOT NULL,
  "uri_certificado_notas" varchar(500),
  "verificado" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_credito_uc_positivas" CHECK (unidades_credito > 0),
  CONSTRAINT "ck_credito_calificacion_escala" CHECK (escala_maxima > 0 and calificacion_obtenida > 0 and calificacion_obtenida <= escala_maxima)
);

CREATE TABLE "credencial_investigador" (
  "id_credencial_investigador" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "programa" programa_investigador NOT NULL DEFAULT 'PPI',
  "nivel" nivel_investigador NOT NULL,
  "numero_registro" varchar(60) UNIQUE NOT NULL,
  "fecha_emision" date NOT NULL,
  "fecha_vencimiento" date,
  "uri_constancia" varchar(500),
  "verificado" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_credencial_fechas" CHECK (fecha_vencimiento is null or fecha_vencimiento >= fecha_emision)
);

CREATE TABLE "experiencia_laboral" (
  "id_experiencia_laboral" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_institucion_educativa" uuid,
  "id_dedicacion" uuid,
  "nombre_organizacion" varchar(200) NOT NULL,
  "cargo_desempenado" varchar(150) NOT NULL,
  "area_funcional" varchar(150),
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date,
  "uri_constancia" varchar(500),
  "verificado" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_experiencia_fechas" CHECK (fecha_fin is null or fecha_fin >= fecha_inicio)
);

CREATE TABLE "capacitacion_persona" (
  "id_capacitacion_persona" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "nombre_curso" varchar(200) NOT NULL,
  "institucion_dictante" varchar(200) NOT NULL,
  "horas_academicas" smallint NOT NULL,
  "fecha_culminacion" date NOT NULL,
  "tiene_certificado" boolean NOT NULL DEFAULT true,
  "uri_certificado" varchar(500),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_capacitacion_horas_positivas" CHECK (horas_academicas > 0)
);

CREATE TABLE "impedimento_persona" (
  "id_persona_aspirante" uuid NOT NULL,
  "id_persona_relacionada" uuid NOT NULL,
  "causal" causal_impedimento NOT NULL,
  "grado_parentesco" smallint,
  "fecha_declaracion" date NOT NULL,
  "observacion" varchar(300),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_impedimento_no_reflexivo" CHECK (id_persona_aspirante <> id_persona_relacionada),
  CONSTRAINT "ck_impedimento_grado_por_causal" CHECK ((causal = 'CONSANGUINIDAD' and grado_parentesco is not null and grado_parentesco between 1 and 4) or (causal = 'AFINIDAD' and grado_parentesco is not null and grado_parentesco between 1 and 2) or (causal not in ('CONSANGUINIDAD', 'AFINIDAD') and grado_parentesco is null)),
  PRIMARY KEY ("id_persona_aspirante", "id_persona_relacionada", "causal")
);

CREATE TABLE "personal_academico" (
  "id_persona" uuid PRIMARY KEY,
  "codigo_ficha" varchar(15) UNIQUE NOT NULL,
  "clasificacion_vigente" clasificacion_personal_academico NOT NULL,
  "id_acto_distincion_o_jubilacion" uuid,
  "fecha_ingreso_uneg" date NOT NULL,
  "fecha_egreso" date,
  "causa_egreso" causa_egreso,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_academico_egreso_consistente" CHECK ((fecha_egreso is null) = (causa_egreso is null)),
  CONSTRAINT "ck_academico_fechas_validas" CHECK (fecha_egreso is null or fecha_egreso >= fecha_ingreso_uneg)
);

CREATE TABLE "academico_ordinario" (
  "id_persona" uuid PRIMARY KEY,
  "fecha_ingreso_escalafon" date NOT NULL,
  "modalidad_ingreso" modalidad_ingreso_escalafon NOT NULL,
  "id_institucion_procedencia" uuid,
  "id_tramite_ingreso" uuid UNIQUE,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_ordinario_traslado_institucion" CHECK (modalidad_ingreso not in ('TRASLADO', 'PRESTACION_SIMULTANEA') or id_institucion_procedencia is not null)
);

CREATE TABLE "academico_especial" (
  "id_persona" uuid PRIMARY KEY,
  "tipo_especial" tipo_miembro_especial NOT NULL,
  "id_persona_supervisor" uuid,
  "observacion" varchar(300),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_especial_supervisor_distinto" CHECK (id_persona_supervisor is null or id_persona_supervisor <> id_persona),
  CONSTRAINT "ck_auxiliar_requiere_supervisor" CHECK (tipo_especial <> 'AUXILIAR_ACADEMICO' or id_persona_supervisor is not null)
);

CREATE TABLE "categoria_escalafon" (
  "id_categoria_escalafon" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(15) UNIQUE NOT NULL,
  "nombre" varchar(40) UNIQUE NOT NULL,
  "orden" smallint UNIQUE NOT NULL,
  "solo_por_ascenso_o_traslado" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_categoria_orden_1_5" CHECK (orden between 1 and 5)
);

CREATE TABLE "dedicacion" (
  "id_dedicacion" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "codigo" varchar(4) UNIQUE NOT NULL,
  "nombre" varchar(40) UNIQUE NOT NULL,
  "horas_semanales" smallint NOT NULL,
  "anios_permanencia_concurso" smallint NOT NULL,
  "requiere_postgrado_concurso" boolean NOT NULL DEFAULT false,
  "factor_equivalencia_tiempo" decimal(5,4) NOT NULL,
  "permite_actividad_externa" boolean NOT NULL DEFAULT true,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_dedicacion_horas" CHECK (horas_semanales between 1 and 40),
  CONSTRAINT "ck_dedicacion_factor" CHECK (factor_equivalencia_tiempo > 0 and factor_equivalencia_tiempo <= 1)
);

CREATE TABLE "regla_ascenso" (
  "id_regla_ascenso" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_categoria_origen" uuid NOT NULL,
  "id_categoria_destino" uuid NOT NULL,
  "anios_minimos_permanencia" smallint NOT NULL,
  "nivel_titulo_requerido" nivel_titulo,
  "requiere_trabajo_grado_en_especializacion" boolean NOT NULL DEFAULT true,
  "nivel_minimo_tesis_merito" nivel_titulo,
  "exige_plan_formacion_cumplido" boolean NOT NULL DEFAULT false,
  "vigente_desde" date NOT NULL,
  "vigente_hasta" date,
  "base_normativa" varchar(100) NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_regla_ascenso_distintas" CHECK (id_categoria_origen <> id_categoria_destino),
  CONSTRAINT "ck_regla_ascenso_anios" CHECK (anios_minimos_permanencia > 0),
  CONSTRAINT "ck_regla_ascenso_vigencia" CHECK (vigente_hasta is null or vigente_hasta >= vigente_desde)
);

CREATE TABLE "regla_ingreso_escalafon" (
  "id_regla_ingreso_escalafon" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_categoria_ingreso" uuid NOT NULL,
  "tipo_especial_aplicable" tipo_miembro_especial NOT NULL DEFAULT 'CONTRATADO',
  "orden_categoria_contratado_requerida" smallint,
  "anios_antiguedad_minima" smallint NOT NULL,
  "anios_minimos_en_uneg" smallint NOT NULL,
  "uc_postgrado_minimas" smallint,
  "promedio_minimo_postgrado" decimal(4,2),
  "requiere_metodologia_investigacion" boolean NOT NULL DEFAULT true,
  "permite_exoneracion_postgrado" boolean NOT NULL DEFAULT false,
  "nivel_titulo_requerido" nivel_titulo,
  "vigente_desde" date NOT NULL,
  "vigente_hasta" date,
  "base_normativa" varchar(100) NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_regla_ingreso_anios_positivos" CHECK (anios_antiguedad_minima > 0 and anios_minimos_en_uneg >= 0),
  CONSTRAINT "ck_regla_ingreso_anios_uneg" CHECK (anios_minimos_en_uneg <= anios_antiguedad_minima),
  CONSTRAINT "ck_regla_ingreso_cat_contratado" CHECK (orden_categoria_contratado_requerida is null or orden_categoria_contratado_requerida between 1 and 3),
  CONSTRAINT "ck_regla_ingreso_vigencia" CHECK (vigente_hasta is null or vigente_hasta >= vigente_desde)
);

CREATE TABLE "contrato_academico" (
  "id_contrato_academico" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_categoria_equivalente" uuid NOT NULL,
  "id_dedicacion" uuid NOT NULL,
  "id_area_conocimiento" uuid NOT NULL,
  "id_acto_administrativo" uuid,
  "via" via_contratacion NOT NULL,
  "causal_necesidad_impostergable" causal_contratacion_impostergable,
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date NOT NULL,
  "es_renovacion" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_contrato_fechas_validas" CHECK (fecha_fin > fecha_inicio),
  CONSTRAINT "ck_contrato_max_un_anio" CHECK (fecha_fin <= (fecha_inicio + interval '1 year')::date),
  CONSTRAINT "ck_contrato_cierre_ejercicio_fiscal" CHECK (via <> 'NECESIDAD_IMPOSTERGABLE' or extract(year from fecha_fin) = extract(year from fecha_inicio)),
  CONSTRAINT "ck_contrato_causal_impostergable" CHECK ((via = 'NECESIDAD_IMPOSTERGABLE' and causal_necesidad_impostergable is not null) or (via <> 'NECESIDAD_IMPOSTERGABLE' and causal_necesidad_impostergable is null))
);

CREATE TABLE "historial_categoria" (
  "id_historial_categoria" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_categoria_escalafon" uuid NOT NULL,
  "id_tramite" uuid,
  "id_acto_administrativo" uuid,
  "via" via_cambio_categoria NOT NULL,
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_historial_categoria_fechas" CHECK (fecha_fin is null or fecha_fin > fecha_inicio)
);

CREATE TABLE "historial_dedicacion" (
  "id_historial_dedicacion" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_dedicacion" uuid NOT NULL,
  "id_acto_administrativo" uuid,
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_historial_dedicacion_fechas" CHECK (fecha_fin is null or fecha_fin > fecha_inicio)
);

CREATE TABLE "adscripcion_departamento" (
  "id_adscripcion_departamento" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_area_conocimiento" uuid NOT NULL,
  "id_sede" uuid,
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_adscripcion_fechas" CHECK (fecha_fin is null or fecha_fin > fecha_inicio)
);

CREATE TABLE "funcion_administrativa_academico" (
  "id_funcion_administrativa_academico" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_unidad_organizativa" uuid,
  "id_acto_administrativo" uuid,
  "denominacion_cargo" varchar(150) NOT NULL,
  "fecha_inicio" date NOT NULL,
  "fecha_fin" date,
  "solicito_exclusion_permanencia_maxima" boolean NOT NULL DEFAULT false,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_funcion_adm_docente_fechas" CHECK (fecha_fin is null or fecha_fin >= fecha_inicio)
);

CREATE TABLE "plan_formacion" (
  "id_plan_formacion" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_acto_administrativo" uuid,
  "fecha_inicio" date NOT NULL,
  "fecha_fin_prevista" date NOT NULL,
  "objetivos" text NOT NULL,
  "estado" estado_plan_formacion NOT NULL DEFAULT 'BORRADOR',
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_plan_formacion_fechas" CHECK (fecha_fin_prevista > fecha_inicio)
);

CREATE TABLE "actividad_plan_formacion" (
  "id_actividad_plan_formacion" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_plan_formacion" uuid NOT NULL,
  "tipo" tipo_actividad_formacion NOT NULL,
  "descripcion" varchar(300) NOT NULL,
  "id_credito_postgrado" uuid,
  "fecha_meta" date,
  "fecha_culminacion" date,
  "aprobada" boolean,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now())
);

CREATE TABLE "tutoria_academica" (
  "id_tutoria_academica" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona_tutorado" uuid NOT NULL,
  "id_persona_tutor" uuid NOT NULL,
  "id_acto_administrativo" uuid,
  "fecha_designacion" date NOT NULL,
  "fecha_fin" date,
  "causa_fin" causa_fin_tutoria,
  "observacion" varchar(300),
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_tutoria_distintas_personas" CHECK (id_persona_tutorado <> id_persona_tutor),
  CONSTRAINT "ck_tutoria_fin_consistente" CHECK ((fecha_fin is null) = (causa_fin is null))
);

CREATE TABLE "evaluacion_desempeno_academico" (
  "id_evaluacion_desempeno_academico" uuid PRIMARY KEY DEFAULT (gen_random_uuid()),
  "id_persona" uuid NOT NULL,
  "id_persona_jefe_departamento" uuid NOT NULL,
  "id_persona_tutor" uuid,
  "id_plan_formacion" uuid,
  "id_acto_administrativo" uuid,
  "anio_evaluado" smallint NOT NULL,
  "indice_academico" decimal(4,2) NOT NULL,
  "firmado_por_jefe_departamento" boolean NOT NULL DEFAULT false,
  "fecha_firma_jefe_departamento" timestamptz,
  "firmado_por_tutor" boolean NOT NULL DEFAULT false,
  "fecha_firma_tutor" timestamptz,
  "firmado_por_evaluado" boolean NOT NULL DEFAULT false,
  "fecha_firma_evaluado" timestamptz,
  "sellado_y_elevado_cad" boolean NOT NULL DEFAULT false,
  "fecha_elevacion_cad" timestamptz,
  "pronunciamiento_del_evaluado" text,
  "fecha_informe" date NOT NULL,
  "created_at" timestamptz NOT NULL DEFAULT (now()),
  "updated_at" timestamptz NOT NULL DEFAULT (now()),
  CONSTRAINT "ck_eval_acad_indice_1_10" CHECK (indice_academico between 1 and 10),
  CONSTRAINT "ck_eval_acad_jefe_distinto" CHECK (id_persona_jefe_departamento <> id_persona),
  CONSTRAINT "ck_eval_acad_tutor_distinto" CHECK (id_persona_tutor is null or id_persona_tutor <> id_persona),
  CONSTRAINT "ck_eval_acad_firma_sin_tutor" CHECK (id_persona_tutor is not null or (firmado_por_tutor = false and fecha_firma_tutor is null)),
  CONSTRAINT "ck_eval_acad_firmas_fechas" CHECK ((firmado_por_jefe_departamento = false or fecha_firma_jefe_departamento is not null) and (firmado_por_tutor = false or fecha_firma_tutor is not null) and (firmado_por_evaluado = false or fecha_firma_evaluado is not null)),
  CONSTRAINT "ck_eval_acad_sellado_completo" CHECK (sellado_y_elevado_cad = false or (firmado_por_jefe_departamento = true and firmado_por_evaluado = true and (id_persona_tutor is null or firmado_por_tutor = true) and fecha_elevacion_cad is not null))
);

COMMIT;
