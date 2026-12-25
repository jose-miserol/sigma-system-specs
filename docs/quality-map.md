# Mapa de Calidad por Dominio Frontend, Web Vitals y Métricas DORA

> Tabla viva para guiar priorización técnica de humanos y agentes. Para evitar conflictos de merge en Git, se actualiza **por hito/sprint o mensualmente** (no en cada PR individual).

## Criterios cuantitativos por grado
| Grado | Cobertura de rutas críticas | Pruebas inestables (*flaky*) | Deuda / hallazgos Altos abiertos | Documentación y contratos |
| :---: | :--- | :--- | :--- | :--- |
| **A (Estable)** | >= 80% + negativos `401`/`403` + 0 axe critical/serious | < 1% | 0 hallazgos Críticos/Altos | Contratos API y arquitectura al día |
| **B (En mejora)** | 60%–79% en rutas core | 1%–3% | Brechas acotadas con ticket | Actualizada en último trimestre |
| **C (Priorizar)** | < 60% o sin tests negativos/a11y | > 3% | Deuda que frena cambios seguros | Desactualizada o sin dueño |

## Estado por dominio / capa frontend
| Dominio / capa | Grado | Cobertura / señal actual | Deuda técnica / acción prioritaria | Dueño | Última revisión |
| :--- | :---: | :--- | :--- | :--- | :---: |
| `shared/ui` (design system) | B | Definir % (`bun test`) | Cubrir estados accesibles de componentes base | `@jose-miserol` | `2026-12` |
| `features / flujos core` | B | Definir % + 3–5 E2E | Añadir pruebas negativas de AuthZ (`401`/`403`) *secretless* | `@jose-miserol` | `2026-12` |
| `api-contracts / bff` | B | Validación Zod frontera | Activar `make contracts` con OpenAPI si el backend lo publica | `@jose-miserol` | `2026-12` |
| `a11y / web-vitals` | B | Biome `a11y` + `@axe-core/playwright` | Medir RUM (`LCP <= 2.5s`, `INP <= 200ms`, `CLS <= 0.1`) y revisar `make analyze` | `@jose-miserol` | `2026-12` |
| `ci / release / supply-chain` | B | `verify` + `audit` + `e2e` + Gitleaks SHA-256 + SBOM `>0` (ruleset minimal sin CodeQL) | Configurar GitHub App (`release-please`) cuando corresponda y mantener `STRICT_STACK=1` activo | `@jose-miserol` | `2026-12` |

## Indicadores DORA de referencia (revisión mensual)
| Métrica DORA | Valor actual | Objetivo del equipo |
| :--- | :--- | :--- |
| Frecuencia de despliegue | Definir | Diario / varias veces por semana |
| Tiempo de entrega de cambios (*Lead Time*) | Definir | < 1 día |
| Tasa de fallos por cambio (*Change Failure Rate*) | Definir | < 10% |
| Tiempo de recuperación ante despliegues fallidos | Definir | < 1 hora |
| Tasa de retrabajo por despliegue | Definir | < 10% |
