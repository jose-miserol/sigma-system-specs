DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM sigma_sec.rol_sistema WHERE codigo='ROLE_ADMIN_SISTEMA'
      AND nombre='Rótulo local' AND descripcion='Descripción existente')
    OR NOT EXISTS (SELECT FROM sigma_sec.permiso_sistema
      WHERE codigo='desempeno:conocer_ponderar' AND descripcion='Alcance local')
    OR EXISTS (TABLE concesiones_anteriores EXCEPT ALL TABLE sigma_sec.rol_permiso)
    OR EXISTS (TABLE sigma_sec.rol_permiso EXCEPT ALL TABLE concesiones_anteriores) THEN
    RAISE EXCEPTION 'La actualización cambió una concesión o un rótulo local';
  END IF;
END;
$$;
