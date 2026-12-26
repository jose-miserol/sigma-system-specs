# Regularización de la línea base heredada (`baseline/v0`)

## Fuente canónica congelada

Este directorio congela los cuatro insumos únicos heredados de la entrega `entrega-final-sigma (D09 / T11 / B3_v4 / UX-API v4)`, procedentes del inventario forense `manifest_sha256.json` (`schema_version: "1.1"`, `generated_at_utc: "2026-12-23T11:05:00Z"`). El repositorio privado `jose-miserol/uneg-ia-sigma-docs` (último empuje `2026-07-07`) queda clasificado como antecedente histórico no canónico porque no contiene la entrega `D09 / T11 / B3_v4 / UX-API v4`.

Los cinco documentos PDF del corpus normativo UNEG ya residen congelados en `docs/normativa/pdfs/` con Git LFS y `docs/normativa/SHA256SUMS.txt`, por lo que no se duplican en `docs/normativa/baseline/`. Tampoco se importan archivos auxiliares ni borradores (`README.md`, `manifest_sha256.json`, `notas.md`, `plan-datamodel*.md`, `Plan.md` ni `referencias/`).

## Archivos congelados en `docs/normativa/baseline/`

| Archivo | Bytes | Líneas (LF) | SHA-256 |
| :--- | :---: | :---: | :--- |
| `sigma-datamodel.dbml` | `266.929` | `3.511` | `f0fd603b2449e83c0c44d1423c86696847cc2da3ce973f2dd933d38cd1b06eb5` |
| `sigma-epicas.md` | `198.810` | `1.231` | `944b8c73b39eef2f79f4194a6fc401bb6475f2c0a7744392321d3d43bdafec82` |
| `sigma-roles-y-permisos.md` | `155.979` | `1.199` | `91c34be817018c4e30a04068604cc4fe2d95cfec021e932e12a0e65711c894d7` |
| `sigma-ux-api.md` | `162.307` | `803` | `fe8e219260e461b0fcbe6afdc3b4df11786d29e7c8929ce613c104493d36f675` |

## Regularización del alias `sigma-datamodel.md`

- **Estado:** `NO_INCLUIDO_DUPLICADO`
- **Evidencia forense:** en la carpeta de entrega original, `sigma-datamodel.md` midió exactamente `266.929` bytes (`3.511` líneas, UTF-8 LF) y produjo exactamente el mismo resumen SHA-256 que `sigma-datamodel.dbml`: `f0fd603b2449e83c0c44d1423c86696847cc2da3ce973f2dd933d38cd1b06eb5`.
- **Regla aplicada:** `manifest_sha256.json` registra únicamente `sigma-datamodel.dbml`, cuya extensión coincide con el contenido DBML. Para evitar duplicar `3.511` líneas ni crear dos fuentes aparentes, solo se congela `sigma-datamodel.dbml`. Toda referencia histórica a `sigma-datamodel.md` se interpreta como alias de `sigma-datamodel.dbml`, y toda referencia nueva debe apuntar a `.dbml`.

## Inventario de `sigma-diagramas/` (`PENDING_SOURCE_VERIFICATION`)

La carpeta `sigma-diagramas/` queda excluida de `baseline/v0` en este congelamiento inicial con estado `PENDING_SOURCE_VERIFICATION`, porque mezcla salidas HTML generadas, imágenes PNG, SVG y un archivo comprimido ZIP sin clasificación normativa previa en OpenSpec:

- Total local inventariado: `344` archivos (`51.086.375` bytes).
- Distribución por carpeta: `D1/` (`117`), `D2/` (`194`), `D2.zip` (`1`), `UNEG - Diagramas de Flujo del Concurso de Oposición (RCO)/` (`16`) y `UNEG - Diagramas de Flujo del Proceso de Ascenso (RPA)/` (`16`).
- Distribución por extensión: `.html` (`140`), `.png` (`137`), `.svg` (`64`), `.zip` (`1`), `.md` (`1`) y sin extensión (`1`).

## Límite probatorio: integridad frente a autenticidad

Los resúmenes registrados en `docs/normativa/baseline/SHA256SUMS.txt` acreditan exclusivamente la **integridad criptográfica** de los bytes congelados respecto a los archivos de partida entregados. Este congelamiento **no** reinterpreta el contenido, **no** implica certificación semántica de los documentos heredados y **no** sustituye la verificación de autenticidad institucional ni normativa exigida en las Fases 1 a 6.
