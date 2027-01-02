-- Usar en una base de pruebas vacía con las migraciones vigentes.
-- El usuario de pruebas debe poder insertar datos sintéticos en sigma_core.
BEGIN;
SET LOCAL search_path = sigma_core, public;
DO $prueba$
DECLARE
  caso record;
  cat uuid;
  instancia_prueba uuid;
  acta uuid;
  aspirante uuid;
  jurado_persona uuid;
  expediente uuid;
  trabajo uuid;
  panel uuid;
  alta boolean;
  fallos integer := 0;
BEGIN
  IF EXISTS (SELECT 1 FROM persona) THEN
    RAISE EXCEPTION 'Se necesita una base de pruebas vacía';
  END IF;
  SELECT id_categoria_escalafon INTO STRICT cat FROM categoria_escalafon WHERE codigo='ASISTENTE';
  INSERT INTO instancia(codigo,nombre,tipo) VALUES ('PRUEBA','Prueba','CONSEJO_ACADEMICO')
    RETURNING id_instancia INTO instancia_prueba;
  INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    VALUES (instancia_prueba,'ACTA','PRUEBA',current_date,'Prueba')
    RETURNING id_acto_administrativo INTO acta;
  INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
    VALUES ('V','CASO0','PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO aspirante;
  FOR caso IN
    SELECT row_number() OVER () AS n, r.*, i.*, d.invertido
    FROM (VALUES ('ASCENSO_RPA','SOLICITUD_ASCENSO'),('OPOSICION_RCO','INSCRIPCION_CONCURSO'))
      AS r(regimen, tipo)
    CROSS JOIN (VALUES (NULL::text),('AMISTAD_MANIFIESTA'),('ENEMISTAD_MANIFIESTA')) AS i(causal)
    CROSS JOIN (VALUES (false),(true)) AS d(invertido)
    WHERE NOT d.invertido OR i.causal IS NOT NULL
  LOOP
    INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES ('V','CASO'||caso.n,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO jurado_persona;
    INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
      VALUES (aspirante,'J'||caso.n,caso.tipo::tipo_tramite) RETURNING id_tramite INTO expediente;
    INSERT INTO trabajo_merito(id_tramite,titulo,resumen,modalidad,fecha_consignacion,uri_documento,hash_sha256)
      VALUES (expediente,'Prueba','Prueba','TRABAJO_ORIGINAL',current_date,'urn:prueba:'||caso.n,lpad(caso.n::text,64,'0'))
      RETURNING id_trabajo_merito INTO trabajo;
    INSERT INTO jurado(id_trabajo_merito,id_acto_designacion,regimen)
      VALUES (trabajo,acta,caso.regimen::regimen_jurado) RETURNING id_jurado INTO panel;
    IF caso.causal IS NOT NULL THEN
      INSERT INTO impedimento_persona(id_persona_aspirante,id_persona_relacionada,causal,fecha_declaracion)
        VALUES (CASE WHEN caso.invertido THEN jurado_persona ELSE aspirante END,
                CASE WHEN caso.invertido THEN aspirante ELSE jurado_persona END,
                caso.causal::causal_impedimento,current_date);
    END IF;
    alta := true;
    BEGIN
      INSERT INTO miembro_jurado(id_jurado,id_persona,id_categoria_escalafon,tipo,origen_designacion,es_presidente)
        VALUES (panel,jurado_persona,cat,'PRINCIPAL','CA_DESDE_PROPUESTA_CAD',false);
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
      IF SQLERRM NOT LIKE '%impedimento declarado%' THEN RAISE; END IF;
      alta := false;
    END;
    RAISE NOTICE '% / % / orden inverso % / alta %', caso.regimen,
      COALESCE(caso.causal,'SIN_IMPEDIMENTO'),caso.invertido,alta;
    IF alta IS DISTINCT FROM (caso.causal IS NULL OR
        (caso.regimen='ASCENSO_RPA' AND caso.causal='AMISTAD_MANIFIESTA')) THEN
      fallos := fallos + 1;
    END IF;
  END LOOP;
  IF fallos<>0 THEN RAISE EXCEPTION 'Discrepancias de régimen en % casos',fallos; END IF;
END;
$prueba$;
ROLLBACK;
