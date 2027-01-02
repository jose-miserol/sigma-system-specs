-- sigma-migration: id=0007_comments | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0007_comments.sql
-- Fuente canónica: canonical/schema.dbml (exportado con @dbml/core 13.1.1 para PostgreSQL 15)

BEGIN;
SET LOCAL lock_timeout = '5s';
COMMENT ON TABLE "division_territorial" IS 'Entidad fuerte en 3FN. Elimina la dependencia transitiva parroquia -> municipio -> estado en sedes y domicilios. En DDL PostgreSQL 15+ emitir UNIQUE NULLS NOT DISTINCT (id_division_padre, nombre) para uq_division_padre_nombre a fin de impedir entidades raíz (ESTADO con id_division_padre IS NULL) duplicadas.';

COMMENT ON COLUMN "division_territorial"."id_division_territorial" IS 'Identificador único de división político-territorial';

COMMENT ON COLUMN "division_territorial"."id_division_padre" IS 'Relación unaria 1:N jerárquica (ESTADO > MUNICIPIO > PARROQUIA); nulo en ESTADO';

COMMENT ON COLUMN "division_territorial"."nivel" IS 'Nivel en la jerarquía territorial';

COMMENT ON COLUMN "division_territorial"."codigo" IS 'Código oficial INE de estado, municipio o parroquia';

COMMENT ON COLUMN "division_territorial"."nombre" IS 'Denominación oficial de la entidad territorial';

COMMENT ON COLUMN "division_territorial"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "division_territorial"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "sede" IS 'Entidad fuerte. Modela la estructura multicampus y regionalizada de la UNEG (MDC Introducción).';

COMMENT ON COLUMN "sede"."id_sede" IS 'Identificador único de sede o extensión UNEG';

COMMENT ON COLUMN "sede"."id_division_territorial" IS 'Parroquia de ubicación geográfica (MDC Cap. I Alcance territorial)';

COMMENT ON COLUMN "sede"."codigo" IS 'Código institucional de la sede o extensión';

COMMENT ON COLUMN "sede"."nombre" IS 'Nombre oficial de la sede (ej. Villa Asia, Atlántico, Upata, El Callao)';

COMMENT ON COLUMN "sede"."activa" IS 'Indica operatividad administrativa y académica';

COMMENT ON COLUMN "sede"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "sede"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "unidad_organizativa" IS 'Entidad fuerte. Adscribe las plazas del RAC y representa unidades solicitantes de personal (RSI-Recl. Norma 2).';

COMMENT ON COLUMN "unidad_organizativa"."id_unidad_organizativa" IS 'Identificador único de unidad administrativa';

COMMENT ON COLUMN "unidad_organizativa"."id_unidad_padre" IS 'Relación unaria 1:N de adscripción jerárquica orgánica';

COMMENT ON COLUMN "unidad_organizativa"."id_sede" IS 'Sede física principal donde opera la unidad';

COMMENT ON COLUMN "unidad_organizativa"."codigo" IS 'Código presupuestario/orgánico de la dependencia';

COMMENT ON COLUMN "unidad_organizativa"."nombre" IS 'Denominación oficial según Reglamento General UNEG';

COMMENT ON COLUMN "unidad_organizativa"."tipo" IS 'Nivel estructural de la dependencia';

COMMENT ON COLUMN "unidad_organizativa"."activa" IS 'Vigencia en la estructura organizativa';

COMMENT ON COLUMN "unidad_organizativa"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "unidad_organizativa"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "departamento_academico" IS 'Entidad fuerte. Unidad académica base para adscripción docente, concursos y ascensos (RPA Arts. 20, 38, 46).';

COMMENT ON COLUMN "departamento_academico"."id_departamento_academico" IS 'Identificador único del Departamento Académico';

COMMENT ON COLUMN "departamento_academico"."id_sede" IS 'Sede principal de asiento del Departamento Académico';

COMMENT ON COLUMN "departamento_academico"."codigo" IS 'Código oficial del Departamento Académico';

COMMENT ON COLUMN "departamento_academico"."nombre" IS 'Denominación del Departamento (RPA Arts. 11-14, 17, 38, 46)';

COMMENT ON COLUMN "departamento_academico"."activo" IS 'Estado operativo del Departamento';

COMMENT ON COLUMN "departamento_academico"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "departamento_academico"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "area_conocimiento" IS 'Entidad débil de departamento_academico. Su Jefatura recibe solicitudes de ascenso (RPA Art. 46) e inscripciones de oposición (ICO Norma 9).';

COMMENT ON COLUMN "area_conocimiento"."id_area_conocimiento" IS 'Identificador único del Área de Conocimiento';

COMMENT ON COLUMN "area_conocimiento"."id_departamento_academico" IS 'Departamento Académico al que pertenece el área (RPA Art. 21.a, 46)';

COMMENT ON COLUMN "area_conocimiento"."codigo" IS 'Código correlativo del área dentro del departamento';

COMMENT ON COLUMN "area_conocimiento"."nombre" IS 'Denominación del Área de Conocimiento (RPA Art. 21.a; ICO Norma 9)';

COMMENT ON COLUMN "area_conocimiento"."activa" IS 'Estado activo del área';

COMMENT ON COLUMN "area_conocimiento"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "area_conocimiento"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "instancia" IS 'Entidad fuerte. Modela órganos colegiados y autoridades que emiten actos administrativos o reciben impugnaciones (RPA Arts. 17, 38, 46, 58, 67, 71; ICO Norma 22; RSI).';

COMMENT ON COLUMN "instancia"."id_instancia" IS 'Identificador único del órgano colegiado o autoridad unipersonal';

COMMENT ON COLUMN "instancia"."codigo" IS 'Código identificador institucional de la instancia (soporta códigos de hasta 64 caracteres para los 22 valores de tipo_instancia)';

COMMENT ON COLUMN "instancia"."nombre" IS 'Denominación oficial del órgano o despacho';

COMMENT ON COLUMN "instancia"."tipo" IS 'Clasificación normativa del órgano decisor (RPA, ICO, RSI)';

COMMENT ON COLUMN "instancia"."id_departamento_academico" IS 'Poblado solo para CONSEJO_DEPARTAMENTAL y JEFATURA_DEPARTAMENTO';

COMMENT ON COLUMN "instancia"."id_area_conocimiento" IS 'Poblado solo para JEFATURA_AREA (RPA Art. 46; ICO Norma 9)';

COMMENT ON COLUMN "instancia"."id_unidad_organizativa" IS 'Poblado solo para instancias administrativas (RSI)';

COMMENT ON COLUMN "instancia"."activa" IS 'Indica si la instancia se encuentra activa';

COMMENT ON COLUMN "instancia"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "instancia"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "integrante_instancia" IS 'Tabla asociativa N:M instancia-persona con vigencia histórica. Cubre también representantes de cogobierno inhabilitables por suspensión (RPA Art. 172 P2).';

COMMENT ON COLUMN "integrante_instancia"."id_integrante_instancia" IS 'Identificador de membresía o titularidad en una instancia';

COMMENT ON COLUMN "integrante_instancia"."id_instancia" IS 'Instancia colegiada o unipersonal';

COMMENT ON COLUMN "integrante_instancia"."id_persona" IS 'Persona designada o electa (en Comisión Clasificadora: ordinario >= Agregado, RPA Art. 17 P1)';

COMMENT ON COLUMN "integrante_instancia"."id_acto_designacion" IS 'Resolución o acta de designación/elección';

COMMENT ON COLUMN "integrante_instancia"."rol" IS 'Cargo desempeñado dentro de la instancia (RPA Art. 17)';

COMMENT ON COLUMN "integrante_instancia"."fecha_inicio" IS 'Inicio del período de ejercicio';

COMMENT ON COLUMN "integrante_instancia"."fecha_fin" IS 'Fin de ejercicio; en Comisión Clasificadora dura 2 años (RPA Art. 17 P1)';

COMMENT ON COLUMN "integrante_instancia"."es_ratificacion" IS 'Comisión Clasificadora admite una sola ratificación (RPA Art. 17 P1)';

COMMENT ON COLUMN "integrante_instancia"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "integrante_instancia"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "acto_administrativo" IS 'Entidad fuerte. Sustenta legalmente nombramientos, ascensos, jurados, contratos, situaciones administrativas y sanciones.';

COMMENT ON COLUMN "acto_administrativo"."id_acto_administrativo" IS 'Identificador único del acto administrativo';

COMMENT ON COLUMN "acto_administrativo"."id_instancia" IS 'Instancia emisora del acto (3FN)';

COMMENT ON COLUMN "acto_administrativo"."tipo_acto" IS 'Resolución, Acuerdo, Acta, Oficio o Informe';

COMMENT ON COLUMN "acto_administrativo"."numero" IS 'Numeración oficial (ej. CU-O-11-249, CU-O-04-182)';

COMMENT ON COLUMN "acto_administrativo"."numero_acta_sesion" IS 'Número de acta de sesión en cuerpos colegiados (ej. O-11)';

COMMENT ON COLUMN "acto_administrativo"."fecha_emision" IS 'Fecha de sanción o firma del acto';

COMMENT ON COLUMN "acto_administrativo"."asunto" IS 'Síntesis del objeto jurídico del acto';

COMMENT ON COLUMN "acto_administrativo"."uri_documento" IS 'Ruta al soporte digitalizado en almacenamiento seguro';

COMMENT ON COLUMN "acto_administrativo"."hash_sha256" IS 'Huella criptográfica SHA-256 de integridad documental';

COMMENT ON COLUMN "acto_administrativo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "acto_administrativo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "persona" IS 'SUPERTIPO RAÍZ. Especialización Solapada [o] y Parcial hacia personal_academico y empleado_administrativo (Estrategia Estándar PK=FK 1:1). Aloja también jurados externos, oferentes y familiares.';

COMMENT ON COLUMN "persona"."id_persona" IS 'Identificador único universal de la persona';

COMMENT ON COLUMN "persona"."tipo_documento" IS 'Tipo de documento oficial de identidad (RPA Art. 23.c)';

COMMENT ON COLUMN "persona"."numero_documento" IS 'Número de cédula o pasaporte sin caracteres de formato (RPA Art. 23.c)';

COMMENT ON COLUMN "persona"."primer_nombre" IS 'Atributo simple descompuesto (1FN)';

COMMENT ON COLUMN "persona"."segundo_nombre" IS 'Atributo simple descompuesto opcional (1FN)';

COMMENT ON COLUMN "persona"."primer_apellido" IS 'Atributo simple descompuesto (1FN)';

COMMENT ON COLUMN "persona"."segundo_apellido" IS 'Atributo simple descompuesto opcional (1FN)';

COMMENT ON COLUMN "persona"."sexo" IS 'Sexo registral del expediente personal';

COMMENT ON COLUMN "persona"."fecha_nacimiento" IS 'La edad NO se persiste por ser atributo derivado';

COMMENT ON COLUMN "persona"."nacionalidad" IS 'Nacionalidad declarada (RPA Art. 23.c)';

COMMENT ON COLUMN "persona"."gaceta_naturalizacion" IS 'Número de Gaceta Oficial si es venezolano por naturalización (RPA Art. 23.c)';

COMMENT ON COLUMN "persona"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "persona"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "persona_telefono" IS 'Entidad débil de persona. Extrae el atributo multivalorado teléfono de forma independiente al correo y dirección (1FN y 4FN).';

COMMENT ON COLUMN "persona_telefono"."id_persona_telefono" IS 'Identificador del número telefónico';

COMMENT ON COLUMN "persona_telefono"."id_persona" IS 'Persona titular del teléfono';

COMMENT ON COLUMN "persona_telefono"."tipo" IS 'Clasificación del teléfono (Móvil, Habitación, Trabajo)';

COMMENT ON COLUMN "persona_telefono"."codigo_pais" IS 'Prefijo telefónico internacional ITU';

COMMENT ON COLUMN "persona_telefono"."codigo_area" IS 'Código de operadora o área local';

COMMENT ON COLUMN "persona_telefono"."numero" IS 'Número local atómico (1FN)';

COMMENT ON COLUMN "persona_telefono"."es_principal" IS 'Indica teléfono primario de contacto';

COMMENT ON COLUMN "persona_telefono"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "persona_telefono"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "persona_correo" IS 'Entidad débil de persona. Extrae el atributo multivalorado correo electrónico (1FN y 4FN).';

COMMENT ON COLUMN "persona_correo"."id_persona_correo" IS 'Identificador del correo electrónico';

COMMENT ON COLUMN "persona_correo"."id_persona" IS 'Persona titular de la cuenta de correo';

COMMENT ON COLUMN "persona_correo"."tipo" IS 'Institucional (@uneg.edu.ve) o personal';

COMMENT ON COLUMN "persona_correo"."direccion_correo" IS 'Dirección electrónica según RFC 5321';

COMMENT ON COLUMN "persona_correo"."es_principal" IS 'Indica buzón principal para notificaciones electrónicas';

COMMENT ON COLUMN "persona_correo"."verificado" IS 'Confirmación de recepción válida';

COMMENT ON COLUMN "persona_correo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "persona_correo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "persona_direccion" IS 'Entidad débil de persona. Descompone el atributo compuesto dirección y extrae su multivaloración en 1FN, 3FN y 4FN.';

COMMENT ON COLUMN "persona_direccion"."id_persona_direccion" IS 'Identificador de dirección física';

COMMENT ON COLUMN "persona_direccion"."id_persona" IS 'Persona residente o localizable';

COMMENT ON COLUMN "persona_direccion"."tipo" IS 'Habitación o Trabajo';

COMMENT ON COLUMN "persona_direccion"."id_parroquia" IS 'FK a division_territorial (nivel PARROQUIA); nulo si reside en el exterior (3FN)';

COMMENT ON COLUMN "persona_direccion"."urbanizacion_sector" IS 'Componente atómico de dirección: urbanización, barrio o sector (1FN)';

COMMENT ON COLUMN "persona_direccion"."avenida_calle" IS 'Componente atómico: avenida, calle, carrera o vereda (1FN)';

COMMENT ON COLUMN "persona_direccion"."inmueble" IS 'Componente atómico: casa, edificio, piso y número (1FN)';

COMMENT ON COLUMN "persona_direccion"."punto_referencia" IS 'Referencia auxiliar para entrega de boletas o comunicaciones';

COMMENT ON COLUMN "persona_direccion"."codigo_postal" IS 'Código postal de la zona';

COMMENT ON COLUMN "persona_direccion"."es_domicilio_notificacion" IS 'Dirección registrada en RRHH válida para notificaciones personales (RPA Art. 192.2)';

COMMENT ON COLUMN "persona_direccion"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "persona_direccion"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "institucion_educativa" IS 'Catálogo maestro en 3FN. Evita repetir país, carácter oficial, aval CNU y convenio en títulos, créditos de postgrado, experiencia externa, traslados y jurados externos.';

COMMENT ON COLUMN "institucion_educativa"."id_institucion_educativa" IS 'Identificador único de institución de educación superior o media';

COMMENT ON COLUMN "institucion_educativa"."nombre" IS 'Denominación oficial de la institución';

COMMENT ON COLUMN "institucion_educativa"."tipo" IS 'Pública nacional, privada nacional, extranjera u otra (RPA Arts. 30, 33.c, 57)';

COMMENT ON COLUMN "institucion_educativa"."codigo_pais" IS 'Código de país ISO 3166-1 alfa-2';

COMMENT ON COLUMN "institucion_educativa"."autorizada_cnu" IS 'Universidad autorizada por el CNU o de reconocido prestigio (RPA Art. 33.c; ICO Norma 6)';

COMMENT ON COLUMN "institucion_educativa"."tiene_convenio_uneg" IS 'Convenio interinstitucional vigente para revisión de programas de postgrado (RPA Art. 55 P2)';

COMMENT ON COLUMN "institucion_educativa"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "institucion_educativa"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "titulo_academico" IS 'Entidad débil de persona (1FN/3FN/4FN). Respalda requisitos de ascenso (RPA Arts. 50-51), exoneración de postgrado en oposición y perfil MDC Bloque 5.';

COMMENT ON COLUMN "titulo_academico"."id_titulo_academico" IS 'Identificador único del título académico obtenido';

COMMENT ON COLUMN "titulo_academico"."id_persona" IS 'Persona titulada';

COMMENT ON COLUMN "titulo_academico"."id_institucion_educativa" IS 'Institución emisora del título (3FN)';

COMMENT ON COLUMN "titulo_academico"."nivel" IS 'Nivel académico (RPA Arts. 29.a, 33, 50, 51, 81 PU; MDC 3.1 Bloque 5)';

COMMENT ON COLUMN "titulo_academico"."denominacion" IS 'Mención oficial del título conferido';

COMMENT ON COLUMN "titulo_academico"."fecha_grado" IS 'Fecha de conferimiento o grado';

COMMENT ON COLUMN "titulo_academico"."con_trabajo_grado" IS 'Indica si la Especialización o postgrado exigió Trabajo de Grado (RPA Arts. 33.c y 50)';

COMMENT ON COLUMN "titulo_academico"."fecha_aprobacion_trabajo_grado" IS 'Fecha del acta aprobatoria de tesis; inicia vigencia de 2 años como mérito (RPA Arts. 40 P2, 48 PU, 55 P1; ICO Norma 13.3)';

COMMENT ON COLUMN "titulo_academico"."promedio_calificaciones" IS 'Promedio en escala original (RPA Arts. 22.a y 22 PU); la conversión a 1-10 es derivada';

COMMENT ON COLUMN "titulo_academico"."escala_maxima" IS 'Valor máximo de la escala original de calificación';

COMMENT ON COLUMN "titulo_academico"."mencion" IS 'Mención honorífica de pregrado para ingreso Art. 29.c RPA';

COMMENT ON COLUMN "titulo_academico"."porcentaje_reprobadas" IS 'Porcentaje del total de unidades crédito reprobadas en pregrado; requisito <= 20% en Concurso de Credenciales (RPA Art. 22.b, pág. 8; solo trazabilidad histórica)';

COMMENT ON COLUMN "titulo_academico"."reprobadas_en_area" IS 'Número de asignaturas reprobadas en el área de conocimiento en pregrado; requisito = 0 en Concurso de Credenciales (RPA Art. 22.c, pág. 8; solo trazabilidad histórica)';

COMMENT ON COLUMN "titulo_academico"."registrado_legalizado" IS 'Registro legal o legalización y traducción oficial si es extranjero (RPA Art. 21.b, 23.d; MDC 3.1)';

COMMENT ON COLUMN "titulo_academico"."uri_documento" IS 'Enlace al fondo negro o copia certificada';

COMMENT ON COLUMN "titulo_academico"."verificado" IS 'Cotejado contra original (RPA Art. 23 PU)';

COMMENT ON COLUMN "titulo_academico"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "titulo_academico"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "credito_postgrado" IS 'Entidad débil multivalorada en 4FN. Permite calcular sin redundancia el total de UC, promedio ponderado en escala 1-10 (>= 8.00) y presencia de Metodología (RPA Art. 33; ICO Norma 4).';

COMMENT ON COLUMN "credito_postgrado"."id_credito_postgrado" IS 'Identificador de asignatura de postgrado aprobada';

COMMENT ON COLUMN "credito_postgrado"."id_persona" IS 'Aspirante o docente que aprobó la asignatura';

COMMENT ON COLUMN "credito_postgrado"."id_institucion_educativa" IS 'Universidad donde cursó la asignatura de postgrado (3FN)';

COMMENT ON COLUMN "credito_postgrado"."nombre_programa" IS 'Programa de Maestría, Especialización o Doctorado (RPA Art. 33.a-b)';

COMMENT ON COLUMN "credito_postgrado"."nombre_asignatura" IS 'Denominación oficial en notas certificadas (ICO Norma 9)';

COMMENT ON COLUMN "credito_postgrado"."unidades_credito" IS 'Unidades crédito de la asignatura: mín. 10 UC Instructor / 20 UC Asistente (RPA Art. 33; ICO Norma 4)';

COMMENT ON COLUMN "credito_postgrado"."calificacion_obtenida" IS 'Nota obtenida en escala de origen; la nota en escala 1-10 y el promedio >= 8.00 son derivados';

COMMENT ON COLUMN "credito_postgrado"."escala_maxima" IS 'Escala máxima de evaluación del programa (ej. 10 o 20)';

COMMENT ON COLUMN "credito_postgrado"."es_metodologia_investigacion" IS 'Asignatura obligatoria de Metodología de la Investigación (ICO Norma 4)';

COMMENT ON COLUMN "credito_postgrado"."fecha_aprobacion" IS 'Fecha de aprobación para validar que fue cursada durante la contratación (RPA Art. 33; ICO Norma 4)';

COMMENT ON COLUMN "credito_postgrado"."uri_certificado_notas" IS 'Soporte digital de notas certificadas (ICO Norma 9)';

COMMENT ON COLUMN "credito_postgrado"."verificado" IS 'Validado por Jefatura de Área o Comisión Clasificadora';

COMMENT ON COLUMN "credito_postgrado"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "credito_postgrado"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "credencial_investigador" IS 'Entidad débil multivalorada en 4FN. Indispensable para evaluar la exoneración de postgrado del Art. 37 Parágrafo Tercero [RPA 2004] exigida en normativa institucional UNEG y el recaudo de RPA Art. 23.h.';

COMMENT ON COLUMN "credencial_investigador"."id_credencial_investigador" IS 'Identificador de acreditación oficial de investigación';

COMMENT ON COLUMN "credencial_investigador"."id_persona" IS 'Persona acreditada como investigador';

COMMENT ON COLUMN "credencial_investigador"."programa" IS 'Programa oficial tutelado por el Ministerio de Ciencia y Tecnología (RPA Art. 23.h)';

COMMENT ON COLUMN "credencial_investigador"."nivel" IS 'Nivel >= NIVEL_I habilita exoneración de 20 UC de postgrado en concurso (RPA 2004 Art. 37 P3)';

COMMENT ON COLUMN "credencial_investigador"."numero_registro" IS 'Número de constancia o registro oficial';

COMMENT ON COLUMN "credencial_investigador"."fecha_emision" IS 'Inicio de vigencia de la acreditación';

COMMENT ON COLUMN "credencial_investigador"."fecha_vencimiento" IS 'Fin de vigencia de la credencial';

COMMENT ON COLUMN "credencial_investigador"."uri_constancia" IS 'Documento probatorio consignado (RPA Art. 23.h)';

COMMENT ON COLUMN "credencial_investigador"."verificado" IS 'Verificación documental frente a original';

COMMENT ON COLUMN "credencial_investigador"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "credencial_investigador"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "experiencia_laboral" IS 'Entidad débil de persona (4FN). Registra experiencia EXTERNA a la UNEG (RPA Art. 33.c; MDC 3.1 Bloque 5). La antigüedad interna UNEG se deriva de contratos, historial de categoría y asignaciones RAC.';

COMMENT ON COLUMN "experiencia_laboral"."id_experiencia_laboral" IS 'Identificador de antecedente laboral externo';

COMMENT ON COLUMN "experiencia_laboral"."id_persona" IS 'Persona titular de la experiencia';

COMMENT ON COLUMN "experiencia_laboral"."id_institucion_educativa" IS 'Poblado cuando es experiencia académica previa en otra IES para optar a Agregado (RPA Art. 33.c; ICO Norma 6)';

COMMENT ON COLUMN "experiencia_laboral"."id_dedicacion" IS 'Dedicación desempeñada en otra IES para validar TC/DE (RPA Art. 33.c; ICO Norma 6)';

COMMENT ON COLUMN "experiencia_laboral"."nombre_organizacion" IS 'Razón social u organismo empleador externo';

COMMENT ON COLUMN "experiencia_laboral"."cargo_desempenado" IS 'Denominación del puesto ejercido';

COMMENT ON COLUMN "experiencia_laboral"."area_funcional" IS 'Área técnica afín para evaluar requisitos MDC 3.1 Bloque 5';

COMMENT ON COLUMN "experiencia_laboral"."fecha_inicio" IS 'Inicio de labores certificadas; años de servicio son derivados';

COMMENT ON COLUMN "experiencia_laboral"."fecha_fin" IS 'Fin de labores; nulo si continúa activo externamente';

COMMENT ON COLUMN "experiencia_laboral"."uri_constancia" IS 'Constancia laboral o certificación de Secretaría (RPA Art. 35.4; RSI-Recl. 11)';

COMMENT ON COLUMN "experiencia_laboral"."verificado" IS 'Verificación de referencias laborales (RSI-Recl. Norma 11)';

COMMENT ON COLUMN "experiencia_laboral"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "experiencia_laboral"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "capacitacion_persona" IS 'Entidad débil multivalorada independiente de títulos y experiencia (4FN). Sustenta la Alternativa B compensatoria (MDC 3.1 Bloque 5) y formación continua (MDC 4.1.4).';

COMMENT ON COLUMN "capacitacion_persona"."id_capacitacion_persona" IS 'Identificador de curso o diplomado no conducente a grado';

COMMENT ON COLUMN "capacitacion_persona"."id_persona" IS 'Persona participante';

COMMENT ON COLUMN "capacitacion_persona"."nombre_curso" IS 'Denominación del curso, taller o diplomado (RPA Art. 23.e; MDC 3.1 Bloque 5)';

COMMENT ON COLUMN "capacitacion_persona"."institucion_dictante" IS 'Entidad formadora';

COMMENT ON COLUMN "capacitacion_persona"."horas_academicas" IS 'Duración certificada en horas académicas';

COMMENT ON COLUMN "capacitacion_persona"."fecha_culminacion" IS 'Fecha de aprobación o asistencia';

COMMENT ON COLUMN "capacitacion_persona"."tiene_certificado" IS 'Indica soporte de aprobación (MDC 3.1 Alternativa B)';

COMMENT ON COLUMN "capacitacion_persona"."uri_certificado" IS 'Enlace al certificado digitalizado';

COMMENT ON COLUMN "capacitacion_persona"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "capacitacion_persona"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "impedimento_persona" IS 'Relación unaria N:M sobre persona en 2FN. Permite al Agente Gestor de Jurado detectar proactivamente inhabilidades en jurados de ascenso/oposición y tutores (RPA Art. 60 [2004: 58]; ICO Normas 12.2 y 20).';

COMMENT ON COLUMN "impedimento_persona"."id_persona_aspirante" IS 'Persona evaluada, concursante o tutorada';

COMMENT ON COLUMN "impedimento_persona"."id_persona_relacionada" IS 'Persona con vínculo familiar o afectivo/conflictivo';

COMMENT ON COLUMN "impedimento_persona"."causal" IS 'Cónyuge/concubino, consanguinidad, afinidad, enemistad o amistad manifiesta (RPA Art. 60; ICO Normas 12.2 y 20)';

COMMENT ON COLUMN "impedimento_persona"."grado_parentesco" IS '1 a 4 en consanguinidad; 1 a 2 en afinidad (RPA Art. 60.1; ICO Norma 20.b)';

COMMENT ON COLUMN "impedimento_persona"."fecha_declaracion" IS 'Fecha de registro o declaración de inhibición/recusación';

COMMENT ON COLUMN "impedimento_persona"."observacion" IS 'Sustento documental del impedimento';

COMMENT ON COLUMN "impedimento_persona"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "impedimento_persona"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "personal_academico" IS 'SUBTIPO de persona y SUPERTIPO de academico_ordinario y academico_especial. Especialización Solapada históricamente [o] (un contratado que gana oposición conserva su historial especial, RPA Art. 20 P1) y Parcial (HONORARIO y JUBILADO no generan tabla hija).';

COMMENT ON COLUMN "personal_academico"."id_persona" IS 'PK = FK 1:1 hacia persona (Estrategia Estándar MERE)';

COMMENT ON COLUMN "personal_academico"."codigo_ficha" IS 'Número de ficha institucional del docente';

COMMENT ON COLUMN "personal_academico"."clasificacion_vigente" IS 'Atributo discriminante MERE: ORDINARIO, ESPECIAL, HONORARIO, JUBILADO (RPA Art. 4)';

COMMENT ON COLUMN "personal_academico"."id_acto_distincion_o_jubilacion" IS 'Resolución del CU cuando clasificacion_vigente es HONORARIO (RPA Art. 7) o JUBILADO (RPA Art. 8)';

COMMENT ON COLUMN "personal_academico"."fecha_ingreso_uneg" IS 'Fecha de primer ingreso académico a la UNEG; la antigüedad total es derivada';

COMMENT ON COLUMN "personal_academico"."fecha_egreso" IS 'Fecha de cese definitivo si aplica';

COMMENT ON COLUMN "personal_academico"."causa_egreso" IS 'Causal reglamentaria de desincorporación';

COMMENT ON COLUMN "personal_academico"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "personal_academico"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "academico_ordinario" IS 'SUBTIPO de personal_academico (RPA Arts. 5 y 28). La categoría y dedicación actuales NO se persisten aquí: se derivan de historial_categoria e historial_dedicacion (fecha_fin IS NULL).';

COMMENT ON COLUMN "academico_ordinario"."id_persona" IS 'PK = FK 1:1 hacia personal_academico';

COMMENT ON COLUMN "academico_ordinario"."fecha_ingreso_escalafon" IS 'Día en que cumplió todos los requisitos del concurso o incorporación (RPA Art. 42 PU; ICO Norma 25)';

COMMENT ON COLUMN "academico_ordinario"."modalidad_ingreso" IS 'Concurso de oposición, traslado, mención honorífica o reincorporación (RPA Arts. 29 y 32)';

COMMENT ON COLUMN "academico_ordinario"."id_institucion_procedencia" IS 'Universidad Nacional de origen cuando modalidad_ingreso in (TRASLADO, PRESTACION_SIMULTANEA) (RPA Arts. 30 y 35)';

COMMENT ON COLUMN "academico_ordinario"."id_tramite_ingreso" IS 'Referencia 1:1 opcional a inscripcion_concurso ganadora que originó el ingreso';

COMMENT ON COLUMN "academico_ordinario"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "academico_ordinario"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "academico_especial" IS 'SUBTIPO de personal_academico (RPA Arts. 6 y 72-81). Sus lapsos contractuales se registran en contrato_academico y computan para ingreso al escalafón y jubilación, NO para ascenso (RPA Art. 20 P1).';

COMMENT ON COLUMN "academico_especial"."id_persona" IS 'PK = FK 1:1 hacia personal_academico';

COMMENT ON COLUMN "academico_especial"."tipo_especial" IS 'Contratado, Investigador/Docente Libre, Auxiliar o Asesor (RPA Arts. 6, 9, 74, 76)';

COMMENT ON COLUMN "academico_especial"."id_persona_supervisor" IS 'Profesor DE o TC designado supervisor obligatorio cuando tipo_especial = AUXILIAR_ACADEMICO (RPA Art. 76)';

COMMENT ON COLUMN "academico_especial"."observacion" IS 'Notas sobre régimen especial o experticia (RPA Art. 14 PU, 75)';

COMMENT ON COLUMN "academico_especial"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "academico_especial"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "categoria_escalafon" IS 'Catálogo maestro en 3FN del escalafón universitario (RPA Art. 5).';

COMMENT ON COLUMN "categoria_escalafon"."id_categoria_escalafon" IS 'Identificador único de categoría docente';

COMMENT ON COLUMN "categoria_escalafon"."codigo" IS 'INSTRUCTOR, ASISTENTE, AGREGADO, ASOCIADO, TITULAR (RPA Art. 5)';

COMMENT ON COLUMN "categoria_escalafon"."nombre" IS 'Denominación oficial de la jerarquía académica';

COMMENT ON COLUMN "categoria_escalafon"."orden" IS 'Jerarquía ordinal 1..5; equivale a Categoría I..III en contratados (RPA Arts. 5 y 33)';

COMMENT ON COLUMN "categoria_escalafon"."solo_por_ascenso_o_traslado" IS 'True para Asociado y Titular (RPA Arts. 5 y 31 PU; ICO Norma 5 Nota)';

COMMENT ON COLUMN "categoria_escalafon"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "categoria_escalafon"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "dedicacion" IS 'Catálogo maestro de regímenes de dedicación académica (RPA Arts. 10-15).';

COMMENT ON COLUMN "dedicacion"."id_dedicacion" IS 'Identificador único del régimen de dedicación';

COMMENT ON COLUMN "dedicacion"."codigo" IS 'DE, TC, MT, TCV (RPA Art. 10)';

COMMENT ON COLUMN "dedicacion"."nombre" IS 'Dedicación Exclusiva, Tiempo Completo, Medio Tiempo, Tiempo Convencional';

COMMENT ON COLUMN "dedicacion"."horas_semanales" IS '38h DE, 34h TC, 17h MT y hasta 7h TCV (RPA Arts. 11-14)';

COMMENT ON COLUMN "dedicacion"."anios_permanencia_concurso" IS 'Mínimo para optar a oposición: 2 DE, 2 TC, 4 MT y 6 TCV (RPA Art. 29.a; ICO Norma 4)';

COMMENT ON COLUMN "dedicacion"."requiere_postgrado_concurso" IS 'True para MT (>4a + título de postgrado/maestría) y TCV (>6a + título de postgrado/maestría) en concurso de oposición (RPA Art. 29.a; RCO Art. 4)';

COMMENT ON COLUMN "dedicacion"."factor_equivalencia_tiempo" IS 'Factor institucional de conversión a tiempo equivalente para MT y TCV (RPA Arts. 33 PU y 49-52)';

COMMENT ON COLUMN "dedicacion"."permite_actividad_externa" IS 'False en Dedicación Exclusiva; obvenciones Art. 11 PU excluidas de SIGMA';

COMMENT ON COLUMN "dedicacion"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "dedicacion"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "regla_ascenso" IS 'Relación unaria parametrizada sobre categoria_escalafon (RPA Arts. 49-56 y 98). Permite al Agente Evaluador verificar elegibilidad sin codificar valores fijos.';

COMMENT ON COLUMN "regla_ascenso"."id_regla_ascenso" IS 'Identificador de regla parametrizada de promoción';

COMMENT ON COLUMN "regla_ascenso"."id_categoria_origen" IS 'Categoría actual en el escalafón';

COMMENT ON COLUMN "regla_ascenso"."id_categoria_destino" IS 'Categoría inmediata superior a la que se asciende (RPA Art. 48, 56)';

COMMENT ON COLUMN "regla_ascenso"."anios_minimos_permanencia" IS '2 (Inst->Asist), 4 (Asist->Agreg), 4 (Agreg->Asoc), 5 (Asoc->Tit) en TC/DE (RPA Arts. 49-52); el doble = falta grave derivada (RPA Art. 53)';

COMMENT ON COLUMN "regla_ascenso"."nivel_titulo_requerido" IS 'Agregado exige Esp. c/TG, Maestría o Doctorado (RPA Art. 50); Asociado exige Doctorado (RPA Art. 51)';

COMMENT ON COLUMN "regla_ascenso"."requiere_trabajo_grado_en_especializacion" IS 'True para Especialización hacia Agregado (RPA Art. 50)';

COMMENT ON COLUMN "regla_ascenso"."nivel_minimo_tesis_merito" IS 'Tesis admisible como trabajo de ascenso: desde Esp. para Agregado; solo Doctorado para Asociado/Titular (RPA Art. 55)';

COMMENT ON COLUMN "regla_ascenso"."exige_plan_formacion_cumplido" IS 'Obligatorio de Instructor a Asistente (RPA Art. 98)';

COMMENT ON COLUMN "regla_ascenso"."vigente_desde" IS 'Fecha de entrada en vigor de la regla';

COMMENT ON COLUMN "regla_ascenso"."vigente_hasta" IS 'Fecha de derogatoria si aplica';

COMMENT ON COLUMN "regla_ascenso"."base_normativa" IS 'Cita expresa de artículos del RPA';

COMMENT ON COLUMN "regla_ascenso"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "regla_ascenso"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "regla_ingreso_escalafon" IS 'Parametriza las condiciones de ubicación de la Comisión Clasificadora al ganar Concurso de Oposición, incluyendo contratados Cat. I-III (RPA Art. 33; ICO Normas 4-6) y Auxiliares Académicos (RPA Art. 81 PU). En DDL PostgreSQL 15+ emitir UNIQUE NULLS NOT DISTINCT en uq_regla_ingreso_variante para impedir reglas duplicadas cuando orden_categoria_contratado_requerida IS NULL.';

COMMENT ON COLUMN "regla_ingreso_escalafon"."id_regla_ingreso_escalafon" IS 'Identificador de regla de ubicación por concurso de oposición';

COMMENT ON COLUMN "regla_ingreso_escalafon"."id_categoria_ingreso" IS 'Categoría de incorporación: Instructor, Asistente o Agregado (RPA Arts. 31-33, 81 PU)';

COMMENT ON COLUMN "regla_ingreso_escalafon"."tipo_especial_aplicable" IS 'CONTRATADO (RPA Art. 33) o AUXILIAR_ACADEMICO (RPA Art. 81 PU)';

COMMENT ON COLUMN "regla_ingreso_escalafon"."orden_categoria_contratado_requerida" IS 'Categoría I, II o III de contratado; nulo si aplica a AUXILIAR_ACADEMICO (RPA Art. 33.a-c)';

COMMENT ON COLUMN "regla_ingreso_escalafon"."anios_antiguedad_minima" IS '2 años (Instructor/Asistente), 6 años (Agregado o Auxiliar Académico) (RPA Arts. 33 y 81 PU)';

COMMENT ON COLUMN "regla_ingreso_escalafon"."anios_minimos_en_uneg" IS 'En Agregado desde Cat. III: al menos 4 de los 6 años en UNEG (RPA Art. 33.c)';

COMMENT ON COLUMN "regla_ingreso_escalafon"."uc_postgrado_minimas" IS '10 UC Instructor (RPA Art. 33.a), 20 UC Asistente / general (RPA Art. 33.b; ICO Norma 4)';

COMMENT ON COLUMN "regla_ingreso_escalafon"."promedio_minimo_postgrado" IS '8.00 puntos en escala 1-10 (RPA Art. 33; RCO Art. 4.1; ICO Norma 4)';

COMMENT ON COLUMN "regla_ingreso_escalafon"."requiere_metodologia_investigacion" IS 'Exige asignatura Metodología de la Investigación (RCO Art. 4.1 pág. 1; ICO Norma 4 pág. 2; ausente en RPA 2022 Art. 33 — parametrizable por regla)';

COMMENT ON COLUMN "regla_ingreso_escalafon"."permite_exoneracion_postgrado" IS 'Desactivado por defecto tras derogatoria Res. CU-O-14-812 (07-10-2013, RPA 2022 pág. 2); solo activable por acuerdo formal del Consejo Universitario';

COMMENT ON COLUMN "regla_ingreso_escalafon"."nivel_titulo_requerido" IS 'PREGRADO para Auxiliar->Instructor (RPA Art. 81 PU); Maestría o Esp. c/TG para Agregado (RPA Art. 33.c)';

COMMENT ON COLUMN "regla_ingreso_escalafon"."vigente_desde" IS 'Inicio de vigencia normativa';

COMMENT ON COLUMN "regla_ingreso_escalafon"."vigente_hasta" IS 'Fin de vigencia normativa';

COMMENT ON COLUMN "regla_ingreso_escalafon"."base_normativa" IS 'Artículos RPA e ICO aplicables';

COMMENT ON COLUMN "regla_ingreso_escalafon"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "regla_ingreso_escalafon"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "contrato_academico" IS 'Entidad débil de academico_especial. Permite computar años ininterrumpidos para optar al Concurso de Oposición (RPA Arts. 20 y 29.a); NO computa para ascensos posteriores (RPA Art. 20 P1).';

COMMENT ON COLUMN "contrato_academico"."id_contrato_academico" IS 'Identificador del contrato a tiempo determinado';

COMMENT ON COLUMN "contrato_academico"."id_persona" IS 'FK hacia academico_especial contratado';

COMMENT ON COLUMN "contrato_academico"."id_categoria_equivalente" IS 'Categoría equivalente I..V asignada en contrato (RPA Arts. 72 y 73 PU)';

COMMENT ON COLUMN "contrato_academico"."id_dedicacion" IS 'Régimen horario contratado (RPA Arts. 72 y 79)';

COMMENT ON COLUMN "contrato_academico"."id_area_conocimiento" IS 'Área de conocimiento de adscripción; el departamento se obtiene por 3FN';

COMMENT ON COLUMN "contrato_academico"."id_acto_administrativo" IS 'Resolución aprobatoria del Consejo Universitario (RPA Arts. 20 y 27)';

COMMENT ON COLUMN "contrato_academico"."via" IS 'Concurso de credenciales (excluido: solo histórico), necesidad impostergable, asesoría, investigador/docente libre o auxiliar académico (RPA Arts. 16, 27, 73, 74, 76)';

COMMENT ON COLUMN "contrato_academico"."causal_necesidad_impostergable" IS 'Causal taxativa a-g obligatoria exclusivamente cuando via = NECESIDAD_IMPOSTERGABLE (RPA Art. 27)';

COMMENT ON COLUMN "contrato_academico"."fecha_inicio" IS 'Fecha de inicio del contrato firmado antes de incorporarse (RPA Art. 20 P3)';

COMMENT ON COLUMN "contrato_academico"."fecha_fin" IS 'Duración máxima de 1 año (RPA Art. 20) o cierre del ejercicio fiscal en curso en NECESIDAD_IMPOSTERGABLE (RPA Art. 27 PU)';

COMMENT ON COLUMN "contrato_academico"."es_renovacion" IS 'Renovación anual en octubre sujeta a evaluación de desempeño (RPA Art. 20 P2)';

COMMENT ON COLUMN "contrato_academico"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "contrato_academico"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "historial_categoria" IS 'Entidad débil de academico_ordinario (4FN). Los años requeridos en cada categoría se cumplen separada y sucesivamente (RPA Art. 56).';

COMMENT ON COLUMN "historial_categoria"."id_historial_categoria" IS 'Identificador del registro histórico en el escalafón';

COMMENT ON COLUMN "historial_categoria"."id_persona" IS 'FK hacia academico_ordinario';

COMMENT ON COLUMN "historial_categoria"."id_categoria_escalafon" IS 'Categoría ostentada en el intervalo (RPA Art. 5)';

COMMENT ON COLUMN "historial_categoria"."id_tramite" IS 'Trámite de solicitud_ascenso o inscripcion_concurso que originó la ubicación';

COMMENT ON COLUMN "historial_categoria"."id_acto_administrativo" IS 'Resolución de sanción del Consejo Universitario (RPA Arts. 42 y 71)';

COMMENT ON COLUMN "historial_categoria"."via" IS 'INGRESO, ASCENSO, TRASLADO o REINCORPORACION';

COMMENT ON COLUMN "historial_categoria"."fecha_inicio" IS 'En ascenso: fecha efectiva del acta de aprobación del jurado (RPA Art. 71); en concurso: cumplimiento de requisitos (RPA Art. 42 PU)';

COMMENT ON COLUMN "historial_categoria"."fecha_fin" IS 'Nulo indica categoría vigente; el exceso en una categoría no se acumula a la siguiente (RPA Art. 56)';

COMMENT ON COLUMN "historial_categoria"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "historial_categoria"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "historial_dedicacion" IS 'Entidad débil de academico_ordinario independiente de categoría (4FN). Base para ponderar el tiempo equivalente en MT y TCV (RPA Arts. 49-52).';

COMMENT ON COLUMN "historial_dedicacion"."id_historial_dedicacion" IS 'Identificador del historial de dedicación ordinaria';

COMMENT ON COLUMN "historial_dedicacion"."id_persona" IS 'FK hacia academico_ordinario';

COMMENT ON COLUMN "historial_dedicacion"."id_dedicacion" IS 'Dedicación asignada en el período (RPA Arts. 10-14)';

COMMENT ON COLUMN "historial_dedicacion"."id_acto_administrativo" IS 'Resolución del Consejo Universitario que otorga o cambia dedicación (RPA Arts. 11-14 y 93.9)';

COMMENT ON COLUMN "historial_dedicacion"."fecha_inicio" IS 'Inicio de vigencia del régimen horario';

COMMENT ON COLUMN "historial_dedicacion"."fecha_fin" IS 'Nulo indica dedicación vigente';

COMMENT ON COLUMN "historial_dedicacion"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "historial_dedicacion"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "adscripcion_departamento" IS 'Tabla asociativa N:M academico_ordinario <-> area_conocimiento con vigencia (4FN). Determina la Jefatura de Área y Consejo Departamental competentes (RPA Art. 46).';

COMMENT ON COLUMN "adscripcion_departamento"."id_adscripcion_departamento" IS 'Identificador de adscripción académica';

COMMENT ON COLUMN "adscripcion_departamento"."id_persona" IS 'FK hacia academico_ordinario';

COMMENT ON COLUMN "adscripcion_departamento"."id_area_conocimiento" IS 'Área de adscripción; el Departamento Académico se deriva vía área (3FN)';

COMMENT ON COLUMN "adscripcion_departamento"."id_sede" IS 'Sede donde presta servicio docente';

COMMENT ON COLUMN "adscripcion_departamento"."fecha_inicio" IS 'Fecha de inicio de adscripción';

COMMENT ON COLUMN "adscripcion_departamento"."fecha_fin" IS 'Nulo indica adscripción activa';

COMMENT ON COLUMN "adscripcion_departamento"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "adscripcion_departamento"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "funcion_administrativa_academico" IS 'Entidad débil de academico_ordinario (4FN). Controla la exención del límite máximo de permanencia por ejercicio de cargos administrativos (RPA Arts. 1 y 53 P1).';

COMMENT ON COLUMN "funcion_administrativa_academico"."id_funcion_administrativa_academico" IS 'Identificador de cargo administrativo ejercido por docente';

COMMENT ON COLUMN "funcion_administrativa_academico"."id_persona" IS 'FK hacia academico_ordinario';

COMMENT ON COLUMN "funcion_administrativa_academico"."id_unidad_organizativa" IS 'Dependencia donde ejerce la función académico-administrativa';

COMMENT ON COLUMN "funcion_administrativa_academico"."id_acto_administrativo" IS 'Resolución de designación en el cargo directivo o administrativo';

COMMENT ON COLUMN "funcion_administrativa_academico"."denominacion_cargo" IS 'Cargo desempeñado (Rector, Vicerrector, Director, Jefe de Dpto., Coordinador, etc.)';

COMMENT ON COLUMN "funcion_administrativa_academico"."fecha_inicio" IS 'Inicio de funciones administrativas';

COMMENT ON COLUMN "funcion_administrativa_academico"."fecha_fin" IS 'Cese en el cargo administrativo';

COMMENT ON COLUMN "funcion_administrativa_academico"."solicito_exclusion_permanencia_maxima" IS 'Excluye este lapso del cómputo de falta grave por exceder el doble del tiempo (RPA Art. 53 P1 [2004: 52 P1])';

COMMENT ON COLUMN "funcion_administrativa_academico"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "funcion_administrativa_academico"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "plan_formacion" IS 'Entidad débil de personal_academico. Plan Individual de Formación Académica revisado por el Departamento (RPA Arts. 26, 39, 40, 82, 95 y 98).';

COMMENT ON COLUMN "plan_formacion"."id_plan_formacion" IS 'Identificador del Plan Individual de Formación Académica';

COMMENT ON COLUMN "plan_formacion"."id_persona" IS 'FK hacia personal_academico en formación (contratado o Instructor)';

COMMENT ON COLUMN "plan_formacion"."id_acto_administrativo" IS 'Acuerdo aprobatorio del Consejo Asesor Departamental (RPA Arts. 26 PU y 82)';

COMMENT ON COLUMN "plan_formacion"."fecha_inicio" IS 'Inicio del período planificado';

COMMENT ON COLUMN "plan_formacion"."fecha_fin_prevista" IS 'Meta temporal del plan';

COMMENT ON COLUMN "plan_formacion"."objetivos" IS 'Metas formativas concertadas con el Tutor y el Departamento (RPA Arts. 26 PU, 94-95)';

COMMENT ON COLUMN "plan_formacion"."estado" IS 'Inicia en BORRADOR al formularlo el Profesor-Tutor y pasa a VIGENTE tras aprobación formal del CAD (RPA Arts. 26 PU, 40 y 98)';

COMMENT ON COLUMN "plan_formacion"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "plan_formacion"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "actividad_plan_formacion" IS 'Entidad débil de plan_formacion (RPA Art. 40; ICO Norma 4).';

COMMENT ON COLUMN "actividad_plan_formacion"."id_actividad_plan_formacion" IS 'Identificador de meta o actividad del plan';

COMMENT ON COLUMN "actividad_plan_formacion"."id_plan_formacion" IS 'Plan de formación contenedor';

COMMENT ON COLUMN "actividad_plan_formacion"."tipo" IS 'Clasificación de la actividad comprometida';

COMMENT ON COLUMN "actividad_plan_formacion"."descripcion" IS 'Detalle del curso, proyecto o producto formativo';

COMMENT ON COLUMN "actividad_plan_formacion"."id_credito_postgrado" IS 'Vínculo opcional al crédito certificado si corresponde a asignatura de postgrado (RPA Art. 33; ICO Norma 4)';

COMMENT ON COLUMN "actividad_plan_formacion"."fecha_meta" IS 'Fecha programada de cumplimiento';

COMMENT ON COLUMN "actividad_plan_formacion"."fecha_culminacion" IS 'Fecha real de culminación';

COMMENT ON COLUMN "actividad_plan_formacion"."aprobada" IS 'Nulo mientras se encuentra en ejecución';

COMMENT ON COLUMN "actividad_plan_formacion"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "actividad_plan_formacion"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "tutoria_academica" IS 'Relación unaria N:M entre personal_academico y academico_ordinario. El Tutor es miembro nato obligatorio del jurado en Oposición (ICO Norma 19), pero NO participa en jurados de Ascenso.';

COMMENT ON COLUMN "tutoria_academica"."id_tutoria_academica" IS 'Identificador de asignación de Profesor-Tutor';

COMMENT ON COLUMN "tutoria_academica"."id_persona_tutorado" IS 'FK hacia personal_academico acompañado (contratado o Instructor)';

COMMENT ON COLUMN "tutoria_academica"."id_persona_tutor" IS 'FK hacia academico_ordinario del área de conocimiento respectiva (RPA Arts. 26 y 40; ICO Norma 12)';

COMMENT ON COLUMN "tutoria_academica"."id_acto_administrativo" IS 'Designación por el Consejo Asesor Departamental al ingreso (RPA Art. 40; ICO Norma 12)';

COMMENT ON COLUMN "tutoria_academica"."fecha_designacion" IS 'Fecha de nombramiento del tutor';

COMMENT ON COLUMN "tutoria_academica"."fecha_fin" IS 'Nulo indica tutoría vigente';

COMMENT ON COLUMN "tutoria_academica"."causa_fin" IS 'Causales taxativas de sustitución o culminación (ICO Norma 12.3)';

COMMENT ON COLUMN "tutoria_academica"."observacion" IS 'Justificación en caso de sustitución';

COMMENT ON COLUMN "tutoria_academica"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "tutoria_academica"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "evaluacion_desempeno_academico" IS 'Entidad débil de personal_academico (RPA Arts. 82-87 [2004: 80-84]). Sustenta renovación de contratos en octubre (RPA Art. 20 P2), concursos (RPA Art. 39) y ascensos (RPA Art. 47) sin FK redundante en solicitud_ascenso (3FN).';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."id_evaluacion_desempeno_academico" IS 'Identificador del informe evaluativo anual';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."id_persona" IS 'FK hacia personal_academico evaluado (RPA Art. 82)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."id_persona_jefe_departamento" IS 'Jefe de Departamento co-responsable firmante del informe (RPA Art. 82)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."id_persona_tutor" IS 'Profesor-Tutor co-responsable firmante cuando el evaluado tiene tutoría activa (RPA Art. 82)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."id_plan_formacion" IS 'Plan Individual de Formación Académica evaluado sumativamente (RPA Arts. 82-83)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."id_acto_administrativo" IS 'Conocimiento por Consejo Académico y Consejo Universitario (RPA Art. 83)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."anio_evaluado" IS 'Período anual evaluado';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."indice_academico" IS 'Promedio ponderado 1-10 (RPA Art. 84); persistido como valor oficial sancionado en acta. Índice < 7.5 activa período de observación (RPA Art. 85)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."firmado_por_jefe_departamento" IS 'Constancia de firma digital del Jefe de Departamento co-responsable (RPA Art. 82)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."fecha_firma_jefe_departamento" IS 'Marca temporal auditable de firma del Jefe de Departamento';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."firmado_por_tutor" IS 'Constancia de firma digital del Profesor-Tutor cuando existe tutoría activa (RPA Art. 82)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."fecha_firma_tutor" IS 'Marca temporal auditable de firma del Profesor-Tutor';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."firmado_por_evaluado" IS 'Constancia de firma conjunta del profesor evaluado (RPA Art. 82)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."fecha_firma_evaluado" IS 'Marca temporal auditable de firma del profesor evaluado';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."sellado_y_elevado_cad" IS 'Indica cierre con firmas conjuntas completas y elevación formal al CAD (RPA Arts. 82-83)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."fecha_elevacion_cad" IS 'Marca temporal de elevación formal del informe sellado al CAD';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."pronunciamiento_del_evaluado" IS 'Pronunciamiento libre del docente en el mismo informe sobre su calificación (RPA Art. 82)';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."fecha_informe" IS 'Fecha de emisión del informe anual';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "evaluacion_desempeno_academico"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "actividad_auxiliar_academico" IS 'Entidad débil de academico_especial para persistir las actividades y horas de colaboración del Auxiliar Académico bajo supervisión docente (RPA Arts. 76-77; permiso auxiliar:registrar_actividades).';

COMMENT ON COLUMN "actividad_auxiliar_academico"."id_actividad_auxiliar" IS 'Identificador del registro de actividad de apoyo de Auxiliar Académico (RPA Art. 77)';

COMMENT ON COLUMN "actividad_auxiliar_academico"."id_persona_auxiliar" IS 'FK hacia academico_especial (tipo_especial = AUXILIAR_ACADEMICO)';

COMMENT ON COLUMN "actividad_auxiliar_academico"."id_persona_supervisor" IS 'FK hacia personal_academico supervisor DE o TC (RPA Art. 76)';

COMMENT ON COLUMN "actividad_auxiliar_academico"."tipo_actividad" IS 'Clases teóricas, laboratorio, taller, material instruccional, supervisión alumnos, investigación o autoformación (RPA Art. 77)';

COMMENT ON COLUMN "actividad_auxiliar_academico"."descripcion" IS 'Detalle de la actividad de colaboración realizada';

COMMENT ON COLUMN "actividad_auxiliar_academico"."fecha_actividad" IS 'Fecha de ejecución de la actividad';

COMMENT ON COLUMN "actividad_auxiliar_academico"."horas_dedicadas" IS 'Horas efectivas de apoyo registradas';

COMMENT ON COLUMN "actividad_auxiliar_academico"."validado_por_supervisor" IS 'Conformidad del profesor supervisor asignado (RPA Arts. 76-77)';

COMMENT ON COLUMN "actividad_auxiliar_academico"."fecha_validacion" IS 'Marca temporal de validación por el supervisor';

COMMENT ON COLUMN "actividad_auxiliar_academico"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "actividad_auxiliar_academico"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "evaluacion_desempeno_detalle" IS 'Entidad débil en 2FN con PK compuesta. Todos sus atributos no clave dependen de la totalidad de (evaluación, dimensión).';

COMMENT ON COLUMN "evaluacion_desempeno_detalle"."id_evaluacion_desempeno_academico" IS 'Informe anual padre';

COMMENT ON COLUMN "evaluacion_desempeno_detalle"."dimension" IS 'Actividad académica evaluada (RPA Art. 84)';

COMMENT ON COLUMN "evaluacion_desempeno_detalle"."calificacion" IS 'Calificación definitiva en escala del 1 al 10 (RPA Art. 84)';

COMMENT ON COLUMN "evaluacion_desempeno_detalle"."ponderacion" IS 'Peso porcentual fijado por CA y CU (RPA Art. 84)';

COMMENT ON COLUMN "evaluacion_desempeno_detalle"."observacion" IS 'Apreciación cualitativa de la dimensión';

COMMENT ON COLUMN "evaluacion_desempeno_detalle"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "evaluacion_desempeno_detalle"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "periodo_observacion_desempeno" IS 'Entidad débil 1:0..1 de evaluacion_desempeno_academico cuando indice_academico < 7.5 (RPA Arts. 85-86).';

COMMENT ON COLUMN "periodo_observacion_desempeno"."id_evaluacion_desempeno_academico" IS 'PK = FK 1:1 (0..1) hacia evaluacion_desempeno_academico con índice < 7.5';

COMMENT ON COLUMN "periodo_observacion_desempeno"."id_acto_administrativo" IS 'Acuerdo del Consejo Asesor Departamental que aprueba el plan especial (RPA Art. 85)';

COMMENT ON COLUMN "periodo_observacion_desempeno"."fecha_inicio" IS 'Inicio del año de observación';

COMMENT ON COLUMN "periodo_observacion_desempeno"."fecha_fin" IS 'Cierre del año de observación (RPA Art. 85 [2004: 83])';

COMMENT ON COLUMN "periodo_observacion_desempeno"."plan_especial_trabajo" IS 'Mecanismos de apoyo pedagógico y profesional concertados con el docente (RPA Art. 85)';

COMMENT ON COLUMN "periodo_observacion_desempeno"."resultado" IS 'Si PERSISTE_DEFICIENCIA (< 7.5), origina falta grave y remoción (RPA Arts. 86 y 170.2)';

COMMENT ON COLUMN "periodo_observacion_desempeno"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "periodo_observacion_desempeno"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "situacion_administrativa" IS 'SUPERTIPO MERE. Especialización Disjunta [d] y Parcial impuesta mediante uq_situacion_admin_id_tipo y FKs compuestas hacia permiso_licencia, comision_servicio y excedencia; los procesos EXCLUIDOS (BECA_POSTGRADO, ANIO_SABATICO, EVENTO_ESTANCIA_ACADEMICA) NO tienen subtipo ni alertas. Trigger PG15+ fn_validate_computo_antiguedad_situacion prohíbe computa_antiguedad_escalafon = true cuando excedencia.tipo = PASIVA (RPA Arts. 165-166) o permiso_licencia.finalidad = ACTIVIDAD_NO_ACADEMICA (RPA Art. 53 P2). El permiso antiguedad:mantener_situaciones solo habilita registro y mantenimiento histórico (nunca aprobar ni conceder permisos, licencias, comisiones o excedencias en SIGMA); toda modificación retroactiva exige id_acto_administrativo u observacion justificativa con trazabilidad inmutable OLD/NEW en auditoria_cambio.';

COMMENT ON COLUMN "situacion_administrativa"."id_situacion_administrativa" IS 'Identificador único del intervalo de situación administrativa';

COMMENT ON COLUMN "situacion_administrativa"."id_persona" IS 'FK hacia personal_academico';

COMMENT ON COLUMN "situacion_administrativa"."id_acto_administrativo" IS 'Acto administrativo externo que autorizó la situación';

COMMENT ON COLUMN "situacion_administrativa"."tipo" IS 'Atributo discriminante MERE: separa parcialmente excluidos (con subtipo) de excluidos (solo histórico)';

COMMENT ON COLUMN "situacion_administrativa"."estado" IS 'Estados SOLICITADO, APROBADO, EN_CURSO, CULMINADO mantenidos para vistas de antigüedad sin workflow en SIGMA';

COMMENT ON COLUMN "situacion_administrativa"."fecha_inicio" IS 'Inicio efectivo de la separación temporal';

COMMENT ON COLUMN "situacion_administrativa"."fecha_fin_prevista" IS 'Vencimiento autorizado del lapso';

COMMENT ON COLUMN "situacion_administrativa"."fecha_fin_real" IS 'Fecha real de reincorporación (RPA Arts. 151 y 153)';

COMMENT ON COLUMN "situacion_administrativa"."aprobada_consejo_universitario" IS 'Requisito legal para postgrado, comisión de servicio, misión académica (RPA Art. 56 PU), año sabático (RPA Art. 115) y eventos internacionales (RPA Art. 130 PU)';

COMMENT ON COLUMN "situacion_administrativa"."es_evento_internacional" IS 'True exclusivamente en EVENTO_ESTANCIA_ACADEMICA para eventos internacionales que exigen aprobación CU (RPA Art. 130 PU); false en eventos nacionales (CIP + CAD) y demás tipos';

COMMENT ON COLUMN "situacion_administrativa"."computa_antiguedad_escalafon" IS 'True para postgrado/comisión/misión aprobada por CU (RPA Art. 56 PU), año sabático aprobado (RPA Art. 115) o evento nacional/internacional autorizado (RPA Art. 130); false en actividades no académicas (RPA Art. 53 P2)';

COMMENT ON COLUMN "situacion_administrativa"."observacion" IS 'Referencia documental para auditoría de antigüedad';

COMMENT ON COLUMN "situacion_administrativa"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "situacion_administrativa"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "permiso_licencia" IS 'SUBTIPO parcialmente excluido (RPA Arts. 143-154 [2004: 142-153]). Sin flujos de aprobación automatizados en SIGMA.';

COMMENT ON COLUMN "permiso_licencia"."id_situacion_administrativa" IS 'PK = FK 1:1 hacia situacion_administrativa';

COMMENT ON COLUMN "permiso_licencia"."tipo_situacion" IS 'Discriminante fijo para imponer especialización disjunta mediante FK compuesta hacia situacion_administrativa(id_situacion_administrativa, tipo)';

COMMENT ON COLUMN "permiso_licencia"."finalidad" IS 'Determina impacto en antigüedad del escalafón (RPA Arts. 53 P2 y 56 PU)';

COMMENT ON COLUMN "permiso_licencia"."remunerado" IS 'Con o sin goce de sueldo (RPA Art. 147); los remunerados no exceden 30 días continuos (RPA Art. 148)';

COMMENT ON COLUMN "permiso_licencia"."instancia_otorgante" IS 'Competencia según duración o no remuneración (RPA Arts. 145 y 149 [2004: 144, 148])';

COMMENT ON COLUMN "permiso_licencia"."tiene_visto_bueno_unidad" IS 'Constancia de visto bueno de la Coordinación de Proyecto o Dirección Académico-Administrativa donde el profesor presta servicios (RPA Art. 145 PU, pág. 47)';

COMMENT ON COLUMN "permiso_licencia"."es_prorroga" IS 'Prórroga concedida por el mismo órgano dentro de su límite (RPA Art. 150)';

COMMENT ON COLUMN "permiso_licencia"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "permiso_licencia"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "comision_servicio" IS 'SUBTIPO parcialmente excluido exclusivo para miembros ordinarios (RPA Arts. 155-160 [2004: 154-159]). Computa para antigüedad en el escalafón (RPA Art. 56 PU).';

COMMENT ON COLUMN "comision_servicio"."id_situacion_administrativa" IS 'PK = FK 1:1 hacia situacion_administrativa';

COMMENT ON COLUMN "comision_servicio"."tipo_situacion" IS 'Discriminante fijo para imponer especialización disjunta mediante FK compuesta hacia situacion_administrativa(id_situacion_administrativa, tipo)';

COMMENT ON COLUMN "comision_servicio"."organismo_receptor" IS 'Órgano o dependencia oficial solicitante (RPA Art. 155 [2004: 154])';

COMMENT ON COLUMN "comision_servicio"."objeto" IS 'Misión especial autorizada por el Consejo Universitario (RPA Arts. 156-157)';

COMMENT ON COLUMN "comision_servicio"."lugar" IS 'Ubicación geográfica de desempeño (RPA Art. 157)';

COMMENT ON COLUMN "comision_servicio"."cargo_o_funcion" IS 'Función asignada; es no remunerada por la UNEG (RPA Arts. 157 y 159)';

COMMENT ON COLUMN "comision_servicio"."es_prorroga" IS 'Máximo 1 año prorrogable una sola vez por lapso igual (RPA Art. 160 PU [2004: 159 PU])';

COMMENT ON COLUMN "comision_servicio"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "comision_servicio"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "excedencia" IS 'SUBTIPO parcialmente excluido (RPA Arts. 161-167 [2004: 160-166]). El trigger fn_enforce_excedencia_pasiva_limit valida tanto el tope de 6 años por designación en ALTO_CARGO_ADMINISTRACION_PUBLICA (RPA Art. 165 b) pág. 51) como el máximo acumulado de 12 años en excedencia pasiva (RPA Art. 167 pág. 51).';

COMMENT ON COLUMN "excedencia"."id_situacion_administrativa" IS 'PK = FK 1:1 hacia situacion_administrativa';

COMMENT ON COLUMN "excedencia"."tipo_situacion" IS 'Discriminante fijo para imponer especialización disjunta mediante FK compuesta hacia situacion_administrativa(id_situacion_administrativa, tipo)';

COMMENT ON COLUMN "excedencia"."tipo" IS 'ACTIVA (RPA Arts. 161-164) o PASIVA (RPA Arts. 165-167)';

COMMENT ON COLUMN "excedencia"."causal" IS 'Causal específica según tipo de excedencia (RPA Arts. 162 y 165)';

COMMENT ON COLUMN "excedencia"."cargo_o_actividad" IS 'Cargo público, de elección popular o proyecto científico desempeñado';

COMMENT ON COLUMN "excedencia"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "excedencia"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "falta_disciplinaria" IS 'Entidad débil de personal_academico. Registra faltas detectables por agentes y su desenlace sin modelar la sustanciación procesal externa.';

COMMENT ON COLUMN "falta_disciplinaria"."id_falta_disciplinaria" IS 'Identificador del registro de falta vinculada al escalafón';

COMMENT ON COLUMN "falta_disciplinaria"."id_persona" IS 'FK hacia personal_academico involucrado';

COMMENT ON COLUMN "falta_disciplinaria"."id_tramite" IS 'Trámite de ascenso o concurso donde se configuró la causal';

COMMENT ON COLUMN "falta_disciplinaria"."gravedad" IS 'LEVE, GRAVE o MUY_GRAVE (RPA Art. 168 [2004: 167])';

COMMENT ON COLUMN "falta_disciplinaria"."causal" IS 'Tipificación humana y origen literal en analisis-normalizado.yaml (RPA Arts. 12, 43-44, 53, 69, 86, 169-171)';

COMMENT ON COLUMN "falta_disciplinaria"."descripcion" IS 'Relación sucinta de los hechos detectados';

COMMENT ON COLUMN "falta_disciplinaria"."fecha_conocimiento" IS 'Inicia cómputo de prescripción anual salvo patrimonio nacional (RPA Art. 174 [2004: 173])';

COMMENT ON COLUMN "falta_disciplinaria"."contra_patrimonio_nacional" IS 'Imprescriptible según RPA Art. 174 PU';

COMMENT ON COLUMN "falta_disciplinaria"."estado_expediente" IS 'La instrucción formal (RPA Arts. 175-191) ocurre fuera de SIGMA';

COMMENT ON COLUMN "falta_disciplinaria"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "falta_disciplinaria"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "sancion_disciplinaria" IS 'Entidad débil 1:0..1 de falta_disciplinaria. Permite descontar lapsos de suspensión del cálculo de antigüedad efectiva e inhabilitar cargos de cogobierno (RPA Art. 172 P2).';

COMMENT ON COLUMN "sancion_disciplinaria"."id_falta_disciplinaria" IS 'PK = FK 1:1 (0..1) hacia falta_disciplinaria sancionada';

COMMENT ON COLUMN "sancion_disciplinaria"."id_acto_administrativo" IS 'Resolución motivada del Rector (RPA Arts. 177 y 186)';

COMMENT ON COLUMN "sancion_disciplinaria"."tipo" IS 'Sanción impuesta según gravedad (RPA Arts. 86 y 172 [2004: 171])';

COMMENT ON COLUMN "sancion_disciplinaria"."fecha_inicio" IS 'Efectiva desde notificación al profesor (RPA Art. 187)';

COMMENT ON COLUMN "sancion_disciplinaria"."fecha_fin" IS 'Obligatoria en SUSPENSION (1 período lectivo a 3 años sin sueldo, no computable en antigüedad, RPA Art. 172.b)';

COMMENT ON COLUMN "sancion_disciplinaria"."notificada_otras_ies" IS 'Obligatorio en caso de DESTITUCION o renuncia durante proceso (RPA Arts. 172 P1 y 173 PU)';

COMMENT ON COLUMN "sancion_disciplinaria"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "sancion_disciplinaria"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "evaluacion_elegibilidad" IS 'EXCEPCIÓN DOCUMENTADA DE ATRIBUTOS DERIVADOS: persiste la instantánea inmutable de auditoría histórica emitida por IA para sustentar admisión de solicitudes de Ascenso (RPA Fase 1) e Inscripciones a Concurso de Oposición (RCO Fase 1) o alertas de permanencia.';

COMMENT ON COLUMN "evaluacion_elegibilidad"."id_evaluacion_elegibilidad" IS 'Identificador de instantánea de auditoría de elegibilidad';

COMMENT ON COLUMN "evaluacion_elegibilidad"."id_persona" IS 'FK hacia personal_academico evaluado (academico_ordinario en ASCENSO; academico_especial en OPOSICION)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."tipo_proceso" IS 'Distingue evaluación de elegibilidad para ascenso (RPA) vs ingreso por concurso de oposición (RCO)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."id_regla_ascenso" IS 'Regla de transición de categoría evaluada; obligatoria solo en ASCENSO';

COMMENT ON COLUMN "evaluacion_elegibilidad"."id_regla_ingreso_escalafon" IS 'Regla de ingreso/ubicación evaluada; obligatoria solo en OPOSICION (RCO Arts. 4-6; RPA Arts. 29-33, 81 PU)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."id_ejecucion_agente" IS 'Ejecución del Agente Evaluador de Elegibilidad que emitió el dictamen';

COMMENT ON COLUMN "evaluacion_elegibilidad"."fecha_corte" IS 'Fecha de referencia del cálculo';

COMMENT ON COLUMN "evaluacion_elegibilidad"."secuencia_corte" IS 'Secuencia correlativa por fecha_corte para preservar instantáneas inmutables ante re-evaluaciones el mismo día';

COMMENT ON COLUMN "evaluacion_elegibilidad"."dias_permanencia_bruta" IS 'Días calendario acumulados en categoría vigente (ascenso) o contratación/auxiliaría (oposición)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."dias_no_computables" IS 'Días descontados por permisos no académicos y suspensiones (RPA Arts. 53 P2 y 172.b)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."dias_efectivos_equivalentes" IS 'Días netos ponderados por factor_equivalencia_tiempo de dedicación (RPA Arts. 29.a, 33 PU, 49-52)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."cumple_tiempo_minimo" IS 'Satisface años mínimos de regla_ascenso o regla_ingreso_escalafon y dedicacion';

COMMENT ON COLUMN "evaluacion_elegibilidad"."cumple_titulo" IS 'Satisface título exigido por la categoría destino o dedicación MT/TCV (RPA Arts. 29.a, 33, 50-51)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."cumple_desempeno" IS 'Índice anual >= 7.5 durante la permanencia (RPA Arts. 47 y 85; RCO Fase 1)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."cumple_plan_formacion" IS 'Requisito verificado en Instructor -> Asistente (RPA Art. 98) y en concurso de oposición (RCO Fase 1)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."cumple_postgrado_o_exoneracion" IS 'En OPOSICION: valida UC mínimas, promedio >= 8.00 y Metodología según regla_ingreso_escalafon; solo aplica exoneración si regla_ingreso_escalafon.permite_exoneracion_postgrado = true (Res. CU-O-14-812)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."cumple_tutoria" IS 'En OPOSICION: acredita asignación válida de Profesor-Tutor ordinario (RCO Art. 12; RPA Art. 26)';

COMMENT ON COLUMN "evaluacion_elegibilidad"."excede_doble_del_tiempo" IS 'En ASCENSO: indicador de alerta de falta grave descontando funciones administrativas exentas (RPA Art. 53 y P1). Instantánea inmutable de auditoría IA referida a fecha_corte; el estado vivo se expone vía vista derivada';

COMMENT ON COLUMN "evaluacion_elegibilidad"."fecha_elegibilidad_estimada" IS 'Fecha proyectada en que alcanzará el tiempo mínimo efectivo';

COMMENT ON COLUMN "evaluacion_elegibilidad"."created_at" IS 'Marca temporal inmutable de la instantánea';

COMMENT ON COLUMN "evaluacion_elegibilidad"."updated_at" IS 'Marca temporal de actualización';

COMMENT ON TABLE "tramite" IS 'SUPERTIPO MERE. Los cuatro subtipos de la línea base comparten clave (PK=FK 1:1). Los dominios adicionales no tienen subtipo propio. Resuelve polimorfismo con integridad referencial estricta hacia decisiones, recaudos, plazos, eventos y agentes.';

COMMENT ON COLUMN "tramite"."id_tramite" IS 'Identificador único del expediente transaccional';

COMMENT ON COLUMN "tramite"."id_persona_solicitante" IS 'Actor que inicia el trámite: docente, Jefe de Dpto. o Supervisor de Unidad';

COMMENT ON COLUMN "tramite"."codigo_expediente" IS 'Código correlativo legible del expediente institucional';

COMMENT ON COLUMN "tramite"."tipo_tramite" IS 'Discriminante con cuatro subtipos de clave compartida y dos extensiones de dominio, TRASLADO y EXPEDIENTE_DISCIPLINARIO';

COMMENT ON COLUMN "tramite"."fecha_apertura" IS 'Inicio formal del trámite';

COMMENT ON COLUMN "tramite"."fecha_cierre" IS 'Cierre por sanción definitiva, negativa o desistimiento';

COMMENT ON COLUMN "tramite"."observacion" IS 'Anotaciones generales del expediente';

COMMENT ON COLUMN "tramite"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "tramite"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "decision_instancia" IS 'AGREGACIÓN MATERIALIZADA de tramite <-> acto_administrativo. Traza la ruta colegiada completa en RPA (Arts. 46, 48, 71), ICO (Sec. V) y RSI.';

COMMENT ON COLUMN "decision_instancia"."id_decision_instancia" IS 'Identificador del pronunciamiento de instancia sobre un trámite';

COMMENT ON COLUMN "decision_instancia"."id_tramite" IS 'Trámite objeto de decisión';

COMMENT ON COLUMN "decision_instancia"."id_acto_administrativo" IS 'Acto formal; la instancia emisora y fecha se obtienen del acto (3FN)';

COMMENT ON COLUMN "decision_instancia"."id_intervencion_humana" IS 'Compuerta HITL resuelta que destrabó la decisión de instancia cuando el flujo estuvo asistido por agentes';

COMMENT ON COLUMN "decision_instancia"."secuencia" IS 'Orden cronológico de la decisión dentro de la cadena procedimental';

COMMENT ON COLUMN "decision_instancia"."tipo_decision" IS 'Etapa resolutiva del flujo académico o administrativo';

COMMENT ON COLUMN "decision_instancia"."resultado" IS 'APROBADO, NEGADO, DIFERIDO o DEVUELTO';

COMMENT ON COLUMN "decision_instancia"."observacion" IS 'Motivación o condicionamientos del pronunciamiento';

COMMENT ON COLUMN "decision_instancia"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "decision_instancia"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "tipo_recaudo" IS 'Catálogo maestro en 3FN de recaudos documentales (RPA Arts. 35, 46.a; ICO Norma 9; RSI-Recl. Pasos 20-21; RSI-Sel. Norma 3; RSI-Ing. Norma 10).';

COMMENT ON COLUMN "tipo_recaudo"."id_tipo_recaudo" IS 'Identificador del tipo documental exigible';

COMMENT ON COLUMN "tipo_recaudo"."codigo" IS 'Código técnico del recaudo';

COMMENT ON COLUMN "tipo_recaudo"."nombre" IS 'Nombre oficial (ej. Certificación años de servicio, Notas certificadas postgrado, Oferta de Servicios)';

COMMENT ON COLUMN "tipo_recaudo"."descripcion" IS 'Especificación de vigencia, firma o certificación requerida';

COMMENT ON COLUMN "tipo_recaudo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "tipo_recaudo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "requisito_recaudo" IS 'Tabla asociativa N:M en 2FN entre el dominio tipo_tramite y tipo_recaudo.';

COMMENT ON COLUMN "requisito_recaudo"."tipo_tramite" IS 'Tipo de trámite al que aplica el requisito';

COMMENT ON COLUMN "requisito_recaudo"."id_tipo_recaudo" IS 'Tipo de documento requerido';

COMMENT ON COLUMN "requisito_recaudo"."obligatorio" IS 'Indica si su ausencia bloquea la admisión del trámite';

COMMENT ON COLUMN "requisito_recaudo"."base_normativa" IS 'Artículo o norma que exige el recaudo';

COMMENT ON COLUMN "requisito_recaudo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "requisito_recaudo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "recaudo_tramite" IS 'Entidad débil de tramite. Soporta verificación híbrida por agente documental (RAG), cotejo humano, recaudos multiejemplar (numero_item) y cadena versionada de subsanación. Complementar en PG15+ con índice único parcial CREATE UNIQUE INDEX uq_recaudo_tramite_vigente ON recaudo_tramite (id_tramite, id_tipo_recaudo, numero_item) WHERE es_vigente = true.';

COMMENT ON COLUMN "recaudo_tramite"."id_recaudo_tramite" IS 'Identificador del documento consignado en un expediente';

COMMENT ON COLUMN "recaudo_tramite"."id_tramite" IS 'Trámite al que se adjunta el recaudo';

COMMENT ON COLUMN "recaudo_tramite"."id_tipo_recaudo" IS 'Clasificación documental del archivo';

COMMENT ON COLUMN "recaudo_tramite"."id_usuario_verificador" IS 'Funcionario humano que cotejó el original si aplica (RPA Art. 23 PU; RSI-Recl. Paso 22)';

COMMENT ON COLUMN "recaudo_tramite"."id_ejecucion_agente_auditor" IS 'Ejecución del Agente Verificador de Recaudos que auditó el documento';

COMMENT ON COLUMN "recaudo_tramite"."nombre_archivo" IS 'Nombre original del archivo consignado';

COMMENT ON COLUMN "recaudo_tramite"."uri_archivo" IS 'Ruta de almacenamiento seguro';

COMMENT ON COLUMN "recaudo_tramite"."hash_sha256" IS 'Hash SHA-256 de no repudio e integridad';

COMMENT ON COLUMN "recaudo_tramite"."fecha_consignacion" IS 'Fecha y hora de carga';

COMMENT ON COLUMN "recaudo_tramite"."verificado" IS 'Nulo = pendiente; true = conforme; false = rechazado/subsanable';

COMMENT ON COLUMN "recaudo_tramite"."fecha_verificacion" IS 'Momento de validación humana o por agente';

COMMENT ON COLUMN "recaudo_tramite"."observacion" IS 'Hallazgos de auditoría normativa sobre el documento';

COMMENT ON COLUMN "recaudo_tramite"."numero_item" IS 'Ítem correlativo 1..N para soportar múltiples archivos vigentes del mismo tipo documental (ej. diplomas/cursos RPA Art. 23.e; trabajos/veredictos previos RPA Art. 35.2 y 35.5)';

COMMENT ON COLUMN "recaudo_tramite"."numero_version" IS 'Versión correlativa del recaudo para trazabilidad de subsanaciones (HU-ASC-05/07)';

COMMENT ON COLUMN "recaudo_tramite"."id_recaudo_anterior" IS 'Referencia al recaudo rechazado subsanado por esta versión';

COMMENT ON COLUMN "recaudo_tramite"."es_vigente" IS 'Indica la versión vigente del recaudo dentro del expediente';

COMMENT ON COLUMN "recaudo_tramite"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "recaudo_tramite"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "evento_tramite" IS 'Entidad débil append-only de tramite particionada mensualmente por fecha_evento en PG15+ (PK compuesta compatible). Bitácora inmutable de estados con hash encadenado SHA-256 por expediente y atribución estricta HUMANO / AGENTE / SISTEMA.';

COMMENT ON COLUMN "evento_tramite"."id_evento_tramite" IS 'Identificador inmutable de transición o hito del trámite (PK compuesta con fecha_evento para partición mensual PG15+)';

COMMENT ON COLUMN "evento_tramite"."id_tramite" IS 'Expediente afectado';

COMMENT ON COLUMN "evento_tramite"."tipo_actor" IS 'Distingue transición disparada por HUMANO, AGENTE o SISTEMA';

COMMENT ON COLUMN "evento_tramite"."id_usuario" IS 'Actor humano cuando tipo_actor = HUMANO';

COMMENT ON COLUMN "evento_tramite"."id_ejecucion_agente" IS 'Ejecución de agente cuando tipo_actor = AGENTE';

COMMENT ON COLUMN "evento_tramite"."tipo_evento" IS 'Nombre semántico de la transición o acción';

COMMENT ON COLUMN "evento_tramite"."estado_anterior" IS 'Estado previo del subtipo; nulo en creación';

COMMENT ON COLUMN "evento_tramite"."estado_nuevo" IS 'Nuevo estado alcanzado por el subtipo';

COMMENT ON COLUMN "evento_tramite"."detalle" IS 'Metadatos estructurados de contexto del evento';

COMMENT ON COLUMN "evento_tramite"."prev_hash" IS 'Hash SHA-256 del evento precedente dentro del mismo id_tramite (evita contención global)';

COMMENT ON COLUMN "evento_tramite"."row_hash" IS 'Hash SHA-256 encadenado de integridad append-only por expediente';

COMMENT ON COLUMN "evento_tramite"."fecha_evento" IS 'Marca temporal exacta de ocurrencia y clave de partición mensual PG15+';

COMMENT ON TABLE "solicitud_ascenso" IS 'SUBTIPO de tramite regido exclusivamente por el RPA (Arts. 45-71; tensión interna RPA Art. 18.c intervención de Comisión Clasificadora vs Art. 71 elevación directa VRA->CU [VERIFICAR CON LA UNIVERSIDAD]). Trigger PG15+ fn_validate_transicion_solicitud_ascenso garantiza que DESISTIDA con fecha_consignacion IS NULL solo proceda desde BORRADOR. Complementar en PG15+ con índice único parcial uq_solicitud_ascenso_intento ON solicitud_ascenso(id_academico_ordinario, id_regla_ascenso, fecha_consignacion) WHERE fecha_consignacion IS NOT NULL.';

COMMENT ON COLUMN "solicitud_ascenso"."id_tramite" IS 'PK = FK 1:1 hacia tramite';

COMMENT ON COLUMN "solicitud_ascenso"."tipo_tramite" IS 'Discriminante fijo para imponer especialización disjunta mediante FK compuesta hacia tramite(id_tramite, tipo_tramite)';

COMMENT ON COLUMN "solicitud_ascenso"."id_academico_ordinario" IS 'FK hacia academico_ordinario aspirante (RPA Art. 45); coincide con tramite.id_persona_solicitante';

COMMENT ON COLUMN "solicitud_ascenso"."id_regla_ascenso" IS 'Regla de transición origen -> destino aplicable (RPA Arts. 49-52)';

COMMENT ON COLUMN "solicitud_ascenso"."id_area_conocimiento" IS 'Jefatura de Área receptora; el Departamento se deriva en 3FN (RPA Art. 46.b)';

COMMENT ON COLUMN "solicitud_ascenso"."id_evaluacion_elegibilidad" IS 'Instantánea de elegibilidad que respaldó la admisión';

COMMENT ON COLUMN "solicitud_ascenso"."fecha_consignacion" IS 'Fecha formal de recepción ante la Jefatura de Área (RPA Art. 46); nula únicamente en BORRADOR o en DESISTIDA proveniente directamente de BORRADOR';

COMMENT ON COLUMN "solicitud_ascenso"."estado" IS 'Estado en el ciclo de ascenso RPA Cap. V';

COMMENT ON COLUMN "solicitud_ascenso"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "solicitud_ascenso"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "concurso_oposicion" IS 'Secuencia post-Comisión Clasificadora -> Vicerrectorado Académico -> CU sujeta a confirmación formal UNEG (ICO Norma 26 vs Paso 17; RCO Art. 25). SUBTIPO de tramite para ingreso ordinario regido por RPA Arts. 36-38 e ICO. En DDL PostgreSQL 15+ emitir índice único parcial: CREATE UNIQUE INDEX uq_concurso_activo_periodo_area_ded_cat ON concurso_oposicion (anio, numero_convocatoria, id_area_conocimiento, id_dedicacion_ofertada, id_categoria_convocada) NULLS NOT DISTINCT WHERE estado NOT IN (''NEGADO'', ''DECLARADO_DESIERTO''); admite convocatorias simultáneas de distinta categoría (RPA Art. 32.a) y repropuestas tras negativa o declaratoria de desierto.';

COMMENT ON COLUMN "concurso_oposicion"."id_tramite" IS 'PK = FK 1:1 hacia tramite; el solicitante en tramite es el Jefe de Departamento proponente (ICO Norma 8)';

COMMENT ON COLUMN "concurso_oposicion"."tipo_tramite" IS 'Discriminante fijo para imponer especialización disjunta mediante FK compuesta hacia tramite(id_tramite, tipo_tramite)';

COMMENT ON COLUMN "concurso_oposicion"."id_area_conocimiento" IS 'Área de conocimiento del cargo; el Departamento se deriva en 3FN (RPA Art. 38; ICO Norma 9)';

COMMENT ON COLUMN "concurso_oposicion"."id_categoria_convocada" IS 'Nulo = Instructor por defecto; poblado si se convoca expresamente a Asistente o Agregado (RPA Art. 32.a)';

COMMENT ON COLUMN "concurso_oposicion"."id_dedicacion_ofertada" IS 'Dedicación del cargo permanente convocado';

COMMENT ON COLUMN "concurso_oposicion"."anio" IS 'Año lectivo de la convocatoria';

COMMENT ON COLUMN "concurso_oposicion"."numero_convocatoria" IS '1 o 2: el concurso se realiza dos veces al año (ICO Norma 1 Nota)';

COMMENT ON COLUMN "concurso_oposicion"."numero_cargos" IS 'Cantidad de plazas permanentes ofertadas';

COMMENT ON COLUMN "concurso_oposicion"."justificacion_necesidad" IS 'Sustento de necesidad permanente según políticas CU/CA (RPA Art. 37.a; ICO Norma 7.a)';

COMMENT ON COLUMN "concurso_oposicion"."disponibilidad_presupuestaria" IS 'Informe vinculante de viabilidad presupuestaria y financiera (RPA Art. 37.b; ICO Norma 7.b)';

COMMENT ON COLUMN "concurso_oposicion"."fecha_publicacion" IS 'Publicación de apertura y requisitos por el Departamento (ICO Sec. V Paso 6)';

COMMENT ON COLUMN "concurso_oposicion"."fecha_inicio_inscripcion" IS 'Apertura de recepción de recaudos';

COMMENT ON COLUMN "concurso_oposicion"."fecha_fin_inscripcion" IS 'Cierre de inscripciones';

COMMENT ON COLUMN "concurso_oposicion"."estado" IS 'Estado procedimental según ICO Sec. V';

COMMENT ON COLUMN "concurso_oposicion"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "concurso_oposicion"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "inscripcion_concurso" IS 'SUBTIPO de tramite y AGREGACIÓN N:M concurso_oposicion <-> academico_especial. Las UC aprobadas, promedio >= 8.00 y Metodología (RCO Art. 4.1; ICO Norma 4) se derivan de credito_postgrado; la exoneración requiere regla_ingreso_escalafon.permite_exoneracion_postgrado = true (desactivada por defecto tras derogatoria Res. CU-O-14-812).';

COMMENT ON COLUMN "inscripcion_concurso"."id_tramite" IS 'PK = FK 1:1 hacia tramite (equivale a la solicitud escrita del interesado, RPA Art. 37.c; ICO Norma 9)';

COMMENT ON COLUMN "inscripcion_concurso"."tipo_tramite" IS 'Discriminante fijo para imponer especialización disjunta mediante FK compuesta hacia tramite(id_tramite, tipo_tramite)';

COMMENT ON COLUMN "inscripcion_concurso"."id_tramite_concurso" IS 'Concurso de oposición al que se postula';

COMMENT ON COLUMN "inscripcion_concurso"."id_academico_especial" IS 'FK hacia academico_especial inscrito (contratado o auxiliar académico, RPA Arts. 20, 29.a, 81 PU)';

COMMENT ON COLUMN "inscripcion_concurso"."id_regla_ingreso_aplicada" IS 'Regla evaluada por Comisión Clasificadora para ubicación';

COMMENT ON COLUMN "inscripcion_concurso"."id_evaluacion_elegibilidad" IS 'Instantánea de elegibilidad de oposición que respaldó la admisión (Fase 1 RCO)';

COMMENT ON COLUMN "inscripcion_concurso"."id_categoria_ubicacion" IS 'Categoría determinada por la Comisión Clasificadora tras aprobar mérito (RPA Art. 31; ICO Norma 25)';

COMMENT ON COLUMN "inscripcion_concurso"."exonerado_requisito_postgrado" IS 'Indica aplicación de exoneración de las 20 UC de postgrado (RPA 2004 Art. 37 P3)';

COMMENT ON COLUMN "inscripcion_concurso"."causal_exoneracion" IS 'Doctorado, Maestría, Esp. con TG o PPI/PEII >= Nivel I (RPA Art. 23.h; RPA 2004 Art. 37 P3)';

COMMENT ON COLUMN "inscripcion_concurso"."id_titulo_exoneracion" IS 'Título de postgrado que sustenta la exoneración cuando aplica';

COMMENT ON COLUMN "inscripcion_concurso"."id_credencial_exoneracion" IS 'Credencial PPI/PEII >= Nivel I que sustenta la exoneración cuando aplica';

COMMENT ON COLUMN "inscripcion_concurso"."fecha_cumplimiento_requisitos" IS 'Fecha efectiva de ingreso al escalafón (RPA Art. 42 PU; ICO Norma 25 Nota)';

COMMENT ON COLUMN "inscripcion_concurso"."estado" IS 'Estado individual de la postulación';

COMMENT ON COLUMN "inscripcion_concurso"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "inscripcion_concurso"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "trabajo_merito" IS 'Entidad débil de tramite (RPA Arts. 40-41, 48, 54-55, 68-70; RCO Arts. 10-17). Los depósitos físicos/digitales paralelos se normalizan en deposito_trabajo_merito (1FN/4FN). Trigger fn_prevent_reuso_trabajo_merito impide reutilizar un trabajo de mérito de ingreso para ascenso posterior (RCO Art. 13 P2; ICO Norma 13.2).';

COMMENT ON COLUMN "trabajo_merito"."id_trabajo_merito" IS 'Identificador del trabajo de ascenso o de mérito';

COMMENT ON COLUMN "trabajo_merito"."id_tramite" IS 'FK hacia solicitud_ascenso o inscripcion_concurso (validado por trigger)';

COMMENT ON COLUMN "trabajo_merito"."id_titulo_academico" IS 'Poblado cuando se presenta tesis/trabajo de grado con vigencia <= 2 años (RPA Arts. 40 P2, 48 PU, 55; ICO Norma 13.3)';

COMMENT ON COLUMN "trabajo_merito"."id_tutoria_academica" IS 'Tutoría asociada cuando es trabajo de mérito para ingreso por oposición (RPA Art. 40; ICO Norma 12)';

COMMENT ON COLUMN "trabajo_merito"."numero_intento" IS 'En ascenso admite consignar nuevo trabajo en <= 6 meses tras 1er rechazo (RPA Art. 68); 2do rechazo = falta grave (RPA Art. 69)';

COMMENT ON COLUMN "trabajo_merito"."titulo" IS 'Título formal de la obra';

COMMENT ON COLUMN "trabajo_merito"."resumen" IS 'Síntesis del aporte científico, tecnológico o humanístico (RPA Art. 54; ICO Norma 10)';

COMMENT ON COLUMN "trabajo_merito"."modalidad" IS 'Trabajo original o tesis/trabajo de grado admisible';

COMMENT ON COLUMN "trabajo_merito"."enfoque" IS 'Modalidad metodológica según objeto de estudio y normas APA (ICO Normas 14-15)';

COMMENT ON COLUMN "trabajo_merito"."producido_en_categoria_vigente" IS 'En ascenso solo se admite el producido en la categoría inmediata inferior (RPA Art. 54 PU); en ingreso, últimos 2 años (ICO Norma 13.1)';

COMMENT ON COLUMN "trabajo_merito"."cumple_normas_apa" IS 'Verificación de redacción y presentación conforme a normas APA vigentes (RCO Art. 15; ICO Norma 15)';

COMMENT ON COLUMN "trabajo_merito"."declaracion_originalidad" IS 'Ausencia de reproducción de trabajos previos (RPA Art. 54; RCO Arts. 13 y 17)';

COMMENT ON COLUMN "trabajo_merito"."es_reproduccion_publicacion_previa" IS 'Causal de inadmisibilidad previa: reproducción total o parcial de publicaciones o trabajos previos (RCO Art. 17; ICO Norma 17)';

COMMENT ON COLUMN "trabajo_merito"."es_producto_proyecto_institucional_obligatorio" IS 'Causal de exclusión en RCO Art. 17 / ICO Norma 17: producto directo exigido por la Institución (excluyente con es_derivado_autonomo_proyecto_institucional)';

COMMENT ON COLUMN "trabajo_merito"."es_derivado_autonomo_proyecto_institucional" IS 'Excepción expresa RCO Art. 17 / ICO Norma 17: trabajo derivado autónomo aceptable originado a partir de un proyecto institucional';

COMMENT ON COLUMN "trabajo_merito"."fecha_consignacion" IS 'Inicia plazo de 30 días hábiles para designar jurado en ascenso (RPA Art. 58)';

COMMENT ON COLUMN "trabajo_merito"."uri_documento" IS 'Versión digital consignada';

COMMENT ON COLUMN "trabajo_merito"."hash_sha256" IS 'Huella SHA-256 de la versión evaluada';

COMMENT ON COLUMN "trabajo_merito"."estado" IS 'Estado del producto intelectual (separa INADMITIDO_ADMISIBILIDAD del rechazo en defensa)';

COMMENT ON COLUMN "trabajo_merito"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "trabajo_merito"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "deposito_trabajo_merito" IS 'Entidad débil en 1FN/4FN de trabajo_merito. Registra en paralelo el depósito obligatorio en Departamento Académico y Unidad de Publicaciones Periódicas (RPA Art. 70: 1 impreso + 1 digital en cada uno) y el depósito en Departamento para Oposición (RCO Art. 16: 3 impresos + 1 digital).';

COMMENT ON COLUMN "deposito_trabajo_merito"."id_deposito_trabajo" IS 'Identificador del comprobante de depósito institucional';

COMMENT ON COLUMN "deposito_trabajo_merito"."id_trabajo_merito" IS 'Trabajo de ascenso o de mérito aprobado objeto de depósito';

COMMENT ON COLUMN "deposito_trabajo_merito"."id_instancia_receptora" IS 'Instancia depositaria: JEFATURA_DEPARTAMENTO y UNIDAD_PUBLICACIONES en paralelo en Ascenso (RPA Art. 70); JEFATURA_DEPARTAMENTO en Oposición (RCO Art. 16)';

COMMENT ON COLUMN "deposito_trabajo_merito"."ejemplares_impresos" IS '1 impreso encuadernado por instancia en Ascenso (RPA Art. 70); 3 impresos en Departamento en Oposición (RCO Art. 16)';

COMMENT ON COLUMN "deposito_trabajo_merito"."copia_digital" IS 'Copia digitalizada obligatoria junto al ejemplar impreso (RPA Art. 70; RCO Art. 16)';

COMMENT ON COLUMN "deposito_trabajo_merito"."fecha_deposito" IS 'Fecha de consignación física/digital; en Ascenso dentro de <= 15 días continuos post-aprobación (RPA Art. 70)';

COMMENT ON COLUMN "deposito_trabajo_merito"."uri_constancia" IS 'Soporte digital del comprobante o acuse de depósito';

COMMENT ON COLUMN "deposito_trabajo_merito"."verificado_jefe_departamento" IS 'Verificación obligatoria del Jefe de Departamento notificada al Vicerrector Académico (RPA Art. 70 PU)';

COMMENT ON COLUMN "deposito_trabajo_merito"."fecha_verificacion" IS 'Fecha en que el Jefe de Departamento verifica y notifica el cumplimiento del depósito';

COMMENT ON COLUMN "deposito_trabajo_merito"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "deposito_trabajo_merito"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "coautor_trabajo_merito" IS 'Tabla asociativa N:M en 2FN. Valida que todo trabajo mancomunado posea deslinde expreso de autoría (ICO Norma 17).';

COMMENT ON COLUMN "coautor_trabajo_merito"."id_trabajo_merito" IS 'Trabajo mancomunado';

COMMENT ON COLUMN "coautor_trabajo_merito"."id_persona" IS 'Coautor participante';

COMMENT ON COLUMN "coautor_trabajo_merito"."porcentaje_participacion" IS 'Cuota individual deslindada';

COMMENT ON COLUMN "coautor_trabajo_merito"."descripcion_aporte" IS 'Deslinde preciso de la participación del autor (ICO Norma 17)';

COMMENT ON COLUMN "coautor_trabajo_merito"."uri_documento_deslinde" IS 'Constancia firmada de deslinde y autorización de coautores (ICO Norma 17)';

COMMENT ON COLUMN "coautor_trabajo_merito"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "coautor_trabajo_merito"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "postulacion_jurado" IS 'Tabla asociativa N:M en 2FN. Separa limpiamente la fase de postulación (CAD / Terna del aspirante / Tutor nato) de la designación formal en miembro_jurado.';

COMMENT ON COLUMN "postulacion_jurado"."id_trabajo_merito" IS 'Trabajo para el cual se postula el candidato a jurado';

COMMENT ON COLUMN "postulacion_jurado"."id_persona" IS 'Profesor ordinario UNEG o de otra universidad oficial postulado (RPA Art. 57)';

COMMENT ON COLUMN "postulacion_jurado"."origen" IS 'PROPUESTA_CONSEJO_DEPARTAMENTAL, TERNA_ASPIRANTE (solo ascenso) o TUTOR_MIEMBRO_NATO (solo oposición) (RPA Art. 58; ICO Norma 19)';

COMMENT ON COLUMN "postulacion_jurado"."orden_terna" IS 'Posición 1..3 cuando origen = TERNA_ASPIRANTE (RPA Art. 58)';

COMMENT ON COLUMN "postulacion_jurado"."sintesis_curricular" IS 'Evidencia de experticia en el área presentada por el CAD al CA (RPA Art. 58 PU)';

COMMENT ON COLUMN "postulacion_jurado"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "postulacion_jurado"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "jurado" IS 'AGREGACIÓN MATERIALIZADA (trabajo_merito + acto del Consejo Académico). Trigger fn_validate_composicion_jurado valida composición según regimen y SoD aspirante/coautor (RPA Art. 58 vs RCO Art. 19 / ICO Norma 19).';

COMMENT ON COLUMN "jurado"."id_jurado" IS 'Identificador del jurado evaluador designado';

COMMENT ON COLUMN "jurado"."id_trabajo_merito" IS 'Relación 1:1 con el trabajo evaluado';

COMMENT ON COLUMN "jurado"."id_acto_designacion" IS 'Resolución del Consejo Académico emitida en <= 30 d.h. (RPA Arts. 48 y 58; RCO Art. 19; ICO Norma 19 — tensión interna con RCO Art. 4.2 que atribuye la designación al Vicerrectorado Académico [VERIFICAR CON LA UNIVERSIDAD])';

COMMENT ON COLUMN "jurado"."regimen" IS 'ASCENSO_RPA (sin Tutor, con terna) u OPOSICION_RCO (con Tutor nato, sin terna)';

COMMENT ON COLUMN "jurado"."fecha_entrega_trabajo" IS 'Entrega del ejemplar al jurado; inicia plazo máximo de 2 meses para la defensa (RPA Art. 61)';

COMMENT ON COLUMN "jurado"."fecha_fijacion_cronograma" IS 'Fecha en que el Presidente y el jurado fijan el cronograma de evaluación y defensa (RPA Art. 61)';

COMMENT ON COLUMN "jurado"."fecha_remision_expediente_vra" IS 'Fecha en que el Presidente del Jurado remite el expediente completo al Vicerrectorado Académico (RCO CU-E-03-168 Art. 25; ICO Paso 14)';

COMMENT ON COLUMN "jurado"."es_ratificacion" IS 'Jurado ratificado por el CA ante nuevo trabajo consignado en <= 6 meses (RPA Art. 68 PU)';

COMMENT ON COLUMN "jurado"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "jurado"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "miembro_jurado" IS 'Tabla asociativa N:M jurado <-> persona con atributos propios. Trigger fn_validate_impedimento_miembro_jurado valida ausencia de impedimento_persona y prohibición de TUTOR_NATO_OPOSICION cuando jurado.regimen = ASCENSO_RPA.';

COMMENT ON COLUMN "miembro_jurado"."id_miembro_jurado" IS 'Identificador de integrante designado en un jurado';

COMMENT ON COLUMN "miembro_jurado"."id_jurado" IS 'Jurado al que pertenece';

COMMENT ON COLUMN "miembro_jurado"."id_persona" IS 'Profesor ordinario UNEG o de otra Universidad oficial (RPA Art. 57; RCO Art. 19)';

COMMENT ON COLUMN "miembro_jurado"."id_categoria_escalafon" IS 'Categoría acreditada al designarse: >= categoría aspirada (RPA Art. 57; RCO Art. 19); se persiste por jurados externos';

COMMENT ON COLUMN "miembro_jurado"."id_institucion_procedencia" IS 'Nulo si es ordinario UNEG; poblado si pertenece a otra universidad oficial (RPA Art. 57)';

COMMENT ON COLUMN "miembro_jurado"."tipo" IS 'PRINCIPAL o SUPLENTE (RPA Art. 58)';

COMMENT ON COLUMN "miembro_jurado"."origen_designacion" IS 'Distingue CA_DESDE_PROPUESTA_CAD, CA_DESDE_TERNA_ASPIRANTE (solo ascenso) y TUTOR_NATO_OPOSICION (solo oposición)';

COMMENT ON COLUMN "miembro_jurado"."es_presidente" IS 'Designado por el Consejo Académico entre los principales (RPA Arts. 61 y 62)';

COMMENT ON COLUMN "miembro_jurado"."estado" IS 'Aceptación obligatoria salvo impedimento justificado (RPA Art. 59; RCO Art. 20)';

COMMENT ON COLUMN "miembro_jurado"."causa_inasistencia" IS 'Causal taxativa que justifica inasistencia o imposibilidad (RCO Art. 21; RPA Art. 62)';

COMMENT ON COLUMN "miembro_jurado"."motivo_excusa_o_impedimento" IS 'Sustento de inhibición, recusación o inasistencia justificada (RPA Arts. 59-60; RCO Arts. 20-21)';

COMMENT ON COLUMN "miembro_jurado"."fecha_notificacion_imposibilidad" IS 'Debe notificarse al menos 15 días continuos antes de la defensa (RPA Art. 62)';

COMMENT ON COLUMN "miembro_jurado"."destinatario_notificacion_imposibilidad" IS 'PRESIDENTE_JURADO si el impedido es principal ordinario; VICERRECTORADO_ACADEMICO si es el Presidente (RPA Art. 62)';

COMMENT ON COLUMN "miembro_jurado"."id_miembro_sustituido" IS 'Autorreferencia hacia el miembro principal reemplazado por este suplente (RPA Art. 62)';

COMMENT ON COLUMN "miembro_jurado"."id_acto_reasignacion_presidencia" IS 'Acto del Vicerrector Académico que reasigna la Presidencia entre los otros dos principales cuando el Presidente original se excusa o es sustituido (RPA Art. 62, pág. 20)';

COMMENT ON COLUMN "miembro_jurado"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "miembro_jurado"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "devolucion_mejora" IS 'Entidad débil de trabajo_merito (RPA Arts. 41 y 63).';

COMMENT ON COLUMN "devolucion_mejora"."id_devolucion_mejora" IS 'Identificador de devolución previa a la defensa';

COMMENT ON COLUMN "devolucion_mejora"."id_trabajo_merito" IS 'Trabajo devuelto para incorporar mejoras';

COMMENT ON COLUMN "devolucion_mejora"."id_miembro_jurado" IS 'Miembro del jurado que suscribe o tramita las observaciones';

COMMENT ON COLUMN "devolucion_mejora"."fecha_entrega_observaciones" IS 'Inicia plazo de 30 días continuos para corregir en ascenso (RPA Art. 63) o 1 mes en oposición (RPA Art. 41); fecha límite es derivada';

COMMENT ON COLUMN "devolucion_mejora"."observaciones" IS 'Observaciones escritas entregadas al aspirante (RPA Art. 63)';

COMMENT ON COLUMN "devolucion_mejora"."fecha_consignacion_correccion" IS 'Fecha en que el aspirante consigna la versión mejorada';

COMMENT ON COLUMN "devolucion_mejora"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "devolucion_mejora"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "defensa" IS 'Entidad débil de trabajo_merito. Modela las convocatorias públicas vigiladas por el Vicerrectorado Académico (RPA Arts. 61, 63-65; ICO Norma 18).';

COMMENT ON COLUMN "defensa"."id_defensa" IS 'Identificador de convocatoria a defensa pública';

COMMENT ON COLUMN "defensa"."id_trabajo_merito" IS 'Trabajo objeto de exposición y defensa';

COMMENT ON COLUMN "defensa"."id_sede" IS 'Sede universitaria donde se celebra el acto público';

COMMENT ON COLUMN "defensa"."numero_convocatoria" IS '2da convocatoria dentro del mes siguiente cuando hubo devolución para mejoras (RPA Art. 63)';

COMMENT ON COLUMN "defensa"."fecha_anuncio_publico" IS 'Anuncio a la comunidad universitaria al menos 1 semana antes (RPA Art. 61)';

COMMENT ON COLUMN "defensa"."fecha_hora_programada" IS 'Dentro de los 2 meses siguientes a la entrega al jurado (RPA Art. 61)';

COMMENT ON COLUMN "defensa"."lugar" IS 'Auditorio o recinto público asignado';

COMMENT ON COLUMN "defensa"."fecha_hora_realizacion" IS 'Momento efectivo de celebración del acto';

COMMENT ON COLUMN "defensa"."duracion_exposicion_min" IS 'Exposición oral resumida máximo de 45 minutos seguida de preguntas (RPA Art. 65; ICO Norma 18)';

COMMENT ON COLUMN "defensa"."estado" IS 'Estado de la convocatoria';

COMMENT ON COLUMN "defensa"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "defensa"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "veredicto" IS 'Entidad débil 1:1 de defensa. Acta emitida por triplicado en ascenso (RPA Art. 66) o en original y tres copias con motivación y cita expresa de artículos en oposición (RCO Arts. 22-23; ICO Norma 22). Triggers PG15+: (1) fn_validate_veredicto_oposicion_citas exige razonamiento IS NOT NULL y articulos_normativos_citados IS NOT NULL en APROBADO y RECHAZADO cuando jurado.regimen = OPOSICION_RCO; (2) fn_validate_veredicto_mayoria_votos (CONSTRAINT TRIGGER DEFERRABLE INITIALLY DEFERRED) verifica que existan exactamente 3 votos en voto_jurado emitidos por miembros PRINCIPAL del jurado y que la mayoría de voto_jurado.sentido coincida estrictamente con veredicto.resultado (RPA Art. 66; RCO Art. 23).';

COMMENT ON COLUMN "veredicto"."id_veredicto" IS 'Identificador del acta veredicto';

COMMENT ON COLUMN "veredicto"."id_defensa" IS 'Relación 1:1 con el acto de defensa realizado';

COMMENT ON COLUMN "veredicto"."resultado" IS 'Fallo por mayoría de principales en presencia del total (RPA Art. 66; ICO Norma 23); persistido por valor jurídico del acta';

COMMENT ON COLUMN "veredicto"."numero_acta" IS 'Numeración oficial del acta veredicto';

COMMENT ON COLUMN "veredicto"."fecha_acta" IS 'Emitida en <= 3 días hábiles post-defensa (RPA Art. 66); fija fecha efectiva de ascenso y remuneración (RPA Art. 71)';

COMMENT ON COLUMN "veredicto"."razonamiento" IS 'Obligatorio en rechazo (RPA Art. 67) y en veredictos de oposición (RCO Art. 22; ICO Norma 22)';

COMMENT ON COLUMN "veredicto"."articulos_normativos_citados" IS 'Cita expresa de los artículos del reglamento aplicados en el fallo; obligatoria en Concurso de Oposición (RCO Art. 22; ICO Norma 22)';

COMMENT ON COLUMN "veredicto"."uri_acta" IS 'Copia digitalizada del acta firmada';

COMMENT ON COLUMN "veredicto"."fecha_consignacion_instancia_superior" IS 'En rechazo de ascenso: consignada ante CA en <= 15 días continuos desde la defensa (RPA Art. 67)';

COMMENT ON COLUMN "veredicto"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "veredicto"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "voto_jurado" IS 'Tabla asociativa N:M en 2FN entre veredicto y miembro_jurado. Trigger PG15+ fn_validate_veredicto_mayoria_votos garantiza exactamente 3 votos de miembros PRINCIPAL y coincidencia con veredicto.resultado (RPA Art. 66; RCO Art. 23). Permite registrar voto_salvado = true en el acto de defensa y consignar razonamiento_voto_salvado + fecha_consignacion_voto_salvado en conjunto dentro de los 3 días hábiles posteriores (RPA Art. 66 PU; RCO Art. 23 PU; ICO Norma 23 Nota).';

COMMENT ON COLUMN "voto_jurado"."id_veredicto" IS 'Acta veredicto votada';

COMMENT ON COLUMN "voto_jurado"."id_miembro_jurado" IS 'Miembro principal votante';

COMMENT ON COLUMN "voto_jurado"."sentido" IS 'APROBAR o RECHAZAR';

COMMENT ON COLUMN "voto_jurado"."voto_salvado" IS 'True cuando disiente de la mayoría (RPA Art. 66 PU; ICO Norma 23 Nota)';

COMMENT ON COLUMN "voto_jurado"."razonamiento_voto_salvado" IS 'Escrito razonado consignado ante el Consejo Académico en <= 3 días hábiles post-defensa (RPA Art. 66 PU; ICO Norma 23 Nota)';

COMMENT ON COLUMN "voto_jurado"."fecha_consignacion_voto_salvado" IS 'Fecha de recepción del voto salvado en el Consejo Académico';

COMMENT ON COLUMN "voto_jurado"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "voto_jurado"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "distribucion_acta_veredicto" IS 'Entidad débil en 2FN de veredicto. Garantiza trazabilidad de la distribución obligatoria de ejemplares del acta. Complementar en PG15+ con índice único parcial uq_distribucion_acta_unico_original ON distribucion_acta_veredicto(id_veredicto) WHERE es_original = true.';

COMMENT ON COLUMN "distribucion_acta_veredicto"."id_veredicto" IS 'Veredicto distribuido';

COMMENT ON COLUMN "distribucion_acta_veredicto"."destinatario" IS 'Ascenso: VRA (orig.), Aspirante, Presidente (RPA Art. 66). Oposición: CA (orig.), Dpto., Aspirante, Presidente (ICO Norma 23)';

COMMENT ON COLUMN "distribucion_acta_veredicto"."es_original" IS 'True para el ejemplar original';

COMMENT ON COLUMN "distribucion_acta_veredicto"."fecha_entrega" IS 'Fecha y hora de entrega formal';

COMMENT ON COLUMN "distribucion_acta_veredicto"."uri_acuse_recibo" IS 'Soporte digital del acuse firmado';

COMMENT ON COLUMN "distribucion_acta_veredicto"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "distribucion_acta_veredicto"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "impugnacion_veredicto" IS 'Entidad débil 1:0..1 de veredicto. Contempla la diferencia normativa de instancia receptora entre RPA Art. 67 PU e ICO Norma 22 Nota.';

COMMENT ON COLUMN "impugnacion_veredicto"."id_veredicto" IS 'PK = FK 1:1 (0..1) hacia veredicto impugnado';

COMMENT ON COLUMN "impugnacion_veredicto"."id_instancia_receptora" IS 'Consejo Académico en Ascenso (RPA Art. 67 PU) y en RCO Res. CU-E-03-168 Art. 22, o Departamento Académico en ICO Res. CU-O-04-182 Norma 22 Nota';

COMMENT ON COLUMN "impugnacion_veredicto"."id_acto_resolutorio" IS 'Acto administrativo que resuelve la impugnación';

COMMENT ON COLUMN "impugnacion_veredicto"."fecha_presentacion" IS 'Dentro de 3 días hábiles posteriores a la defensa (RPA Art. 67 PU; ICO Norma 22 Nota)';

COMMENT ON COLUMN "impugnacion_veredicto"."alegato_vicios" IS 'El veredicto es inapelable salvo vicios de procedimiento y forma (RPA Art. 67 PU; ICO Norma 22)';

COMMENT ON COLUMN "impugnacion_veredicto"."decision" IS 'CON_LUGAR o SIN_LUGAR';

COMMENT ON COLUMN "impugnacion_veredicto"."fecha_decision" IS 'Fecha de resolución firme del reclamo';

COMMENT ON COLUMN "impugnacion_veredicto"."criterio_normativo_aplicado" IS 'Criterio normativo que determina instancia receptora: RPA_ART_67 (CA), RCO_ART_22 (CA) o ICO_NORMA_22 (Dpto.)';

COMMENT ON COLUMN "impugnacion_veredicto"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "impugnacion_veredicto"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "grupo_ocupacional" IS '[BORRADOR v0.0.1 — pendiente sanción CU] Catálogo maestro en 3FN de los 59 Grupos Ocupacionales permanentes + Grupo 00 transitorio (MDC Cap. II). El total de cargos por grupo es derivado.';

COMMENT ON COLUMN "grupo_ocupacional"."id_grupo_ocupacional" IS 'Identificador único del grupo ocupacional';

COMMENT ON COLUMN "grupo_ocupacional"."codigo" IS 'Prefijo GG: 01 a 59 para grupos regulares y 00 para transitorios (MDC 2.1 y 2.2)';

COMMENT ON COLUMN "grupo_ocupacional"."nombre" IS 'Denominación oficial del Grupo Ocupacional OPSU-CNU / UNEG';

COMMENT ON COLUMN "grupo_ocupacional"."ruta_publicada" IS 'False en grupos marcados [NO PUBLICADO POR LA ULA], ej. 31 y 58 (MDC 4.2)';

COMMENT ON COLUMN "grupo_ocupacional"."observacion_ruta" IS 'Notas sobre estado de publicación o particularidades de la ruta';

COMMENT ON COLUMN "grupo_ocupacional"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "grupo_ocupacional"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "serie_ocupacional" IS 'Entidad débil de grupo_ocupacional en 3FN (MDC 3.1 Bloque 1).';

COMMENT ON COLUMN "serie_ocupacional"."id_serie_ocupacional" IS 'Identificador de serie o correlativo ocupacional';

COMMENT ON COLUMN "serie_ocupacional"."id_grupo_ocupacional" IS 'Grupo ocupacional padre (MDC 3.1 Bloque 1)';

COMMENT ON COLUMN "serie_ocupacional"."codigo" IS 'Dígitos CC del código GGCCD (01..16)';

COMMENT ON COLUMN "serie_ocupacional"."nombre" IS 'Denominación de la Serie Ocupacional (MDC 3.1 Bloque 1)';

COMMENT ON COLUMN "serie_ocupacional"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "serie_ocupacional"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "nivel_tabulador_salarial" IS '[BORRADOR v0.0.1 — pendiente sanción CU] Catálogo maestro en 3FN. Elimina la dependencia transitiva nivel_salarial -> codigo_escala_ccu, tramo en clase_cargo (MDC 3.1 Bloque 1).';

COMMENT ON COLUMN "nivel_tabulador_salarial"."nivel_salarial" IS 'Nivel numérico del 1 al 15 del Tabulador CCU (MDC 3.1 Bloque 1)';

COMMENT ON COLUMN "nivel_tabulador_salarial"."codigo_escala_ccu" IS 'B-I a B-V (Apoyo), T-I a T-V (Técnico), P-I a P-V (Profesional) (MDC 3.1 Bloque 1)';

COMMENT ON COLUMN "nivel_tabulador_salarial"."tramo" IS 'Tramo de carrera administrativa (MDC 3.1 y 4.1.5)';

COMMENT ON COLUMN "nivel_tabulador_salarial"."descripcion" IS 'Denominación del nivel en la escala salarial vigente';

COMMENT ON COLUMN "nivel_tabulador_salarial"."estado_vigencia" IS 'Vigencia formal del tabulador; BORRADOR hasta sanción del CU';

COMMENT ON COLUMN "nivel_tabulador_salarial"."id_acto_sancion" IS 'Acto administrativo del Consejo Universitario que sanciona el tabulador';

COMMENT ON COLUMN "nivel_tabulador_salarial"."nivel_equivalente_cuadro" IS 'Equivalencia temporal (1 a 9) respecto a los cuadros 1-9 del MDC Borrador v0.0.1 hasta homologación oficial CCU 1-15';

COMMENT ON COLUMN "nivel_tabulador_salarial"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "nivel_tabulador_salarial"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "clase_cargo" IS 'Entidad débil de serie_ocupacional. Ficha Descriptiva y Valorativa de Cargo (MDC 3.1 Bloques 1-4). Sus listas multivaloradas independientes se separan en 4FN (funcion_cargo, requisito_cargo, competencia_cargo).';

COMMENT ON COLUMN "clase_cargo"."id_clase_cargo" IS 'Identificador único de clase de cargo OPSU-CNU / UNEG';

COMMENT ON COLUMN "clase_cargo"."id_serie_ocupacional" IS 'Serie ocupacional; el Grupo GG se obtiene vía serie en 3FN';

COMMENT ON COLUMN "clase_cargo"."id_grupo_origen" IS 'Grupo funcional canónico de origen exclusivo para los 9 cargos transitorios 00xxx (MDC 2.2; pendiente conciliación de Dirección de Personal para códigos 00042, 00052, 00062 y 00092 entre Grupo 12 y Grupo 14 antes de activar Fase 2)';

COMMENT ON COLUMN "clase_cargo"."id_clase_cargo_supervisor" IS 'Relación unaria 1:N: cargo que ejerce la supervisión inmediata recibida (MDC 3.1 Bloque 3)';

COMMENT ON COLUMN "clase_cargo"."nivel_salarial" IS 'FK hacia nivel_tabulador_salarial (Niveles 1 al 15, MDC 3.1 Bloque 1)';

COMMENT ON COLUMN "clase_cargo"."grado_correlativo" IS 'Dígito D de escala/grado en GGCCD; el código OPSU de 5 dígitos GG+CC+D es derivado';

COMMENT ON COLUMN "clase_cargo"."titulo_oficial_opsu" IS 'Denominación estandarizada según Catálogo Nacional OPSU-CNU (MDC 1.1 y 3.1)';

COMMENT ON COLUMN "clase_cargo"."denominacion_funcional_uneg" IS 'Nombre funcional específico en la estructura UNEG (MDC 3.1 Bloque 1)';

COMMENT ON COLUMN "clase_cargo"."puntos_valoracion" IS 'Puntaje de valoración OPSU en matriz de ponderación de factores (MDC 1.1 y 3.1)';

COMMENT ON COLUMN "clase_cargo"."es_transitorio" IS 'True para códigos 00xxx en vías de reconversión técnica (MDC 2.2)';

COMMENT ON COLUMN "clase_cargo"."es_libre_nombramiento" IS 'True para cargos jerárquicos y directivos sujetos a libre remoción (MDC 2.3; RSI-Recl. Norma 7)';

COMMENT ON COLUMN "clase_cargo"."objetivo_general" IS 'Bloque 2: Qué hace + Cómo lo hace + Para qué lo hace en la UNEG (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."responsabilidad_materiales" IS 'Bloque 3: Custodia de activos, equipos y mobiliario (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."responsabilidad_dinero" IS 'Bloque 3: Caja chica, instrumentos de pago, arqueo o ninguna (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."confidencialidad" IS 'Bloque 3: Salvaguarda de expedientes, claves o registros (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."autonomia" IS 'Bloque 3: Nivel de toma de decisiones (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."supervision_recibida" IS 'Bloque 3: Inmediata, periódica o general (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."supervision_ejercida" IS 'Bloque 3: Directa, funcional o ninguna (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."alcance_supervision_ejercida" IS 'Bloque 3: Número y clasificación de cargos supervisados (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."relaciones_internas" IS 'Bloque 3: Vínculos con unidades académicas, administrativas y estudiantado (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."relaciones_externas" IS 'Bloque 3: Vínculos con MPPEU, OPSU, CGR, SUNAI, banca y proveedores (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."ambiente_fisico" IS 'Bloque 4: Condiciones ambientales del puesto (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."factores_riesgo" IS 'Bloque 4: Riesgos ocupacionales LOPCYMAT (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."exigencia_esfuerzo" IS 'Bloque 4: Esfuerzo mental, visual y físico requerido (MDC 3.1)';

COMMENT ON COLUMN "clase_cargo"."estado_ficha_tecnica" IS 'Completitud de ficha técnica MDC (controla brecha 328 vs 329 cargos, sección 3.3 pág. 46 vacía y anomalía D=2 N5/N6)';

COMMENT ON COLUMN "clase_cargo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "clase_cargo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "funcion_cargo" IS 'Entidad débil en 2FN y 4FN de clase_cargo (MDC 3.1 Bloque 2).';

COMMENT ON COLUMN "funcion_cargo"."id_clase_cargo" IS 'Clase de cargo descrita';

COMMENT ON COLUMN "funcion_cargo"."numero_orden" IS 'Correlativo 1..N (mínimo 7 funciones cardinales por cargo, MDC 3.1 Bloque 2)';

COMMENT ON COLUMN "funcion_cargo"."descripcion" IS 'Redacción en 3ra persona presente indicativo impersonal (MDC 3.1 Bloque 2)';

COMMENT ON COLUMN "funcion_cargo"."es_cardinal" IS 'Distingue tareas cardinales obligatorias de conexas complementarias';

COMMENT ON COLUMN "funcion_cargo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "funcion_cargo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "requisito_cargo" IS 'Entidad débil en 2FN y 4FN de clase_cargo. Modela las dos vías de elegibilidad educativa y experiencial (MDC 3.1 Bloque 5 y 4.1.2).';

COMMENT ON COLUMN "requisito_cargo"."id_clase_cargo" IS 'Clase de cargo cuyo perfil se regula';

COMMENT ON COLUMN "requisito_cargo"."alternativa" IS 'Alternativa A (base formal) o Alternativa B (compensatoria por mérito UNEG) (MDC 3.1 Bloque 5)';

COMMENT ON COLUMN "requisito_cargo"."nivel_educativo" IS 'Grado académico mínimo exigido en la alternativa';

COMMENT ON COLUMN "requisito_cargo"."anios_experiencia" IS 'Años mínimos de experiencia laboral afín (X en A; X+2 o X+3 en B, MDC 3.1 Bloque 5)';

COMMENT ON COLUMN "requisito_cargo"."exige_experiencia_en_uneg" IS 'True en Alternativa B: experiencia certificada en funciones afines en la UNEG (MDC 3.1 Bloque 5)';

COMMENT ON COLUMN "requisito_cargo"."exige_cursos_capacitacion" IS 'True en Alternativa B: exige cursos de capacitación profesional afines aprobados (MDC 3.1 Bloque 5)';

COMMENT ON COLUMN "requisito_cargo"."area_conocimiento_afin" IS 'Carreras o especialidades afines aceptadas';

COMMENT ON COLUMN "requisito_cargo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "requisito_cargo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "competencia_cargo" IS 'Entidad débil multivalorada en 4FN de clase_cargo (MDC 3.1 Bloque 5).';

COMMENT ON COLUMN "competencia_cargo"."id_competencia_cargo" IS 'Identificador de competencia o adiestramiento del cargo';

COMMENT ON COLUMN "competencia_cargo"."id_clase_cargo" IS 'Clase de cargo asociada';

COMMENT ON COLUMN "competencia_cargo"."tipo" IS 'Conocimiento técnico, habilidad/destreza o adiestramiento obligatorio de ingreso (MDC 3.1 Bloque 5)';

COMMENT ON COLUMN "competencia_cargo"."descripcion" IS 'Especificación de la competencia requerida';

COMMENT ON COLUMN "competencia_cargo"."obligatoria" IS 'Indica exigibilidad estricta en evaluación o inducción';

COMMENT ON COLUMN "competencia_cargo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "competencia_cargo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "transicion_cargo" IS 'Relación unaria N:M dirigida sobre clase_cargo en 2FN. Las flechas bidireccionales (<->) en MDC 4.2 se persisten como dos tuplas dirigidas (A->B y B->A).';

COMMENT ON COLUMN "transicion_cargo"."id_clase_cargo_origen" IS 'Nodo origen en el grafo de carrera administrativa';

COMMENT ON COLUMN "transicion_cargo"."id_clase_cargo_destino" IS 'Nodo destino habilitado para promoción o transferencia';

COMMENT ON COLUMN "transicion_cargo"."tipo" IS 'ASCENSO_VERTICAL o TRANSFERENCIA_LATERAL (MDC 4.2)';

COMMENT ON COLUMN "transicion_cargo"."cambio_escala" IS 'Representa el símbolo (<) de cambio de escala en los diagramas cartográficos (MDC 4.2 Leyenda)';

COMMENT ON COLUMN "transicion_cargo"."observacion" IS 'Notas sobre direccionalidad u homologación';

COMMENT ON COLUMN "transicion_cargo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "transicion_cargo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "grupo_transferencia" IS 'Relación unaria N:M sobre grupo_ocupacional en 2FN que registra la tabla inferior "Grupos Vinculados por Transferencia" de cada ruta (MDC 4.2).';

COMMENT ON COLUMN "grupo_transferencia"."id_grupo_base" IS 'Grupo ocupacional titular del diagrama de ruta';

COMMENT ON COLUMN "grupo_transferencia"."id_grupo_vinculado" IS 'Grupo ocupacional declarado como vinculado por transferencia lateral (MDC 4.2)';

COMMENT ON COLUMN "grupo_transferencia"."etiqueta_vinculo" IS 'Rótulo documental publicado en el pie de ruta (ej. Control Estudiantil, Biblioteca)';

COMMENT ON COLUMN "grupo_transferencia"."activo" IS 'Vigencia del vínculo inter-grupal';

COMMENT ON COLUMN "grupo_transferencia"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "grupo_transferencia"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "empleado_administrativo" IS 'SUBTIPO de persona para funcionarios administrativos, técnicos y obreros (MDC y RSI).';

COMMENT ON COLUMN "empleado_administrativo"."id_persona" IS 'PK = FK 1:1 hacia persona (Estrategia Estándar MERE)';

COMMENT ON COLUMN "empleado_administrativo"."codigo_empleado" IS 'Código de nómina del trabajador';

COMMENT ON COLUMN "empleado_administrativo"."tipo_personal" IS 'ADMINISTRATIVO, TECNICO u OBRERO (MDC; RSI)';

COMMENT ON COLUMN "empleado_administrativo"."condicion" IS 'FIJO, CONTRATADO o SUPLENTE_EVENTUAL (RSI-Ing. Normas 3-9)';

COMMENT ON COLUMN "empleado_administrativo"."fecha_ingreso" IS 'Fecha de ingreso a la UNEG; la antigüedad para baremo (RSI-Recl. 8.e) es derivada';

COMMENT ON COLUMN "empleado_administrativo"."afiliado_parasistemas" IS 'Control de inscripción en CAUNEG, ATAUNEG e IPSTUNEG al ingresar (RSI-Ing. Paso 22)';

COMMENT ON COLUMN "empleado_administrativo"."fecha_egreso" IS 'Fecha de retiro, jubilación, pensión o fallecimiento (RSI-Recl. Norma 8)';

COMMENT ON COLUMN "empleado_administrativo"."causa_egreso" IS 'Causal de cese laboral';

COMMENT ON COLUMN "empleado_administrativo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "empleado_administrativo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "plaza_rac" IS 'Entidad fuerte/débil estructural del RAC. Todo ascenso administrativo requiere plaza vacante respaldada presupuestariamente (MDC 4.1.1; RSI-Recl. Paso 1).';

COMMENT ON COLUMN "plaza_rac"."id_plaza_rac" IS 'Identificador único de posición en el Registro de Asignación de Cargos';

COMMENT ON COLUMN "plaza_rac"."id_clase_cargo" IS 'Clase de cargo clasificada asociada a la posición';

COMMENT ON COLUMN "plaza_rac"."id_unidad_organizativa" IS 'Unidad administrativa de adscripción presupuestaria';

COMMENT ON COLUMN "plaza_rac"."codigo_plaza" IS 'Código único de posición en el RAC';

COMMENT ON COLUMN "plaza_rac"."estado" IS 'ACTIVA, CONGELADA o SUPRIMIDA; la condición ocupada/vacante se deriva de asignacion_cargo';

COMMENT ON COLUMN "plaza_rac"."fecha_creacion" IS 'Fecha de creación presupuestaria de la plaza';

COMMENT ON COLUMN "plaza_rac"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "plaza_rac"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "asignacion_cargo" IS 'Tabla asociativa N:M empleado_administrativo <-> plaza_rac con vigencia histórica. Trigger fn_enforce_unica_asignacion_activa_plaza (e índice único parcial WHERE fecha_fin IS NULL en PG15+) garantiza máximo un ocupante activo por plaza.';

COMMENT ON COLUMN "asignacion_cargo"."id_asignacion_cargo" IS 'Identificador del movimiento en el historial de cargos';

COMMENT ON COLUMN "asignacion_cargo"."id_persona" IS 'FK hacia empleado_administrativo';

COMMENT ON COLUMN "asignacion_cargo"."id_plaza_rac" IS 'Plaza RAC ocupada';

COMMENT ON COLUMN "asignacion_cargo"."id_tramite" IS 'FK hacia solicitud_personal que originó el ingreso o ascenso';

COMMENT ON COLUMN "asignacion_cargo"."id_acto_administrativo" IS 'Resolución Rectoral (fijo) o del Consejo Universitario (contratado) (RSI-Ing. Normas 5-7)';

COMMENT ON COLUMN "asignacion_cargo"."tipo_movimiento" IS 'INGRESO, ASCENSO, TRANSFERENCIA, RECLASIFICACION o ENCARGADURIA';

COMMENT ON COLUMN "asignacion_cargo"."fecha_inicio" IS 'Toma de posesión efectiva';

COMMENT ON COLUMN "asignacion_cargo"."fecha_fin" IS 'Nulo indica titularidad u ocupación actual de la plaza';

COMMENT ON COLUMN "asignacion_cargo"."periodo_prueba_aprobado" IS 'Período de prueba de 3 meses en ingresos (RSI-Ing. Norma 13); nulo si está en curso o es ascenso';

COMMENT ON COLUMN "asignacion_cargo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "asignacion_cargo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "evaluacion_desempeno_administrativo" IS 'Entidad débil de empleado_administrativo. Insumo obligatorio para ascensos por reclutamiento interno (RSI-Recl. Norma 8.d; MDC 4.1.3).';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."id_evaluacion_desempeno_administrativo" IS 'Identificador de evaluación periódica administrativa';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."id_persona" IS 'FK hacia empleado_administrativo evaluado';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."id_persona_evaluador" IS 'Supervisor inmediato evaluador';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."fecha_inicio_periodo" IS 'Inicio del lapso evaluado';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."fecha_fin_periodo" IS 'Fin del lapso evaluado';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."puntuacion" IS 'Puntaje cuantitativo obtenido dentro de escala_maxima';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."escala_maxima" IS '[extensión operativa — VERIFICAR CON LA UNIVERSIDAD]: ni RSI ni MDC fijan cota numérica; parametrizable por instrumento institucional';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."calificacion" IS 'Escala cualitativa para elegibilidad de promoción (MDC 4.1.3; RSI-Recl. Norma 8.d)';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."observacion" IS 'Recomendaciones de adiestramiento o desempeño';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "evaluacion_desempeno_administrativo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "solicitud_personal" IS 'SUBTIPO de tramite. Instrumenta el ascenso administrativo y obrero mediante reclutamiento interno preferente (RSI-Recl. Normas 3 y 8).';

COMMENT ON COLUMN "solicitud_personal"."id_tramite" IS 'PK = FK 1:1 hacia tramite; el solicitante en tramite es el Supervisor inmediato de la Unidad Solicitante (RSI-Recl. Norma 2)';

COMMENT ON COLUMN "solicitud_personal"."tipo_tramite" IS 'Discriminante fijo para imponer especialización disjunta mediante FK compuesta hacia tramite(id_tramite, tipo_tramite)';

COMMENT ON COLUMN "solicitud_personal"."id_plaza_rac" IS 'Plaza vacante o nueva; la Unidad Solicitante se obtiene vía plaza_rac en 3FN';

COMMENT ON COLUMN "solicitud_personal"."motivo_vacante" IS 'Promoción, ascenso, jubilación, pensión, retiro, muerte o cargo nuevo (RSI-Recl. Norma 8)';

COMMENT ON COLUMN "solicitud_personal"."fecha_comunicacion" IS 'Fecha del oficio de solicitud de personal (RSI-Recl. Paso 2)';

COMMENT ON COLUMN "solicitud_personal"."fecha_recepcion_direccion_personal" IS 'Inicia plazo máximo de 8 días hábiles para reclutar y seleccionar (RSI-Sel. Norma 12)';

COMMENT ON COLUMN "solicitud_personal"."disponibilidad_presupuestaria_verificada" IS 'Evaluada con Dirección de Personal y Formulación Presupuestaria (RSI-Recl. Paso 1)';

COMMENT ON COLUMN "solicitud_personal"."exceptuado_fases_seleccion_rectoral" IS 'True para Asesores y cargos especiales de sola aprobación del Rector (RSI-Recl. Norma 7)';

COMMENT ON COLUMN "solicitud_personal"."fuente_reclutamiento" IS 'INTERNO preferente; EXTERNO solo agotadas las fuentes internas (RSI-Recl. Normas 3-4)';

COMMENT ON COLUMN "solicitud_personal"."estado" IS 'Estado operativo del proceso RSI';

COMMENT ON COLUMN "solicitud_personal"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "solicitud_personal"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "candidatura" IS 'AGREGACIÓN MATERIALIZADA de solicitud_personal <-> persona para relacionarse con etapas de selección, baremo y punto de cuenta.';

COMMENT ON COLUMN "candidatura"."id_candidatura" IS 'Identificador de postulación administrativa';

COMMENT ON COLUMN "candidatura"."id_tramite" IS 'FK hacia solicitud_personal';

COMMENT ON COLUMN "candidatura"."id_persona" IS 'Trabajador interno elegible a ascenso u oferente externo';

COMMENT ON COLUMN "candidatura"."origen" IS 'Elegibles ascenso (exonerado de fase inicial, RSI-Sel. 2), elegibles ingreso o externo';

COMMENT ON COLUMN "candidatura"."orden_terna" IS 'Posición en la Terna de Candidatos elevada al Supervisor de Unidad Solicitante (RSI-Sel. Pasos 8-14; RSI-Recl. Norma 9)';

COMMENT ON COLUMN "candidatura"."fecha_oferta_servicios" IS 'Fecha de consignación del formulario Oferta de Servicios (RSI-Recl. Pasos 20-21)';

COMMENT ON COLUMN "candidatura"."estado" IS 'Estado dentro del embudo de selección';

COMMENT ON COLUMN "candidatura"."motivo_decision" IS 'Sustento de selección o rechazo comunicado por escrito (RSI-Sel. Norma 11)';

COMMENT ON COLUMN "candidatura"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "candidatura"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "etapa_seleccion" IS 'Entidad débil de candidatura (RSI-Recl. Normas 10-11; RSI-Sel. Normas 2 y 4-8).';

COMMENT ON COLUMN "etapa_seleccion"."id_etapa_seleccion" IS 'Identificador de evaluación individual dentro de selección';

COMMENT ON COLUMN "etapa_seleccion"."id_candidatura" IS 'Candidatura evaluada';

COMMENT ON COLUMN "etapa_seleccion"."id_persona_responsable" IS 'Analista, Jefe de Selección, Psicólogo, Médico o Supervisor evaluador';

COMMENT ON COLUMN "etapa_seleccion"."tipo_etapa" IS 'Fases secuenciales RSI-Sel. Normas 4-8 y RSI-Recl. Normas 10-11';

COMMENT ON COLUMN "etapa_seleccion"."fecha" IS 'Fecha de aplicación de prueba, entrevista o examen';

COMMENT ON COLUMN "etapa_seleccion"."resultado" IS 'PENDIENTE, APROBADA, REPROBADA o EXONERADA (RSI-Sel. Norma 2)';

COMMENT ON COLUMN "etapa_seleccion"."puntuacion" IS 'Resultado cuantitativo cuando aplica';

COMMENT ON COLUMN "etapa_seleccion"."observacion" IS 'Asiento del Informe de Entrevista de Aspirante o dictamen médico/psicotécnico (RSI-Sel. Paso 7)';

COMMENT ON COLUMN "etapa_seleccion"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "etapa_seleccion"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "factor_baremo" IS 'Catálogo maestro en 3FN de los factores del Baremo de Ubicación, Clasificación y Ascenso (MDC Introducción; RSI-Recl. Norma 8.a-e).';

COMMENT ON COLUMN "factor_baremo"."id_factor_baremo" IS 'Identificador de criterio del Baremo institucional';

COMMENT ON COLUMN "factor_baremo"."codigo" IS 'NIVEL_CARGO, CLASIFICACION, APTITUDES, EVALUACION_DESEMPENO, ANTIGUEDAD (RSI-Recl. Norma 8.a-e)';

COMMENT ON COLUMN "factor_baremo"."nombre" IS 'Denominación oficial del factor en el Baremo UNEG (MDC Introducción)';

COMMENT ON COLUMN "factor_baremo"."puntaje_maximo" IS 'Tope máximo de puntos del factor';

COMMENT ON COLUMN "factor_baremo"."descripcion" IS 'Regla de cálculo del factor';

COMMENT ON COLUMN "factor_baremo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "factor_baremo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "puntaje_baremo" IS 'Tabla asociativa N:M en 2FN entre candidatura y factor_baremo (subsistema administrativo RSI). Trigger PG15+ fn_validate_puntaje_baremo_maximo verifica puntaje <= factor_baremo.puntaje_maximo.';

COMMENT ON COLUMN "puntaje_baremo"."id_candidatura" IS 'Candidatura valorada';

COMMENT ON COLUMN "puntaje_baremo"."id_factor_baremo" IS 'Factor calificado';

COMMENT ON COLUMN "puntaje_baremo"."puntaje" IS 'Puntaje parcial asignado; el puntaje total del candidato es derivado';

COMMENT ON COLUMN "puntaje_baremo"."observacion" IS 'Detalle del soporte cuantitativo';

COMMENT ON COLUMN "puntaje_baremo"."id_ejecucion_agente" IS 'Ejecución de CALCULADOR_DE_BAREMO que precargó el puntaje administrativo RSI (T10 §7.2; exclusivo de candidatura m09, nunca Comisión Clasificadora académica)';

COMMENT ON COLUMN "puntaje_baremo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "puntaje_baremo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "registro_elegible" IS 'Entidad débil/catálogo operativo mantenido por el Dpto. de Selección, Desarrollo y Clasificación (RSI-Recl. Norma 5).';

COMMENT ON COLUMN "registro_elegible"."id_registro_elegible" IS 'Identificador de asiento en el Registro de Elegibles';

COMMENT ON COLUMN "registro_elegible"."id_persona" IS 'Trabajador u oferente registrado';

COMMENT ON COLUMN "registro_elegible"."id_clase_cargo" IS 'Clase de cargo para la cual fue calificado';

COMMENT ON COLUMN "registro_elegible"."id_candidatura_origen" IS 'Proceso selectivo del cual provino el asiento (RSI-Sel. Normas 6-7)';

COMMENT ON COLUMN "registro_elegible"."tipo" IS 'ELEGIBLE_ASCENSO, ELEGIBLE_INGRESO o NO_ELEGIBLE (RSI-Recl. Norma 5; RSI-Sel. Normas 2, 6, 7)';

COMMENT ON COLUMN "registro_elegible"."fecha_registro" IS 'Fecha de incorporación al archivo';

COMMENT ON COLUMN "registro_elegible"."vigente_hasta" IS 'Fecha de caducidad de elegibilidad';

COMMENT ON COLUMN "registro_elegible"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "registro_elegible"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "punto_cuenta" IS 'Entidad débil 1:1 de candidatura (RSI-Ing. Normas 2-11 y 14). Enrutamiento exclusivo de 4 ramas: FIJO -> RECTORADO (Resolución Rectoral); SUPLENTE_EVENTUAL (0 < meses <= 3) -> RECTORADO sin Resolución (Norma 9); SUPLENTE_EVENTUAL (> 3 meses) -> CONSEJO_UNIVERSITARIO (Norma 3); CONTRATADO -> CONSEJO_UNIVERSITARIO (Normas 3 y 7).';

COMMENT ON COLUMN "punto_cuenta"."id_punto_cuenta" IS 'Identificador del formulario Punto de Cuenta de ingreso o ascenso';

COMMENT ON COLUMN "punto_cuenta"."id_candidatura" IS 'Relación 1:1 con la candidatura ganadora';

COMMENT ON COLUMN "punto_cuenta"."numero" IS 'Numeración correlativa del Punto de Cuenta (RSI-Ing. Norma 2)';

COMMENT ON COLUMN "punto_cuenta"."condicion_ingreso" IS 'FIJO, CONTRATADO o SUPLENTE_EVENTUAL (RSI-Ing. Paso 2)';

COMMENT ON COLUMN "punto_cuenta"."es_autorizacion_pago_suplencia" IS 'True exclusivamente cuando SUPLENTE_EVENTUAL <= 3 meses: la autoriza el Rector sin generar Resolución (RSI-Ing. Norma 9)';

COMMENT ON COLUMN "punto_cuenta"."duracion_suplencia_meses" IS 'Duración de suplencia/eventualidad en meses (admite fracciones < 1 mes, ej. 0.50 = 15 días); > 0 y <= 3 -> RECTORADO (Norma 9); > 3 -> CONSEJO_UNIVERSITARIO (Norma 3); nulo para FIJO/CONTRATADO';

COMMENT ON COLUMN "punto_cuenta"."organo_aprobador_esperado" IS 'RECTORADO para FIJO y SUPLENTE_EVENTUAL <= 3 meses; CONSEJO_UNIVERSITARIO para CONTRATADO y SUPLENTE_EVENTUAL > 3 meses (RSI-Ing. Normas 3, 4, 8 y 9)';

COMMENT ON COLUMN "punto_cuenta"."requiere_traspaso_presupuestario" IS 'Exige Formulario de Solicitud de Traspaso Presupuestario firmado (RSI-Ing. Norma 11 y Paso 13)';

COMMENT ON COLUMN "punto_cuenta"."requiere_planilla_prima_profesional" IS 'Exige Planilla de Evaluación Técnico y/o Profesional si es TSU o Profesional (RSI-Ing. Norma 10)';

COMMENT ON COLUMN "punto_cuenta"."imputacion_presupuestaria" IS 'Código presupuestario asentado por Formulación Presupuestaria (RSI-Ing. Paso 18)';

COMMENT ON COLUMN "punto_cuenta"."fecha_elaboracion" IS 'Debe prepararse en <= 2 días hábiles tras culminar reclutamiento (RSI-Ing. Norma 14)';

COMMENT ON COLUMN "punto_cuenta"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "punto_cuenta"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "usuario" IS 'Entidad fuerte de identidad digital humana en SIGMA; soporta autenticación local Argon2id o federación SSO/IdP con MFA y bloqueo anti-fuerza bruta.';

COMMENT ON COLUMN "usuario"."id_usuario" IS 'Identificador único de cuenta de usuario';

COMMENT ON COLUMN "usuario"."id_persona" IS 'Relación 1:1 (0..1 desde persona) con el titular humano';

COMMENT ON COLUMN "usuario"."nombre_usuario" IS 'Identificador de inicio de sesión';

COMMENT ON COLUMN "usuario"."hash_credencial" IS 'Hash criptográfico Argon2id/bcrypt de contraseña; nulo si usa delegación IdP/SSO pura; excluido de auditoria_cambio';

COMMENT ON COLUMN "usuario"."proveedor_identidad" IS 'Proveedor federado SSO/OIDC/SAML institucional cuando aplica';

COMMENT ON COLUMN "usuario"."mfa_habilitado" IS 'Segundo factor MFA/TOTP obligatorio para roles decisorios y administrativos';

COMMENT ON COLUMN "usuario"."mfa_secreto_cifrado" IS 'Secreto TOTP cifrado con KMS/AEAD en reposo; excluido de auditoria_cambio';

COMMENT ON COLUMN "usuario"."credencial_actualizada_at" IS 'Último cambio de credencial local para política de rotación';

COMMENT ON COLUMN "usuario"."credencial_expira_en" IS 'Fecha de expiración de credencial local cuando aplica';

COMMENT ON COLUMN "usuario"."estado_cuenta" IS 'Ciclo de vida explícito de la cuenta (ACTIVA, BLOQUEADA, SUSPENDIDA, REVOCADA)';

COMMENT ON COLUMN "usuario"."intentos_fallidos" IS 'Contador de intentos fallidos para mitigación de fuerza bruta';

COMMENT ON COLUMN "usuario"."bloqueado_hasta" IS 'Marca temporal de expiración de bloqueo temporal';

COMMENT ON COLUMN "usuario"."activo" IS 'Indicador sincronizado estrictamente con estado_cuenta = ''ACTIVA'' (elegible para GENERATED ALWAYS AS (estado_cuenta = ''ACTIVA'') STORED en PG15+)';

COMMENT ON COLUMN "usuario"."ultimo_acceso" IS 'Marca temporal de última autenticación exitosa';

COMMENT ON COLUMN "usuario"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "usuario"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "sesion_usuario" IS 'Entidad débil de usuario para gestión de sesiones activas y revocación inmediata de tokens JWT/refresh.';

COMMENT ON COLUMN "sesion_usuario"."id_sesion_usuario" IS 'Identificador único de sesión activa o revocada';

COMMENT ON COLUMN "sesion_usuario"."id_usuario" IS 'Titular de la sesión autenticada';

COMMENT ON COLUMN "sesion_usuario"."jti_hash" IS 'Hash SHA-256 del identificador JWT/refresh token para revocación inmediata';

COMMENT ON COLUMN "sesion_usuario"."direccion_ip" IS 'IPv4/IPv6 de emisión de la sesión';

COMMENT ON COLUMN "sesion_usuario"."user_agent" IS 'Agente cliente registrado al iniciar sesión';

COMMENT ON COLUMN "sesion_usuario"."emitida_en" IS 'Marca temporal de emisión del token';

COMMENT ON COLUMN "sesion_usuario"."expira_en" IS 'Vencimiento máximo de la sesión';

COMMENT ON COLUMN "sesion_usuario"."revocada_en" IS 'Marca temporal de cierre explícito o revocación por seguridad';

COMMENT ON COLUMN "sesion_usuario"."motivo_revocacion" IS 'Causa de revocación (logout, cambio clave, revocación de rol, incidente)';

COMMENT ON COLUMN "sesion_usuario"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "sesion_usuario"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "rol_sistema" IS 'Catálogo maestro en 3FN de roles de control de acceso.';

COMMENT ON COLUMN "rol_sistema"."id_rol_sistema" IS 'Identificador de rol RBAC';

COMMENT ON COLUMN "rol_sistema"."codigo" IS 'Códigos canónicos ROLE_* (ej. ROLE_PROFESOR_ORDINARIO, ROLE_JEFE_AREA, ROLE_JEFE_DEPARTAMENTO, ROLE_CONSEJO_ACADEMICO, ROLE_COMISION_CLASIFICADORA, ROLE_ANALISTA_PERSONAL, ROLE_ADMIN_SISTEMA)';

COMMENT ON COLUMN "rol_sistema"."nombre" IS 'Nombre descriptivo del rol';

COMMENT ON COLUMN "rol_sistema"."descripcion" IS 'Alcance funcional del rol';

COMMENT ON COLUMN "rol_sistema"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "rol_sistema"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "permiso_sistema" IS 'Catálogo maestro en 3FN de permisos atómicos del sistema.';

COMMENT ON COLUMN "permiso_sistema"."id_permiso_sistema" IS 'Identificador de privilegio atómico RBAC';

COMMENT ON COLUMN "permiso_sistema"."codigo" IS 'Clave recurso:accion (ej. solicitud_ascenso:aprobar_cad, jurado:designar)';

COMMENT ON COLUMN "permiso_sistema"."nombre" IS 'Nombre legible del permiso';

COMMENT ON COLUMN "permiso_sistema"."descripcion" IS 'Descripción de la operación protegida';

COMMENT ON COLUMN "permiso_sistema"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "permiso_sistema"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "rol_permiso" IS 'Tabla asociativa N:M en 2FN y 4FN entre rol_sistema y permiso_sistema. La modificación del catálogo (rol_sistema, permiso_sistema, rol_permiso) está separada de rbac:gestionar_usuarios_roles y reservada exclusivamente a migraciones controladas con aprobación dual (nunca editable en tiempo de ejecución por ROLE_ADMIN_SISTEMA).';

COMMENT ON COLUMN "rol_permiso"."id_rol_sistema" IS 'Rol receptor del privilegio';

COMMENT ON COLUMN "rol_permiso"."id_permiso_sistema" IS 'Permiso concedido';

COMMENT ON COLUMN "rol_permiso"."fecha_asignacion" IS 'Fecha de otorgamiento del permiso al rol';

COMMENT ON COLUMN "rol_permiso"."activo" IS 'Indica si el permiso se encuentra habilitado en el rol';

COMMENT ON COLUMN "rol_permiso"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "rol_permiso"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "usuario_rol" IS 'Tabla asociativa N:M en 2FN y 4FN entre usuario y rol_sistema con PK subrogada id_usuario_rol, historial de vigencias, data scoping organizacional exclusivo, suplencia auditada y endurecimiento SoD (H-04). En DDL PostgreSQL 15+ emitir índice único parcial: CREATE UNIQUE INDEX uq_usuario_rol_activo_ambito ON usuario_rol (id_usuario, id_rol_sistema, id_sede, id_departamento_academico, id_area_conocimiento, id_unidad_organizativa) NULLS NOT DISTINCT WHERE fecha_revocacion IS NULL. Arranque y contingencia (bootstrap): la migración inicial debe sembrar obligatoriamente >= 2 cuentas técnicas ROLE_ADMIN_SISTEMA, la instancia emisora y un acto administrativo semilla; cualquier contingencia con 1 solo admin activo exige protocolo auditado break-glass respaldado por acto CU. Trigger PG15+ fn_enforce_rbac_sod_usuario_rol exige: (1) id_usuario_asignador NOT NULL y <> id_usuario en toda operación runtime/API (NULL prohibido fuera de siembra inicial de migración); (2) incompatibilidad SoD exhaustiva entre ROLE_ADMIN_SISTEMA (cuenta técnica dedicada) y los 32 roles restantes del sistema —órganos colegiados/autoridades MVP (ROLE_CONSEJO_UNIVERSITARIO, ROLE_CONSEJO_ACADEMICO, ROLE_RECTOR, ROLE_VICERRECTOR_ACADEMICO, ROLE_CAD, ROLE_COMISION_CLASIFICADORA, ROLE_JURADO, ROLE_PRESIDENTE_JURADO), instancias disciplinarias (ROLE_INSTRUCTOR_AVERIGUACION, ROLE_CONSULTORIA_JURIDICA, ROLE_CONSEJO_APELACIONES), jefaturas y roles académicos (ROLE_JEFE_AREA, ROLE_JEFE_DEPARTAMENTO, ROLE_COORD_PROYECTO_CARRERA, ROLE_UNIDAD_PUBLICACIONES, ROLE_PROFESOR_TUTOR, ROLE_PROFESOR_ORDINARIO, ROLE_PROFESOR_CONTRATADO, ROLE_AUXILIAR_ACADEMICO), presupuesto/RRHH transversales (ROLE_FORMULACION_PRESUPUESTO, ROLE_DIRECCION_PERSONAL), los 9 roles exclusivos de Fase 2 RSI/MDC (ROLE_PERSONAL_ADMINISTRATIVO, ROLE_PERSONAL_OBRERO, ROLE_SUPERVISOR_UNIDAD, ROLE_JEFE_SELECCION_CLASIF, ROLE_ANALISTA_PERSONAL, ROLE_PLANIFICACION_EVALUACION, ROLE_VICERRECTOR_ADMINISTRATIVO, ROLE_SECRETARIO, ROLE_SECRETARIA_ACTAS) e históricos (ROLE_HONORARIO, ROLE_JUBILADO); (3) requiere_doble_aprobacion = true obligatorio en roles críticos, validando que la aprobación recaiga sobre una fila pendiente no revocada (fecha_aprobacion IS NULL AND fecha_revocacion IS NULL) con id_acto_autorizacion válido correspondiente al rol asignado; y (4) bloqueo de asignación operativa de los 9 roles exclusivos de Fase 2 mientras SIGMA_MODULE_RSI_MDC_ENABLED=false.';

COMMENT ON COLUMN "usuario_rol"."id_usuario_rol" IS 'PK subrogada que admite múltiples ámbitos simultáneos en la misma fecha y reasignaciones correctivas el mismo día';

COMMENT ON COLUMN "usuario_rol"."id_usuario" IS 'Usuario autorizado';

COMMENT ON COLUMN "usuario_rol"."id_rol_sistema" IS 'Rol asignado';

COMMENT ON COLUMN "usuario_rol"."fecha_asignacion" IS 'Inicio de vigencia del rol';

COMMENT ON COLUMN "usuario_rol"."fecha_revocacion" IS 'Fin de vigencia del rol; nulo si continúa activo';

COMMENT ON COLUMN "usuario_rol"."activo" IS 'Estado vigente: true solo si fecha_revocacion IS NULL y (no requiere doble aprobación o cuenta con fecha_aprobacion); elegible para GENERATED ALWAYS AS (...) STORED en PG15+';

COMMENT ON COLUMN "usuario_rol"."es_principal" IS 'True para rol titular; false cuando ejerce por suplencia autorizada';

COMMENT ON COLUMN "usuario_rol"."id_usuario_suplido" IS 'Usuario titular suplido exclusivamente cuando es_principal = false';

COMMENT ON COLUMN "usuario_rol"."id_usuario_asignador" IS 'Administrador técnico que registra la asignación (prohibida autoasignación); nulo exclusivamente en siembra inicial de migración';

COMMENT ON COLUMN "usuario_rol"."requiere_doble_aprobacion" IS 'True obligatorio para roles críticos/privilegiados (4-eyes): nace con activo = false hasta aprobación de segundo administrador';

COMMENT ON COLUMN "usuario_rol"."id_usuario_aprobador" IS 'Segundo administrador distinto del asignador y del titular que aprueba la asignación privilegiada (4-eyes)';

COMMENT ON COLUMN "usuario_rol"."fecha_aprobacion" IS 'Marca temporal de doble autorización que habilita activo = true en roles críticos';

COMMENT ON COLUMN "usuario_rol"."id_acto_autorizacion" IS 'Acto administrativo institucional que respalda la asignación o modificación de un rol crítico';

COMMENT ON COLUMN "usuario_rol"."id_sede" IS 'Ámbito territorial del rol para data scoping y RLS';

COMMENT ON COLUMN "usuario_rol"."id_departamento_academico" IS 'Ámbito departamental del rol (Jefe de Dpto., CAD)';

COMMENT ON COLUMN "usuario_rol"."id_area_conocimiento" IS 'Ámbito de área de conocimiento (Jefe de Área)';

COMMENT ON COLUMN "usuario_rol"."id_unidad_organizativa" IS 'Ámbito de unidad administrativa (Supervisor RSI, Dir. Personal)';

COMMENT ON COLUMN "usuario_rol"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "usuario_rol"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "agente" IS 'Catálogo maestro de agentes autónomos de SIGMA.';

COMMENT ON COLUMN "agente"."id_agente" IS 'Identificador único del agente autónomo';

COMMENT ON COLUMN "agente"."codigo" IS 'Identificador técnico del agente en el grafo multiagente';

COMMENT ON COLUMN "agente"."nombre" IS 'Nombre descriptivo del agente';

COMMENT ON COLUMN "agente"."tipo" IS 'Especialidad funcional dentro de la arquitectura multiagente SIGMA';

COMMENT ON COLUMN "agente"."modelo_llm" IS 'Identificador del modelo fundacional configurado (nulo en agentes puramente deterministas)';

COMMENT ON COLUMN "agente"."version" IS 'Versión semántica del agente o prompt';

COMMENT ON COLUMN "agente"."activo" IS 'Disponibilidad operativa';

COMMENT ON COLUMN "agente"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "agente"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "ejecucion_agente" IS 'Entidad débil/transaccional de agente vinculada limpiamente al supertipo tramite. Excluida explícitamente de particionamiento declarativo PG15+ por mantener PK simple id_ejecucion_agente referenciada por 11 FKs (10 externas + autorreferencia); gestionar crecimiento histórico mediante política de archivado.';

COMMENT ON COLUMN "ejecucion_agente"."id_ejecucion_agente" IS 'Identificador único de ejecución de tarea por un agente';

COMMENT ON COLUMN "ejecucion_agente"."id_agente" IS 'Agente ejecutor';

COMMENT ON COLUMN "ejecucion_agente"."id_tramite" IS 'FK hacia el supertipo tramite (resuelve sin polimorfismo roto ascenso, oposición e ingreso administrativo); nulo en barridos globales';

COMMENT ON COLUMN "ejecucion_agente"."id_ejecucion_padre" IS 'Relación unaria 1:N de orquestación o delegación jerárquica entre agentes';

COMMENT ON COLUMN "ejecucion_agente"."workflow_run_id" IS 'Identificador externo de corrida en el motor de orquestación durable';

COMMENT ON COLUMN "ejecucion_agente"."disparador" IS 'EVENTO, PROGRAMADO, MANUAL o DELEGACION';

COMMENT ON COLUMN "ejecucion_agente"."estado" IS 'ESCALADA_A_HUMANO detiene el flujo hasta recibir señal humana';

COMMENT ON COLUMN "ejecucion_agente"."entrada" IS 'Payload estructurado de entrada';

COMMENT ON COLUMN "ejecucion_agente"."salida" IS 'Resultado o dictamen emitido por el agente';

COMMENT ON COLUMN "ejecucion_agente"."tokens_consumidos" IS 'Consumo total de tokens LLM para telemetría de costos';

COMMENT ON COLUMN "ejecucion_agente"."latencia_ms" IS 'Duración en milisegundos';

COMMENT ON COLUMN "ejecucion_agente"."mensaje_error" IS 'Traza de fallo técnico cuando estado = FALLIDA';

COMMENT ON COLUMN "ejecucion_agente"."fecha_inicio" IS 'Inicio de la ejecución';

COMMENT ON COLUMN "ejecucion_agente"."fecha_fin" IS 'Finalización de la ejecución';

COMMENT ON COLUMN "ejecucion_agente"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "ejecucion_agente"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "mensaje_agente" IS 'Bitácora inmutable de comunicación inter-agente libre de redundancia transitiva (3FN).';

COMMENT ON COLUMN "mensaje_agente"."id_mensaje_agente" IS 'Identificador de mensaje inter-agente';

COMMENT ON COLUMN "mensaje_agente"."id_ejecucion_emisora" IS 'Ejecución emisora; el agente emisor se deriva en 3FN';

COMMENT ON COLUMN "mensaje_agente"."id_agente_receptor" IS 'Agente destinatario del protocolo multiagente';

COMMENT ON COLUMN "mensaje_agente"."id_mensaje_respondido" IS 'Relación unaria 1:N para trazabilidad del hilo conversacional';

COMMENT ON COLUMN "mensaje_agente"."performativa" IS 'Acto de habla ACL: REQUEST, INFORM, PROPOSE, ACCEPT, REJECT, FAILURE';

COMMENT ON COLUMN "mensaje_agente"."contenido" IS 'Cuerpo estructurado del mensaje inter-agente';

COMMENT ON COLUMN "mensaje_agente"."fecha_envio" IS 'Marca temporal de despacho';

COMMENT ON TABLE "coleccion_normativa" IS 'Catálogo maestro de colecciones normativas indexadas para auditoría RAG. Separa estrictamente la indexación técnica (activa = false) de la aprobación 4-eyes (id_usuario_aprobador <> id_usuario_indexador e id_acto_aprobacion del CU; en el contrato API vigente el aprobador es un segundo ROLE_ADMIN_SISTEMA con permiso rag:gestionar_colecciones — definir con la universidad si se traslada a un rol institucional no técnico [VERIFICAR CON LA UNIVERSIDAD]). Trigger PG15+ fn_enforce_coleccion_normativa_inmutable congela toda fila aprobada (OLD.fecha_aprobacion IS NOT NULL) impidiendo modificar contenido, metadatos normativos, modelo/dimensión, hash_sha256 o campos de aprobación —solo admite desactivación activa: true -> false—; cualquier cambio o reindexación exige insertar una nueva versión enlazada por id_coleccion_anterior en estado activa = false sometida a nueva aprobación 4-eyes y del CU.';

COMMENT ON COLUMN "coleccion_normativa"."id_coleccion_normativa" IS 'Identificador de colección vectorial RAG';

COMMENT ON COLUMN "coleccion_normativa"."codigo" IS 'Nombre técnico único de la colección';

COMMENT ON COLUMN "coleccion_normativa"."reglamento_fuente" IS 'Ej. RPA CU-O-11-249 (2022), ICO CU-O-04-182 (2006), RSI CU-O-04-196 (2006), MDC v0.0.1 (2026)';

COMMENT ON COLUMN "coleccion_normativa"."version_reglamento" IS 'Versión o fecha de sanción del instrumento normativo';

COMMENT ON COLUMN "coleccion_normativa"."modelo_embeddings" IS 'Modelo vectorial empleado en la indexación';

COMMENT ON COLUMN "coleccion_normativa"."dimension_vector" IS 'Dimensionalidad del espacio de embeddings';

COMMENT ON COLUMN "coleccion_normativa"."hash_sha256" IS 'Huella SHA-256 determinista del corpus normativo y parámetros de indexación para integridad e inmutabilidad post-aprobación';

COMMENT ON COLUMN "coleccion_normativa"."id_coleccion_anterior" IS 'Autorreferencia 1:N hacia la versión normativa anterior reemplazada, preservando historial completo de versiones aprobadas';

COMMENT ON COLUMN "coleccion_normativa"."fecha_indexacion" IS 'Fecha de generación del índice vectorial';

COMMENT ON COLUMN "coleccion_normativa"."id_usuario_indexador" IS 'Administrador técnico que indexó la colección; nulo solo en siembra inicial';

COMMENT ON COLUMN "coleccion_normativa"."id_usuario_aprobador" IS 'Segundo usuario distinto del indexador que aprueba la publicación normativa para RAG';

COMMENT ON COLUMN "coleccion_normativa"."id_acto_aprobacion" IS 'Acto administrativo institucional (Resolución del CU) que valida el texto normativo antes de habilitarlo';

COMMENT ON COLUMN "coleccion_normativa"."fecha_aprobacion" IS 'Marca temporal de aprobación y publicación de la colección RAG';

COMMENT ON COLUMN "coleccion_normativa"."activa" IS 'Inicia en false (pendiente de aprobación institucional); true solo tras validación 4-eyes e id_acto_aprobacion';

COMMENT ON COLUMN "coleccion_normativa"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "coleccion_normativa"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "evidencia_normativa_ejecucion" IS 'Entidad débil inmutable de ejecucion_agente. Garantiza explicabilidad jurídica verificable ante auditorías.';

COMMENT ON COLUMN "evidencia_normativa_ejecucion"."id_evidencia_normativa" IS 'Identificador de cita normativa recuperada por RAG';

COMMENT ON COLUMN "evidencia_normativa_ejecucion"."id_ejecucion_agente" IS 'Ejecución de agente fundamentada en este fragmento';

COMMENT ON COLUMN "evidencia_normativa_ejecucion"."id_coleccion_normativa" IS 'Colección normativa consultada';

COMMENT ON COLUMN "evidencia_normativa_ejecucion"."articulo_referencia" IS 'Cita exacta del artículo o norma recuperada (ej. RPA Art. 58, ICO Norma 19)';

COMMENT ON COLUMN "evidencia_normativa_ejecucion"."fragmento_normativo" IS 'Texto literal del reglamento inyectado como evidencia';

COMMENT ON COLUMN "evidencia_normativa_ejecucion"."puntaje_relevancia" IS 'Similitud semántica obtenida en la recuperación';

COMMENT ON COLUMN "evidencia_normativa_ejecucion"."fecha_consulta" IS 'Momento exacto de la consulta vectorial';

COMMENT ON TABLE "solicitud_intervencion_humana" IS 'Entidad débil de ejecucion_agente para gobernanza Human-in-the-Loop.';

COMMENT ON COLUMN "solicitud_intervencion_humana"."id_intervencion_humana" IS 'Identificador de compuerta Human-in-the-Loop';

COMMENT ON COLUMN "solicitud_intervencion_humana"."id_ejecucion_agente" IS 'Ejecución pausada en espera de decisión humana';

COMMENT ON COLUMN "solicitud_intervencion_humana"."id_usuario_responsable" IS 'Usuario o autoridad llamada a resolver la señal';

COMMENT ON COLUMN "solicitud_intervencion_humana"."id_usuario_emisor" IS 'Usuario que efectivamente emitió la respuesta';

COMMENT ON COLUMN "solicitud_intervencion_humana"."nombre_senal" IS 'Identificador de la señal esperada (ej. aval_cad, designacion_ca, sancion_cu)';

COMMENT ON COLUMN "solicitud_intervencion_humana"."estado" IS 'PENDIENTE, RESPONDIDA, EXPIRADA o CANCELADA';

COMMENT ON COLUMN "solicitud_intervencion_humana"."payload_requerido" IS 'Esquema de datos requerido al operador humano';

COMMENT ON COLUMN "solicitud_intervencion_humana"."payload_respuesta" IS 'Datos firmados por el operador al destrabar el flujo';

COMMENT ON COLUMN "solicitud_intervencion_humana"."fecha_limite" IS 'Vencimiento máximo antes de escalamiento o expiración';

COMMENT ON COLUMN "solicitud_intervencion_humana"."fecha_respuesta" IS 'Momento en que el humano respondió';

COMMENT ON COLUMN "solicitud_intervencion_humana"."observacion" IS 'Justificación humana adjunta';

COMMENT ON COLUMN "solicitud_intervencion_humana"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "solicitud_intervencion_humana"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "regla_plazo" IS 'Catálogo maestro en 3FN de plazos procedimentales vigilados por el Agente Gestor de Plazos.';

COMMENT ON COLUMN "regla_plazo"."id_regla_plazo" IS 'Identificador de regla de término o lapso reglamentario';

COMMENT ON COLUMN "regla_plazo"."codigo" IS 'Código mnemotécnico del plazo legal';

COMMENT ON COLUMN "regla_plazo"."descripcion" IS 'Descripción del hito reglamentario';

COMMENT ON COLUMN "regla_plazo"."tipo_tramite" IS 'Tipo de trámite activo al que aplica (nunca a procesos excluidos)';

COMMENT ON COLUMN "regla_plazo"."cantidad" IS 'Magnitud numérica del plazo';

COMMENT ON COLUMN "regla_plazo"."unidad" IS 'DIAS_HABILES, DIAS_CONTINUOS, SEMANAS, MESES o ANIOS';

COMMENT ON COLUMN "regla_plazo"."base_normativa" IS 'Ej. RPA Arts. 58 (30 d.h.), 61 (2 m / 1 sem), 62 (15 d.c.), 63 (30 d.c. / 1 m), 66 (3 d.h.), 67 (15 d.c. / 3 d.h.), 68 (6 m), 70 (15 d.c.), 71 (30 d.h.); RSI Recl. 10-11 (6 y 7 d.h.), Sel. 12 (8 d.h.), Ing. 14 (2 d.h.)';

COMMENT ON COLUMN "regla_plazo"."activa" IS 'Vigencia del parámetro normativo';

COMMENT ON COLUMN "regla_plazo"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "regla_plazo"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "dia_no_habil" IS 'Calendario institucional para cómputo exacto de plazos expresados en DIAS_HABILES. En DDL PostgreSQL 15+ emitir UNIQUE NULLS NOT DISTINCT (fecha, id_sede) para impedir feriados nacionales duplicados con id_sede IS NULL.';

COMMENT ON COLUMN "dia_no_habil"."id_dia_no_habil" IS 'Identificador único del día inhábil (permite asuetos locales simultáneos en distintas sedes)';

COMMENT ON COLUMN "dia_no_habil"."fecha" IS 'Fecha calendario inhábil';

COMMENT ON COLUMN "dia_no_habil"."id_sede" IS 'Nulo si aplica a toda la UNEG; poblado en asuetos locales de una sede';

COMMENT ON COLUMN "dia_no_habil"."tipo" IS 'Feriado nacional, asueto universitario, receso académico o suspensión';

COMMENT ON COLUMN "dia_no_habil"."descripcion" IS 'Motivo oficial del día no laborable';

COMMENT ON COLUMN "dia_no_habil"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "dia_no_habil"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "plazo_tramite" IS 'Tabla asociativa N:M tramite <-> regla_plazo supervisada por el Vicerrectorado Académico (RPA Art. 64) y el Agente Gestor de Plazos.';

COMMENT ON COLUMN "plazo_tramite"."id_plazo_tramite" IS 'Identificador de instancia de plazo en curso sobre un trámite';

COMMENT ON COLUMN "plazo_tramite"."id_tramite" IS 'Trámite monitoreado';

COMMENT ON COLUMN "plazo_tramite"."id_regla_plazo" IS 'Regla normativa aplicada';

COMMENT ON COLUMN "plazo_tramite"."fecha_inicio_computo" IS 'Día de inicio del lapso';

COMMENT ON COLUMN "plazo_tramite"."fecha_vencimiento" IS 'EXCEPCIÓN DE DERIVADO POR AUDITORÍA: persiste la fecha oficial notificada al interesado';

COMMENT ON COLUMN "plazo_tramite"."fecha_cumplimiento" IS 'Fecha real en que se satisfizo la obligación';

COMMENT ON COLUMN "plazo_tramite"."estado" IS 'EN_CURSO, CUMPLIDO, VENCIDO o SUSPENDIDO';

COMMENT ON COLUMN "plazo_tramite"."fecha_suspension" IS 'Fecha de suspensión del cómputo legal (RPA Arts. 58, 61, 63, 68, 71)';

COMMENT ON COLUMN "plazo_tramite"."dias_suspendidos_acumulados" IS 'Días acumulados de suspensión o prórroga';

COMMENT ON COLUMN "plazo_tramite"."motivo_suspension_prorroga" IS 'Justificación normativa de suspensión o prórroga';

COMMENT ON COLUMN "plazo_tramite"."id_acto_prorroga" IS 'Acto administrativo que autoriza la suspensión o prórroga';

COMMENT ON COLUMN "plazo_tramite"."id_ejecucion_agente" IS 'Ejecución de GESTOR_DE_PLAZOS que registró o recalculó el plazo (T10 §7.2)';

COMMENT ON COLUMN "plazo_tramite"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "plazo_tramite"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "notificacion" IS 'Entidad débil de persona particionada mensualmente por fecha_envio en PG15+ (PK compuesta compatible). Los procesos excluidos y parcialmente excluidos NO generan alertas ni flujos de aprobación en SIGMA.';

COMMENT ON COLUMN "notificacion"."id_notificacion" IS 'Identificador de notificación o alerta despachada (PK compuesta con fecha_envio para partición mensual PG15+)';

COMMENT ON COLUMN "notificacion"."id_persona_destinatario" IS 'Persona notificada';

COMMENT ON COLUMN "notificacion"."id_tramite" IS 'Poblado solo cuando no proviene de un id_plazo_tramite específico (evita transitividad 3FN)';

COMMENT ON COLUMN "notificacion"."id_plazo_tramite" IS 'Plazo que originó la alerta; el trámite se obtiene vía plazo_tramite (3FN)';

COMMENT ON COLUMN "notificacion"."id_ejecucion_agente" IS 'Ejecución del Agente Notificador emisora';

COMMENT ON COLUMN "notificacion"."tipo" IS 'Evento institucional comunicado';

COMMENT ON COLUMN "notificacion"."canal" IS 'Sistema, correo, comunicación escrita personal o 3 carteles en 15 d.h. (RPA Art. 192 y PU)';

COMMENT ON COLUMN "notificacion"."asunto" IS 'Encabezado de la notificación';

COMMENT ON COLUMN "notificacion"."cuerpo" IS 'Contenido íntegro enviado';

COMMENT ON COLUMN "notificacion"."fecha_envio" IS 'Fecha y hora de despacho y clave de partición mensual PG15+';

COMMENT ON COLUMN "notificacion"."fecha_lectura_o_entrega" IS 'Confirmación de lectura o firma de boleta/acuse (RPA Art. 192.2)';

COMMENT ON COLUMN "notificacion"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "notificacion"."updated_at" IS 'Marca temporal de última actualización';

COMMENT ON TABLE "auditoria_cambio" IS 'Bitácora general append-only con hash encadenado SHA-256 particionada mensualmente por fecha_operacion en PG15+ (PK compuesta compatible; evita bloqueo global); excluye hash_credencial y mfa_secreto_cifrado de OLD/NEW y soporta ACCESO_DENEGADO desde middleware.';

COMMENT ON COLUMN "auditoria_cambio"."id_auditoria_cambio" IS 'Identificador inmutable de registro de auditoría (PK compuesta con fecha_operacion para partición mensual PG15+)';

COMMENT ON COLUMN "auditoria_cambio"."tipo_actor" IS 'Distingue mutación o intento de acceso por HUMANO, AGENTE o SISTEMA';

COMMENT ON COLUMN "auditoria_cambio"."id_usuario" IS 'Usuario responsable si tipo_actor = HUMANO';

COMMENT ON COLUMN "auditoria_cambio"."id_ejecucion_agente" IS 'Ejecución responsable si tipo_actor = AGENTE';

COMMENT ON COLUMN "auditoria_cambio"."nombre_tabla" IS 'Identificador de tabla PostgreSQL afectada o recurso RBAC en ACCESO_DENEGADO';

COMMENT ON COLUMN "auditoria_cambio"."id_registro" IS 'Clave primaria serializada de la fila afectada o identificador de recurso';

COMMENT ON COLUMN "auditoria_cambio"."operacion" IS 'INSERT, UPDATE, DELETE o ACCESO_DENEGADO (HTTP 403 desde middleware)';

COMMENT ON COLUMN "auditoria_cambio"."datos_anteriores" IS 'Estado previo de la tupla (OLD); excluye usuario.hash_credencial y usuario.mfa_secreto_cifrado';

COMMENT ON COLUMN "auditoria_cambio"."datos_nuevos" IS 'Estado posterior de la tupla (NEW); excluye usuario.hash_credencial y usuario.mfa_secreto_cifrado';

COMMENT ON COLUMN "auditoria_cambio"."direccion_ip" IS 'Dirección IPv4/IPv6 de origen';

COMMENT ON COLUMN "auditoria_cambio"."prev_hash" IS 'Hash SHA-256 del registro precedente dentro de la partición temporal';

COMMENT ON COLUMN "auditoria_cambio"."row_hash" IS 'Hash SHA-256 encadenado de integridad append-only';

COMMENT ON COLUMN "auditoria_cambio"."fecha_operacion" IS 'Marca temporal exacta del evento de auditoría y clave de partición mensual PG15+';

COMMENT ON TABLE "transicion_estado_permitida" IS 'Catálogo maestro en 3FN de aristas válidas de las máquinas de estados de SIGMA (sembrado desde sigma-epicas.md para ASC, CONV, INSC y Fase 2 RSI). Consumido por triggers de transición de estado (incluido fn_validate_transicion_solicitud_ascenso).';

COMMENT ON COLUMN "transicion_estado_permitida"."id_transicion_estado" IS 'Identificador de arista válida de máquina de estados';

COMMENT ON COLUMN "transicion_estado_permitida"."tipo_tramite" IS 'Subtipo de trámite al que aplica la máquina de estados (ASC, CONV, INSC o RSI)';

COMMENT ON COLUMN "transicion_estado_permitida"."estado_origen" IS 'Estado previo permitido en la máquina de estados';

COMMENT ON COLUMN "transicion_estado_permitida"."estado_destino" IS 'Estado destino permitido';

COMMENT ON COLUMN "transicion_estado_permitida"."requiere_intervencion_humana" IS 'True si la transición exige compuerta HITL o acto colegiado';

COMMENT ON COLUMN "transicion_estado_permitida"."base_normativa" IS 'Sustento normativo RPA/RCO/ICO/RSI o [VERIFICAR CON LA UNIVERSIDAD]';

COMMENT ON COLUMN "transicion_estado_permitida"."activa" IS 'Habilitación operativa de la transición';

COMMENT ON COLUMN "transicion_estado_permitida"."created_at" IS 'Marca temporal de creación';

COMMENT ON COLUMN "transicion_estado_permitida"."updated_at" IS 'Marca temporal de última actualización';

COMMIT;
