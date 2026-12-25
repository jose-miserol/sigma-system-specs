## Resumen
Describe en 2–3 líneas **qué cambia y por qué**.
- Issue / Spec relacionada: `#` o `openspec/changes/<nombre>`

## Tipo de cambio
- [ ] `feat` (nueva funcionalidad)
- [ ] `fix` (corrección de defecto)
- [ ] `refactor` / `perf` / `docs` / `test` / `build` / `chore` / `ci` / `revert`
- [ ] `BREAKING CHANGE` (cambio rupturista documentado)

## Checklist obligatoria (verificación humana)
- [ ] `make verify` ejecutado y en verde (incluye `policy-check`, `spec-check`, contratos, lint, tipos y tests).
- [ ] Pruebas añadidas/actualizadas (incluyendo casos borde y casos negativos de autorización si aplica).
- [ ] Tamaño del PR acotado (<= 400 líneas netas) o justificado por cambio mecánico/generado.
- [ ] Sin secretos, tokens, datos reales de producción (PII) ni archivos de proveedor IA duplicados.
- [ ] He revisado y comprendo personalmente cada línea del diff (incluyendo código asistido por IA).

## Revisión reforzada (Human-in-the-Loop)
Marca si este PR toca alguna de estas superficies (requiere revisión de CODEOWNERS):
- [ ] Autenticación, autorización, pagos o datos personales (PII)
- [ ] Migración de base de datos (confirmar compatibilidad hacia atrás / rollback)
- [ ] CI/CD, dependencias críticas, `SECURITY.md`, `AGENTS.md`, `.gitleaks.*`, skills o MCP
- [ ] Requiere actualizar `docs/architecture.md`, `docs/threat-model.md` o crear un ADR
- [ ] No aplica (cambio acotado sin superficies críticas)

## Asistencia IA (trazabilidad)
- Herramienta / agente: `N/A` (o ej. Codex, Claude Code, Gemini CLI, Cursor)
- Modelo utilizado: `N/A`
