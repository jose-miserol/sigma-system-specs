UPDATE sigma_sec.rol_sistema SET nombre='Rótulo local',descripcion='Descripción existente'
 WHERE codigo='ROLE_ADMIN_SISTEMA';
UPDATE sigma_sec.permiso_sistema SET descripcion='Alcance local'
 WHERE codigo='desempeno:conocer_ponderar';
CREATE TEMP TABLE concesiones_anteriores AS TABLE sigma_sec.rol_permiso;
