# PLAN: Pedido 26021, Calibrador › Auditoría

Versión 0.16 (2026-12-23). Las reglas viven en `SPEC.md`; aquí están el orden, qué logra cada tarea, cómo se prueba y el avance. Sin horas: se registran en Jira.

## Cómo trabajamos

1. **Primero la base; después un flujo a la vez, de punta a punta.**
   - Fase 1, por capas: tablas, catálogos, parámetros y perfiles. Todos los flujos la usan.
   - Fase 2, por flujo: A Muestreo → B Revisión documental → C Geolocalización y cierre → D Reportes. Cada flujo va SQL → API → pantalla.
   - Fase 3: QA y liberación.
2. **Cada flujo tiene las mismas 5 subtareas, en dos tramos:**
   - **Esqueleto (.1 a .3):** SPs con datos de ejemplo, endpoints y pantalla. Al cerrarlo, el contrato queda **congelado** y el front y el API del flujo quedan terminados.
   - **Lógica real (.4 y .5):** solo cambia el cuerpo de los SPs, en BD; después se prueba el flujo completo.
3. **Los flujos no se esperan por la lógica real.** El esqueleto de un flujo se cierra antes de empezar el del siguiente. La lógica real puede quedarse atrás si hace falta avanzar o si una pregunta la bloquea, con dos reglas:
   - La lógica real va en orden A → B → C → D: cada una usa los datos que deja la anterior.
   - La Fase 3 empieza cuando todos los flujos cerraron su lógica real.
4. **Contrato completo** (salida del esqueleto), para que lo que quede después sea solo de BD:
   - El result set trae todo lo que muestran la HU y el mockup, ya calculado: textos, estatus y si cada botón que depende del estatus del folio está habilitado. Lo que negocio no ha definido va como `NULL -- PENDIENTE (P-xx)`, con su columna desde ya.
   - Las filas de ejemplo cubren cada caso que pinta la pantalla (cada estatus, con y sin hallazgo, lista vacía) y los SPs de escritura responden cada mensaje de validación.
   - La pantalla vuelve a consultar el SP después de guardar; no corrige su propia copia.
   - El dev recorre la pantalla contra la HU antes de cerrar el esqueleto.

   Solo regresan al front o al API: un dato o parámetro nuevo, una acción nueva en pantalla, o cambiar qué perfil ve qué (SPEC §5). Si pasa, se anota primero en el SPEC.
5. **SP con datos de ejemplo:** parámetros y result sets **definitivos** (nombres, tipos y orden), validaciones de entrada con sus mensajes reales y filas fijas. Los de escritura validan y responden OK sin escribir. En la .4 se cambia el cuerpo en el mismo script.
6. **Cada tarea dice qué logra, para qué y cómo se prueba.** Antes de empezar un flujo, el agente explica cómo va a fluir el dato.
7. **Ciclo de tarea:** plan corto del agente → VoBo del dev → implementación → el dev ejecuta, compila, prueba y revisa el diff → commit del dev → se actualizan PLAN, SPEC y MANIFIESTO.
8. **Commits:** uno por subtarea probada, en cada repo que toque, con el prefijo `26021 <subtarea>` y la clave de Jira, p. ej. `26021 A.2 Endpoints de muestreo (<clave>)`. Datos de ejemplo y lógica real van en commits separados: el diff de la .4 es exactamente la regla de negocio, y si toca API o front es que cambió el contrato. En este repo, los documentos van en el commit de los scripts de su tarea.
9. **Cierre:** cada tramo pasa sus pruebas de salida. Al cerrar la lógica real, el dev hace el recorrido (explica con sus palabras cómo fluye el dato y por qué está hecho así). Los pendientes quedan anotados en `PREGUNTAS.md`.
10. **Jira:** una Historia por flujo con las mismas 5 subtareas y los mismos nombres ("SPs con datos de ejemplo", "Endpoints API", "Pantalla", "Lógica real de SPs", "Pruebas del flujo"), para comparar horas entre flujos. El flujo A cuesta más porque carga lo compartido (pestaña, perfiles, rutas): no es la única base para estimar.
11. **∥** = se puede adelantar o dar a otro dev cuando se sume.

**Estados:** ⬜ sin iniciar · 🟦 en curso · 🟨 en pruebas · ✅ cerrada · ⛔ bloqueada

## Avance

| Fase | Nombre | Qué funciona al cerrarla | Cubre | Jira | Bloqueos | Estado |
|---|---|---|---|---|---|---|
| 0 | Arranque | Documentos del pedido, ramas y lectura del código existente | — | Tarea "Revisión y análisis de documentación técnica" | — | ✅ |
| 1 | Base de datos | Tablas, catálogos, parámetros y perfiles en desa; la regla del resultado IA comprobada con folios reales | Todas | Historia "Base de datos" | — | ✅ |
| 2A | Muestreo | El coordinador elige fechas, ve indicadores, configura, genera y reparte la muestra | HU-04 | Historia "Generación de muestreo" (sugerida) | — | Esqueleto ✅ (contrato congelado 2026-12-14) · Lógica ✅ |
| 2B | Revisión documental | El calibrador abre su folio, revisa cada documento y guarda su evaluación | HU-05, HU-06 | Historia "Revisión documental" (sugerida) | — | Esqueleto ✅ (contrato congelado 2026-12-14) · Lógica ✅ |
| 2C | Geolocalización y cierre | Coordenadas y mapa, marcaje, finalizar y reabrir | HU-07; Reabrir de HU-04 | Historia "Geolocalización y cierre" (sugerida) | P-10 ✅ resuelta (C.7) | Esqueleto ✅ · Lógica ✅ (2026-12-18) · Mapa (C.6) ✅ (2026-12-18) |
| 2D | Reportes | Reporte de auditorías con Excel; las marcas se ven en Consulta general | HU-08; impacto en HU-02 | Historia "Reportes" (sugerida) | — | Esqueleto ✅ · Lógica ✅ (2026-12-21) |
| 3 | QA y liberación | Recorrido completo por perfil y paquete entregado | Todas | Historia "Pruebas y liberación" (sugerida) | — | 🟡 3.1 ✅; siguen la liberación a QA, 3.2, 3.3 y 3.4 |

Orden: 0 → 1 → esqueletos A → B → C → D. Lógica real A → B → C → D, cuando se pueda. Después, 3.

---

## Fase 0: Arranque
**Logra:** entender el pedido y el código existente antes de diseñar. **Jira:** Tarea "Revisión y análisis de documentación técnica".

| # | Tarea | Qué logra | Estado |
|---|---|---|---|
| 0.1 | Documentos del pedido (`CLAUDE.md`, `SPEC.md`, `PLAN.md`, `PREGUNTAS.md`, `PRESENTACION-vs-DT.md`) | Una sola fuente de verdad con los cambios al DT y las decisiones | ✅ |
| 0.2 | Carpeta propia del pedido (`Pedidos/CalibradorAuditoria`) con repo git local | Historial de documentos y scripts separado de Reporte Detallado | ✅ 2026-12-11 |
| 0.3 | Ramas `feature/calibrador-auditoria` en API y front | Trabajo aislado de `develop` | ✅ |
| 0.4 | Lectura dirigida del código (SPEC §8) | Saber cómo llega el perfil al front, cómo lee el API varios result sets y cómo se agrega una pestaña, para no diseñar a ciegas | ✅ VoBo 2026-12-14 |
| 0.5 | `Liberacion/MANIFIESTO.md` propio del pedido, scripts desde 01 | Inventario de liberación listo para llenarse tarea por tarea | ✅ VoBo 2026-12-14 |

**Salida:** VoBo del dev a SPEC §8.

---

## Fase 1: Base de datos
**Logra:** dónde se guarda todo lo de la auditoría y quién puede entrar. **Para qué:** todo lo demás se apoya en este modelo. **Cubre:** todas las HU. **Jira:** Historia "Base de datos".

| # | Tarea | Qué logra y para qué | Cómo se prueba | Jira | Estado |
|---|---|---|---|---|---|
| 1.1 | Modelo de datos (SPEC §9) | Decide qué se guarda y qué se calcula, para no construir sobre un diseño que luego cambie | VoBo del dev; consulta de §9.6 en desa y producción | Primer paso de "Creación de catálogos tablas/datos" | ✅ VoBo 2026-12-11; perfiles 29 a 31 libres en desa y producción |
| 1.2 | Catálogos con Ids fijos y sus filas (estatus, tipos de hallazgo, observaciones de marcaje, documentos del expediente) y parámetros `AUD_*` | Las listas cerradas que usan los SPs y las pantallas, con los mismos Ids en todos los ambientes | Corre dos veces sin error; conteo de filas; el rollback las quita. Scripts 01 y 02 | "Creación de catálogos tablas/datos" | ✅ ejecutados en desa por el dev (2026-12-11) |
| 1.3 | Tablas de negocio (configuración, muestra, folios, evaluaciones, marcajes, bitácora) | Dónde queda cada muestra y lo que se evalúa, con reglas que la base no deja romper | Corre dos veces; un `INSERT` inválido (Incorrecto sin hallazgo ni marca) falla por el `CHECK`; el rollback no borra el esquema. Script 03 y `Pruebas/Fase1/03_Pruebas_Tablas_Auditoria.sql` (24 casos) | "Creación tablas de negocio" | ✅ ejecutado y probado en desa (2026-12-11) |
| 1.4 | Perfiles 29 Coordinador A, 30 Coordinador B y 31 Calibrador; menú Calibrador para ellos; submenú *Auditoría* | Quién puede entrar al módulo | Un usuario de prueba con perfil nuevo ve el menú Calibrador (cerrar sesión antes). El script del submenú se **escribe** ahora y se **ejecuta** en desa en la A.3: antes, quien hoy ve Calibrador vería una pestaña sin pantalla. Scripts 04 (perfiles COORDINADOR A, COORDINADOR B y CALIBRADOR; nombres con VoBo de Soluciones), 05 (menú) y 06 (submenú) | "Creación de nuevos perfiles y asignación a menús" | ✅ ejecutado en desa (2026-12-11); el 06 se adelantó a la A.3 |
| 1.5 | Regla del resultado IA con folios reales: pseudocódigo en el SPEC (§4.2) y script de solo lectura (`Pruebas/Fase1/Verificacion_ResultadoIA.sql`, no se libera) que explica, documento por documento, por qué un folio queda Aceptado, Rechazado o Fuera, y su zona. Se corre en **producción** (acceso de solo consulta del dev): en desa hay datos de pruebas de QA que darían falsos positivos | Comprobar la regla más importante del proyecto antes de construir encima. También mide cuántos folios quedan sin zona (P-31) | Los folios de producción elegidos a mano, uno por caso, coinciden con la revisión manual | Subtarea sugerida: "Verificación de la regla de resultado IA" | ✅ verificado en producción por el dev (2026-12-11): coincide con la revisión manual. Zona de UEAP: P-31, resuelta después (DEC-A18) |

Folios para la 1.5 (la parte 1 del script los busca): aceptado; rechazado; recapturado 4 → 2; con estado 3 aceptado por el calibrador (debe quedar fuera); con un 3 viejo y un 2 posterior; con estado 1; cancelado; con Enrolamiento en la pantalla 28; UEAP; de sucursal sin zona; y, si aparecen, los de revisar (estado sin regla o pantalla fuera del catálogo que cambia el resultado).

**Pruebas de salida:**
- [x] Cada script corre dos veces en desa sin error.
- [x] Cada rollback deja la BD como estaba y **no** borra el esquema `Calibrador`.
- [x] La Consulta general sigue funcionando igual.
- [x] Los folios de producción de la 1.5 coinciden con la revisión manual (2026-12-11).

**Recorrido de cierre:** qué guarda cada tabla; cómo se relacionan muestra → folio → evaluación y marcaje; por qué catálogos y perfiles tienen Ids fijos; con un folio real, por qué quedó Aceptado, Rechazado o Fuera.

---

## Fase 2A: Muestreo
**Logra:** el coordinador elige fechas, ve los indicadores, configura, genera y reparte la muestra. **Cubre:** HU-04. **Jira:** Historia "Generación de muestreo" (sugerida). **Bloqueo:** ninguno (P-31 resuelta, DEC-A18); la zona no se muestra en el flujo A; la columna Zona del reporte va en el contrato de la D.1.

| # | Subtarea | Qué logra | Cómo se prueba | Estado |
|---|---|---|---|---|
| A.1 | SPs con datos de ejemplo: `Sps_IndicadoresMuestra`, `Sps_ConfiguracionVigente`, `Spi_ConfiguracionMuestra` (guardar y reutilizar), `Sps_HistorialConfiguraciones`, `Spp_GenerarMuestra`, `Sps_CalibradoresDisponibles`, `Spp_AsignarFolios`, `Sps_MuestreoDiario` (tabla Folios y bandeja), más `Fn_PermisosAuditoria` y `Sps_PermisosAuditoria` (permisos solo en BD). Scripts 07 a 16. Contrato en el SPEC primero (§10.A, VoBo) | Fija qué pide y qué entrega la pantalla | `Pruebas/FlujoA/A1_Pruebas_SPs_Muestreo.sql`: cada `EXEC` dice qué esperar; una entrada inválida responde su mensaje; con un usuario de cada perfil cambian las banderas | ✅ ejecutado y probado en desa (2026-12-11) |
| A.2 | `CalibradorPermisosController` (`api/calibrador/permisos`), `CalibradorGeneracionMuestreoController` (7 endpoints) y `CalibradorMuestreoDiarioController` (tabla Folios y bandeja con `vista`); SPEC §10.A | El API expone los SPs del flujo A sin lógica propia: los mensajes vienen del SP | Swagger con los casos de `Pruebas/FlujoA/A1_Pruebas_SPs_Muestreo.sql` más página 0 y tamaño 15 | ✅ compilado y probado en desa (2026-12-14), AFI-982 |
| A.3 | Pestaña *Auditoría* (se ejecuta en desa el script del submenú) y visibilidad por perfil (SPEC §5 y §8.3). Pantalla Generación de muestreo: fechas, indicadores, tarjeta y modales Editar e Historial, Generar, tabla Folios, modal Asignar; *Seguimiento a promotor* y *Rechazos PROCESAR* solo pintados | Cada perfil ve lo que le toca y la pantalla funciona con los datos de ejemplo | Recorrido contra la HU-04 y el mockup; checklist de contrato completo | ✅ probado en desa y comparado con la HU-04 y el Figma (2026-12-14). A.3.1 pestaña y permisos · A.3.2 consulta y configuración, con ajuste de textos del SP 12 ✅ (2026-12-14) · A.3.3 generar y repartir, con confirmación |
| A.4 | Lógica real: indicadores (regla de la 1.5); fechas sin futuras ni días ya usados; configuración (vigente, guardar, historial, reutilizar); algoritmo de la muestra en pseudocódigo con ejemplos (VoBo) → `Spp_GenerarMuestra` con bloqueo y script de pruebas; asignación; `Sps_MuestreoDiario` con filtros, histórico y vista por perfil | Seleccionar y repartir los folios según SPEC §6 | Pruebas de salida de abajo | ✅ A.4.1 a A.4.5 probadas en desa (2026-12-17); con aceptados solo falta lo que depende de datos que desa no tiene (se prueba en la A.5 o cuando QA genere datos) |
| A.5 | Pruebas del flujo en desa, por el portal de punta a punta con la guía `Docs/Flujo_GeneracionMuestreo/QA_Guia_Pruebas_GeneracionMuestreo.md` y los scripts de `Pruebas/QA` | Muestreo funcionando con datos reales; guía lista para QA | Pruebas de salida y recorrido | ✅ probada en desa por el portal (2026-12-17). Pendiente con datos de QA: aceptados por día, balance Norte/Sur, Sin zona y 80 folios (casos marcados *Datos* en la guía) |

**Pruebas de salida (lógica real):**
- [x] Los indicadores coinciden con un conteo manual en SQL; respuesta aceptable con un rango de una semana.
- [x] Guardar crea una configuración *En curso* y la anterior queda *Histórico*; reutilizar crea un registro nuevo con el periodo actual; se rechaza una configuración inválida (cero folios, más que los disponibles).
- [x] Los casos de la A.4 (entre semana, fin de semana, varios días, pocos folios, sin rechazados de algún tipo) dan lo esperado; no se repiten folios de muestras anteriores; dos generaciones simultáneas no duplican la muestra.
- [ ] 80 folios entre 3 personas quedan 27/27/26. (esperan datos con aceptados de QA; el reparto por turnos se probó con los folios de desa)
- [x] Solo 1, 29, 30 y 31 ven *Auditoría*; el Calibrador no ve *Consulta general* y tiene deshabilitado *Generación de muestreo*.

**Recorrido de cierre:** con la muestra generada en desa, explicar por qué entró cada folio.

---

## Fase 2B: Revisión documental
**Logra:** el calibrador abre un folio asignado, revisa cada documento en el visor y guarda su evaluación. **Cubre:** HU-05, HU-06. **Jira:** Historia "Revisión documental" (sugerida).

| # | Subtarea | Qué logra | Cómo se prueba | Estado |
|---|---|---|---|---|
| B.1 | SPs con datos de ejemplo: `Sps_ExpedienteAuditoria`, `Spi_EvaluacionDocumento`, `Sps_DatosCapturadosDocumento` y `Sps_ArchivoExpediente`. Contrato en el SPEC primero (VoBo) | Fija qué pide y qué entrega el expediente | `EXEC` de ejemplo; mensajes de validación | ✅ ejecutado y probado en desa (2026-12-14) |
| B.2 | `CalibradorExpedienteController`: encabezado y documentos, archivo (12), datos capturados (13), evaluación. El de archivo es real desde ya: el SP de ejemplo devuelve la ruta de un folio real de desa | El API expone el expediente y comprueba temprano el permiso sobre el share y el streaming del video | Swagger; imagen, PDF y video de un folio de desa se abren desde la URL del 12; el video se adelanta sin cargarse completo | ✅ compilado y probado (2026-12-14), AFI-987 |
| B.3 | Página Muestreo diario (bandeja, reusa `Sps_MuestreoDiario` de A) y Auditar expediente: encabezado, lista de documentos, panel de evaluación y hallazgos, visor con las 5 plantillas, zoom, sin descarga | La pantalla funciona con los datos de ejemplo | Recorrido contra HU-05, HU-06 y el Figma (P-26); checklist de contrato completo | ✅ probada en desa (2026-12-14) |
| B.4.1 | Regla de documentos, resultado y diagnóstico en pseudocódigo (SPEC §4.3) y script de verificación | Acordar la regla antes del SQL | `Pruebas/FlujoB/B4_Verificacion_DocumentosFolio.sql` en desa | ✅ verificada en desa y con VoBo (2026-12-18) |
| B.4.2 | Script 28 `Fn_DocumentosFolio`; 17 (expediente) y 18 (archivo) reales | Ver los documentos del folio con su resultado IA y solo si es tuyo | `Pruebas/FlujoB/B4_Pruebas_Expediente.sql`: conteos en 0; folio ajeno y documento ajeno responden su mensaje | ✅ probada en desa (2026-12-18) |
| B.4.3 | 19 real: datos capturados, con *CURP capturada* también en *INE Anv - Datos* | Comparar lo capturado contra el documento, incluida la CURP cuando es el motivo del rechazo | Coincide con `SELECT` directo (bloques 3f y 3g del script de la B.4.2); abrir *INE Anv - Datos* en el portal | ✅ probada en desa (2026-12-18) |
| B.4.4 | 20 real: valida (un apoyo no se evalúa); en una transacción con el folio bloqueado, la evaluación y marca anteriores quedan `Vigente = 0`, inserta las nuevas, *Pendiente* pasa a *En revisión* con su bitácora (D4, D5) | Registrar el juicio del calibrador por documento | `Pruebas/FlujoB/B4_Pruebas_Evaluacion.sql` (deshace lo que escribe) y guardar desde el portal | ✅ probada en desa (2026-12-18) |
| B.7 | Rotar imágenes en el visor: 90° a cada lado en principal y apoyos; se recuerda mientras el folio está abierto; no cambia el archivo; sin PDF ni video. Solo front (`visor-documento`) | Revisar tomas que llegan de lado | Girar una INE o foto tomada de lado; el zoom sigue funcionando | ✅ probada en el portal (2026-12-18) |
| B.5 | Pruebas del flujo en desa | Revisión documental funcionando con datos reales | Pruebas de salida y recorrido (`Docs/Flujo_RevisionDocumental/`) | ✅ recorrido completo en desa (2026-12-18) |
| B.6 ∥ | Corregir `PantallaIAEnum.FORMATO_ENROLAMIENTO` de 26 a 28 en `fcw-tramites`, después de buscar todos sus usos en front, API y SPs. Cambia el comportamiento: UEAP empieza a registrar el Enrolamiento en la IA | Que los folios UEAP nuevos traigan su Enrolamiento (P-33) | Un trámite UEAP nuevo, capturado en desa, guarda el Enrolamiento en la pantalla 28 y la captura termina igual que antes | 🟡 escrita (2026-12-18); la prueba del trámite UEAP la hace QA (2026-12-23) |

**Pruebas de salida (lógica real):**
- [x] El calibrador solo ve sus folios; los coordinadores, todos; filtros y paginación coinciden con SQL.
- [x] La lista de documentos coincide con las pantallas del folio en `tbl_ValidacionIA`.
- [x] Incorrecto sin hallazgo ni marca no se guarda (DEC-A04); volver a guardar reemplaza la evaluación vigente y deja historial.
- [x] El estatus cambia a *En revisión* en la bandeja.
- [x] Un folio de cada tipo muestra todos sus documentos; no hay opción de descarga; un video grande se reproduce sin subir la memoria del API.

**Recorrido de cierre:** con un folio real, del clic en *Auditar expediente* a la evaluación guardada.

---

## Fase 2C: Geolocalización y cierre
**Logra:** comparar dónde se capturó cada documento contra el domicilio del AP, marcar riesgo, y finalizar o reabrir el folio. **Cubre:** HU-07 y Reabrir de HU-04. **Jira:** Historia "Geolocalización y cierre" (sugerida). **Bloqueo:** ninguno (P-39 resuelta). La P-10 ya no frena la C.4: domicilio y tolerancia son provisionales (plan en `PLAN_C4.md`) y se cambian en BD antes de liberar.

| # | Subtarea | Qué logra | Cómo se prueba | Estado |
|---|---|---|---|---|
| C.1 | SPs con datos de ejemplo: `Sps_GeolocalizacionFolio` (domicilio del AP de ejemplo; el real, P-10), `Spi_MarcajeGeolocalizacion`, `Spu_FinalizarAuditoria`, `Spu_ReabrirFolio`. Contrato en el SPEC primero (VoBo) | Fija qué pide y qué entrega la geolocalización y el cierre | `EXEC` de ejemplo; mensajes de validación (pendientes al finalizar, reabrir sin permiso) | ✅ ejecutada y probada en desa (2026-12-14) |
| C.2 | Endpoints de geolocalización, marcaje, finalizar y reabrir en `CalibradorExpedienteController` | El API los expone | Swagger | ✅ compilada y probada (2026-12-14) |
| C.3 | Tabla de coordenadas, tarjetas de la evidencia y del domicilio, lugar reservado para el mapa (C.6), respuesta Sí/No, botón Finalizar (regresa a la bandeja), solo lectura y Reabrir para Administrador y Coordinador A | La pantalla funciona con los datos de ejemplo | Recorrido contra HU-07, sin el mapa | ✅ probada (2026-12-14); el mapa va en la C.6 |
| C.4 | Lógica real: cerrar P-10 (domicilio del AP y tolerancia) y agregar su parámetro; geolocalización y marcaje (fuentes de SPEC §4.8); finalizar y reabrir | Detectar documentos capturados lejos del domicilio y cerrar el ciclo del folio | Pruebas de salida de abajo | ✅ C.4.1 a C.4.5 en desa (2026-12-18). Domicilio y tolerancia provisionales (P-10) |
| C.5 | Pruebas del flujo en desa | Ciclo del folio completo con datos reales | Pruebas de salida y recorrido (`Docs/Flujo_Geolocalizacion/`) | ✅ recorrido completo en desa (2026-12-18) |
| C.6 | Mapa de la evidencia contra el domicilio del AP, en un componente aparte (`mapa-evidencia`) que recibe los dos puntos: cambiar de proveedor solo toca ese componente. Con Google Maps (decidido por el dev, 2026-12-15). Se hace en cuanto el jefe del dev comparta los datos de P-39, sin orden fijo respecto a C.4 y C.5 | Ver en el mapa qué tan lejos se capturó cada documento (HU-07 CA-03) | Al elegir otra fila se mueven los puntos sin volver a cargar el mapa; carga desde un equipo de Operaciones; si el mapa falla, la tabla y las tarjetas siguen funcionando | ✅ probada en desa (2026-12-18), con las etiquetas y la línea punteada del Figma. Las claves van en `libs/environments` sin commitear |
| C.7 | Domicilio real del AP con Google Geocoding, una fila por AP con vigencia de 30 días y bitácora (plan en `PLAN_C7.md`, reglas en SPEC §4.9) | Comparar contra el domicilio registrado del AP y no contra la Constancia CURP; cierra la P-10 | Abrir un folio dos veces: la segunda no llama a Google; una nómina sin registro dice *Sin domicilio registrado* | Plan con VoBo. C.7.2 (BD) ✅ probada en desa; C.7.1, C.7.3 y C.7.5 ✅ probadas en desa con la clave; tolerancia de 30 m (C.7.4); cierre C.7.6 con la guía de QA al día y P-10 cerrada. ✅ (2026-12-23) |

**Pruebas de salida (lógica real):**
- [x] Las coordenadas coinciden con la BD (fuentes de SPEC §4.8); la evidencia es la fila seleccionada.
- [x] No se finaliza con documentos o geolocalización pendientes.
- [x] Reabrir regresa a *Pendiente* y conserva las evaluaciones.

**Recorrido de cierre:** el ciclo completo de un folio, de *Pendiente* a *Finalizado* y de vuelta.

---

## Fase 2D: Reportes
**Logra:** consultar el resultado de las auditorías y que las marcas lleguen a Consulta general. **Cubre:** HU-08 y su impacto en HU-02 (DEC-A03). **Jira:** Historia "Reportes" (sugerida).

| # | Subtarea | Qué logra | Cómo se prueba | Estado |
|---|---|---|---|---|
| D.1 | SP con datos de ejemplo: `Sps_ReporteAuditorias` (consulta paginada y Excel). Contrato en el SPEC primero (VoBo). `Calibrador.Sps_ReporteDetallado` no cambia de contrato | Fija qué pide y qué entrega el reporte | `EXEC` de ejemplo | ✅ probada por el dev (2026-12-15) |
| D.2 | `CalibradorReporteAuditoriasController` (endpoints 19 y 20, Excel como archivo) | El API expone el reporte | Swagger; el Excel se descarga | ✅ probada por el dev (2026-12-15) |
| D.3 | Pestaña *Reporte de auditorías* (solo 1, 29 y 30; se decide P-19), botón desde Generación de muestreo y Excel | La pantalla funciona con los datos de ejemplo | Recorrido contra HU-08 | ✅ probada por el dev (2026-12-15) |
| D.4 | Lógica real: reporte (Observaciones según SPEC §4.5) y `ALTER` de `Calibrador.Sps_ReporteDetallado` (SPEC §4.7) con rollback a la versión liberada | Consultar las auditorías y que *Folio marcado* refleje las marcas | Pruebas de salida de abajo | ✅ D.4.1 a D.4.3 en desa (2026-12-21) |
| D.5 | Pruebas del flujo en desa | Reportes funcionando con datos reales | Pruebas de salida y recorrido (`Docs/Flujo_ReporteAuditorias/`) | ✅ recorrido en desa (2026-12-21) |

**Pruebas de salida (lógica real):**
- [x] Más recientes primero; los filtros coinciden con SQL; el Excel trae lo mismo que la tabla.
- [x] Observaciones vacías sin evaluaciones; Aceptado o Rechazado según SPEC §4.5.
- [x] La Consulta general muestra la marca y el filtro *Folio marcado* la respeta; su Excel no cambia de columnas.

**Recorrido de cierre:** de una marca guardada en el expediente a lo que ve Operaciones en Consulta general.

---

## Fase 3: QA y liberación
**Logra:** recorrido completo con folios de QA y paquete listo. **Empieza:** cuando los cuatro flujos cerraron su lógica real. **Jira:** Historia "Pruebas y liberación" (sugerida).

| # | Tarea | Estado |
|---|---|---|
| 3.1 | Guion de prueba de punta a punta por perfil: `Docs/QA_Guion_PuntaAPunta.md`, guía oficial de QA (un usuario que cambia de perfil; reemplaza a la guía de diseño) | ✅ revisado por el dev (2026-12-23) |
| 3.2 | Corrección de hallazgos de QA | ⬜ |
| 3.3 | Script de asignación de usuarios a los perfiles nuevos con las nóminas de Operaciones (P-32b) | ⬜ |
| 3.4 | Paquete de liberación (skill `liberacion-paquete`): scripts en orden, API y micro apps `calibrador` y `fcw-tramites` | ⬜ |

**Salida:** QA firma y el paquete se entrega.

---

## Historial
| Versión | Fecha | Cambio |
|---|---|---|
| 0.1 | 2026-12-10 | Plan inicial por fases |
| 0.2 | 2026-12-10 | Bloqueos actualizados con las respuestas P-04, P-11, P-21b, P-30, P-32 |
| 0.3 | 2026-12-10 | Fases 1 y 8 sin bloqueos; tarea 11.3 de asignación de usuarios |
| 0.4 | 2026-12-10 | P-33 cerrada; tarea 4.0 para cerrar P-05 |
| 0.5 | 2026-12-10 | P-05 cerrada; tarea 2.6 (corrección del enum de enrolamiento); P-34 |
| 0.6 | 2026-12-10 | Se quita la tarea 4.0 (formato de claves PROCESAR confirmado) |
| 0.7 | 2026-12-10 | P-34 cerrada; nota de cambio de comportamiento en la tarea 2.6 |
| 0.8 | 2026-12-10 | Plan reorganizado: base, contratos y API por capas (fases 1 a 3); después lógica real con su pantalla, por flujo (4A a 4D). Cada tarea dice qué logra y cómo se prueba; columna Jira; verificación temprana del resultado IA (1.5) |
| 0.9 | 2026-12-11 | Por flujo vertical (Fase 2A a 2D), cada uno con esqueleto (.1 a .3) y lógica real (.4 y .5). La lógica real puede atrasarse sin frenar el siguiente esqueleto; checklist de contrato completo para que lo pendiente sea solo de BD; convención de commits. QA y liberación pasa a Fase 3. 1.1 con VoBo; perfiles 29 a 31 |
| 0.10 | 2026-12-11 | Solo hay desa y producción; reglas de visibilidad con Ids 1, 29, 30 y 31 porque los perfiles existentes difieren entre ambientes (P-35) |
| 0.11 | 2026-12-11 | El pedido pasa a su carpeta `Pedidos/CalibradorAuditoria`, con repo, MANIFIESTO y numeración de scripts propios desde 01 |
| 0.12 | 2026-12-18 | Lógica real del flujo C cerrada (C.4 y C.5) con domicilio y tolerancia provisionales; queda el mapa (C.6) |
| 0.13 | 2026-12-18 | C.6 probada en desa: flujo C cerrado. Sigue la D.4 |
| 0.14 | 2026-12-21 | D.4 probada en desa. Sigue la D.5 |
| 0.15 | 2026-12-21 | D.5: flujo D cerrado; los cuatro flujos con lógica real. Sigue la Fase 3 |
| 0.16 | 2026-12-23 | C.7 cerrada (domicilio real del AP, 30 m, P-10 resuelta). 3.1: guion de punta a punta por perfil, guía oficial de QA. B.6 la prueba QA. Siguen la liberación a QA, 3.2, 3.3 y 3.4 |
