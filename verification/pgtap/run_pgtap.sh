#!/usr/bin/env bash
set -euo pipefail

PGHOST="${PGHOST:-127.0.0.1}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:-postgres}"
PGDATABASE="${PGDATABASE:-sigma_test}"
export PGHOST PGPORT PGUSER PGDATABASE

echo "[1/4] Instalando extensiÃ³n pgTAP y aplicando migraciones canÃ³nicas..."
psql -v ON_ERROR_STOP=1 -c "CREATE EXTENSION IF NOT EXISTS pgtap;"
for f in canonical/migrations/*.sql; do
  echo "  -> $f"
  psql -v ON_ERROR_STOP=1 -f "$f" >/dev/null
done

echo "[2/4] Ejecutando suite pgTAP base (debe pasar 100 %)..."
pg_prove --host "$PGHOST" --port "$PGPORT" --username "$PGUSER" --dbname "$PGDATABASE" \
  verification/pgtap/01_roles_and_schemas.sql \
  verification/pgtap/02_rls_and_exploits.sql \
  verification/pgtap/03_hard_parameters_seeds.sql \
  verification/pgtap/04_triggers_and_pg15_constraints.sql

echo "[3/4] Verificando InitPlan real en EXPLAIN y backfill real de sigma_migrator..."
EXPLAIN_OUT=$(psql -At -v ON_ERROR_STOP=1 -c "
  BEGIN;
  SET LOCAL ROLE sigma_app;
  SELECT set_config('app.sesion_jti_hash', repeat('a', 64), true);
  EXPLAIN (COSTS OFF) SELECT * FROM sigma_core.tramite;
  ROLLBACK;
")
echo "$EXPLAIN_OUT" | grep -q "InitPlan" || {
  echo "[ERROR] EXPLAIN sobre sigma_core.tramite no muestra InitPlan:" >&2
  echo "$EXPLAIN_OUT" >&2
  exit 1
}
echo "  -> InitPlan verificado en EXPLAIN"

psql -v ON_ERROR_STOP=1 -c "ALTER ROLE sigma_migrator WITH PASSWORD 'sigma_migrator_ci';" >/dev/null
PGPASSWORD="sigma_migrator_ci" psql -v ON_ERROR_STOP=1 -U sigma_migrator -d "$PGDATABASE" -c "
  BEGIN;
  SET LOCAL sigma.migration_mode = 'on';
  SELECT count(*) FROM sigma_core.tramite;
  ROLLBACK;
" >/dev/null
echo "  -> Backfill directo como SESSION_USER = sigma_migrator verificado"

echo "[4/4] Ejecutando catÃ¡logo finito de mutaciones de seguridad (100 % debe fallar pgTAP)..."
SURVIVORS=0
TOTAL=0
for mut in verification/pgtap/security_mutations/*.sql; do
  TOTAL=$((TOTAL + 1))
  MUT_DB="sigma_mut_${TOTAL}"
  psql -v ON_ERROR_STOP=1 -d postgres -c "DROP DATABASE IF EXISTS ${MUT_DB};" >/dev/null
  psql -v ON_ERROR_STOP=1 -d postgres -c "CREATE DATABASE ${MUT_DB} TEMPLATE ${PGDATABASE};" >/dev/null
  psql -v ON_ERROR_STOP=1 -d "${MUT_DB}" -f "$mut" >/dev/null
  if pg_prove --host "$PGHOST" --port "$PGPORT" --username "$PGUSER" --dbname "${MUT_DB}" \
       verification/pgtap/01_roles_and_schemas.sql \
       verification/pgtap/02_rls_and_exploits.sql >/dev/null 2>&1; then
    echo "  [SURVIVOR] MutaciÃ³n NO detectada: $mut" >&2
    SURVIVORS=$((SURVIVORS + 1))
  else
    echo "  [KILLED] MutaciÃ³n detectada correctamente: $mut"
  fi
  psql -v ON_ERROR_STOP=1 -d postgres -c "DROP DATABASE IF EXISTS ${MUT_DB};" >/dev/null
done

if [ "$SURVIVORS" -ne 0 ]; then
  echo "[ERROR] ${SURVIVORS}/${TOTAL} mutaciones sobrevivieron a pgTAP." >&2
  exit 1
fi
echo "[OK] pgTAP 100 % en verde y ${TOTAL}/${TOTAL} mutaciones de seguridad detectadas."
