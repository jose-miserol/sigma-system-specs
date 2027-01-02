-- Instalación limpia en una base efímera. Las pruebas no habilitan la fase reservada.
BEGIN;
DO $$
BEGIN
  IF (SELECT count(*) FROM sigma_sec.rol_sistema)<>33
      OR (SELECT count(*) FROM sigma_sec.permiso_sistema)<>194
      OR (SELECT count(*) FROM sigma_sec.rol_permiso)<>237
      OR (SELECT count(*) FROM sigma_sec.rol_permiso WHERE activo)<>179
      OR EXISTS (SELECT FROM sigma_sec.rol_permiso rp JOIN sigma_sec.rol_sistema r USING(id_rol_sistema)
                 JOIN sigma_sec.permiso_sistema p USING(id_permiso_sistema)
                 WHERE activo AND (p.codigo LIKE 'rsi:%' OR r.codigo='ROLE_PERSONAL_ADMINISTRATIVO')) THEN
    RAISE EXCEPTION 'Catálogo de acceso incompleto o con permisos de fase reservada';
  END IF;
  IF (SELECT count(*) FROM sigma_core.categoria_escalafon)<>5
      OR (SELECT count(*) FROM sigma_core.dedicacion WHERE codigo IN ('DE','TC'))<>2
      OR NOT EXISTS (SELECT FROM sigma_core.instancia WHERE tipo='CONSEJO_UNIVERSITARIO')
      OR EXISTS (SELECT FROM sigma_sec.usuario) THEN
    RAISE EXCEPTION 'Faltan catálogos básicos o hay identidades sembradas';
  END IF;
  IF (SELECT count(*) FROM pg_trigger WHERE tgrelid='sigma_core.solicitud_ascenso'::regclass
      AND tgname IN ('exigir_arista','trg_validate_transicion_solicitud_ascenso')
      AND tgenabled IN ('O','A'))<>1 THEN RAISE EXCEPTION 'Validaciones de transición solapadas'; END IF;
END;
$$;

-- Diferir las referencias externas a las dos unidades bajo prueba hasta la reversión.
SET CONSTRAINTS ALL DEFERRED;
DO $$
DECLARE plaza uuid:=gen_random_uuid(); factor uuid; postulacion uuid:=gen_random_uuid();
BEGIN
  INSERT INTO sigma_fase2.asignacion_cargo(id_persona,id_plaza_rac,tipo_movimiento,fecha_inicio)
    VALUES(gen_random_uuid(),plaza,'INGRESO',current_date);
  BEGIN
    INSERT INTO sigma_fase2.asignacion_cargo(id_persona,id_plaza_rac,tipo_movimiento,fecha_inicio)
      VALUES(gen_random_uuid(),plaza,'INGRESO',current_date);
    RAISE EXCEPTION 'Dos ocupantes activos';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;
  UPDATE sigma_fase2.asignacion_cargo SET fecha_fin=current_date WHERE id_plaza_rac=plaza;
  INSERT INTO sigma_fase2.asignacion_cargo(id_persona,id_plaza_rac,tipo_movimiento,fecha_inicio)
    VALUES(gen_random_uuid(),plaza,'INGRESO',current_date);
  INSERT INTO sigma_fase2.factor_baremo(codigo,nombre,puntaje_maximo)
    VALUES('ENSAYO','Prueba',3) RETURNING id_factor_baremo INTO factor;
  INSERT INTO sigma_fase2.puntaje_baremo(id_candidatura,id_factor_baremo,puntaje)
    VALUES(postulacion,factor,3);
  BEGIN
    UPDATE sigma_fase2.puntaje_baremo SET puntaje=3.01 WHERE id_factor_baremo=factor;
    RAISE EXCEPTION 'Puntaje superior al máximo';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  BEGIN
    UPDATE sigma_fase2.factor_baremo SET puntaje_maximo=2 WHERE id_factor_baremo=factor;
    RAISE EXCEPTION 'Máximo inferior al puntaje existente';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END;
$$;
ROLLBACK;
