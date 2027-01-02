"""Reproduce la proyección inicial de roles sin crear identidades ni asignaciones."""

from pathlib import Path

from verification.validators.rule_matrix_index import load_yaml_strict

CANON = Path(__file__).resolve().parents[2] / "canonical"
DESTINO = CANON / "migrations/0019_catalogos_autorizacion.sql"


def filas(registros):
    def literal(valor):
        if isinstance(valor, bool):
            return str(valor).lower()
        return "'" + valor.replace("'", "''") + "'"

    return ",\n".join("  (" + ",".join(map(literal, fila)) + ")" for fila in registros)


def proyectar(modelo):
    roles = {r["id"]: r for r in modelo["roles"]}
    permisos = {p["id"]: p for p in modelo["permissions"]}
    activos = {
        clave
        for clave, r in {**roles, **permisos}.items()
        if r["phase"] == "sprint0" and r["status"] == "active"
    }
    claves = [(g["role"], g["permission"]) for g in modelo["grants"]]
    if len(claves) != len(set(claves)) or any(
        r not in roles or p not in permisos for r, p in claves
    ):
        raise ValueError("Concesiones duplicadas o sin catálogo")
    nombres = [(r, r.removeprefix("ROLE_").replace("_", " ").capitalize()) for r in roles]
    alcance = [(r, p, r in activos and p in activos) for r, p in claves]
    cabecera = (
        "-- sigma-migration: id=0019_catalogos_autorizacion | class=TRANSACTIONAL | "
        "backward_compatible=true | loss_risk=LOW | "
        "recovery=canonical/migrations/0019_catalogos_autorizacion.sql"
    )
    return f"""{cabecera}
-- Proyección de canonical/rbac.yaml con python -m verification.validators.semillas
BEGIN;
SET LOCAL lock_timeout = '5s';

INSERT INTO sigma_sec.rol_sistema (codigo, nombre) VALUES
{filas(nombres)}
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO sigma_sec.permiso_sistema (codigo, nombre) VALUES
{filas((k, v["name"]) for k, v in permisos.items())}
ON CONFLICT (codigo) DO NOTHING;

-- Una reinstalación conserva las revocaciones y nunca activa una concesión diferida.
WITH acceso(rol, permiso, activo) AS (VALUES
{filas(alcance)}
)
INSERT INTO sigma_sec.rol_permiso (id_rol_sistema, id_permiso_sistema, activo)
SELECT r.id_rol_sistema, p.id_permiso_sistema, a.activo
FROM acceso a JOIN sigma_sec.rol_sistema r ON r.codigo=a.rol
JOIN sigma_sec.permiso_sistema p ON p.codigo=a.permiso
ON CONFLICT (id_rol_sistema, id_permiso_sistema) DO UPDATE SET activo=false
WHERE NOT excluded.activo AND rol_permiso.activo;
COMMIT;
"""


if __name__ == "__main__":
    DESTINO.write_text(
        proyectar(load_yaml_strict(CANON / "rbac.yaml")), encoding="utf8", newline="\n"
    )
