# Pedido 26021: Calibrador › Auditoría (HU-04 a HU-08)

Carpeta propia del pedido (`C:\Invercap\Pedidos\CalibradorAuditoria`, repo git local): especificación, plan, preguntas, documentos de negocio y paquete de liberación.
**No es código productivo**: el código vive en los repos de abajo.

## Repos
| Repo | Ruta | Rama del pedido |
|---|---|---|
| PCO (front) | `C:\Invercap\InverGithub\Angular\PlataformaComercialOperativa` | `feature/calibrador-auditoria` (desde `develop`, la crea el dev) |
| API | `C:\Invercap\InverGithub\Api_Internas\Api_PlataformaComercialOperativa` | `feature/calibrador-auditoria` (desde `develop`, la crea el dev) |

## Documentos (leer antes de cada tarea)
| Archivo | Para qué |
|---|---|
| `SPEC.md` | **Fuente de verdad.** Diseño = DT del arquitecto + los ajustes y decisiones de aquí. Si algo cambia, se cambia aquí primero |
| `PLAN.md` | Fases, tareas, criterios de salida y avance |
| `PREGUNTAS.md` | Dudas abiertas y resueltas, quién responde y qué fase bloquean |
| `PRESENTACION-vs-DT.md` | Cruce de la sesión de soluciones (2026-11-23) contra el DT |
| `../Docs/DefinicioNegocio/HU-04..HU-08` | HU de negocio |
| `../Docs/26021-DefinicionTecnica/` | DT del arquitecto (8 páginas) |
| `../Docs/DefinicioNegocio/26021 - Estimación.md` | Estimación del arquitecto (IDs A1…H5) |
| `../Docs/26021-Presentacion/` | Grabación y transcripción de la sesión de soluciones |
| `../Liberacion/MANIFIESTO.md` | Inventario de liberación del pedido |

**Referencias en la carpeta de Reporte Detallado** (`C:\Invercap\Pedidos\ReporteDetallado`, pedido anterior, ya en producción): HU-01 y HU-02 (`Docs/DefinicioNegocio`), su liberación (`Liberacion/`, scripts 01 a 07, entre ellos el esquema `Calibrador` y `Calibrador.Sps_ReporteDetallado`) y copias de SPs existentes (`StoredProcedures/`).

## Reglas de trabajo
1. **Aprobación previa, tarea por tarea.** Nada se escribe en repos ni en scripts sin VoBo del dev.
2. Ciclo de tarea: plan corto → VoBo → implementación → el dev prueba y revisa el diff → commit (lo hace el dev) → se actualizan PLAN, SPEC y MANIFIESTO.
3. **Trabajo por fases.** Una fase no se cierra hasta que pasa sus pruebas de salida **y** el dev hizo el recorrido de cierre (puede explicar qué se construyó y cómo fluye el dato). Ver `PLAN.md`.
4. La lógica difícil (universo, muestra, permisos) se escribe primero en el SPEC en pseudocódigo con ejemplos; el SQL va después del VoBo.
5. El agente no se conecta a BD, no compila, no hace commit/push. Dice "escrito, pendiente de probar" hasta que el dev confirme.
   - **Producción no tiene nada de Auditoría:** los folios de ejemplo y las pruebas son siempre de desa. Producción solo se usa para consultas concretas al armar la lógica real de los SPs (dev, 2026-12-14).
6. Scripts SQL: `Liberacion/Scripts` + `Liberacion/Rollback` + fila en `MANIFIESTO.md`, en el mismo paso. **Numeración propia desde 01**, independiente de Reporte Detallado. El rollback del pedido **nunca borra el esquema `Calibrador`** (lo creó Reporte Detallado y ahí vive `Sps_ReporteDetallado`).
7. Lo que negocio no ha definido se marca `-- PENDIENTE (P-xx)` en el código y se lista en `PREGUNTAS.md`. No se inventan reglas.
8. Una sesión de agente por fase o tarea grande; el estado vive en estos archivos, no en el chat.
9. **El algoritmo de la muestra tiene tres piezas que van juntas:** `Spp_GenerarMuestra` (script 13), SPEC §6 y `Docs/Flujo_GeneracionMuestreo/Algoritmo_Muestreo.md`. Cualquier cambio de la regla actualiza las tres en el mismo commit, con los pasos numerados igual (1 a 6).

## Convenciones (las de HU-02, decididas para todo el pedido)
- BD: esquema `Calibrador` (no `Aud`), SQL Server 2012 como piso, resultado `EjecucionCorrecta`/`Mensaje` en RS1, paginación `@p_Pagina`/`@p_TamanioPagina`.
- API: un sub-módulo por pantalla (`Calibrador<Pantalla>Controller`, ruta `api/calibrador/<pantalla>`), `ExecuteStoredProcedureAsync<T>` + `TranslateMapper`, Excel como archivo directo. Sin `[Authorize]`.
- Front: micro app `calibrador`, `features/<feature>/{data-access,ui,pages}`, tabla y paginador propios de calibrador, `matDatepicker` + `CustomDateAdapter`, `_tokens.scss`.
- **Front sin cálculos**: el SP resuelve todo lo derivado.
- Skills: `pco-flujo-hu`, `pco-sql`, `pco-api`, `pco-front`.

## Estado (2026-12-23)
- DT entregado; decisiones del dev registradas en `SPEC.md` y `PREGUNTAS.md`. Abiertas: menores (P-11c, P-25, P-26); la P-10 se cerró el 2026-12-23. P-35 en pausa.
- Forma de trabajo (PLAN 0.9): base de datos por capas (Fase 1); después un flujo a la vez (2A a 2D), cada uno con esqueleto SQL → API → pantalla con datos de ejemplo (.1 a .3, congela el contrato) y lógica real solo en BD (.4 y .5), que puede atrasarse sin frenar el siguiente esqueleto; QA y liberación (3). Commits por subtarea con prefijo `26021 <subtarea>`.
- 2026-12-11: el pedido pasa a esta carpeta, con repo y numeración de scripts propios (desde 01).
- Tarea 1.1 con VoBo (SPEC §9); perfiles nuevos 29, 30 y 31, libres en desa y producción (verificado por el dev). Solo hay desa y producción (sin QA). Los Ids de perfiles existentes difieren entre ambientes: las reglas de visibilidad usan solo 1, 29, 30 y 31.
- Tarea 1.2: scripts 01 (catálogos) y 02 (parámetros) ejecutados en desa (2026-12-11).
- Tarea 1.3: script 03 (tablas de negocio) ejecutado y probado en desa (2026-12-11); pruebas en `Pruebas/Fase1/03_Pruebas_Tablas_Auditoria.sql`.
- Tarea 1.4: scripts 04 (perfiles 29 COORDINADOR A, 30 COORDINADOR B, 31 CALIBRADOR; nombres con VoBo de Soluciones), 05 (menú Calibrador) y 06 (submenú Auditoría) ejecutados en desa (2026-12-11). El 06 se adelantó: en desa la pestaña Auditoría aparece sin pantalla hasta la A.3.
- Tarea 1.5: verificada en producción por el dev (2026-12-11) con `Pruebas/Fase1/Verificacion_ResultadoIA.sql`; la regla de SPEC §4.2 coincide con la revisión manual. La zona de UEAP (P-31) quedó resuelta el 2026-12-15 (DEC-A18). **Fase 1 cerrada.**
- Tarea A.1: contrato de SPEC §10 (reglas comunes y §10.A) con VoBo (2026-12-11). Scripts 07 (`Fn_PermisosAuditoria`) a 16 con datos de ejemplo que cuadran entre SPs, ejecutados y probados en desa (2026-12-11) con `Pruebas/FlujoA/A1_Pruebas_SPs_Muestreo.sql`. Permisos en `Calibrador.Fn_PermisosAuditoria` (cambian solo en BD).
- Tarea A.2: API escrito en `feature/calibrador-auditoria` (permisos, generación de muestreo, muestreo diario; SPEC §10.A, endpoints); ✅ compilado y probado en desa (2026-12-14, AFI-982).
- **Tarea A.3:** ✅ (2026-12-14), contrato del flujo A congelado. Mockups del flujo A en `Docs/Mockups/flujo-A/` (6 PDF, revisados 2026-12-14). Indicaciones del dev: los modales reutilizan lo que ya existe (`MatDialog` con un componente de contenido; sin servicio nuevo y sin encabezado verde) y la tarjeta *Muestra Afore Móvil* va deshabilitada aunque el mockup la muestre activa. Plan de la A.3 con VoBo (2026-12-14): A.3.1 pestaña y permisos probada; A.3.2 consulta y configuración probada, con ajuste del SP 12 (`80 folios (40/40)` y `APK, UEAP`); A.3.3 generar y repartir probada.
- **Tarea B.1:** contrato de SPEC §10.B con VoBo (2026-12-14). Scripts 01 y 03 corregidos (14 documentos con llave propia) y 17 a 20, ✅ ejecutados y probados en desa (2026-12-14) con `Pruebas/FlujoB/B1_Pruebas_SPs_Expediente.sql`. El script 18 usa el folio de desa `10000479`. La INE es `08` con `Consecutivo` 1 y 2 (P-38). Mockups de los flujos B, C y D en `Docs/Mockups/`.
- **Tarea B.2:** ✅ API compilado y probado (2026-12-14, AFI-987): `CalibradorExpedienteController`, 5 endpoints. `Path` es la carpeta y `Mascara` el archivo (lleva la CURP: nunca al front ni al log). Archivos en binario y por partes, no base64 (SPEC §10.B).
- Tarea A.4.1 a A.4.3: indicadores (script 09 y `Fn_UniversoMuestra`, 26), configuración (10 a 12 y `Fn_ConfiguracionVigente`, 27) y algoritmo en SPEC §6 con VoBo; A.4.1 y A.4.2 probadas en desa (2026-12-17). A.4.4: `Spp_GenerarMuestra` real (13), pruebas en `Pruebas/FlujoA/A4_Pruebas_GenerarMuestra.sql` y documento `Docs/Flujo_GeneracionMuestreo/Algoritmo_Muestreo.md`; probada en desa solo con rechazados (desa no tiene aceptados); la prueba de aceptados, zonas y varios días queda para cuando QA genere datos. Decisiones nuevas: DEC-A18 (zona de folios sin zona) y DEC-A19 (cancelados por la IA como rechazados).
- Tarea A.4.5 (scripts 14 a 16: calibradores disponibles, repartir y bandeja) probada en desa (2026-12-17). Los folios se asignan solo a calibradores, perfil 31 (P-42). `Sps_MuestreoDiario` real ya no devuelve los folios de ejemplo 1 a 80 que usan los esqueletos de B, C y D.
- Tarea A.5 probada en desa por el portal (2026-12-17). DEC-A20: las exclusiones (AP con riesgo, PROCESAR, ya muestreado) viven en `Fn_UniversoMuestra` y los indicadores ya las descuentan. Guía de QA y documento del algoritmo en `Docs/Flujo_GeneracionMuestreo/`; scripts de apoyo en `Pruebas/QA`. Pendientes con datos de QA: aceptados por día, balance Norte/Sur, Sin zona y 80 folios. **Flujo A cerrado.**
- **Flujo B, lógica real:** B.4.1 a B.4.4 y B.7 (rotar imágenes) ✅ en desa (2026-12-18). Decisiones D1 a D5 en SPEC §4.3 y §10.B.
- **Flujo B cerrado** (2026-12-18): B.5, recorrido completo en desa sin fallas, con `Docs/Flujo_RevisionDocumental/`. Para repetirlo limpio: `QA_Reiniciar_Muestras.sql` con `@Todo = 1`. B.6 (Enrolamiento 26 → 28 en `fcw-tramites`, P-33): escrita, falta probar un trámite UEAP nuevo en desa.
- **Flujo C, lógica real** (plan en `Agent/PLAN_C4.md`): C.4 ✅ en desa (2026-12-18): censo, pseudocódigo (SPEC §4.8 y §10.C), scripts 29 a 31 y 21 a 24, pruebas en `Pruebas/FlujoC/C4_Pruebas.sql`. La Constancia CURP sale de la bitácora `58` con Geo 2 de respaldo. **C.5 ✅** (2026-12-18): recorrido en el portal, guía en `Docs/Flujo_Geolocalizacion/`. **C.6 ✅** (mapa, probado en desa el 2026-12-18); **flujo C cerrado**, con las etiquetas y la línea punteada del Figma. Las claves de Google van en `libs/environments` y **no se commitean**. **D.4 ✅** en desa (2026-12-21): script 25 con datos reales y script 32 (`Sps_ReporteDetallado`, ya en producción, con rollback). **D.5 ✅** (2026-12-21): **flujo D cerrado**, los cuatro flujos con lógica real. Siguiente: Fase 3 (QA y liberación). **C.7** (domicilio real del AP con Google, cierra la P-10; plan en `Agent/PLAN_C7.md`, reglas en SPEC §4.9): C.7.2 (scripts 33 a 36, 31 y 21) ✅ probada en desa (2026-12-22). C.7.1, C.7.3 y C.7.5 ✅ probadas en desa con la clave (2026-12-22); tolerancia de 30 m (C.7.4); **C.7 cerrada (2026-12-23)**, con la guía de QA al día y la P-10 resuelta. Fase 3: 3.1 ✅ revisada por el dev (2026-12-23): guion `Docs/QA_Guion_PuntaAPunta.md`, guía oficial de QA (la guía de diseño se borró).
- **Siguiente (2026-12-23):** liberación a QA (la hace el dev; incluye `fcw-tramites` por la B.6, cuya prueba UEAP hace QA), después 3.2 (hallazgos), 3.3 (asignación de usuarios, falta la lista de nóminas de Operaciones, P-32b) y 3.4 (paquete; el API sin `appsettings*.json` y la instrucción de la clave de Geocoding para Infraestructura). Antes de liberar: C.7, B.6 y las pruebas del flujo A que esperan datos con aceptados de QA.
- Trabaja solo el dev; otro dev podría sumarse después (fases marcadas como paralelizables).
