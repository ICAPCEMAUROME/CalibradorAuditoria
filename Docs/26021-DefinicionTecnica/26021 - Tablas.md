# 26021 \- Tablas

> **Borrador para revisión.**

# Resumen de Tablas (Desarrollo)

El módulo de Auditoría trae un esquema propio, `Aud`, en `ICAP_Afiliacion`, con la configuración de la muestra y su historial, la muestra y sus folios, la evaluación por documento, el marcaje de riesgo, la bitácora de estatus y sus catálogos. No cambia la estructura de ninguna tabla existente: en tablas existentes solo agrega filas por script (parámetros, perfiles y menú; ver "26021 - Datos", secciones 6 y 7).

Convención: esquema `Aud`, prefijo `tbl_` y `tbl_Cat` para catálogos; llave `Id{Nombre} INT IDENTITY` salvo en catálogos, cuyo Id se fija en el script para que sea el mismo en desa, QA y producción. El folio se liga por `RegistroTraspasoId` (`dbo.tbl_Solicitud_RegistroTraspaso`) y las personas por nómina (`INT`, como `dbo.tbl_Usuarios.Nomina`). Tipos compatibles con SQL Server 2012 (piso del proyecto de BD, `Sql110`). Estado en desa: no creadas (borrador del 2026-12-07). Scripts de creación y reversa por ambiente en la sección final (H1).

Rutas de lo existente relativas a la raíz de su repo: BD es `ICAP_Afiliacion` (`81cdb1f`); BO-despliegue es `backoffice` (`docs/despliegue/`).

## Esquema `Aud`

### Tablas nuevas

- `Aud.tbl_CatEstatusAuditoria` (D1): Pendiente, En revisión, Finalizado.
- `Aud.tbl_CatEstatusDocumento` (D1): Pendiente, Registrado, Evaluado.
- `Aud.tbl_CatTipoHallazgo` (D1): los 20 tipos de hallazgo de la HU-06.
- `Aud.tbl_CatObservacionMarcaje` (D1): las 6 observaciones de marcaje de la HU-06.
- `Aud.tbl_CatDocumentoExpediente` (D2): los 15 documentos de la HU-06 con su pantalla IA y tipo de trámite (no nombrado en la estimación: hallazgo HB-12).
- `Aud.tbl_ConfiguracionMuestra` (B3): configuraciones personalizadas y su historial.
- `Aud.tbl_Muestra` (B5): cada muestra generada, su periodo y la configuración usada.
- `Aud.tbl_MuestraFolio` (B5): folios de cada muestra, resultado IA, estatus de auditoría y asignación (B8).
- `Aud.tbl_EvaluacionDocumento` (D1): evaluación del calibrador por documento, con historial.
- `Aud.tbl_MarcajeFolio` (D1): marcajes de riesgo del folio, de revisión documental (D6) y de geolocalización (E4).
- `Aud.tbl_BitacoraEstatusFolio` (D1): cada cambio de estatus o asignación del folio (B5, B8, D6, F1).
- `Aud.tbl_DisponibilidadCalibrador` (B8): bandera de disponibilidad por usuario. **Fuera de la estimación** (hallazgo HB-01, pregunta P-08); se diseña para que B8 tenga de dónde leer.

### Tablas existentes que cambian

Ninguna cambia de estructura. Reciben filas nuevas por script (H1), con su reversa:

- `dbo.tbl_Catalogo_Parametros` (B3, B5, E1, A2): 13 claves `AUD_*` ("26021 - Datos", sección 6). Se insertan por clave si no existen; la reversa borra por clave.
- `dbo.tbl_Catalogo_PerfilesUsuario` (A1): `Coordinador A`, `Coordinador B`, `Calibrador`. `PerfilUsuarioId` es `IDENTITY`: el Id real se guarda en los parámetros `AUD_PERFIL_*`, así ningún SP depende de que sea igual en cada ambiente.
- `bo.tbl_MenuPerfilesUsuario` (A1): una fila por perfil nuevo hacia el menú Calibrador (`PerfilUsuarioId` como texto, la columna es `VARCHAR(40)`).
- `bo.tbl_Submenu` (A1): Auditoría y Reporte detallado bajo el menú Calibrador, solo si no existen (S-01).

### Tablas existentes que se usan sin cambios

| **Tabla / objeto** | **Columnas que se leen** | **Quién la lee** | **Definición** |
| --- | --- | --- | --- |
| `dbo.tbl_Solicitud_RegistroTraspaso` | `RegistroTraspasoId`, `FolioSolicitud`, `NSS`, `TipoTramiteId`, `EstatusId`, `UsuarioCreacion`, `FechaCreacion`, `IdOrigenTramite` | B1, B5, C1, D2, G1 | BD `ICAP_Afiliacion/dbo/Tables/tbl_Solicitud_RegistroTraspaso.sql:2-44` |
| `dbo.Fn_ObtenerFechaFirmaSolicitud` (función) | Fecha firma por `RegistroTraspasoId` | B1, B5 | BD `ICAP_Afiliacion/dbo/Functions/Fn_ObtenerFechaFirmaSolicitud.sql:2` |
| `dbo.tbl_Bitacora_GeolocalizacionFirmas` | `RegistroTraspasoId`, `ClaveDocumento`, `Geolocalizacion` (texto "latitud,longitud"), `Fecha` | E1 (coordenadas por documento firmado); la función de fecha firma | BD `ICAP_Afiliacion/dbo/Tables/tbl_Bitacora_GeolocalizacionFirmas.sql:1-11` |
| `dbo.tbl_OrigenTramite` | `IdOrigenTramite`, `OrigenTramite`, `Activo` | B1, B5, C1 | BD `ICAP_Afiliacion/dbo/Tables/tbl_OrigenTramite.sql:1-6` |
| `dbo.tbl_Investigacion_PromotorRiesgo` | `Nomina`, `FechaVigencia` | B5 (exclusión de AP marcado) | BD `ICAP_Afiliacion/dbo/Tables/tbl_Investigacion_PromotorRiesgo.sql:1-8` |
| `dbo.tbl_Usuarios` | `UsuarioId`, `Nomina`, `Nombre`, `ApellidoPaterno`, `ApellidoMaterno`, `PerfilUsuarioId`, `Activo` | A2, B8, C1 | BD `ICAP_Afiliacion/dbo/Tables/tbl_Usuarios.sql:1-15` |
| `dbo.tbl_Especialistas` | `Nomina`, `Nombre`, `ApellidoPaterno`, `ApellidoMaterno`, `CveSucursal` | B5, D2, G1 (AP, su sucursal) | BD `ICAP_Afiliacion/dbo/Tables/tbl_Especialistas.sql:1-21` |
| `dbo.tbl_Catalogo_Sucursales` | `CveSucursal`, `Descripcion`, `CveZona` | B5, D2, G1 | BD `ICAP_Afiliacion/dbo/Tables/tbl_Catalogo_Sucursales.sql:1-10` |
| `dbo.tbl_Catalogo_Zonas` | `CveZona`, `Descripcion` | B5, D2, G1 | BD `ICAP_Afiliacion/dbo/Tables/tbl_Catalogo_Zonas.sql:1-6` |
| `dbo.Tbl_Dia_Inhabil` | `Dia_Inhabil` | B5 (festivos) | BD `ICAP_Afiliacion/dbo/Tables/Tbl_Dia_Inhabil.sql:1-7` |
| `dbo.tbl_Catalogo_TipoTramite` | `TipoTramiteId`, `Descripcion` | D2 | BD `ICAP_Afiliacion/dbo/Tables/tbl_Catalogo_TipoTramite.sql:1-5` |
| `dbo.tbl_Catalogo_Rechazos` | `ServicioId`, `ClaveRechazo` | B5 (claves 026, 027, 494; ver pregunta P-05) | BD `ICAP_Afiliacion/dbo/Tables/tbl_Catalogo_Rechazos.sql:1-9` |
| `dbo.tbl_Catalogo_Parametros` | `Clave`, `Valor` | Todos los SPs `Aud.*` | BD `ICAP_Afiliacion/dbo/Tables/tbl_Catalogo_Parametros.sql:1-7` |
| `dbo.tbl_Catalogo_PerfilesUsuario` | `PerfilUsuarioId`, `Descripcion` | A2, B8 | BD `ICAP_Afiliacion/dbo/Tables/tbl_Catalogo_PerfilesUsuario.sql:1-5` |
| `Geo.tbl_TramiteGeolocalizacion` | `RegistroTraspasoId`, `idGeolocalizacionProceso`, `Latitud`, `Longitud`, `FechaCreacion` | E1 | BD `ICAP_Afiliacion/Geo/Tables/tbl_TramiteGeolocalizacion.sql:1-11` |
| `Geo.tbl_GeolocalizacionProceso` | `idGeolocalizacionProceso`, `GeolocalizacionProceso` | E1 | BD `ICAP_Afiliacion/Geo/Tables/tbl_GeolocalizacionProceso.sql:1-5` |
| `ValidacionIA.tbl_ValidacionIA` | `IdValidacionIA`, `RegistroTraspasoId`, `IdPantalla`, `IdEstadoResultadoIA`, `Diagnostico`, `InconsistenciaDatos` | B1, B5, D2 | Sin `CREATE` en ningún repo; columnas leídas de su uso en BO-despliegue `docs/despliegue/2026-09-22/prioridad1/01_ALTER_PROCEDURE_Sps_ResumenDetalleDocumentos.sql:123-158` y `docs/despliegue/2026-11-03/prioridad1/01_EnviaCalibrador_Video_IdValidacionIA_459072.sql:18,50-53` (hallazgo HB-06) |
| `Cap.tbl_Pantallas` | `IdPantalla`, `DescripcionPantalla` | D2 (nombre del documento, mapeo) | Sin `CREATE` en ningún repo; uso en BO-despliegue `docs/despliegue/2026-09-22/prioridad1/01_ALTER_PROCEDURE_Sps_ResumenDetalleDocumentos.sql:124,149` |

El domicilio del AP con coordenadas no está en ninguna tabla leída (`dbo.tbl_Especialistas` no las tiene) (ver pregunta P-10).

---

## Detalle de tablas nuevas

### `Aud.tbl_CatEstatusAuditoria` (D1)

| **Id** | **Valor** |
| --- | --- |
| 1 | Pendiente |
| 2 | En revisión |
| 3 | Finalizado |

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `IdEstatusAuditoria` | `TINYINT` | No | PK. Id fijo en el script |
| `EstatusAuditoria` | `VARCHAR(30)` | No | Texto a mostrar |
| `Activo` | `BIT` | No | Por omisión 1 |

### `Aud.tbl_CatEstatusDocumento` (D1)

| **Id** | **Valor** |
| --- | --- |
| 1 | Pendiente |
| 2 | Registrado |
| 3 | Evaluado |

Mismas columnas que el catálogo anterior: `IdEstatusDocumento TINYINT` PK, `EstatusDocumento VARCHAR(30)`, `Activo BIT`.

### `Aud.tbl_CatTipoHallazgo` (D1)

20 filas, Id 1 a 20, con el texto de la HU-06 ("26021 - Datos", sección 5.1).

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `IdTipoHallazgo` | `SMALLINT` | No | PK. Id fijo en el script |
| `TipoHallazgo` | `VARCHAR(100)` | No | Texto; índice único |
| `Orden` | `SMALLINT` | No | Orden en la lista |
| `Activo` | `BIT` | No | Por omisión 1. Para retirar una opción sin borrar evaluaciones que la usan |

### `Aud.tbl_CatObservacionMarcaje` (D1)

6 filas, Id 1 a 6 ("26021 - Datos", sección 5.2). Columnas: `IdObservacionMarcaje TINYINT` PK, `ObservacionMarcaje VARCHAR(100)` único, `Orden TINYINT`, `Activo BIT`.

### `Aud.tbl_CatDocumentoExpediente` (D2, hallazgo HB-12)

15 filas por tipo de trámite ("26021 - Datos", sección 5.3). El `IdPantalla` de cada documento se completa en desa leyendo `Cap.tbl_Pantallas` (ver pregunta P-13).

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `IdDocumentoExpediente` | `SMALLINT` | No | PK. Id fijo en el script |
| `Documento` | `VARCHAR(60)` | No | Nombre de la HU-06 |
| `IdPantalla` | `INT` | Sí | Pantalla IA (`Cap.tbl_Pantallas.IdPantalla`); `NULL` si la IA no valida el documento |
| `ClaveDocumento` | `VARCHAR(10)` | Sí | `ClaveDocumento` del expediente en `ICAP_Documental` con que la API pide el archivo (endpoint 12 de "26021 - APIs (REST)"); se mapea en desa con P-13 |
| `PlantillaVisor` | `VARCHAR(20)` | No | Plantilla de comparativa del visor (D5): `DATOS`, `FOTOGRAFIA`, `VIDEO`, `PDF` o `IMAGEN` ("26021 - Interfaz de Usuario", sección 3.4) |
| `TipoTramiteId` | `TINYINT` | No | `dbo.tbl_Catalogo_TipoTramite`. Índice único (`TipoTramiteId`, `IdDocumentoExpediente`) |
| `Orden` | `TINYINT` | No | Orden en la lista lateral |
| `Activo` | `BIT` | No | Por omisión 1 |

Sin llave foránea a `Cap.tbl_Pantallas` ni a tablas de `dbo`: el módulo no crea dependencias de esquema sobre tablas que no controla.

### `Aud.tbl_ConfiguracionMuestra` (B3)

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `IdConfiguracionMuestra` | `INT IDENTITY` | No | PK |
| `IdConfiguracionOrigen` | `INT` | Sí | FK a la misma tabla: configuración de la que se reutilizaron los parámetros |
| `EsReutilizada` | `BIT` | No | 1 si nació de "Reutilizar parámetros" |
| `IncluyeAPK` | `BIT` | No | Origen APK incluido |
| `IncluyeUEAP` | `BIT` | No | Origen UEAP incluido. `CHECK (IncluyeAPK = 1 OR IncluyeUEAP = 1)` |
| `FoliosAceptados` | `INT` | No | `CHECK (>= 0)` |
| `FoliosRechazados` | `INT` | No | `CHECK (>= 0)`. `CHECK (FoliosAceptados + FoliosRechazados > 0)` |
| `PeriodoDesde` | `DATE` | No | Periodo auditado (consulta al guardar) |
| `PeriodoHasta` | `DATE` | No | `CHECK (PeriodoHasta >= PeriodoDesde)` |
| `FechaVigencia` | `DATE` | No | Día en que rige; con `AUD_DIAS_CONFIG_PERSONALIZADA = 1` es la fecha de registro |
| `EnCurso` | `BIT` | No | 1 solo en la última guardada; el SP pone las demás en 0 |
| `NominaRegistro` | `INT` | No | Quién la guardó |
| `FechaRegistro` | `DATETIME` | No | Por omisión `GETDATE()` |

Índices: `IX_ConfiguracionMuestra_EnCurso_FechaVigencia` (`EnCurso`, `FechaVigencia`); `IX_ConfiguracionMuestra_FechaRegistro` (`FechaRegistro DESC`) para el historial.

### `Aud.tbl_Muestra` (B5)

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `IdMuestra` | `INT IDENTITY` | No | PK |
| `IdConfiguracionMuestra` | `INT` | Sí | FK `Aud.tbl_ConfiguracionMuestra`; `NULL` si se usó la predeterminada |
| `PeriodoDesde` | `DATE` | No | Primer día muestreado |
| `PeriodoHasta` | `DATE` | No | Último día muestreado. Los días entre las dos fechas quedan usados |
| `IncluyeAPK` | `BIT` | No | Copia de la configuración aplicada |
| `IncluyeUEAP` | `BIT` | No | Ídem |
| `AceptadosSolicitados` | `INT` | No | Cuota aplicada |
| `RechazadosSolicitados` | `INT` | No | Cuota aplicada |
| `AceptadosSeleccionados` | `INT` | No | Lo que se pudo tomar |
| `RechazadosSeleccionados` | `INT` | No | Ídem |
| `NominaGenera` | `INT` | No | Coordinador que la generó |
| `FechaGeneracion` | `DATETIME` | No | Por omisión `GETDATE()` |

Índices: `IX_Muestra_Periodo` (`PeriodoDesde`, `PeriodoHasta`) para validar días usados y para los días deshabilitados del calendario (B1). El traslape de periodos lo impide el SP con bloqueo de aplicación (no se puede expresar con un índice).

### `Aud.tbl_MuestraFolio` (B5, B8, F1)

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `IdMuestraFolio` | `INT IDENTITY` | No | PK |
| `IdMuestra` | `INT` | No | FK `Aud.tbl_Muestra` |
| `RegistroTraspasoId` | `INT` | No | FK `dbo.tbl_Solicitud_RegistroTraspaso`. Índice único: un folio entra a una sola muestra |
| `FolioSolicitud` | `VARCHAR(11)` | No | Copia para búsqueda y reporte |
| `FechaFirmaSolicitud` | `DATETIME` | No | Valor de `dbo.Fn_ObtenerFechaFirmaSolicitud` al generar (o `FechaCreacion`) |
| `DiaMuestra` | `DATE` | No | Día del periodo al que se cargó el folio |
| `NominaAP` | `INT` | No | AP del folio (ver pregunta P-12) |
| `IdOrigenTramite` | `INT` | No | APK o UEAP |
| `ResultadoIA` | `TINYINT` | No | 1 Aceptado, 2 Rechazado. `CHECK IN (1, 2)` |
| `IdPantallaRechazo` | `INT` | Sí | Tipo de documento rechazado que cubre el folio (regla "uno por tipo de documento") |
| `CveSucursal` | `VARCHAR(10)` | Sí | Sucursal del AP al generar |
| `CveZona` | `VARCHAR(10)` | Sí | Zona del AP al generar |
| `Region` | `CHAR(1)` | Sí | `N` Norte, `S` Sur según `AUD_ZONAS_NORTE` (ver pregunta P-06) |
| `IdEstatusAuditoria` | `TINYINT` | No | FK `Aud.tbl_CatEstatusAuditoria`. Por omisión 1 |
| `NominaAsignado` | `INT` | Sí | Calibrador o coordinador asignado (B8) |
| `FechaAsignacion` | `DATETIME` | Sí |  |
| `RespuestaRiesgoGeo` | `BIT` | Sí | `NULL` sin responder, 0 No, 1 Sí con marcaje guardado (E4) |
| `NumeroRevision` | `SMALLINT` | No | Por omisión 1; suma 1 al reabrir (F1) |
| `FechaFinalizacion` | `DATETIME` | Sí |  |
| `NominaFinaliza` | `INT` | Sí |  |

Índices: `UX_MuestraFolio_RegistroTraspasoId` (único); `IX_MuestraFolio_IdMuestra` (`IdMuestra`) `INCLUDE (IdEstatusAuditoria, NominaAsignado)`; `IX_MuestraFolio_Asignado` (`NominaAsignado`, `IdEstatusAuditoria`) para la bandeja del calibrador (C1); `IX_MuestraFolio_FechaFirma` (`FechaFirmaSolicitud DESC`) para el reporte (G1).

### `Aud.tbl_EvaluacionDocumento` (D1, la escribe D6)

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `IdEvaluacionDocumento` | `INT IDENTITY` | No | PK |
| `IdMuestraFolio` | `INT` | No | FK `Aud.tbl_MuestraFolio` |
| `IdDocumentoExpediente` | `SMALLINT` | No | FK `Aud.tbl_CatDocumentoExpediente` |
| `NumeroRevision` | `SMALLINT` | No | Revisión del folio en que se guardó |
| `ResultadoRevision` | `BIT` | No | 1 Correcto, 0 Incorrecto |
| `IdTipoHallazgo` | `SMALLINT` | Sí | FK `Aud.tbl_CatTipoHallazgo` |
| `ComentarioHallazgo` | `VARCHAR(500)` | Sí | Opcional |
| `MarcaRiesgo` | `BIT` | No | Por omisión 0. La observación va en `Aud.tbl_MarcajeFolio` |
| `IdEstatusDocumento` | `TINYINT` | No | FK `Aud.tbl_CatEstatusDocumento` (2 o 3) |
| `Vigente` | `BIT` | No | 1 la última; las anteriores quedan en 0 y se conservan |
| `NominaEvalua` | `INT` | No |  |
| `FechaEvaluacion` | `DATETIME` | No | Por omisión `GETDATE()` |

Restricciones: `CHECK (ResultadoRevision = 0 OR (IdTipoHallazgo IS NULL AND MarcaRiesgo = 0))`; `CHECK (ResultadoRevision = 1 OR IdTipoHallazgo IS NOT NULL OR MarcaRiesgo = 1)`. Índices: `UX_EvaluacionDocumento_Vigente` único filtrado (`IdMuestraFolio`, `IdDocumentoExpediente`) `WHERE Vigente = 1`; `IX_EvaluacionDocumento_Folio` (`IdMuestraFolio`, `NumeroRevision`).

### `Aud.tbl_MarcajeFolio` (D1, la escriben D6 y E4)

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `IdMarcajeFolio` | `INT IDENTITY` | No | PK |
| `IdMuestraFolio` | `INT` | No | FK `Aud.tbl_MuestraFolio` |
| `IdOrigenMarcaje` | `TINYINT` | No | 1 Revisión documental, 2 Geolocalización. `CHECK IN (1, 2)` |
| `IdEvaluacionDocumento` | `INT` | Sí | FK `Aud.tbl_EvaluacionDocumento` cuando el origen es 1 |
| `IdDocumentoEvidencia` | `SMALLINT` | Sí | FK `Aud.tbl_CatDocumentoExpediente`: documento de evidencia cuando el origen es 2 |
| `IdObservacionMarcaje` | `TINYINT` | No | FK `Aud.tbl_CatObservacionMarcaje` |
| `NominaAP` | `INT` | No | AP marcado (copia de `Aud.tbl_MuestraFolio.NominaAP`) |
| `NumeroRevision` | `SMALLINT` | No |  |
| `Vigente` | `BIT` | No | 0 cuando se reemplaza por una evaluación o respuesta nueva |
| `NominaRegistra` | `INT` | No |  |
| `FechaRegistro` | `DATETIME` | No | Por omisión `GETDATE()` |

Índices: `IX_MarcajeFolio_Folio` (`IdMuestraFolio`, `Vigente`); `IX_MarcajeFolio_AP` (`NominaAP`, `FechaRegistro DESC`) `WHERE Vigente = 1`, que deja lista la consulta por AP si entra la regla de 60 días (ver pregunta P-01).

### `Aud.tbl_BitacoraEstatusFolio` (D1)

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `IdBitacoraEstatusFolio` | `INT IDENTITY` | No | PK |
| `IdMuestraFolio` | `INT` | No | FK `Aud.tbl_MuestraFolio` |
| `Accion` | `VARCHAR(20)` | No | `GENERAR`, `ASIGNAR`, `INICIAR_REVISION`, `EVALUAR`, `FINALIZAR`, `REABRIR` |
| `IdEstatusAnterior` | `TINYINT` | Sí | FK `Aud.tbl_CatEstatusAuditoria` |
| `IdEstatusNuevo` | `TINYINT` | No | FK `Aud.tbl_CatEstatusAuditoria` |
| `NominaAsignadoNuevo` | `INT` | Sí | Para `ASIGNAR` |
| `NumeroRevision` | `SMALLINT` | No |  |
| `Nomina` | `INT` | No | Quién hizo la acción |
| `Fecha` | `DATETIME` | No | Por omisión `GETDATE()` |

Índice: `IX_BitacoraEstatusFolio_Folio` (`IdMuestraFolio`, `Fecha`). Solo inserción.

### `Aud.tbl_DisponibilidadCalibrador` (B8; fuera de la estimación, hallazgo HB-01)

| **Columna** | **Tipo** | **Nulo** | **Descripción** |
| --- | --- | --- | --- |
| `Nomina` | `INT` | No | PK |
| `Disponible` | `BIT` | No | 1 verde, 0 rojo |
| `NominaActualiza` | `INT` | No |  |
| `FechaActualizacion` | `DATETIME` | No | Por omisión `GETDATE()` |

Sin fila = disponible. Quién la mantiene y con qué pantalla no está en la estimación (ver pregunta P-08). Si la respuesta es que la disponibilidad sale de otro sistema, la tabla no se crea.

---

## Scripts por ambiente y reversa (H1)

Mismo patrón que los scripts de BO-despliegue (`docs/despliegue/{fecha}/prioridad1/` con `rollback/`): un archivo por objeto, numerados, que validan existencia antes de crear y avisan con `RAISERROR` si algo no está como se espera. Se aplican en desa, luego QA, luego producción.

| **Orden** | **Script** | **Reversa** |
| --- | --- | --- |
| 1 | `CREATE SCHEMA Aud` si no existe | `DROP SCHEMA Aud` (al final, con el esquema vacío) |
| 2 | Catálogos `Aud.tbl_Cat*` con sus filas (Id fijos) | `DROP TABLE` |
| 3 | Tablas `Aud.tbl_ConfiguracionMuestra`, `tbl_Muestra`, `tbl_MuestraFolio`, `tbl_EvaluacionDocumento`, `tbl_MarcajeFolio`, `tbl_BitacoraEstatusFolio` (y `tbl_DisponibilidadCalibrador` si se aprueba HB-01) con índices y llaves | `DROP TABLE` en orden inverso de llaves foráneas. En producción, antes del `DROP` se respalda el contenido (deja de ser reversible sin pérdida una vez que hay auditorías) |
| 4 | Filas de `dbo.tbl_Catalogo_PerfilesUsuario`, `bo.tbl_MenuPerfilesUsuario`, `bo.tbl_Submenu` (verifica por descripción, no por Id) | `DELETE` de esas filas por descripción; antes, confirmar que ningún `dbo.tbl_Usuarios` quedó con esos perfiles |
| 5 | Filas `AUD_*` de `dbo.tbl_Catalogo_Parametros`, con los Id reales de perfil | `DELETE` por clave |
| 6 | SPs `Aud.*` ("26021 - Procedimientos Almacenados") y `GRANT EXECUTE` | `DROP PROCEDURE` |
| 7 | Solo desa: datos de prueba (H3) | Script de borrado de datos de prueba |

Riesgo: los scripts no tocan tablas existentes salvo filas nuevas; la reversa no afecta a otros módulos mientras ningún usuario haya sido movido a los perfiles nuevos (ver pregunta P-14). Que los Id de perfil y menú sean distintos por ambiente se absorbe con los parámetros `AUD_PERFIL_*` (ver pregunta P-15).

## Preguntas abiertas de esta página

| Id | Pregunta | Responde (rol) | Efecto si no se responde | Bloquea | Supuesto de la estimación |
| --- | --- | --- | --- | --- | --- |
| P-01 | Regla de 60 días de la HU-06 (productividad del AP marcado a calibrador por 60 días naturales, sin acumular, reiniciando con una marca posterior). ¿Entra en este proyecto? ¿Se registra en `dbo.tbl_Investigacion_PromotorRiesgo` o en `Aud.tbl_MarcajeFolio`? | Operaciones y líder técnico | La marca queda solo en `Aud.tbl_MarcajeFolio`; no se construye el efecto de 60 días | No (fuera del total; decisión de alcance) | S-08: +24 a 40 h más QA si entra |
| P-02 | ¿Dónde está la definición vigente de los 8 SP que la API llama y no están en ningún repo (`ConfigPrevia.Sps_ObtenerCatalogosPrevia`, `ConfigPrevia.Spp_GuardarConfiguracionPrevia`, `ConfigPrevia.Sps_ObtenerConfiguracionPrevia`, `ConfigPrevia.Sps_ObtenerConfiguracionPreviaActual`, `AFM.Sps_ConsultaSAFRE_Automatico`, `com.Sps_ValidaClaveFortia`, `com.Sps_ConsultarExistenciaIdPuesto`, `com.Spu_BajaCategoriaTemporal`)? Igual para `ValidacionIA.tbl_ValidacionIA` y `Cap.tbl_Pantallas`, que este módulo sí lee | Líder técnico del equipo PCO y DBA | Las columnas de `ValidacionIA.tbl_ValidacionIA` se toman de su uso en scripts; un cambio no versionado rompe B1, B5 y D2 | No | Línea base, sección 4.7 de la investigación 03; sin S |
| P-05 | ¿En qué respuesta de ProceSAR vienen las claves 026, 027 y 494 y con qué `ServicioId` de `dbo.tbl_Catalogo_Rechazos`? | Equipo de datos de afiliación | No se puede aplicar la exclusión ProceSAR | Sí, B5 | S-12 (±4 h en B5) |
| P-06 | ¿Qué zonas son Norte y cuáles Sur? No hay atributo de región en `dbo.tbl_Catalogo_Zonas` | Operaciones | `Aud.tbl_MuestraFolio.Region` queda vacía y no hay balance | Sí, B5 y G1 | Sin S (hallazgo HB-03) |
| P-08 | ¿De dónde sale la disponibilidad del calibrador? Define si se crea `Aud.tbl_DisponibilidadCalibrador` y quién la mantiene | Operaciones | Todos disponibles | No | S-09 |
| P-10 | ¿Dónde están las coordenadas del domicilio del AP? | Operaciones y arquitectura | E1 sin coincidencia | Sí, E1 (y E2, E3) | S-03 |
| P-11 | ¿Cada documento tiene su propia fecha, hora y coordenadas de captura? `Geo.tbl_TramiteGeolocalizacion` las guarda por proceso; `dbo.tbl_Bitacora_GeolocalizacionFirmas` las guarda por documento firmado (`ClaveDocumento`). ¿Qué `ClaveDocumento` y qué proceso corresponden a cada uno de los 11 documentos de la HU-07? | Equipo de datos de afiliación | E1 muestra las coordenadas del proceso para todos los documentos | Sí, E1 | S-04 (±6 h en E1) |
| P-12 | ¿`UsuarioCreacion` de `dbo.tbl_Solicitud_RegistroTraspaso` es la nómina del AP? ¿Qué `IdOrigenTramite` son APK y UEAP? | Equipo de datos de afiliación | No se llena `NominaAP` ni el universo | Sí, B1 y B5 | S-15 |
| P-13 | ¿Qué pantalla IA corresponde a cada uno de los 15 documentos y qué muestran los que la IA no valida? | Operaciones y equipo de validación IA | `Aud.tbl_CatDocumentoExpediente` sin `IdPantalla` | Sí, D2 | S-06 |
| P-14 | ¿Quién da de alta a los usuarios en los perfiles nuevos y alguno pierde otro perfil de la PCO? | Seguridad y Operaciones | Nadie ve el módulo; la reversa de perfiles se complica si hay usuarios movidos | Sí, A1 | S-13 |
| P-15 | ¿Se acepta que los Id de perfil y menú sean distintos por ambiente (resueltos por los parámetros `AUD_PERFIL_*`), o el DBA exige el mismo Id en desa, QA y producción (`SET IDENTITY_INSERT`)? | DBA | Se usa el parámetro | No | Riesgo de la fila H1 ("Confirmar que los Id de perfiles y menús sean los mismos en producción") |
| P-16 | El nombre de trabajo del esquema es `Aud`. ¿Se aprueba ese nombre (no existe hoy en `ICAP_Afiliacion` según el repo) o hay una convención de esquemas que lo cambie? | Arquitectura y DBA | Se crea `Aud` | No | Enfoque de la estimación ("nombre de trabajo `Aud`, por confirmar en el DT") |
