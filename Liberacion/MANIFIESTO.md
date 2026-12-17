# Manifiesto de liberación – Pedido 26021, Calibrador › Auditoría

Inventario de todo lo que se entrega al equipo de liberaciones. Se llena en el mismo paso en que se escribe cada objeto (`Agent/PLAN.md`).

- Rama `feature/calibrador-auditoria` en API y front.
- Scripts de BD con numeración propia desde **01**, uno por acción, cada uno con su rollback. El rollback **nunca borra el esquema `Calibrador`**: lo creó Reporte Detallado y ahí vive `Sps_ReporteDetallado`.
- Compilados esperados: API, micro app `calibrador` y micro app `fcw-tramites` (tarea B.6). El shell no cambia.

## Estructura del paquete
```
Liberacion/
├─ MANIFIESTO.md
├─ Scripts/      scripts SQL en orden de ejecución (NN_Descripcion.sql)
├─ Rollback/     reversa de cada script (NN_Descripcion_Rollback.sql)
└─ Compilados/   builds generados por el dev
```

## Base de datos (`ICAP_Afiliacion`)
| Orden | Script | Objeto | Tipo | Acción | Rollback | Tarea | Estado |
|---|---|---|---|---|---|---|---|
| 01 | `01_Calibrador_Catalogos_Auditoria.sql` | `Calibrador.tbl_CatEstatusAuditoria` (3), `tbl_CatTipoHallazgo` (20), `tbl_CatObservacionMarcaje` (6), `tbl_CatDocumentoExpediente` (14) | Tablas + datos | NUEVO (si no existen; Ids fijos; re-ejecutable). UTF-8 con BOM | `01_Calibrador_Catalogos_Auditoria_Rollback.sql` (después del rollback de las tablas de negocio) | 1.2, B.1 | ✅ ejecutado y probado en desa (2026-12-14) |
| 02 | `02_Parametros_Auditoria.sql` | `dbo.tbl_Catalogo_Parametros`: `AUD_MUESTRA_ACEPTADOS_DEFAULT`, `AUD_MUESTRA_RECHAZADOS_DEFAULT`, `AUD_DISTRIBUCION_FIN_SEMANA`, `AUD_PROCESAR_RECHAZOS_EXCLUIDOS` | Datos | NUEVO (insert por clave; re-ejecutable). UTF-8 con BOM | `02_Parametros_Auditoria_Rollback.sql` | 1.2 | ✅ ejecutado en desa (2026-12-11) |
| 03 | `03_Calibrador_Tablas_Auditoria.sql` | `Calibrador.tbl_ConfiguracionMuestra`, `tbl_Muestra`, `tbl_MuestraFolio`, `tbl_EvaluacionDocumento`, `tbl_MarcajeFolio`, `tbl_BitacoraEstatusFolio` | Tablas | NUEVO (si no existen; re-ejecutable). Llaves, `CHECK` e índices (2 únicos filtrados: requieren `QUOTED_IDENTIFIER` y `ANSI_NULLS` ON, el script los fija). UTF-8 con BOM. Depende del 01 | `03_Calibrador_Tablas_Auditoria_Rollback.sql` (antes del rollback del 01; borra también los datos) | 1.3, B.1 | ✅ ejecutado y probado en desa (2026-12-14) |
| 04 | `04_Perfiles_Auditoria.sql` | `dbo.tbl_Catalogo_PerfilesUsuario`: 29 COORDINADOR A, 30 COORDINADOR B, 31 CALIBRADOR | Datos | NUEVO (Ids fijos con `IDENTITY_INSERT`; re-ejecutable; se detiene si el Id o el nombre ya los usa otro perfil). El contador de la tabla queda en 31. UTF-8 con BOM | `04_Perfiles_Auditoria_Rollback.sql` (después del rollback del 05; se detiene si algún usuario tiene esos perfiles) | 1.4 | ✅ ejecutado en desa (2026-12-11) |
| 05 | `05_MenuPerfilesUsuario_Auditoria.sql` | `bo.tbl_MenuPerfilesUsuario`: menú `calibrador` para 29, 30 y 31 (Id como texto: la columna es `VARCHAR(40)`) | Datos | NUEVO (re-ejecutable). Depende del 04 y del menú de HU-01. UTF-8 con BOM | `05_MenuPerfilesUsuario_Auditoria_Rollback.sql` (antes del rollback del 04) | 1.4 | ✅ ejecutado en desa (2026-12-11) |
| 06 | `06_Submenu_Auditoria.sql` | `bo.tbl_Submenu`: "Auditoría" (`auditoria`) bajo `calibrador` | Datos | NUEVO (re-ejecutable). **Se ejecuta en desa hasta la A.3**, cuando exista la pantalla. UTF-8 con BOM | `06_Submenu_Auditoria_Rollback.sql` | 1.4 | ✅ ejecutado en desa (2026-12-11), antes de la A.3 |
| 07 | `07_Calibrador.Fn_PermisosAuditoria.sql` | `Calibrador.Fn_PermisosAuditoria` | Función en línea | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Matriz de permisos por perfil (real). Depende del 04. UTF-8 con BOM | `07_Calibrador.Fn_PermisosAuditoria_Rollback.sql` | A.1 | ✅ ejecutado y probado en desa (2026-12-11) |
| 08 | `08_Calibrador.Sps_PermisosAuditoria.sql` | `Calibrador.Sps_PermisosAuditoria` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Real. UTF-8 con BOM | `08_Calibrador.Sps_PermisosAuditoria_Rollback.sql` | A.1 | ✅ ejecutado y probado en desa (2026-12-11) |
| 09 | `09_Calibrador.Sps_IndicadoresMuestra.sql` | `Calibrador.Sps_IndicadoresMuestra` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Real: depende de 07, 26 y 03. UTF-8 con BOM | `09_Calibrador.Sps_IndicadoresMuestra_Rollback.sql` | A.1, A.4.1 | Escrito, pendiente de ejecutar y probar (el esqueleto se probó el 2026-12-11) |
| 10 | `10_Calibrador.Sps_ConfiguracionVigente.sql` | `Calibrador.Sps_ConfiguracionVigente` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Real: última configuración de hoy o la predeterminada. Depende de 07 y 03. UTF-8 con BOM | `10_Calibrador.Sps_ConfiguracionVigente_Rollback.sql` | A.1, A.4.2 | Escrito, pendiente de ejecutar y probar (el esqueleto se probó el 2026-12-11) |
| 11 | `11_Calibrador.Spi_ConfiguracionMuestra.sql` | `Calibrador.Spi_ConfiguracionMuestra` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Real: valida con lo disponible de 26 y guarda. Depende de 07, 26 y 03. UTF-8 con BOM | `11_Calibrador.Spi_ConfiguracionMuestra_Rollback.sql` | A.1, A.4.2 | Escrito, pendiente de ejecutar y probar (el esqueleto se probó el 2026-12-11) |
| 12 | `12_Calibrador.Sps_HistorialConfiguraciones.sql` | `Calibrador.Sps_HistorialConfiguraciones` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Real: lee la tabla con los nombres de `dbo.tbl_Usuarios`. Depende de 07 y 03. UTF-8 con BOM | `12_Calibrador.Sps_HistorialConfiguraciones_Rollback.sql` | A.1, A.4.2 | Escrito, pendiente de ejecutar y probar (el esqueleto se probó el 2026-12-11) |
| 13 | `13_Calibrador.Spp_GenerarMuestra.sql` | `Calibrador.Spp_GenerarMuestra` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: valida y no escribe. UTF-8 con BOM | `13_Calibrador.Spp_GenerarMuestra_Rollback.sql` | A.1 | ✅ ejecutado y probado en desa (2026-12-11) |
| 14 | `14_Calibrador.Sps_CalibradoresDisponibles.sql` | `Calibrador.Sps_CalibradoresDisponibles` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: datos de ejemplo. UTF-8 con BOM | `14_Calibrador.Sps_CalibradoresDisponibles_Rollback.sql` | A.1 | ✅ ejecutado y probado en desa (2026-12-11) |
| 15 | `15_Calibrador.Spp_AsignarFolios.sql` | `Calibrador.Spp_AsignarFolios` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: valida y no escribe. UTF-8 con BOM | `15_Calibrador.Spp_AsignarFolios_Rollback.sql` | A.1 | ✅ ejecutado y probado en desa (2026-12-11) |
| 16 | `16_Calibrador.Sps_MuestreoDiario.sql` | `Calibrador.Sps_MuestreoDiario` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: datos de ejemplo; lee el catálogo de estatus. UTF-8 con BOM | `16_Calibrador.Sps_MuestreoDiario_Rollback.sql` | A.1 | ✅ ejecutado y probado en desa (2026-12-11) |
| 17 | `17_Calibrador.Sps_ExpedienteAuditoria.sql` | `Calibrador.Sps_ExpedienteAuditoria` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: datos de ejemplo; lee los catálogos. Depende de 01 y 07. UTF-8 con BOM | `17_Calibrador.Sps_ExpedienteAuditoria_Rollback.sql` | B.1 | ✅ ejecutado y probado en desa (2026-12-14); ejemplo ajustado (folios pares sin Enrolamiento) y probado; ajuste de la C.1 (mismas columnas) probado |
| 18 | `18_Calibrador.Sps_ArchivoExpediente.sql` | `Calibrador.Sps_ArchivoExpediente` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: todos los folios apuntan al folio de desa `10000479` (`@RegistroTraspasoEjemplo`); **no se libera así**. UTF-8 con BOM | `18_Calibrador.Sps_ArchivoExpediente_Rollback.sql` | B.1 | ✅ ejecutado y probado en desa (2026-12-14); ejemplo ajustado (folios pares sin Enrolamiento) y probado |
| 19 | `19_Calibrador.Sps_DatosCapturadosDocumento.sql` | `Calibrador.Sps_DatosCapturadosDocumento` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: datos de ejemplo. UTF-8 con BOM | `19_Calibrador.Sps_DatosCapturadosDocumento_Rollback.sql` | B.1 | ✅ ejecutado y probado en desa (2026-12-14); ejemplo ajustado (folios pares sin Enrolamiento) y probado |
| 20 | `20_Calibrador.Spi_EvaluacionDocumento.sql` | `Calibrador.Spi_EvaluacionDocumento` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: valida y no escribe. UTF-8 con BOM | `20_Calibrador.Spi_EvaluacionDocumento_Rollback.sql` | B.1 | ✅ ejecutado y probado en desa (2026-12-14); ejemplo ajustado (folios pares sin Enrolamiento) y probado; ajuste de la C.1 (mismas columnas) probado |
| 21 | `21_Calibrador.Sps_GeolocalizacionFolio.sql` | `Calibrador.Sps_GeolocalizacionFolio` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: datos de ejemplo; lee los catálogos. Depende de 01 y 07. UTF-8 con BOM | `21_Calibrador.Sps_GeolocalizacionFolio_Rollback.sql` | C.1 | ✅ ejecutado y probado en desa (2026-12-14) |
| 22 | `22_Calibrador.Spi_MarcajeGeolocalizacion.sql` | `Calibrador.Spi_MarcajeGeolocalizacion` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: valida y no escribe. Depende de 01 y 07. UTF-8 con BOM | `22_Calibrador.Spi_MarcajeGeolocalizacion_Rollback.sql` | C.1 | ✅ ejecutado y probado en desa (2026-12-14) |
| 23 | `23_Calibrador.Spu_FinalizarAuditoria.sql` | `Calibrador.Spu_FinalizarAuditoria` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: valida y no escribe. Depende de 01 y 07. UTF-8 con BOM | `23_Calibrador.Spu_FinalizarAuditoria_Rollback.sql` | C.1 | ✅ ejecutado y probado en desa (2026-12-14) |
| 24 | `24_Calibrador.Spu_ReabrirFolio.sql` | `Calibrador.Spu_ReabrirFolio` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: valida y no escribe. Depende de 07. UTF-8 con BOM | `24_Calibrador.Spu_ReabrirFolio_Rollback.sql` | C.1 | ✅ ejecutado y probado en desa (2026-12-14) |
| 25 | `25_Calibrador.Sps_ReporteAuditorias.sql` | `Calibrador.Sps_ReporteAuditorias` | SP | NUEVO (re-ejecutable: CREATE si no existe y ALTER). Esqueleto: datos de ejemplo; lee el catálogo de estatus. Depende de 01 y 07. UTF-8 con BOM | `25_Calibrador.Sps_ReporteAuditorias_Rollback.sql` | D.1 | ✅ probado (2026-12-15) |
| 26 | `26_Calibrador.Fn_UniversoMuestra.sql` | `Calibrador.Fn_UniversoMuestra` | Función en línea | NUEVO (re-ejecutable). Universo de la muestra. **Se ejecuta antes del 09.** UTF-8 con BOM | `26_Calibrador.Fn_UniversoMuestra_Rollback.sql` (después de los rollbacks 09, 11 y 13) | A.4.1 | Escrito, pendiente de ejecutar y probar |

## API – `Api_PlataformaComercialOperativa`
| Archivo / componente | Acción | Tarea | Estado |
|---|---|---|---|
| `Controllers/CalibradorPermisosController.cs` (`api/calibrador/permisos`), `CalibradorGeneracionMuestreoController.cs` (`api/calibrador/generacion-muestreo`, 7 endpoints), `CalibradorMuestreoDiarioController.cs` (`api/calibrador/muestreo-diario`) y `CalibradorAuditoriaRespuesta.cs` (respuesta común) | NUEVO | A.2 | ✅ compilado y probado en desa (2026-12-14), AFI-982 |
| `.Datos/Repositorios/Calibrador/`: `PermisosAuditoriaRepositorio`, `GeneracionMuestreoRepositorio`, `MuestreoDiarioRepositorio`, `ParametrosAuditoria` | NUEVO | A.2 | ✅ compilado y probado en desa (2026-12-14), AFI-982 |
| `.Dominio`: interfaces en `Repositorios/Calibrador/`; `Request`, `Response`, `Entidades` y `StoreProcedures` en `Calibrador/Permisos`, `Calibrador/GeneracionMuestreo` y `Calibrador/MuestreoDiario` | NUEVO | A.2 | ✅ compilado y probado en desa (2026-12-14), AFI-982 |
| `Servicios/ServiciosExtension.cs` | MODIFICADO: 3 líneas `AddScoped` de los repositorios nuevos | A.2 | ✅ compilado y probado en desa (2026-12-14), AFI-982 |
| `Controllers/CalibradorExpedienteController.cs` (`api/calibrador/expediente`, 5 endpoints; `/archivo` responde el binario) | NUEVO | B.2 | ✅ compilado y probado en desa (2026-12-14), AFI-987 |
| `.Datos/Repositorios/Calibrador/ExpedienteAuditoriaRepositorio.cs`. Llama también a `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle` y `dbo.Sps_Video_ObtieneScript` (existentes, sin cambios) y lee el share: la cuenta del API necesita los tres permisos | NUEVO | B.2 | ✅ compilado y probado en desa (2026-12-14), AFI-987 |
| `.Dominio`: `IExpedienteAuditoriaRepositorio`; `Request`, `Response`, `Entidades` y `StoreProcedures` en `Calibrador/Expediente` | NUEVO | B.2 | ✅ compilado y probado en desa (2026-12-14), AFI-987 |
| `Servicios/ServiciosExtension.cs` (1 línea `AddScoped`) y `Controllers/CalibradorAuditoriaRespuesta.cs` (`EsErrorTecnico`, sin cambio de comportamiento) | MODIFICADO | B.2 | ✅ compilado y probado en desa (2026-12-14), AFI-987 |
| `CalibradorExpedienteController.cs` (4 endpoints más: `geolocalizacion`, `marcaje-geolocalizacion`, `finalizar`, `reabrir`), `ExpedienteAuditoriaRepositorio.cs` e `IExpedienteAuditoriaRepositorio.cs` | MODIFICADO | C.2 | ✅ compilado y probado en desa (2026-12-14) |
| `.Dominio`, en `Calibrador/Expediente`: `GeolocalizacionComparacion`, `GeolocalizacionDocumento`, `MarcajeGeolocalizacionRequest`, `GeolocalizacionFolioResponse`, `SpsGeolocalizacionFolio`, `SpCierreExpediente` | NUEVO | C.2 | ✅ compilado y probado en desa (2026-12-14) |
| `Controllers/CalibradorReporteAuditoriasController.cs` (`POST consulta` y `POST exportar`, `api/calibrador/reporte-auditorias`) y `.Datos/Repositorios/Calibrador/ReporteAuditoriasRepositorio.cs` (llama a `Calibrador.Sps_ReporteAuditorias`; arma el Excel con ClosedXML) | NUEVO | D.2 | ✅ probado (2026-12-15) |
| `.Dominio`: `IReporteAuditoriasRepositorio`; `Request`, `Response`, `Entidades` y `StoreProcedures` en `Calibrador/ReporteAuditorias` | NUEVO | D.2 | ✅ probado (2026-12-15) |
| `Servicios/ServiciosExtension.cs` (1 línea `AddScoped`) | MODIFICADO | D.2 | ✅ probado (2026-12-15) |

## Front – `PlataformaComercialOperativa`
| Proyecto / archivo | Acción | Tarea | Estado |
|---|---|---|---|
| `apps/calibrador`: `core/layout/calibrador-layout` (filtra pestañas con los permisos) y `calibrador.routes.ts` (ruta `auditoria`) | MODIFICADO | A.3.1 | ✅ probado en desa (2026-12-14), AFI-983 |
| `shared/data-access/permisos-auditoria.service.ts`; `features/auditoria/pages/auditoria-contenedor` y `generacion-muestreo-page` (esta última provisional, se completa en A.3.2) | NUEVO | A.3.1 | ✅ probado en desa (2026-12-14), AFI-983 |
| `shared/styles/_tokens.scss` (mixin `botones-seccion`) y `reporte-detallado-contenedor.component.scss` (lo usa; mismo aspecto) | MODIFICADO | A.3.1 | ✅ probado en desa (2026-12-14), AFI-983 |
| `features/auditoria`: `data-access` (modelos y servicio), `ui/consulta-periodo`, `ui/tarjeta-muestra`, `modales/modal-configurar-muestra`, `modales/modal-historial-configuraciones` y `generacion-muestreo-page` | NUEVO | A.3.2 | ✅ probado en desa (2026-12-14) |
| `shared/utils/ejecutar-peticion.ts` y `shared/utils/fechas.ts` | NUEVO | A.3.2 | ✅ probado en desa (2026-12-14) |
| `shared/styles/_tokens.scss` (colores ámbar; mixins `campo`, `input-fecha`, `modal`) y `filtros-reporte-detallado` (usa las piezas compartidas; mismo comportamiento) | MODIFICADO | A.3.2 | ✅ probado en desa (2026-12-14) |
| `features/auditoria`: `muestreo-diario` (modelos y servicio), `ui/tabla-folios`, `modales/modal-asignar-folios` | NUEVO | A.3.3 | ✅ probado en desa (2026-12-14) |
| `features/auditoria`: `generacion-muestreo-page`, `tarjeta-muestra` (botón Generar) y `generacion-muestreo.service` (generar, calibradores, asignar); `_tokens.scss` (colores de estatus y mixin `etiqueta-estatus`) | MODIFICADO | A.3.3 | ✅ probado en desa (2026-12-14) |
| `shared/styles/_tokens.scss` (`$peso-fuerte` 500, el máximo de Roboto que carga el shell), `paginador`, `tabla-reporte-detallado` y estilos de Auditoría: letra más limpia. Cambia también el aspecto de Consulta general | MODIFICADO | A.3.3 | ✅ probado en desa (2026-12-14) |
| `features/auditoria`: `pages/muestreo-diario-page` y `ui/filtros-muestreo-diario` (bandeja, HU-05) | NUEVO | B.3.1 | ✅ probado en desa (2026-12-14) |
| `calibrador.routes.ts` (ruta `muestreo-diario`), `auditoria-contenedor` (botón Muestreo diario; Generación de muestreo se oculta sin permiso), `generacion-muestreo-page` (sin permiso manda a la bandeja), `tabla-folios` (columna Acción en la bandeja) y `muestreo-diario.models.ts` (filtros) | MODIFICADO | B.3.1 | ✅ probado en desa (2026-12-14) |
| `features/auditoria`: `pages/expediente-page`, `ui/lista-documentos`, `ui/visor-documento`, `ui/panel-evaluacion`, `ui/hallazgos-folio` y `data-access/expediente` (modelos y servicio) | NUEVO | B.3.2 | ✅ probado en desa (2026-12-14) |
| `calibrador.routes.ts` (ruta `muestreo-diario/:idMuestraFolio`), `tabla-folios` (enlace *Auditar expediente*) y `_tokens.scss` (rojo y amarillo claros; mixins `estatus-auditoria` y `etiqueta-riesgo`) | MODIFICADO | B.3.2 | ✅ probado en desa (2026-12-14) |
| `features/auditoria/data-access/visor-expediente.service.ts`: archivos del folio en memoria, datos capturados y script | NUEVO | B.3.3 | ✅ probado en desa (2026-12-14) |
| `features/auditoria`: `ui/visor-documento` (las 5 plantillas, zoom, video y PDF sin descarga), `pages/expediente-page` (adelanta el siguiente pendiente) y `expediente.models.ts`. Usa `@meddv/ngx-pinch-zoom` y `ngx-extended-pdf-viewer`, ya instalados | MODIFICADO | B.3.3 | ✅ probado en desa (2026-12-14) |
| `features/auditoria`: `ui/tabla-geolocalizacion`, `ui/comparacion-evidencia` (pregunta de riesgo y Guardar Marcaje) y `ui/mapa-evidencia` (lugar del mapa, C.6) | NUEVO | C.3.1 | ✅ probado en desa (2026-12-14) |
| `pages/expediente-page` (pestaña Geolocalización de documentos), `expediente.models.ts` y `expediente.service.ts` (geolocalización y marcaje) | MODIFICADO | C.3.1 | ✅ probado en desa (2026-12-14) |
| `shared/utils/confirmar-peticion.ts` (pregunta y, si se acepta, ejecuta la petición) | NUEVO | C.3.2 | ✅ probado en desa (2026-12-14) |
| `pages/expediente-page` (Finalizar auditoría con confirmación y regreso a la bandeja; se espera mientras haya un Sí sin guardar), `ui/comparacion-evidencia` (avisa el Sí sin guardar), `ui/tabla-folios`, `pages/generacion-muestreo-page` y `pages/muestreo-diario-page` (Reabrir con confirmación) y `expediente.service.ts` (finalizar y reabrir) | MODIFICADO | C.3.2 | ✅ probado en desa (2026-12-14) |
| `features/reporte-auditorias`: `data-access` (modelos y servicio), `ui/filtros-reporte-auditorias`, `ui/tabla-reporte-auditorias` y `pages/reporte-auditorias-page` (HU-08) | NUEVO | D.3 | ✅ probado (2026-12-15) |
| `calibrador.routes.ts` (ruta `reporte-detallado/reporte-auditorias`), `reporte-detallado-contenedor` (botón *Reporte de auditorías* solo con `verReporteAuditorias`) y `generacion-muestreo-page` (*Ver Reporte de Auditorías* con `puedeVerReporte`) | MODIFICADO | D.3 | ✅ probado (2026-12-15) |

## Historial
| Fecha | Cambio | Tarea |
|---|---|---|
| 2026-12-11 | Manifiesto propio del pedido, separado del de Reporte Detallado; numeración desde 01 | 0.5 |
| 2026-12-11 | Scripts 01 (catálogos de Auditoría con Ids fijos; `CHECK` de `PlantillaVisor` y `UNIQUE` en hallazgos y observaciones) y 02 (4 parámetros `AUD_*`) con sus rollbacks. Escritos, pendientes de ejecutar en desa | 1.2 |
| 2026-12-11 | 01 y 02 ejecutados en desa por el dev | 1.2 |
| 2026-12-11 | Script 03 (6 tablas de negocio con sus reglas) y su rollback. Pruebas en `Pruebas/Fase1/03_Pruebas_Tablas_Auditoria.sql` (no se libera). Escrito, pendiente de ejecutar en desa | 1.3 |
| 2026-12-11 | 03 ejecutado y probado en desa por el dev | 1.3 |
| 2026-12-11 | Scripts 04 (perfiles 29 a 31), 05 (menú Calibrador para ellos) y 06 (submenú Auditoría, se ejecuta en la A.3) con sus rollbacks. Nombres de perfil con VoBo de Soluciones. Escritos, pendientes de ejecutar en desa | 1.4 |
| 2026-12-11 | 04, 05 y 06 ejecutados en desa por el dev; probado el acceso al menú Calibrador con el perfil nuevo. El 06 se adelantó a la A.3: en desa la pestaña Auditoría aparece sin pantalla hasta entonces | 1.4 |
| 2026-12-11 | Scripts 07 (`Fn_PermisosAuditoria`) a 16 (SPs del flujo A con datos de ejemplo) con sus rollbacks; contrato de SPEC §10.A con VoBo. Pruebas en `Pruebas/FlujoA/A1_Pruebas_SPs_Muestreo.sql` (no se libera). Escritos, pendientes de ejecutar en desa | A.1 |
| 2026-12-11 | 07 a 16 ejecutados en desa por el dev; pruebas de `Pruebas/FlujoA/A1_Pruebas_SPs_Muestreo.sql` corridas | A.1 |
| 2026-12-11 | API: 3 controladores (permisos, generación de muestreo, muestreo diario), repositorios y clases del flujo A; registro en `ServiciosExtension.cs`. Escrito, pendiente compilar y probar en Swagger | A.2 |
| 2026-12-14 | API del flujo A compilado y probado en Swagger por el dev; commit `9a474f3` | A.2 |
| 2026-12-14 | Front: pestaña Auditoría, sus 4 botones y visibilidad por permisos. Escrito, pendiente compilar y probar | A.3.1 |
| 2026-12-14 | A.3.1 probada en desa. Front: consulta, indicadores, tarjetas y modales Configurar e Historial; script 12 con los textos del mockup. Escrito, pendiente ejecutar, compilar y probar | A.3.2 |
| 2026-12-14 | A.3.2 probada en desa. Front: Generar Muestra, tabla Folios con orden y paginado, y modal Asignar. Escrito, pendiente compilar y probar | A.3.3 |
| 2026-12-14 | A.3.3 probada en desa; pantalla comparada con la HU-04 y el Figma. Esqueleto del flujo A cerrado | A.3 |
| 2026-12-14 | Scripts 01 y 03 corregidos (documentos con llave propia: 14) y scripts 17 a 20 con sus rollbacks. Pruebas en `Pruebas/FlujoB/B1_Pruebas_SPs_Expediente.sql` y `03_Pruebas_Tablas_Auditoria.sql` (no se liberan). Escrito, pendiente de ejecutar en desa | B.1 |
| 2026-12-14 | Scripts 01 y 18: columna `Consecutivo` (en documental la INE es la clave `08`: 1 anverso, 2 reverso). Escrito, pendiente de ejecutar en desa | B.1 |
| 2026-12-14 | B.1 probada por el dev en desa: scripts 01 y 03 corregidos y 17 a 20, con los resultados esperados de `Pruebas/03_…` y `Pruebas/B1_…` | B.1 |
| 2026-12-14 | API: expediente, datos capturados, evaluación, script del video y archivo en binario. Escrito, pendiente compilar y probar | B.2 |
| 2026-12-14 | API de la B.2 compilado y probado por el dev (commit `7269b95`, AFI-987) | B.2 |
| 2026-12-14 | Front: bandeja Muestreo diario con filtros, orden y paginado. *Auditar expediente* se habilita en la B.3.2. Escrito, pendiente compilar y probar | B.3.1 |
| 2026-12-14 | Front: pantalla del expediente (encabezado, contador, lista, diagnóstico IA, evaluación y hallazgos) y *Auditar expediente* habilitado. Escrito, pendiente compilar y probar | B.3.2 |
| 2026-12-14 | B.3.1 y B.3.2 probadas por el dev. Front: visor con las 5 plantillas. Script 17: los documentos que usan el mismo archivo devuelven el mismo `IdDocumentoArchivo` (mismas columnas). Escrito, pendiente ejecutar el 17, compilar y probar | B.3.3 |
| 2026-12-14 | B.3.3 probada por el dev; esqueleto del flujo B cerrado. Scripts 17 a 20: los folios de ejemplo pares salen sin Enrolamiento, como un documento que la IA no analizó. Mismas columnas. Escrito, pendiente volver a ejecutar | B.3 |
| 2026-12-14 | Scripts 17 a 20 con el ejemplo ajustado, probados por el dev. Contrato del flujo C propuesto (SPEC §10.C); sin scripts nuevos todavía | B.3, C.1 |
| 2026-12-14 | Contrato del flujo C con VoBo. Scripts 21 a 24 (geolocalización, marcaje, finalizar y reabrir) con datos de ejemplo. Script 17: `PuedeFinalizar` y la marca de geolocalización en la etiqueta y en hallazgos; script 20: folios 60 a 65 sin pendientes. Escrito, pendiente ejecutar y probar | C.1 |
| 2026-12-14 | C.1 probada por el dev. API: geolocalización, marcaje, finalizar y reabrir. Escrito, pendiente compilar y probar | C.2 |
| 2026-12-14 | C.2 compilada y probada por el dev. Front: pestaña Geolocalización de documentos (tabla, tarjetas, lugar del mapa, pregunta de riesgo y Guardar Marcaje). Escrito, pendiente compilar y probar | C.3.1 |
| 2026-12-14 | C.3.1 probada por el dev. Front: Finalizar auditoría con confirmación y regreso a la bandeja, y Reabrir con confirmación en Generación de muestreo y Muestreo diario. Escrito, pendiente compilar y probar | C.3.2 |
| 2026-12-14 | C.3.2 probada por el dev: esqueleto del flujo C cerrado (falta el mapa, C.6) | C.3.2 |
| 2026-12-14 | Contrato del flujo D con VoBo (SPEC §10.D). Script 25 `Sps_ReporteAuditorias` (esqueleto) con su rollback y pruebas D1. Escrito, pendiente ejecutar y probar | D.1 |
| 2026-12-15 | API del reporte de auditorías: consulta y exportar a Excel. Escrito, pendiente compilar y probar | D.2 |
| 2026-12-15 | Front: pantalla *Reporte de auditorías* (filtros, tabla con orden y paginado, Exportar a Excel), botón en *Reporte Detallado* y *Ver Reporte de Auditorías* habilitado. Escrito, pendiente compilar y probar | D.3 |
| 2026-12-15 | D.3 probada por el dev. Ajuste: la pestaña activa del layout sigue a la URL, para que los botones que cambian de submenú (*Ir a Generación de muestreo*, *Ver Reporte de Auditorías*) marquen la pestaña correcta. Escrito, pendiente compilar y probar | D.3 |
| 2026-12-15 | Para QA de diseño en desaiis01: `Pruebas/QA/QA_Cambiar_Perfil.sql` (cambia el perfil del usuario que lo ejecuta; no se libera) y `Docs/QA_Guia_Pruebas_Diseno.md`. Script probado por el dev en desaiis01 (2026-12-15); guía publicada en Confluence | — |
| 2026-12-16 | Script 26 `Fn_UniversoMuestra` y 09 con cifras y días usados reales (incluye cancelados por la IA, DEC-A19). Pruebas en `Pruebas/FlujoA/A4_Pruebas_Indicadores.sql`. Escrito, pendiente de ejecutar en desa | A.4.1 |
| 2026-12-17 | Scripts 10, 11 y 12 con la configuración real (vigente, guardar y reutilizar, historial). Pruebas en `Pruebas/FlujoA/A4_Pruebas_Configuracion.sql`. Las pruebas pasaron a subcarpetas: `Fase1`, `FlujoA` (con `Produccion`), `FlujoB`, `FlujoC`, `FlujoD` y `QA`. Escrito, pendiente de ejecutar en desa | A.4.2 |
