# Arquitectura del Sistema (Next.js 16 + Bun y fuentes canónicas)

> Documento vivo de contexto técnico para humanos y agentes. Actualízalo cuando cambien rutas críticas, integraciones con APIs externas, modo de despliegue (Modo A runtime vs Modo B static) o cabeceras de seguridad.

## 1. Propósito y límites del sistema
La capa de aplicación `src/` es frontend-only: presenta SIGMA y consume APIs externas. El repositorio también conserva fuentes canónicas independientes en `canonical/` para el modelo de datos, RBAC, flujos y contratos del sistema objetivo.
- **Dentro de alcance:** interfaz web en Next.js 16 App Router + Bun, validación en frontera con Zod, consumo tipado de APIs externas (y Thin BFF estrictamente opcional en Modo A), más especificaciones canónicas versionadas en `canonical/`.
- **Límite de la capa web:** no alojar bases de datos, SQL, ORM, migraciones, pipelines de ingesta/RAG, colas persistentes ni workers de fondo dentro de `src/`. Las migraciones PostgreSQL del sistema objetivo pertenecen exclusivamente a `canonical/migrations/` y no son infraestructura ejecutada por la aplicación Next.js.

## 2. Diagrama de contexto (Mermaid)
```mermaid
flowchart LR
  User[Navegador / Usuario] -->|HTTPS + CSP| Web[Next.js 16 App Router / CDN]
  Web -->|HTTPS + Zod + Timeout| ExtAPI[API Backend / RAG Externo]
  Web -->|OIDC / Cookies HttpOnly| IdP[Proveedor de Identidad]
  Web -.->|OTLP / RUM| Obs[Observabilidad / OpenTelemetry]
```

## 3. Capas y módulos principales (SOLID + Ley de Demeter)
| Capa / módulo | Responsabilidad | Restricción de dependencias | Dueño |
| :--- | :--- | :--- | :--- |
| `src/app/` (y `src/app/api/` opcional Modo A) | Enrutamiento App Router, layouts, estados (`loading`, `error`, `not-found`) | Importa de `src/features/<f>` (solo vía `index.ts`), `src/server/` y `src/shared/` | `@jose-miserol` |
| `src/features/<feature>/` | Capacidades verticales de negocio (`components`, `api`, `hooks`, `model`, `index.ts`) | Importa de `src/shared/` y de sí mismo; prohibido importar otros features | `@jose-miserol` |
| `src/server/` *(opcional Modo A)* | Módulos `server-only` del Thin BFF (`env.server.ts`, cliente upstream, guard CSRF) | Nunca importado desde `'use client'` (forzado en build) | `@jose-miserol` |
| `src/shared/` | Primitivos transversales (`config/env.ts`, `lib/`, `ui/`) | Nunca importa de `features/`, `server/` ni `app/` (verificado por Biome) | `@jose-miserol` |

## 4. Integraciones externas y resiliencia
| Proveedor / API externa | Uso | Estrategia de resiliencia (timeout, retry, fallback) |
| :--- | :--- | :--- |
| API de producto `/api/v1/*` / RAG externo | Lecturas, mutaciones y streaming HTTP/SSE | `AbortSignal.timeout`, validación Zod en frontera, `error.tsx` sin fuga de trazas |
| Proveedor de identidad (IdP) | AuthN / SSO | Cookies `HttpOnly; Secure` emitidas por API/IdP; fallo cerrado (*fail-closed*) |

### Contrato HTTP en el consumo de `/api/v1/*` (ADR-0003)
- **Errores uniformes (RFC 9457):** Toda respuesta `4xx`/`5xx` se procesa como `application/problem+json` con `requestId` y `errorCode` canónico, sin exponer trazas ni códigos `SQLSTATE`.
- **Concurrencia e idempotencia (RFC 9110 §13.2.1):** Las operaciones mutantes `POST` envían `Idempotency-Key` (retención `>= 24 h`, evaluada antes de `If-Match`); las actualizaciones con precondición envían `If-Match` con `ETag` fuerte (`428`/`412`/`409`), y `PATCH` usa exclusivamente `application/merge-patch+json` (RFC 7396).
- **Aislamiento de Fase 2 y compuertas UNEG:** Los stubs de Fase 2 (`/api/v1/admin-rsi/*`) devuelven `501 PHASE2_MODULE_NOT_IMPLEMENTED` con `Cache-Control: no-store`; las ramas `CLASS_3_FLOW_BLOCKING` no ratificadas devuelven `422 BLOCKED_PENDING_UNEG_RESOLUTION` fail-closed. La capa `src/` permanece estrictamente *frontend-only* (prohibido BD, ORM, migraciones o RAG en `src/`).

## 5. Objetivos no funcionales (SLOs y Web Vitals iniciales)
- **Disponibilidad:** Definir (ej. 99.9% mensual en rutas críticas).
- **Core Web Vitals (RUM):** `LCP <= 2.5s`, `INP <= 200ms`, `CLS <= 0.1`.
- **Accesibilidad:** WCAG 2.2 AA (0 violaciones `critical`/`serious` en `@axe-core/playwright`).
- **Trazabilidad normativa atómica (`ADR-0005`):** `canonical/rule-matrix.yaml` (esquema `rule-matrix.v1.schema.json`) y las `4` vistas derivadas en `docs/generated/` (`traceability-matrix.{md,csv}` y `rule-coverage-matrix.{md,csv}`) garantizan cobertura bidireccional `1:1` entre `docs/normativa/rule-catalog.yaml` y los `6` archivos de `canonical/` en Sprint 0, verificada en `qa-stage-1` junto a `audit/hard-parameters-expected.yaml` (`test_hard_parameters.py`).
- **Convergencia física PostgreSQL 15 (`0014`):** `canonical/migrations/0014_triggers_pg15_constraints_and_seeds.sql` materializa los `10` disparadores de negocio de Sprint 0 (`fn_*`), los índices `UNIQUE NULLS NOT DISTINCT`, los índices únicos parciales, las restricciones `EXCLUDE USING gist (daterange)` y las semillas de `regla_plazo` (`RPA Arts. 58–67, 192`), verificados en CI con `verification/pgtap/04_triggers_and_pg15_constraints.sql`. El particionamiento mensual declarativo de `auditoria_cambio`, `evento_tramite` y `notificacion` se mantiene como decisión operativa diferida al aprovisionamiento inicial de producción para preservar la inmutabilidad aditiva de `0002..0006`.

## 6. Contratos recuperados y controles de ejecución

Las pantallas viven en `canonical/ux-routes.yaml#screens`. Cada entrada conserva la línea de origen.
`access_by_role` delimita la navegación. Cada pantalla enlaza historias y operaciones públicas mediante
`story_ids` y `operation_ids`. Las operaciones de servicio permanecen aisladas bajo
`/internal/v1`. La red de servicios exige certificado mutuo y token de servicio. El gateway debe
comprobar el agente, el ámbito y la lista de escritura de cada operación. El rol compartido
`sigma_agent` solo acota el conjunto común en PostgreSQL. Las rutas diferidas siguen desactivadas.

El servidor combina permisos alternativos con `data_scope` y consulta `x-etag-source` para `If-Match`.
Las condiciones y los límites de cada caso se documentan en `docs/normativa/analisis-normalizado.yaml`.

El servicio obtiene las decisiones de la versión de `institutional-decisions.yaml` identificada
por el resumen de `decision_registry` en la máquina de estados. Los parámetros viven en la
configuración auditada. Cambiarlos exige el acto y la versión vigentes. Solo una nueva versión
coherente del registro y sus proyecciones puede levantar un bloqueo. El servidor evalúa
`service_predicates` con los datos de la misma transacción. Una condición sin respaldo falla.

En `canonical/fsm.yaml`, `prior_evidence` identifica actuaciones previas del mismo caso.
`required_permissions` se exige al ejecutor. `0017_catalogo_transiciones.sql` controla pares de
estados y bloquea rutas pendientes. Un par activo aún requiere guardas, permisos y evidencia
antes de ejecutarse. Cambiar el catálogo sin actualizar la máquina y sus pruebas rompe el contrato.

Las migraciones 0015 a 0018 se prueban en una base vacía con las anteriores en orden y con
`verification/continuidad.sql`. Los casos sintéticos se revierten al final de cada transacción.
La prueba de designación usa una solicitud temporal y relaciones reales de jurado y categoría.
La de ubicación aísla la función de la compuerta general para verificar DEC-23 de forma independiente.

Las referencias `x-baseline-contract` y `baseline_text` registran procedencia. Las discrepancias
identificadas y los supuestos pendientes de confirmación no autorizan el cierre de un expediente.
En `canonical/rule-matrix.yaml` el campo `evidence.scope` acota exactamente qué se impone o prueba.
Las filas MODELADA solo prueban correspondencia entre artefactos. La certificación independiente
de los enlaces se conserva separada de las pruebas automatizadas.

## Catálogos de arranque
La migración 0019 materializa las concesiones de la versión de `canonical/rbac.yaml` que la originó. La prueba reproduce la proyección y comprueba cada par. Una nueva versión del catálogo requiere su propia migración de actualización. Una concesión de segunda fase nace inactiva. La carga no crea personas, cuentas ni credenciales.

La migración 0020 incorpora categorías y órganos centrales identificados por su tipo, sin nombrar titulares. Dedicación Exclusiva y Tiempo Completo son las referencias de tiempo íntegro. El despliegue debe incorporar las sedes y divisiones reales mediante el catálogo institucional. Medio Tiempo y Tiempo Convencional requieren el factor respaldado por la decisión DEC-22 y las horas efectivas correspondientes. Ninguna simulación resuelve esa decisión.

El control de jurados aplica la amistad manifiesta solo en oposición. La regla de apertura permanece como extensión operativa pendiente. DEC-11 trata los cierres excepcionales. Los controles de ocupación de plaza y límites del baremo en 0021 protegen las tablas reservadas sin habilitar acceso al módulo.

## Auditoría mensual
La migración 0022 conserva los registros globales anteriores en `sigma_resguardo.auditoria_previa` sin reescribirlos. Los auditores consultan ese archivo separadamente. El control de integridad mensual se aplica desde el cambio de estructura.

El servidor particiona por mes de operación en UTC. Instala el mes en curso y los doce siguientes. Antes de agotar el calendario, el responsable de migración llama a `sigma_audit.fn_preparar_mes(fecha)` para cada mes nuevo. Si falta la partición, la escritura falla y revierte la operación. Los objetos de almacenamiento y las filas de control permanecen en `sigma_resguardo`, fuera de los catálogos de negocio.

Cada inserción bloquea la fila mensual de control hasta el fin de la transacción. El orden es el de anexión, incluso con fechas iguales o desordenadas. El servidor calcula la huella SHA-256 de la representación versionada del evento, su instante y su predecesor. La aplicación no proporciona las huellas. El auditor consulta `sigma_audit.fn_verificar_mes(fecha)` para recorrer la cadena desde la última huella y contrastar su longitud. Un periodo vacío devuelve falso. La comprobación depende de proteger el propietario, la fila de control y los respaldos.

En una base efímera recién migrada, `verification/auditoria.sql` comprueba el aislamiento entre meses. Ejecutar `python verification/prueba_concurrencia.py` al final de la prueba con la conexión de PostgreSQL apuntando a esa base. Confirma datos sintéticos para observar las escrituras desde sesiones distintas.

## Administración inicial y operación de cuentas
El despliegue identifica al emisor y carga el acto auténtico del Consejo Universitario y las personas titulares por el procedimiento institucional. El operador de migración ejecuta `sigma_sec.fn_iniciar_administracion` una sola vez en una instalación sin cuentas. Debe recibir el identificador del acto, listas correlativas de personas, nombres y factores ya enrolados y cifrados, y la referencia del proveedor de identidad. Pasar esos datos como parámetros de conexión preparados y excluirlos de los registros. La función exige al menos dos personas distintas y devuelve los identificadores de las cuentas. El procedimiento de contingencia con un solo administrador requiere el acto y la intervención previstos en la historia de administración. No se reutiliza el arranque.

El servicio de identidad autentica y verifica el segundo factor antes de emitir sesiones y fija su contexto solo dentro de la transacción. Las funciones del contrato administrativo derivan al administrador de esa sesión. La asignación comprueba el alcance de la suplencia. Para un rol crítico la autoridad aporta un acto existente y el aprobador es otro administrador. El servicio comprueba además que el contenido y el emisor del acto corresponden a la actuación. La base comprueba su existencia, fecha e instancia activa.

El bloqueo y la revocación invalidan las sesiones afectadas. La revocación de la titularidad alcanza a las suplencias del mismo rol y ámbito. Los cambios de rol actualizan la versión de la cuenta. El servicio administra por separado los contactos y el enrolamiento. Solo la identidad ya verificada, la credencial derivada o el material cifrado cruzan la frontera de persistencia correspondiente. La prueba `verification/administracion.sql` utiliza personas sintéticas y revierte sus operaciones.

## Entradas privadas
Cada operación interna valida su propio esquema en `canonical/openapi.yaml`. La identidad del certificado y del token de servicio se contrasta con `agentType` y con la ejecución persistida. El flujo de trabajo se limita a la longitud de `ejecucion_agente.workflow_run_id`. El servicio rechaza campos ajenos, verifica los identificadores del expediente y aplica la lista de escrituras de `canonical/rbac.yaml`. Los campos propuestos por un agente no acreditan una decisión humana ni sustituyen la comprobación de un plazo.

La respuesta de límite de peticiones incluye el tiempo de espera también en la interfaz interna. La entrada de baremo documenta únicamente el contrato reservado. El bloqueo de la segunda fase impide el cálculo y cualquier escritura.

## Ejecución técnica por expediente
La identidad privada se comprueba en la frontera del servicio. El proceso de confianza con rol de conexión `sigma_app` autentica el certificado, el token y el cuerpo antes de invocar `sigma_sec.fn_abrir_ejecucion`. La función devuelve al despachador una referencia opaca de la tarea que se transmite en memoria y se excluye de registros, trazas y respuestas públicas. Su vencimiento se limita a la vigencia restante de la autorización, como máximo 300 segundos. La base persiste la huella en `sigma_resguardo.acceso_ejecucion`. El emisor de esa referencia es un componente privilegiado de confianza.

El adaptador establece la referencia con una llamada parametrizada a `set_config` de ámbito transaccional sobre `app.referencia_ejecucion`. La función de contexto distingue al agente de la ejecución del servicio, comprueba la referencia vigente y permite consultar solo el trámite asociado. El auditor de base de datos conserva lectura sin escritura. La selección humana entre varias asignaciones requiere `app.usuario_rol` vinculada a una sesión válida. Una tarea finalizada pierde acceso al expediente. El servicio registra la ejecución y los mensajes mediante funciones acotadas. La actividad de agentes sobre otros recursos sigue su lista de escrituras y el control de pertenencia del servicio.

El gestor confirma el vencimiento de un plazo oficial tras el cálculo de días hábiles, prórrogas y suspensiones. El servicio de estados comprueba el vencimiento y la transición, anexa el evento y termina la tarea en una misma transacción. La inscripción se cierra solo cuando coincide el fin de la convocatoria. Los rechazos de ascenso se contrastan con el intento y el veredicto. Una impugnación impide inferir firmeza por vencimiento. El segundo rechazo requiere el primero y genera una alerta para revisión. DEC-09 no permite automatizar la sanción. El rechazo de oposición sigue pendiente de DEC-05 y requiere revisar la proyección cuando se ratifique.

## Ensayos y alcance de decisiones

El servicio consume el registro versionado de decisiones y su proyección en la máquina de estados. Antes de habilitar un efecto verifica también el acto, la competencia, el alcance y la vigencia. La composición de oposición distingue la designación de titulares de las suplencias y la presidencia inicial. El nombramiento conserva los hechos por separado. Mientras el ingreso cree en una misma operación el alta, el rol y la vigencia, requiere también que se haya resuelto el efecto del refrendo.

El [informe de alcance](generated/impacto-decisiones.md) se calcula sobre el grafo. Los parámetros de comparación se leen de la base congelada solo al invocar el ensayo local de desarrollo o pruebas. El resultado identifica cada dato como histórico y carece de la estructura de una actualización de parámetros. No se importa en la aplicación ni en las migraciones.

## Intervenciones por demora

El gestor verifica el vencimiento. El servicio inicia un ciclo de orquestación con la referencia de plazo y sin transición solicitada. Comprueba la vigencia de la autoridad del directorio, el ámbito y el expediente sometido al Consejo Universitario. El servicio usa `sigma_sec.fn_abrir_demora` para abrir la señal de seguimiento. Una nueva asignación ante pérdida de autoridad conserva la señal anterior como cancelada. La alerta de ascenso sigue avisando a las dos autoridades previstas.

En el momento de responder, la aplicación contrasta la intervención almacenada, la firma humana, el acto emitido por el Consejo y su correspondencia con el expediente y la actuación. Traduce la versión de la intervención a su marca completa de actualización. Después llama a `sigma_sec.fn_responder_demora` con el plazo, el acto, el resultado y el motivo. Solo pasa una nueva fecha ante prórroga expresa del depósito. La función vuelve a comprobar identidad, alcance, vencimiento, estado y autorización, y registra la decisión, la intervención y el evento en una transacción. El resultado se refiere al incidente.

El servicio reanuda el seguimiento desde `demora.respondida` y evita repetirlo por identificador de evento. No declara la reanudación hasta recibir confirmación. El depósito y las correcciones se comprueban por su vía ordinaria. No se añade una transición de fondo por vencimiento. Los cierres excepcionales siguen sujetos a decisión institucional.

## Respuestas de error y consulta personal

La interfaz utiliza los códigos técnicos en inglés definidos en OpenSpec. Por ejemplo, una denegación general devuelve `ACCESS_DENIED` y conserva `ACCESO_DENEGADO` en `operacionRegistrada`. Las pantallas reconocen `INCOMPATIBLE_JURY_REGIME` y `PHASE2_MODULE_NOT_IMPLEMENTED`. En la asignación de un rol reservado también corresponde la respuesta 501 sin caché. Los recursos ajenos se ocultan con 404 antes de comprobar la versión o la fase. El servicio documenta el intento internamente.

El historial de honorarios y jubilados deriva la persona de la sesión y limita las categorías, los contratos, las resoluciones y los eventos al expediente propio. El alta de terna se deduplica y valida dentro del trámite. La asignación de roles sí verifica la versión de la cuenta existente porque cambia sus concesiones.

## Aplicación de disposiciones académicas

El servicio identifica la fuente, el procedimiento y la versión aplicable al expediente antes de producir efectos. Comprueba el régimen transitorio de los artículos 197 a 199 del Reglamento del Personal Académico. Para aplicar su articulado sobre oposición o desempeño, consulta por materia las dos constancias del artículo 200 en la configuración versionada de análisis normalizado. La interfaz y las máquinas de estados proyectan la misma exigencia. Un expediente histórico, la presentación de una petición y una actuación con fundamento autónomo se evalúan por separado. La publicación del reglamento y las pruebas del sistema no certifican la vigencia jurídica ni suplen un acto de la Universidad.

## Composición y votación del jurado

Al reconvocar la defensa, el servicio verifica la corrección y la vigencia del jurado del intento. Al emitir el acta, la base contrasta los tres votos con los principales habilitados de esa defensa, su origen y la mayoría. Se conservan la designación, los votos y los anexos ya consignados. Se puede completar el escrito de un voto salvado. Un acta anterior que incumpla estas condiciones detiene la migración y exige revisión antes del despliegue.

La presidencia activa y la reutilización de un trabajo entre expedientes tienen restricciones que arbitran escrituras concurrentes. Los cambios de excedencia pasiva se serializan por titular. El límite existente de días es una aproximación técnica. El artículo 167 habla de años y la forma de acumular tramos requiere confirmación antes de extraer consecuencias individuales.

## Continuidad administrativa

La administración requiere dos titulares distintos con asignación vigente, cuenta activa, método de identificación utilizable y segundo factor enrolado. Una suplencia depende de su titular y por sí sola no garantiza una segunda vía de acceso. Antes de cambiar cuentas y permisos, PostgreSQL serializa las intervenciones administrativas y comprueba a los titulares. Tras una baja vuelve a comprobar su continuidad. Impide el autobloqueo y la autorrevocación, incluidos los efectos indirectos de la suplencia. Si hay varias asignaciones activas, el servicio fija `app.usuario_rol` para la transacción. Un contexto ambiguo o ajeno carece de acceso.

Si queda un único titular operativo, la vía ordinaria de administración se bloquea. Tras verificar la autenticidad y el alcance del acto del Consejo Universitario para la incidencia, el operador abre una sesión directa de `sigma_migrator` e invoca `sigma_sec.fn_recuperar_administracion(titular, acto, motivo)`. El acto debe estar registrado, emitido por el Consejo activo y sin uso anterior en asignaciones o recuperaciones. La función restituye una cuenta bloqueada o suspendida que conserva su titularidad y segundo factor, invalida sus sesiones y registra el acto, el motivo y el operador. No crea cuentas ni asignaciones y mantiene la doble aprobación. Si falta un segundo titular susceptible de recuperación, corresponde escalar el caso a la institución.

## Acceso por ámbito y carga reservada

La migración `0029_acceso_por_ambito.sql` separa la consulta del perfil de la autenticación. La aplicación puede leer las columnas de identificación y estado de su propio usuario. El directorio requiere el rol técnico de administración con el segundo factor habilitado y el permiso de gestión vigente. La cuenta de auditoría conserva la lectura de metadatos de sesión. La aplicación y la auditoría carecen de permiso para leer la credencial derivada, el secreto del segundo factor y la huella de sesión.

La seguridad por fila de `tramite` contrasta la identidad de sesión con el titular, las concesiones activas, el ámbito y las relaciones que constan en el expediente. Las consultas de documentos y plazos comprueban la visibilidad de su trámite. Un jurado requiere designación activa para el mismo régimen y trabajo. La equivalencia del tutor exige además la tutoría correspondiente. Una petición de apertura de concurso no otorga la facultad de abrir la convocatoria. La capa de servicio sigue comprobando la autorización de cada actuación, la separación de funciones y las condiciones institucionales. Un ámbito o una asignación que no se pueden acreditar no confieren acceso por sí solos.

Los agentes reciben lectura por columnas y por encargo en los registros operativos y solo la lectura de los catálogos enumerados. La referencia de ejecución conserva su caducidad y su vinculación al expediente. El servicio debe validar el certificado, el contenido y la competencia del emisor antes de abrir el encargo y limitar los parámetros de sesión a la transacción. Las funciones delegadas utilizan los privilegios del propietario mientras contrastan la identidad de quien las llamó.

La carga técnica de Fase 2 exige que la sesión y el usuario actual sean `sigma_migrator` y que `sigma.migration_mode` esté en `on` dentro de la transacción de carga. Las políticas permisiva y restrictiva se aplican simultáneamente. El acceso ordinario continúa cerrado y los disparadores verifican la ocupación de plazas y los topes de baremo durante la carga. La copia de seguridad sigue su régimen especial de solo lectura. Esta migración no habilita el módulo de aplicación.

## Reposición de una actuación impugnada

En ascenso, el servicio registra la resolución de la impugnación y el retorno ordenado en la misma transacción. Comprueba que el acto del Consejo Académico, la decisión y la respuesta del responsable corresponden al expediente y al veredicto. El destino debe constar en la historia del intento. La base relaciona la defensa con su jurado exacto y conserva las actuaciones anteriores y sus votos. La nueva convocatoria sustituye la versión alcanzada sin consumir otro intento. Una reposición de la designación conserva también sus defensas previas. En oposición sigue pendiente la acreditación de la competencia para resolver.

Al actualizar, la asociación histórica se obtiene de la unicidad anterior por trabajo. Si alguna defensa carece de jurado identificable, la transacción se cancela íntegramente. La unicidad parcial se instala antes de retirar la global. Los lectores que busquen el expediente actual deben comprobar la vigencia de jurado y defensa y el intento correspondiente.

## Período de inscripción de una convocatoria

En la publicación, la jefatura departamental registra las fechas comunicadas, los medios, la sanción de apertura y el plazo del concurso. El servicio llama en la misma transacción a `sigma_sec.fn_acreditar_publicacion`. El registro técnico `sigma_resguardo.ventana_inscripcion` enlaza el evento vigente y la primera comprobación con ese expediente. Las fechas de una convocatoria anterior requieren evidencia antes de habilitar su cierre. Conservar los eventos al rectificar el aviso.

Los agentes comprueban primero el plazo y después la transición. Cada ejecución identifica el plazo y el corte, que se contrasta con la zona de Caracas. Los reintentos conservan la primera constatación y la referencia de ejecución se limita a la transacción. El reloj del servidor no puede invertir el orden de los eventos. El identificador histórico `PLAZO_ICO_APERTURA` se conserva para seleccionar el control sin imponer los días de su semilla ni una duración general.

## Relación entre operaciones y transiciones

El contrato de la interfaz identifica la transición que corresponde a cada actuación. El [índice de operaciones por transición](generated/operaciones-por-transicion.csv) se regenera con `python -m verification.validators.operaciones`. La máquina se puede validar sin consultar la interfaz. Las referencias inversas distinguen las transiciones directas de la evidencia previa, las respuestas condicionadas por una señal, la conclusión del concurso y los vencimientos. El interesado conserva la facultad de solicitar un desistimiento o retiro. El servicio compara la señal, el expediente, la versión y el acto antes de evaluar el efecto de la decisión. La revisión de una demora no concede la facultad de cerrar un expediente. Los estados pendientes de la Universidad se conservan incluso si la petición tiene una respuesta favorable.

## Solicitudes, cortes y constancias

La primera consulta de elegibilidad admite un diagnóstico sin corte. El registro verifica la versión del concurso, preserva la secuencia por fecha y devuelve la identidad del corte persistido. Una condición pendiente que impida decidir devuelve el error de bloqueo con estado 422. El estado 412 indica que cambió el recurso cuya versión se protegía.

La reincorporación y el traslado disponen de entradas separadas. El solicitante de una exclusión acredita la petición en su propia función administrativa. Su solicitud no concede la exclusión. En ascenso la remisión de un rechazo razonado al Consejo Académico se registra aparte del reparto ordinario, con constancia de envío y acuse. El auditor aporta evidencia de la alerta y el orquestador registra el evento del expediente.

## Registro inicial y auto de apertura

El canal de recepción conserva la noticia, aun si carece de tipificación. El Rector registra la detección grave o muy grave tras examinar los hechos. La referencia de la fuente, la posible derivación de la vía leve y la fecha de recepción de una solicitud motivada se conservan junto al registro. La misma clave de idempotencia con el mismo contenido recupera el identificador generado. El auto exige consultar primero ese identificador y comprobar la versión. La designación del instructor se acredita aparte. Los plazos de inicio y de averiguación conservan su propio origen y un vencimiento se remite a revisión humana.

## Evidencias documentales y separación temporal

Cada voto nuevo conserva la huella individual de su firma. La verificación de la firma corresponde al servicio antes de admitir el voto. Un dato histórico ausente sigue ausente. El tipo de recaudo, el número de ítem y el trámite identifican la serie documental. La versión anterior debe pertenecer a esa serie. Las cuentas consultan el correo de la persona en el alta. Actualizarlo requiere intervenir en la ficha personal con su propia autorización.

El oficio del Rector y el acuerdo del Consejo Universitario conservan sus claves y emisores. La medida necesita fechas, motivo y funciones reasignadas para activarse. Al desactivarla se mantiene la constancia. Antes de actualizar una instalación con medidas activas sin soporte o carteles repetidos, cotejar los actos y corregir los registros con la autoridad competente. La transacción se detiene si esos antecedentes impiden validar las restricciones. Cada número de cartel se registra una vez por expediente. Archivar el vínculo conserva el aviso.

## Consultas del contrato público

Cada lectura declara un ámbito en `x-read-policy`. Se resuelve antes de contar, paginar, consultar un identificador, emitir la versión o devolver un archivo. La cuenta de la sesión identifica al usuario aunque esté eligiendo un contexto. Los demás recursos requieren acreditar el vínculo aplicable. La denegación es el valor inicial. La segunda fase conserva su respuesta de indisponibilidad y la prohibición de almacenar en caché.

La propiedad `x-column` de cada parámetro de ruta indica su destino en el modelo. `x-data-resources` enumera las tablas relacionadas con la operación para revisar el contrato. El alcance efectivo de una escritura procede de la autorización, las precondiciones y el servicio que la ejecuta. Las respuestas estructuradas de los agentes y los soportes complementarios de una intervención no pueden suplir una decisión humana.

## Procedencia de los roles y contexto de navegación

La tabla inicial de `sigma-roles-y-permisos.md` da nombre a los roles del proyecto. La migración actualiza únicamente los rótulos originales de las semillas y conserva las descripciones personalizadas. La lista informativa de roles de referencia de un permiso no se recalcula al asignar una cuenta. La autorización consulta las concesiones activas y el ámbito aplicable.

El menú cambia con el rol y la suplencia. Volver a consultar el recurso exige comprobar el acceso y la versión. Para las demoras del depósito o de las mejoras, la bandeja exige conjuntamente las dos facultades documentadas para el Consejo Universitario. Las rutas laborales de la segunda fase solo documentan la navegación prevista y mantienen el bloqueo. La Dirección de Personal conserva los antecedentes administrativos de procedimientos externos. El agente de antigüedad consulta esos antecedentes dentro de su límite de escritura.

## Solicitud y duración de una excedencia pasiva

El registro conserva las solicitudes sin consumir tiempo autorizado. Pasar a un estado computable comprueba de nuevo el límite bajo el mismo bloqueo que una corrección de fechas. El control usa la fecha de retorno acreditada y, de forma prospectiva, la fecha prevista o el corte actual. La previsión no acredita disfrute. Los límites individuales se comparan por aniversarios civiles. Como convención técnica la fecha del regreso no añade otro día a la duración. El control preexistente de solapamiento protege ambos extremos y admite el inicio al día siguiente.

Los artículos 165 a 167 distinguen el alto cargo de otras causales y establecen límites en años. Para tramos separados se cuentan los aniversarios completos. Si quedan fracciones, el umbral histórico de 4.383 días se conserva como control de revisión de la carga. Por sí solo no define la equivalencia de esas fracciones ni habilita una sanción. Se requiere criterio institucional para el cómputo definitivo. El servicio debe conservar el antecedente y presentar el motivo de revisión al responsable, sin ejecutar la exclusión del profesor.

## Cobertura de la bitácora mensual

Al desplegar, la migración prepara el mes actual y los doce siguientes en tiempo universal. Al cambiar de mes, el operador de la base comprueba la ventana y la amplía con el propietario de migraciones. La consulta de cobertura admite al auditor de solo lectura y comprueba la partición, sus límites y el acceso de respaldo. Ningún cliente de la aplicación debe crear tablas al insertar. La planificación periódica en el servidor queda a cargo de la operación de la instalación.

```sql
-- Como sigma_auditor_ro, detectar meses pendientes.
SELECT mes FROM sigma_audit.fn_cobertura_mensual((now() AT TIME ZONE 'UTC')::date)
WHERE NOT preparada;
-- Como sigma_migrator, antes de agotar la cobertura.
SELECT sigma_audit.fn_extender_cobertura((now() AT TIME ZONE 'UTC')::date);
```

Si faltan meses tras la preparación, comprobar la pertenencia de cada partición, sus límites y los privilegios. Conservar el error y el registro de la operación fallida hasta resolver la incidencia. `fn_verificar_mes` comprueba la cadena de un mes con datos. Devuelve falso en ausencia de registros. Al restaurar se validan por separado las particiones, la cabecera de cada cadena y los registros. Los intentos de eliminar el usuario o la ejecución vinculados a un asiento se rechazan por inmutabilidad pese a la acción referencial declarada.
