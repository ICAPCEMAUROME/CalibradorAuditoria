# 26021 \- APIs \(REST\)

> **Borrador para revisión.**

# Resumen de APIs (REST) (Desarrollo)

El módulo de Auditoría agrega a la API de la Plataforma Comercial Operativa (`Api_PlataformaComercialOperativa`, .NET 6, Dapper) un controlador nuevo, `AuditoriaController`, con su repositorio `AuditoriaRepositorio`. Son 20 endpoints que sirven a las pantallas de Generación de muestreo, Muestreo diario, Auditar expediente (revisión documental y geolocalización) y Reporte de auditorías (ver "26021 - Interfaz de Usuario"). Cada endpoint llama a un SP nuevo del esquema `Aud` (ver "26021 - Procedimientos Almacenados") con el mecanismo existente `ExecuteStoredProcedureDapperAsync` y responde con el contrato existente `ResultadoEjecucion`. La excepción son los archivos del expediente: imagen y PDF se devuelven como archivo y el video en streaming, con soporte de `Range`, no en base64.

No se modifica ningún controlador ni endpoint existente. No se consume ninguna API de otra área: la API no llama a `Api_ValidacionIA`, `Api_TramitesManager` ni al gateway FCW. Lee en la base los resultados de la validación IA y, en `ICAP_Documental`, las rutas de los archivos del expediente (ver la sección 3).

Abreviaturas de rutas (relativas a la raíz del repo `Api_PlataformaComercialOperativa`, commit `1f48a54`):

- `Ctrl/` = `Api_PlataformaComercialOperativa/Controllers/`
- `Repo/` = `Api_PlataformaComercialOperativa.Datos/Repositorios/`
- `Dom/` = `Api_PlataformaComercialOperativa.Dominio/`

## 1. Objetos de la API

### Nuevos

| **Objeto** | **Qué es** | **Actividad** |
| --- | --- | --- |
| `Ctrl/AuditoriaController.cs` | Controlador `[ApiController]`, ruta base `/api/auditoria`, 20 acciones (sección 4) | B6, C2, D3, F3, G2 |
| `Dom/Repositorios/Auditoria/IAuditoriaRepositorio.cs` | Interfaz del repositorio | B6 |
| `Repo/Auditoria/AuditoriaRepositorio.cs` | Arma los `DynamicParameters`, ejecuta el SP y lanza `CustomException` si `EjecucionCorrecta` llega en falso | B6, C2, D3, F3, G2 |
| `Dom/Request/Auditoria/*.cs` | Un request por endpoint de escritura y por filtro de consulta (nombres en cada ficha) | B6, C2, F3, G2 |
| `Dom/StoreProcedures/Auditoria/Sps*.cs` | Un tipo por SP con una propiedad por result set, en el orden del SP (regla de `ExecuteStoredProcedureDapperAsync`) | B6, C2, F3, G2 |
| `Dom/Entidades/Auditoria/*.cs` | Filas de los result sets (folio, documento, evaluación, punto de geolocalización, fila del reporte) | B6, C2, F3, G2 |
| Método `GenerarExcelReporteAuditorias` en `Repo/Auditoria/AuditoriaRepositorio.cs` | Excel con ClosedXML de todas las filas del filtro | G2 |
| Métodos `ObtenerRutaArchivo` y `AbrirArchivo` en `Repo/Auditoria/AuditoriaRepositorio.cs` | Resuelven la ruta del archivo en `ICAP_Documental` y lo abren como `FileStream` (video) o bytes (imagen y PDF) | D3 |
| Registro en DI: `services.AddScoped<IAuditoriaRepositorio, AuditoriaRepositorio>()` | Una línea nueva en `AddScopedServices` | B6 |

### Modificados

| **Objeto** | **Qué cambia** | **Actividad** |
| --- | --- | --- |
| `Api_PlataformaComercialOperativa/Servicios/ServiciosExtension.cs` | Se agrega una línea al final de `AddScopedServices` (`:60-84`). Las demás no cambian | B6 |
| `Api_PlataformaComercialOperativa/appsettings*.json` | Solo si se aprueba la conexión a `ICAP_Documental` por cadena propia (ver pregunta P-21): clave nueva `ConnectionStrings:ICAP_DocumentalDB`. Sin valores en esta página | D3, H2 |

### Existentes que se reutilizan sin cambio

| **Objeto** | **Dónde** | **Para qué en el módulo** |
| --- | --- | --- |
| `AfiliacionRepositorio.ExecuteStoredProcedureDapperAsync<T>` | `Api_PlataformaComercialOperativa.Datos/Repositorios/BaseDatos/AfiliacionRepositorio.cs:77-113` | Ejecutor de todos los SP del módulo: `CommandType.StoredProcedure`, `QueryMultipleAsync`, una propiedad de `T` por result set |
| `ResultadoEjecucion` y `ResultadoEjecucion<T>` | `Api_PlataformaComercialOperativa.Dominio/Response/ResultadoEjecucion.cs:8-14` (clase) y `:55` (genérica) | Respuesta de todos los endpoints, salvo los archivos |
| `ResultadoEjecucionProfile` | `Api_PlataformaComercialOperativa/Profiles/ResultadoEjecucionProfile.cs:11` | Mapea el primer result set (`EjecucionCorrecta`, `Mensaje`) a `ResultadoEjecucion` |
| `CustomException` | `Api_PlataformaComercialOperativa.Dominio/Excepciones/CustomException.cs:8-12` | Error de negocio con mensaje amigable |
| Patrón de listado con total | `Api_PlataformaComercialOperativa/Controllers/TramitesController.cs:41-62` y `Api_PlataformaComercialOperativa.Datos/Repositorios/Tramites/TramitesRepositorio.cs:130-148` | `Data = { Listado, TotalRows }` con `@p_Offset` y `@p_Limit` |
| Lectura de archivos por la ruta que da un SP | `Api_PlataformaComercialOperativa.Datos/Repositorios/MesaAclaracion/MesaAclaracionRepositorio.cs:211-297` | Mismo flujo para imagen y PDF: SP con ruta y nombre, lectura del archivo, error por archivo sin tumbar la respuesta |
| `UtilFile.GetFileData` | `Api_PlataformaComercialOperativa.Datos/Utilerias/UtilFile.cs:19-31` | Lectura de imagen y PDF. No se usa para el video: carga el archivo completo en memoria |
| Excel con ClosedXML | `Api_PlataformaComercialOperativa.Datos/Repositorios/MesaAclaracion/MesaAclaracionRepositorio.cs:305-341` y `Api_PlataformaComercialOperativa.Datos/Repositorios/ExcelRepositorio.cs:356-360` (`ConvertToByte`) | Excel del Reporte de auditorías |
| Respuesta de archivo con `File(...)` | `Api_PlataformaComercialOperativa/Controllers/ConcentradoPagosController.cs:96` | Forma de devolver un binario fuera de `ResultadoEjecucion` |
| Menú y usuario | `Api_PlataformaComercialOperativa/Controllers/MenuController.cs:28` (`get-menu`) y `:50` (`obtener-info-usuario/{usuariored}`) | El front obtiene `perfilUsuarioId` y el menú de la sección Calibrador con estos endpoints; los perfiles y el menú nuevos son filas en BD (A1) |
| Pipeline sin autenticación | `Api_PlataformaComercialOperativa/Program.cs:28-45` | No cambia. La API no autentica, así que el permiso se valida en la base (sección 2) |
| Lectura de `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle` | `Api_ValidacionIA/ValidacionIA.Infrastructure/Repositories/Documental/DocumentalRepository.cs:32` (otro repo, commit `11c5e81`) | Referencia de cómo se piden las rutas del expediente por `RegistroTraspasoId` (columnas `DocumentoTipoId`, `ClaveDocumento`, `Consecutivo`, `Path`) |

**SP faltantes de la línea base.** Los 8 SP que la API llama y no están en ningún repo (`ConfigPrevia.*` (4), `AFM.Sps_ConsultaSAFRE_Automatico`, `com.Sps_ValidaClaveFortia`, `com.Sps_ConsultarExistenciaIdPuesto`, `com.Spu_BajaCategoriaTemporal`) no los llama ningún endpoint de este módulo ni ninguno de los existentes que se reutilizan (`get-menu` y `obtener-info-usuario` llaman a `bo.Sps_ObtenerMenu` y `bo.Sps_ObtenerInfoUsuario`, que sí están versionados). Su definición sigue siendo la pregunta P-02, porque los scripts de `Aud` se aplican sobre la misma base.

## 2. Validación de permisos (A2)

La API no autentica: no hay `AddAuthentication` ni `[Authorize]` (`Api_PlataformaComercialOperativa/Program.cs:28-45`) y el front no manda token. Igual que hoy, el usuario llega como dato del request: la **nómina** (`nomina`), que el front toma de `userData` (ver "26021 - Interfaz de Usuario", sección 2). Agregar autenticación queda fuera del alcance (estimación, "Fuera de la estimación").

Por eso el control real está en la base: cada SP de escritura, y cada consulta que devuelve folios, expediente o reporte, recibe `@p_Nomina` y llama a `Aud.Sps_ValidaPermisoAuditoria` (A2), que resuelve el perfil de la nómina y, cuando aplica, si el folio está asignado a ella. Si no tiene permiso, el SP devuelve `EjecucionCorrecta = 0` con el mensaje y no escribe ni devuelve datos; la API lo convierte en `CustomException` y responde con `ResultadoEjecucion.EjecucionCorrecta = false`.

| **Endpoint** | **Qué valida **`Aud.Sps_ValidaPermisoAuditoria` |
| --- | --- |
| 3 `configuracion`, 5 `configuracion/reutilizar` | Acción `CONFIGURAR`: perfil Coordinador A o Coordinador B |
| 6 `generar-muestra`, 8 `calibradores-disponibles`, 9 `asignar-folios` | Acciones `GENERAR` y `ASIGNAR`: perfil Coordinador A o Coordinador B |
| 7 `folios-muestra`, 10 `muestreo-diario` | Acción `VER_TODO`: el coordinador ve todo; el calibrador, solo lo asignado a su nómina |
| 11 `expediente`, 12 `expediente/archivo`, 13 `expediente/datos-capturados`, 15 `geolocalizacion` | Acción `AUDITAR`: folio asignado a la nómina, o perfil coordinador |
| 14 `evaluacion-documento`, 16 `marcaje-geolocalizacion`, 17 `finalizar` | Acciones `AUDITAR` y `FINALIZAR`: folio asignado a la nómina (calibrador o coordinador), o perfil coordinador |
| 18 `reabrir` | Acción `REABRIR`: perfil Coordinador A |
| 19 `reporte-auditorias`, 20 `reporte-auditorias/excel` | Acción `VER_REPORTE`: perfil Coordinador A o Coordinador B |

Solo los indicadores (1), la configuración vigente (2) y el historial (4) no validan perfil: devuelven conteos y parámetros, sin folios ni datos personales. La estimación dice que A2 lo llaman "los SPs de escritura"; el diseño lo extiende a la configuración y a las consultas con expediente, folios o reporte, como define "26021 - Procedimientos Almacenados" (matriz en "26021 - Datos", sección 3). Esa extensión es la pregunta P-19 y el hallazgo HA-04 de "26021 - Información General del Diseño Técnico".

## 3. Dependencias Externas (Otras Áreas)

No se consume ningún servicio REST de otra área. La única dependencia fuera de `ICAP_Afiliacion` es de datos:

### `ICAP_Documental`: rutas de los archivos del expediente

|  |  |
| --- | --- |
| **Nombre** | `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle` (SP existente, otra base) |
| **¿Es nuevo?** | NO. Se lee sin cambio; hoy lo usa `Api_ValidacionIA` (`ValidacionIA.Infrastructure/Repositories/Documental/DocumentalRepository.cs:32`) |
| **Método** | SP por Dapper, parámetro `p_RegistroTraspasoId` |
| **Servidor desarrollo** | Parámetro `ConnectionStrings:ICAP_DocumentalDB` (nombre que usa `Api_ValidacionIA`; en la API PCO sería nuevo, ver pregunta P-21) |
| **Servidor productivo** | Mismo parámetro, valor por ambiente; no se copia |
| **Consumidor** | Endpoint 12 (`expediente/archivo`) |
| **Parámetros de salida** | Por documento: `DocumentoTipoId`, `ClaveDocumento`, `DocumentoDesc`, `Consecutivo`, `Path` |
| **Lógica** | Del resultado se toma el `Path` del documento y consecutivo pedidos; la API abre el archivo en el recurso compartido, como ya hace Mesa de aclaración con la ruta que le da su SP |
| **Seguridad** | La cuenta del pool de la API necesita lectura sobre el recurso compartido del expediente (hoy la tiene para Mesa de aclaración; confirmar que es el mismo recurso, ver P-21) |

## 4. Servicios Internos

Todos en `Ctrl/AuditoriaController.cs`, ruta base `/api/auditoria`. `Q` = query string, `B` = body JSON. Los nombres de los SP son los de la estimación; los parámetros se alinean con "26021 - Procedimientos Almacenados", que manda sobre los nombres de parámetro.

### Generación de muestreo (B6)

#### 1. Indicadores de la muestra

|  |  |
| --- | --- |
| **Nombre** | `ObtenerIndicadoresMuestra` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/indicadores-muestra` |
| **Consumidor** | Generación de muestreo: filtros de fecha y tarjetas de indicadores (B2) |
| **Parámetros de entrada** | Q `IndicadoresMuestraRequest`: `fechaDesde`, `fechaHasta` (`yyyy-MM-dd`), `nomina` |
| **Parámetros de salida** | `ResultadoEjecucion.Data = { Total, Aceptados, Rechazados, DiasMuestreados[] }`. `DiasMuestreados` son las fechas ya usadas en muestras anteriores, para deshabilitarlas en el calendario |
| **Lógica** | SP `Aud.Sps_IndicadoresMuestra` (B1). Valida en la API que `fechaDesde <= fechaHasta` y que ninguna sea futura antes de llamar al SP |
| **Seguridad** | Consulta de conteos: sin validación de perfil |
| **Errores** | Fechas inválidas: `EjecucionCorrecta = false`, `StatusCode` 200, mensaje amigable. Error de SP: mensaje del SP. Excepción: `CreateWithError`, `StatusCode` 500 en el cuerpo |
| **Actividad** | B6 (SP: B1) |

#### 2. Configuración vigente

|  |  |
| --- | --- |
| **Nombre** | `ObtenerConfiguracionVigente` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/configuracion-vigente` |
| **Consumidor** | Tarjeta "Muestra APK/UEAP" y modal Editar (B4) |
| **Parámetros de entrada** | Q `nomina` |
| **Parámetros de salida** | `Data = { IdConfiguracion, Origenes[], Aceptados, Rechazados, Total, Leyenda, FechaUltimaEjecucion, TotalConfiguraciones }`. `Leyenda` es "Última ejecución" o "Configuración predeterminada"; `TotalConfiguraciones` es la cantidad que muestra el botón Historial (sin reutilizadas ni predeterminada, HU-04) |
| **Lógica** | SP `Aud.Sps_ConfiguracionVigente` (B3): la configuración del día o, si no hay, la predeterminada de `dbo.tbl_Catalogo_Parametros` (80 = 40/40) |
| **Seguridad** | Consulta: sin A2 |
| **Errores** | Patrón común (sección 5) |
| **Actividad** | B6 (SP: B3) |

#### 3. Guardar configuración

|  |  |
| --- | --- |
| **Nombre** | `GuardarConfiguracionMuestra` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `POST /api/auditoria/configuracion` |
| **Consumidor** | Modal Editar, botón Actualizar Muestra (B4) |
| **Parámetros de entrada** | B `GuardarConfiguracionMuestraRequest`: `nomina`, `origenes[]` (Ids de `dbo.tbl_OrigenTramite`, S-15), `aceptados`, `rechazados`, `fechaDesde`, `fechaHasta` |
| **Parámetros de salida** | `Data = { IdConfiguracion }` |
| **Lógica** | SP `Aud.Spi_ConfiguracionMuestra` (B3): crea el registro con el periodo actual, lo deja En curso y pasa los demás a Histórico. La API valida que `aceptados` y `rechazados` sean mayores o iguales a 0; el tope por disponibilidad lo valida el SP |
| **Seguridad** | A2 dentro del SP: acción `CONFIGURAR`, solo coordinadores (ver P-19) |
| **Errores** | Cantidades que superan lo disponible: mensaje del SP. Patrón común |
| **Actividad** | B6 (SP: B3) |

#### 4. Historial de configuraciones

|  |  |
| --- | --- |
| **Nombre** | `ObtenerHistorialConfiguraciones` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/historial-configuraciones` |
| **Consumidor** | Modal Historial (B4) |
| **Parámetros de entrada** | Q `nomina`, `offset`, `limit` |
| **Parámetros de salida** | `Data = { Listado[], TotalRows }`; `TotalConfiguraciones`; cada fila: `IdConfiguracion`, `Fecha`, `PeriodoAuditado`, `Origenes`, `Aceptados`, `Rechazados`, `Total`, `Usuario`, `Estatus` (En curso / Histórico), `EsReutilizada`. Son los RS2 y RS3 de `Aud.Sps_HistorialConfiguraciones` |
| **Lógica** | SP `Aud.Sps_HistorialConfiguraciones` (B3). Si las reutilizaciones se listan o no es la pregunta S-10 (ver "26021 - Interfaz de Usuario", P-09) |
| **Seguridad** | Consulta: sin A2 |
| **Errores** | Patrón común |
| **Actividad** | B6 (SP: B3) |

#### 5. Reutilizar parámetros

|  |  |
| --- | --- |
| **Nombre** | `ReutilizarConfiguracion` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `POST /api/auditoria/configuracion/reutilizar` |
| **Consumidor** | Modal Historial, Reutilizar parámetros (B4) |
| **Parámetros de entrada** | B `ReutilizarConfiguracionRequest`: `nomina`, `idConfiguracionReutilizar` |
| **Parámetros de salida** | `Data = { IdConfiguracion }` (el registro nuevo, En curso) |
| **Lógica** | SP `Aud.Spi_ConfiguracionMuestra` (B3) con `@p_IdConfiguracionReutilizar`: copia los parámetros a un registro nuevo con el periodo actual |
| **Seguridad** | Igual que el 3 |
| **Errores** | Configuración origen inexistente: mensaje del SP. Patrón común |
| **Actividad** | B6 (SP: B3) |

#### 6. Generar muestra

|  |  |
| --- | --- |
| **Nombre** | `GenerarMuestra` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `POST /api/auditoria/generar-muestra` |
| **Consumidor** | Tarjeta "Muestra APK/UEAP", Generar Muestra (B4) |
| **Parámetros de entrada** | B `GenerarMuestraRequest`: `nomina`, `fechaDesde`, `fechaHasta`. La configuración no viaja: el SP aplica la vigente |
| **Parámetros de salida** | `Data = { IdMuestra, FoliosGenerados, Aceptados, Rechazados }` |
| **Lógica** | SP `Aud.Spp_GenerarMuestra` (B5): aplica la configuración sin superar la disponibilidad, reparte por día, aplica exclusiones y balanceo, deja los folios en Pendiente y sin asignar y marca los días como usados (reglas en "26021 - Datos") |
| **Seguridad** | A2 dentro del SP: Coordinador A o B |
| **Errores** | Sin permiso, días ya muestreados o sin folios disponibles: mensaje del SP. Patrón común |
| **Actividad** | B6 (SP: B5) |

#### 7. Folios de la muestra

|  |  |
| --- | --- |
| **Nombre** | `ObtenerFoliosMuestra` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/folios-muestra` |
| **Consumidor** | Tabla "Folios" de Generación de muestreo (B7) |
| **Parámetros de entrada** | Q `FoliosMuestraRequest`: `nomina`, `idMuestra` (opcional: sin él, la API manda `@p_SoloUltimaMuestra = 1` y el SP toma la muestra más reciente), `ordenarPor`, `direccion`, `offset`, `limit` |
| **Parámetros de salida** | `Data = { Listado[], TotalRows }`; cada fila: `IdMuestra`, `IdMuestraFolio`, `FechaSolicitud`, `Folio`, `NominaAP`, `ResultadoIA`, `Origen`, `Estatus`, `Asignacion`, `PuedeReabrir`. La pantalla toma `IdMuestra` de las filas para asignar (endpoint 9) y para Ver Reporte de Auditorías |
| **Lógica** | SP `Aud.Sps_MuestreoDiario` (C1) con `@p_IdMuestra`. La estimación no nombra un SP para esta tabla; se reutiliza el de la bandeja, que ya trae orden, paginación y la vista completa del coordinador (hallazgo HB-05) |
| **Seguridad** | A2 dentro del SP: acción `VER_TODO`; el SP devuelve todo solo a coordinadores |
| **Errores** | Patrón común |
| **Actividad** | B6 (SP: C1) |

#### 8. Calibradores disponibles

|  |  |
| --- | --- |
| **Nombre** | `ObtenerCalibradoresDisponibles` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/calibradores-disponibles` |
| **Consumidor** | Modal "Asignación automática de muestra" (B9) |
| **Parámetros de entrada** | Q `nomina` |
| **Parámetros de salida** | `Data = [ { Nomina, Nombre, Perfil, Disponible, FoliosPendientes } ]` |
| **Lógica** | SP `Aud.Sps_CalibradoresDisponibles` (B8): usuarios con perfil Calibrador o Coordinador. De dónde sale `Disponible` es S-09 (ver P-08) |
| **Seguridad** | A2 dentro del SP: acción `ASIGNAR` |
| **Errores** | Patrón común |
| **Actividad** | B6 (SP: B8) |

#### 9. Asignar folios

|  |  |
| --- | --- |
| **Nombre** | `AsignarFolios` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `POST /api/auditoria/asignar-folios` |
| **Consumidor** | Modal de asignación, Repartir automáticamente (B9) |
| **Parámetros de entrada** | B `AsignarFoliosRequest`: `nomina`, `idMuestra`, `nominasAsignadas[]` (al menos una) |
| **Parámetros de salida** | `Data = [ { IdMuestraFolio, NominaAsignado, Asignacion } ]` (RS2 de `Aud.Spp_AsignarFolios`; `Asignacion` es `NombreAsignado`) para refrescar la columna Asignación |
| **Lógica** | SP `Aud.Spp_AsignarFolios` (B8): reparto aleatorio y en partes iguales entre las nóminas. La lista viaja en `@p_Nominas` como texto separado por comas, que el SP parte con `XML`: `dbo.typ_Ids` no existe en el proyecto de BD `ICAP_Afiliacion` (hallazgo HB-10), así que no se usa TVP |
| **Seguridad** | A2 dentro del SP: Coordinador A o B |
| **Errores** | Lista vacía: validación en la API. Sin permiso: mensaje del SP |
| **Actividad** | B6 (SP: B8) |

### Muestreo diario (C2)

#### 10. Bandeja de muestreo diario

|  |  |
| --- | --- |
| **Nombre** | `ObtenerMuestreoDiario` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/muestreo-diario` |
| **Consumidor** | Pantalla Muestreo diario (C3) |
| **Parámetros de entrada** | Q `MuestreoDiarioRequest`: `nomina`, `folio?`, `fechaDesde?`, `fechaHasta?`, `nominaAP?`, `idEstatus?`, `ordenarPor`, `direccion`, `offset`, `limit`. Consultar histórico es la misma consulta sin filtro de fechas: el SP no tiene parámetro de histórico |
| **Parámetros de salida** | `Data = { Listado[], TotalRows }`, mismas columnas que el endpoint 7 |
| **Lógica** | SP `Aud.Sps_MuestreoDiario` (C1): el calibrador ve solo lo asignado a su nómina, de muestras actuales y pasadas; el coordinador ve todo. Patrón de `TramitesController.cs:41-62` |
| **Seguridad** | El filtro por nómina está en el SP |
| **Errores** | Patrón común |
| **Actividad** | C2 (SP: C1) |

### Auditar expediente, geolocalización, finalizar y reabrir (D3, F3)

#### 11. Expediente del folio

|  |  |
| --- | --- |
| **Nombre** | `ObtenerExpedienteAuditoria` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/expediente` |
| **Consumidor** | Pantalla Auditar expediente: encabezado, lista de documentos, contador y hallazgos (D4) |
| **Parámetros de entrada** | Q `nomina`, `idMuestraFolio` |
| **Parámetros de salida** | `Data = { Encabezado, Documentos[], Hallazgos[], Avance, TiposHallazgo[], ObservacionesMarcaje[] }`, uno por result set de `Aud.Sps_ExpedienteAuditoria` (RS2 a RS7). `Encabezado`: folio, origen, AP, zona, sucursal, estatus, marcas, `SoloLectura` y `RespuestaRiesgoGeo`. `Avance`: `DocumentosEvaluados`, `DocumentosTotal`, `PuedeFinalizar`, `LeyendaSinHallazgos`. `Documentos`: documento, estatus (Pendiente, Registrado, Evaluado), `ResultadoIA`, `DiagnosticoIA` ("Sin observaciones" si es Aceptado), plantilla de comparativa y la evaluación guardada si existe |
| **Lógica** | SP `Aud.Sps_ExpedienteAuditoria` (D2). `SoloLectura` es verdadero si el folio está Finalizado. Los catálogos de tipo de hallazgo (20) y de observaciones de marcaje (6) de D1 llegan en la misma respuesta, para el panel de evaluación (D7) y el marcaje (E4); no se crea un endpoint ni un SP de catálogo aparte. No cambia el estatus del folio (ver P-22) |
| **Seguridad** | A2 dentro del SP: acción `AUDITAR` |
| **Errores** | Folio inexistente: mensaje del SP. Patrón común |
| **Actividad** | F3 (SP: D2) |

#### 12. Archivo del expediente (imagen, PDF y video)

|  |  |
| --- | --- |
| **Nombre** | `ObtenerArchivoExpediente` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/expediente/archivo` |
| **Consumidor** | Visor de comparativas (D5): `<img src>`, `ngx-extended-pdf-viewer [src]` y `<video src>` del reproductor |
| **Parámetros de entrada** | Q `nomina`, `idMuestraFolio`, `claveDocumento`, `consecutivo` |
| **Parámetros de salida** | El archivo, no `ResultadoEjecucion`: `FileStreamResult` con su `Content-Type` (`image/jpeg`, `image/png`, `application/pdf`, `video/mp4`, `video/webm`) y `enableRangeProcessing: true`, que responde `206 Partial Content` a las peticiones `Range` del reproductor. Sin `Content-Disposition: attachment` |
| **Lógica** | 1) `Aud.Sps_ExpedienteAuditoria` (D2) valida el permiso y da el `RegistroTraspasoId` del folio (RS2) y la `ClaveDocumento` del documento (RS3). 2) `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle` da el `Path` del documento (sección 3). 3) Imagen y PDF: `UtilFile.GetFileData`. Video: `FileStream` con `FileOptions.Asynchronous \| FileOptions.SequentialScan`, sin cargarlo en memoria ni pasarlo a base64 |
| **Seguridad** | A2 por el paso 1 (`Aud.Sps_ExpedienteAuditoria`, acción `AUDITAR`): sin permiso no se busca la ruta. La URL lleva solo identificadores, no la ruta del archivo |
| **Errores** | Archivo no encontrado o sin acceso: HTTP 404 con cuerpo `ResultadoEjecucion` (`EjecucionCorrecta = false`, mensaje amigable). Es el único endpoint que usa un código HTTP distinto de 200, porque el visor y el reproductor no leen el cuerpo |
| **Actividad** | D3 |

#### 13. Datos capturados del documento

|  |  |
| --- | --- |
| **Nombre** | `ObtenerDatosCapturados` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/expediente/datos-capturados` |
| **Consumidor** | Comparativa "documento contra formulario" y la de video con su script (D5) |
| **Parámetros de entrada** | Q `nomina`, `idMuestraFolio`, `claveDocumento` |
| **Parámetros de salida** | `Data = { Campos[ { Etiqueta, Valor } ], Script? }`: CURP, datos de la INE y domicilio capturados; para el video, el texto del script que se le leyó al trabajador |
| **Lógica** | SP por definir (ver P-20); sea cual sea, la API llama antes a `Aud.Sps_ExpedienteAuditoria` para validar el permiso, como el endpoint 12. En Backoffice estos datos llegan por webMethods (`WS_ValidacionesSolicitud`, ver "26021 - Servicios Web (SOAP)"); el módulo los lee en la base, no por SOAP |
| **Seguridad** | A2 por `Aud.Sps_ExpedienteAuditoria` (acción `AUDITAR`). Devuelve datos personales: no se registran en log |
| **Errores** | Patrón común |
| **Actividad** | D3 |

#### 14. Guardar evaluación del documento

|  |  |
| --- | --- |
| **Nombre** | `GuardarEvaluacionDocumento` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `POST /api/auditoria/evaluacion-documento` |
| **Consumidor** | Panel "Evaluación del calibrador", Guardar evaluación (D7) |
| **Parámetros de entrada** | B `EvaluacionDocumentoRequest`: `nomina`, `idMuestraFolio`, `idDocumentoExpediente`, `resultado` (Correcto / Incorrecto), `idTipoHallazgo?`, `comentario?`, `marcarAsesor`, `idObservacionMarcaje?` |
| **Parámetros de salida** | `Data = { IdEstatusDocumento, IdEstatusAuditoria, DocumentosEvaluados, DocumentosTotal, SiguienteIdDocumentoExpediente }` (RS2 de `Aud.Spi_EvaluacionDocumento`) para el contador, la lista lateral, el estatus del folio y el avance al siguiente documento (`null` si no queda ninguno) |
| **Lógica** | SP `Aud.Spi_EvaluacionDocumento` (D6). Antes de llamar, la API repite las reglas de obligatoriedad (Incorrecto exige hallazgo o marca; la marca exige observación); el SP las vuelve a validar |
| **Seguridad** | A2 dentro del SP: folio asignado a la nómina o coordinador. Folio Finalizado: rechazo |
| **Errores** | Falta un campo obligatorio: validación en la API. Sin permiso o folio Finalizado: mensaje del SP |
| **Actividad** | F3 (SP: D6) |

#### 15. Geolocalización del folio

|  |  |
| --- | --- |
| **Nombre** | `ObtenerGeolocalizacionFolio` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/geolocalizacion` |
| **Consumidor** | Pestaña Geolocalización: tabla, tarjetas y mapa (E2, E3) |
| **Parámetros de entrada** | Q `nomina`, `idMuestraFolio` |
| **Parámetros de salida** | `Data = { Documentos[ { Documento, Fecha, Hora, Latitud, Longitud, CoincideDomicilio } ], DomicilioAP { Domicilio, Latitud, Longitud }, Marcaje? }`: RS2, RS3 y RS4 de `Aud.Sps_GeolocalizacionFolio`. `Domicilio` es el texto del domicilio del AP; su fuente es la pregunta P-10 |
| **Lógica** | SP `Aud.Sps_GeolocalizacionFolio` (E1). Las coordenadas del domicilio del AP dependen de S-03 y la granularidad por documento de S-04 (ver "26021 - Datos") |
| **Seguridad** | A2 dentro del SP: acción `AUDITAR`. Coordenadas y domicilio son datos personales: no se registran en log |
| **Errores** | Patrón común |
| **Actividad** | F3 (SP: E1) |

#### 16. Guardar marcaje de geolocalización

|  |  |
| --- | --- |
| **Nombre** | `GuardarMarcajeGeolocalizacion` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `POST /api/auditoria/marcaje-geolocalizacion` |
| **Consumidor** | Marcaje obligatorio, Guardar Marcaje o No (E4) |
| **Parámetros de entrada** | B `MarcajeGeolocalizacionRequest`: `nomina`, `idMuestraFolio`, `marcar` (Sí / No), `idObservacionMarcaje?` (obligatorio con Sí), `idDocumentoEvidencia?` |
| **Parámetros de salida** | `Data = { GeolocalizacionConfirmada, PuedeFinalizar }` |
| **Lógica** | SP `Aud.Spi_MarcajeGeolocalizacion` (E4). Una sola respuesta por folio, según la transcripción (estimación, E4) |
| **Seguridad** | A2 dentro del SP (es una escritura de la evaluación): folio asignado o coordinador |
| **Errores** | Sí sin observación: validación en la API. Sin permiso o folio Finalizado: mensaje del SP |
| **Actividad** | F3 (SP: E4) |

#### 17. Finalizar auditoría

|  |  |
| --- | --- |
| **Nombre** | `FinalizarAuditoria` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `POST /api/auditoria/finalizar` |
| **Consumidor** | Botón Finalizar auditoría (F2) |
| **Parámetros de entrada** | B `FinalizarAuditoriaRequest`: `nomina`, `idMuestraFolio` |
| **Parámetros de salida** | `Data = { EstatusFolio }` (Finalizado) |
| **Lógica** | SP `Aud.Spu_FinalizarAuditoria` (F1): todos los documentos evaluados y la geolocalización confirmada; deja el folio Finalizado y bloqueado, con bitácora |
| **Seguridad** | A2 dentro del SP: folio asignado o coordinador |
| **Errores** | Documentos sin evaluar o geolocalización sin confirmar: mensaje del SP con lo que falta |
| **Actividad** | F3 (SP: F1) |

#### 18. Reabrir folio

|  |  |
| --- | --- |
| **Nombre** | `ReabrirFolio` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `POST /api/auditoria/reabrir` |
| **Consumidor** | Opción Reabrir en Generación de muestreo y en Muestreo diario (F2) |
| **Parámetros de entrada** | B `ReabrirFolioRequest`: `nomina`, `idMuestraFolio` |
| **Parámetros de salida** | `Data = { EstatusFolio }` (Pendiente) |
| **Lógica** | SP `Aud.Spu_ReabrirFolio` (F1): de Finalizado a Pendiente, conserva evaluaciones y hallazgos, con bitácora |
| **Seguridad** | A2 dentro del SP: solo Coordinador A |
| **Errores** | Sin permiso o folio no Finalizado: mensaje del SP |
| **Actividad** | F3 (SP: F1) |

### Reporte de auditorías (G2)

#### 19. Consulta del reporte

|  |  |
| --- | --- |
| **Nombre** | `ObtenerReporteAuditorias` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/reporte-auditorias` |
| **Consumidor** | Sección Reporte de auditorías (G3) |
| **Parámetros de entrada** | Q `ReporteAuditoriasRequest`: `nomina`, `fechaDesde?`, `fechaHasta?`, `observaciones?` (Aceptado / Rechazado), `idEstatus?`, `idMuestra?`, `ordenarPor`, `direccion`, `offset`, `limit` |
| **Parámetros de salida** | `Data = { Listado[], TotalRows }`; cada fila: `PeriodoMuestra`, `Folio`, `Fecha`, `Zona`, `Sucursal`, `NSS`, `Observaciones`, `Estatus` |
| **Lógica** | SP `Aud.Sps_ReporteAuditorias` (G1), más recientes primero |
| **Seguridad** | A2 dentro del SP: acción `VER_REPORTE`, solo coordinadores; en pantalla, además, lo oculta A3. Lleva NSS: no se registra en log |
| **Errores** | Patrón común |
| **Actividad** | G2 (SP: G1) |

#### 20. Exportar el reporte a Excel

|  |  |
| --- | --- |
| **Nombre** | `ExportarReporteAuditorias` |
| **¿Es nuevo?** | SI |
| **Método y ruta** | `GET /api/auditoria/reporte-auditorias/excel` |
| **Consumidor** | Botón Exportar a Excel (G3) |
| **Parámetros de entrada** | Q los mismos filtros del 19, sin `offset` ni `limit` |
| **Parámetros de salida** | `ResultadoEjecucion<dynamic>` con `Data = { Archivo }` (bytes del `.xlsx`, serializados en base64), como `Api_PlataformaComercialOperativa/Controllers/MesaAclaracionController.cs:193-204` |
| **Lógica** | SP `Aud.Sps_ReporteAuditorias` (G1) con `@p_Limit = NULL` (todos los registros del filtro, no solo la página) y Excel con ClosedXML, columnas iguales a la tabla |
| **Seguridad** | Igual que el 19 |
| **Errores** | Sin registros: `EjecucionCorrecta = true` y Excel solo con encabezados. Patrón común |
| **Actividad** | G2 (SP: G1) |

Los endpoints se numeran de corrido: son 20 acciones.

## 5. Notas comunes

|  |  |
| --- | --- |
| **Respuesta** | `ResultadoEjecucion { EjecucionCorrecta, ErrorMessage, FriendlyMessage, StatusCode, Data }` (`Api_PlataformaComercialOperativa.Dominio/Response/ResultadoEjecucion.cs:8-14`). HTTP 200 siempre, salvo el endpoint 12. El primer result set de cada SP (`EjecucionCorrecta`, `Mensaje`) se mapea con `ResultadoEjecucionProfile`. Si llega en falso, el repositorio lanza `CustomException` y el controlador responde `CreateWithCustomError` (`StatusCode` 200 en el cuerpo). Cualquier otra excepción: `CreateWithError` con mensaje amigable y `StatusCode` 500 en el cuerpo |
| **Fechas** | Query y body en `yyyy-MM-dd`; la pantalla muestra `dd/mm/yyyy`. No se usa `CultureInfo.CurrentCulture` |
| **Bitácora** | `ILogger<AuditoriaController>` con `LogError` en cada `catch`, sin request ni datos personales. La bitácora de negocio (cambios de estatus, evaluaciones, reaperturas) queda en `Aud.tbl_BitacoraEstatusFolio` (ver "26021 - Tablas") |
| **Swagger** | El que ya existe, en todo ambiente que no sea Production (`Api_PlataformaComercialOperativa/Program.cs:31-35`) |
| **Seguridad** | Sin autenticación, igual que el resto de la API. Permiso en la base por A2 (sección 2) |
| **Datos personales** | Expediente, datos capturados, geolocalización y reporte devuelven CURP, NSS, domicilio y coordenadas. No se registran en log ni se guardan en archivos temporales. El Excel se arma en memoria |
| **Timeout** | El de Dapper por omisión (30 s): `ExecuteStoredProcedureDapperAsync` no recibe timeout (`AfiliacionRepositorio.cs:77-80`). Si las pruebas de H3 muestran que `Aud.Spp_GenerarMuestra` tarda más, hace falta un cambio en un archivo existente que la estimación no tiene (se reporta como hallazgo, no se hace en silencio) |
| **Configuración por ambiente (H2)** | Claves que usa el módulo: `ConnectionStrings:AfiliacionDB` (existente), `ConnectionStrings:ICAP_DocumentalDB` (nueva, sujeta a P-21), `AllowedOrigins` (existente: el front de la sección Calibrador se publica bajo el mismo host que ya está en la lista; confirmar con S-01). Ningún valor se escribe en esta página |
| **Despliegue (H2)** | Se publica la API completa, como hoy: el perfil de publicación no está versionado (`Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa.csproj:10-12`). Reversa: volver a publicar la versión anterior; el controlador nuevo no cambia ningún endpoint existente |

## Preguntas abiertas de esta página

| **Id** | **Pregunta** | **Responde (rol)** | **Efecto si no se responde** | **Bloquea** | **Supuesto de la estimación** |
| --- | --- | --- | --- | --- | --- |
| P-02 | La API de la PCO llama a 8 SP que no están en ningún repo: `ConfigPrevia.Sps_ObtenerCatalogosPrevia`, `ConfigPrevia.Spp_GuardarConfiguracionPrevia`, `ConfigPrevia.Sps_ObtenerConfiguracionPrevia`, `ConfigPrevia.Sps_ObtenerConfiguracionPreviaActual`, `AFM.Sps_ConsultaSAFRE_Automatico`, `com.Sps_ValidaClaveFortia`, `com.Sps_ConsultarExistenciaIdPuesto`, `com.Spu_BajaCategoriaTemporal`. Tampoco tienen `CREATE` versionado `ValidacionIA.tbl_ValidacionIA`, `ValidacionIA.Spu_EnviaCalibrador` ni `Cap.tbl_Pantallas` (el proyecto de BD no tiene esquema `Cap`; sí `MA/Tables/tbl_Pantallas.sql`), que este módulo lee. ¿Dónde está su definición vigente y quién la versiona? | Líder técnico del equipo PCO y DBA | Ningún SP `Aud.*` llama a los 8; el riesgo es que un ambiente armado desde el repo no reproduzca producción y que cambie sin aviso lo que leen B1, B5 y D2 | No | Sin S (línea base, investigación 03, sección 4.7) |
| P-08 | ¿De dónde sale la disponibilidad (verde o rojo) de cada calibrador en la asignación? Diseño: bandera por usuario (`Aud.tbl_DisponibilidadCalibrador`, fuera de la estimación) sin pantalla para mantenerla | Operaciones | Todos aparecen disponibles | No | S-09 (+4 h si sale de calendario o asistencia) |
| P-09 | El historial no cuenta las reutilizaciones, pero cada reutilización crea un registro En curso. ¿El modal Historial las lista? | Analista funcional | Se listan marcadas como reutilizadas y no se cuentan | No | S-10 |
| P-10 | ¿Dónde están las coordenadas del domicilio del AP (`dbo.tbl_Especialistas` no las tiene) y cuál es el umbral de "Coincide con domicilio"? | Operaciones y arquitectura | Sin domicilio ni coincidencia en la geolocalización | Sí, E1 (y E2, E3) | S-03 (+16 a 24 h si hay que geocodificar) |
| P-19 | La estimación dice que A2 lo llaman los SPs de escritura (generar, asignar, evaluar, finalizar, reabrir). Con una API que no autentica, el diseño lo extiende a la configuración (`Aud.Spi_ConfiguracionMuestra`), al marcaje de geolocalización y a las consultas que devuelven folios, expediente, archivos, datos capturados, geolocalización o reporte (sección 2). ¿Se confirma, o basta el filtro de pantalla (A3) para las consultas? | Seguridad de la información y líder técnico | Se construye como está en la sección 2 | No | A2 ("lo llaman los SPs de escritura"); A3 ("el control real es A2") |
| P-20 | ¿Qué SP o tablas dan los datos capturados por documento (CURP, INE, domicilio) y el script del video? En Backoffice llegan por webMethods: los datos por `WS_ValidacionesSolicitud` y el script por `WS_EspedienteMultimedia` (ver "26021 - Servicios Web (SOAP)"); hay que ubicar los SPs de fondo. Si no existen, hace falta un SP nuevo del esquema `Aud` que la estimación no nombra | Equipo de datos de afiliación | El endpoint 13 no tiene fuente y las comparativas de datos no se pueden armar | Sí, D3 y D5 | D3 ("hay que ubicar los SPs de fondo") |
| P-21 | Las rutas de los archivos están en `ICAP_Documental`. ¿La API PCO se conecta a esa base con una cadena nueva (`ConnectionStrings:ICAP_DocumentalDB`, como `Api_ValidacionIA`), o `Aud.Sps_ExpedienteAuditoria` lee `ICAP_Documental` entre bases? ¿La cuenta del pool de la API tiene lectura sobre el recurso compartido del expediente? | Arquitectura y DBA | Sin acceso, el visor no muestra archivos | Sí, D3 (y H2) | D3 (rutas de `Sps_Documental_ExpedienteDetalle`) |
| P-22 | ¿Cuándo pasa el folio de Pendiente a En revisión: al abrirlo con Auditar Expediente (C3) o al guardar la primera evaluación (D6)? La estimación dice las dos cosas. Se diseñó al guardar, para que una consulta no escriba | Analista funcional | Si es al abrir, el endpoint 11 escribe y necesita A2 | No | C3, D6 |
