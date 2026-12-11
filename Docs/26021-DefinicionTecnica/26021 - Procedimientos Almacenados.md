# 26021 \- Procedimientos Almacenados

> **Borrador para revisión.**

Los SPs del módulo de Auditoría viven en el esquema nuevo `Aud` de `ICAP_Afiliacion` y los llama solo la API de la PCO por su repositorio nuevo (`AuditoriaRepositorio`, ver "26021 - APIs (REST)"). Las tablas que tocan están en "26021 - Tablas" y las reglas que aplican en "26021 - Datos".

Estándar que siguen todos, el mismo de los SPs que ya llama la API:

- Encabezado con proyecto, base, tablas involucradas, objetivo y bitácora de cambios (`CONS`, autor, fecha, modificación), como `bo.Sps_ObtenerMenu` (BD `ICAP_Afiliacion/bo/StoredProcedures/Sps_ObtenerMenu.sql:11-24`).
- `SET NOCOUNT ON`, `BEGIN TRY / BEGIN CATCH`; los de escritura con `BEGIN TRAN` / `COMMIT` / `ROLLBACK` dentro del `TRY` y `XACT_ABORT ON`.
- **Primer result set **`EjecucionCorrecta BIT, Mensaje VARCHAR(500)`; los datos van después. La API lee un result set por propiedad de su clase de respuesta y en el mismo orden (`Api_PlataformaComercialOperativa.Datos/Repositorios/BaseDatos/AfiliacionRepositorio.cs:77-113`, `ExecuteStoredProcedureDapperAsync`), así que el orden de los `SELECT` es contrato. Un error de negocio (permiso, validación) devuelve `EjecucionCorrecta = 0` y el motivo en `Mensaje`, sin `RAISERROR`.
- Los SPs de escritura reciben `@p_Nomina INT` (la API identifica al usuario por la nómina del request; no autentica) y validan permiso y asignación con `Aud.Sps_ValidaPermisoAuditoria` antes de escribir.
- Lecturas de tablas de otros módulos con `WITH (NOLOCK)`, como los SPs vecinos.
- Paginación con `OFFSET ISNULL(@p_Offset, 0) ROWS FETCH NEXT ISNULL(@p_Limit, 1000000) ROWS ONLY`, patrón de `dbo.Sps_Reporte_TramitesValidacion` (BD `ICAP_Afiliacion/dbo/StoredProcedures/Sps_Reporte_TramitesValidacion.sql:7-8,292-293`). El orden por columna se elige con `CASE` sobre una lista cerrada, sin SQL dinámico.
- Sin `STRING_AGG`, `STRING_SPLIT` ni `OPENJSON` (piso SQL Server 2012). Listas de entrada como texto separado por comas que se parte con `XML`; textos concatenados con `FOR XML PATH`.
- Permisos: `GRANT EXECUTE ON SCHEMA::Aud` al login de la cadena `ConnectionStrings:AfiliacionDB` de la API. Ningún otro login.

Estado de todos los nuevos: borrador del 2026-12-07, no creados en desa.

## Esquema `Aud`

### Nuevos

- `Aud.Sps_ValidaPermisoAuditoria` (A2): perfil de la nómina, permiso para la acción y asignación del folio.
- `Aud.Sps_IndicadoresMuestra` (B1): indicadores del periodo y días ya usados.
- `Aud.Spi_ConfiguracionMuestra` (B3): guarda una configuración o reutiliza una del historial.
- `Aud.Sps_ConfiguracionVigente` (B3): configuración que rige hoy (personalizada o predeterminada).
- `Aud.Sps_HistorialConfiguraciones` (B3): historial de configuraciones.
- `Aud.Spp_GenerarMuestra` (B5): selecciona y guarda la muestra.
- `Aud.Sps_CalibradoresDisponibles` (B8): usuarios elegibles para asignar, con disponibilidad.
- `Aud.Spp_AsignarFolios` (B8): reparto aleatorio y equitativo.
- `Aud.Sps_MuestreoDiario` (C1): bandeja; también da la tabla de folios de Generación de muestreo (hallazgo HB-05).
- `Aud.Sps_ExpedienteAuditoria` (D2): encabezado, documentos, hallazgos y contador del folio.
- `Aud.Spi_EvaluacionDocumento` (D6): guarda la evaluación de un documento.
- `Aud.Sps_GeolocalizacionFolio` (E1): coordenadas por documento, domicilio del AP y coincidencia.
- `Aud.Spi_MarcajeGeolocalizacion` (E4): respuesta Sí/No de riesgo en geolocalización.
- `Aud.Spu_FinalizarAuditoria` (F1): cierra el folio.
- `Aud.Spu_ReabrirFolio` (F1): reabre un folio Finalizado (solo Coordinador A).
- `Aud.Sps_ReporteAuditorias` (G1): reporte con filtros, paginado o completo para Excel.

Propuestos fuera de la estimación (se diseñan para que el flujo cierre; van como hallazgo, no suman horas aquí):

- `Aud.Spu_IniciarRevision` (hallazgo HB-02): Pendiente → En revisión al abrir el expediente (HU-05 CA-04).
- `Aud.Spi_DisponibilidadCalibrador` (hallazgo HB-01): mantiene la bandera de disponibilidad, si P-08 confirma la bandera.

### Modificados

Ninguno. El módulo no cambia ningún SP existente.

### Existentes que se reutilizan sin cambios

| **SP / función** | **Quién lo usa** | **Para qué** | **Definición** |
| --- | --- | --- | --- |
| `bo.Sps_ObtenerMenu` | API `Api_PlataformaComercialOperativa.Datos/Repositorios/Backoffice/MenuRepositorio.cs:20` | Menú de los perfiles nuevos (A1), con las filas nuevas de `bo.tbl_MenuPerfilesUsuario` | BD `ICAP_Afiliacion/bo/StoredProcedures/Sps_ObtenerMenu.sql:6` (mapea el perfil 26 al 19 en la línea 35; no afecta a los perfiles nuevos) |
| `bo.Sps_ObtenerInfoUsuario` | API `Api_PlataformaComercialOperativa.Datos/Repositorios/Backoffice/MenuRepositorio.cs:62` | Da al front el `PerfilUsuarioId` con que se pinta la vista por perfil (A3) | BD `ICAP_Afiliacion/bo/StoredProcedures/Sps_ObtenerInfoUsuario.sql:2` |
| `dbo.Sps_Catalogo_ObtieneParametros` | API `Api_PlataformaComercialOperativa.Datos/Repositorios/Catalogos/CatalogoParametrosRepositorio.cs:23` | Si la API necesita un parámetro `AUD_*`. No devuelve `EjecucionCorrecta` y arma SQL dinámico con la clave (línea 30): los SPs `Aud.*` no lo llaman, leen `dbo.tbl_Catalogo_Parametros` directo | BD `ICAP_Afiliacion/dbo/StoredProcedures/Sps_Catalogo_ObtieneParametros.sql:4` |
| `dbo.Fn_ObtenerFechaFirmaSolicitud` (función) | `Aud.Sps_IndicadoresMuestra`, `Aud.Spp_GenerarMuestra` | Fecha firma de la solicitud, con respaldo `FechaCreacion` como `dbo.Sps_Reporte_TramitesValidacion` (BD `ICAP_Afiliacion/dbo/StoredProcedures/Sps_Reporte_TramitesValidacion.sql:249`) | BD `ICAP_Afiliacion/dbo/Functions/Fn_ObtenerFechaFirmaSolicitud.sql:2` |
| `ValidacionIA.Sps_ResumenDetalleDocumentos` | No se llama. `Aud.Spp_GenerarMuestra`, `Aud.Sps_IndicadoresMuestra` y `Aud.Sps_ExpedienteAuditoria` replican su criterio de lectura | Último resultado IA por pantalla, sin pantallas de firma (6, 23, 24, 25, 28) | BO-despliegue `docs/despliegue/2026-09-22/prioridad1/01_ALTER_PROCEDURE_Sps_ResumenDetalleDocumentos.sql:20` (lectura en líneas 148-158) |
| `ValidacionIA.Spu_EnviaCalibrador` | No se llama. Se lee su efecto: documento con `IdEstadoResultadoIA = 3` e `InconsistenciaDatos = 1` | Excluir folios enviados a calibrador (B1, B5) | Sin definición en ningún repo; uso en BO-despliegue `docs/despliegue/2026-11-03/prioridad1/01_EnviaCalibrador_Video_IdValidacionIA_459072.sql:17-20,140` (hallazgo HB-06) |
| `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle` | API, endpoint 12 de "26021 - APIs (REST)" (D3). Ningún SP `Aud.*` lo llama | Rutas (`Path`) de los archivos del expediente por `RegistroTraspasoId`; cómo se conecta la API a esa base es la pregunta P-21 | Otra base, sin `CREATE` en los clones leídos; uso en `Api_ValidacionIA/ValidacionIA.Infrastructure/Repositories/Documental/DocumentalRepository.cs:32` |
| `dbo.Sps_Imagenes_ObtieneDatosEnvioActualizaExp` | No se llama. Patrón de `Aud.Sps_GeolocalizacionFolio` | Coordenadas: `Geo.tbl_TramiteGeolocalizacion` del proceso 1 y, si faltan, `dbo.tbl_Bitacora_GeolocalizacionFirmas` partiendo el texto "latitud,longitud" | BD `ICAP_Afiliacion/dbo/StoredProcedures/Sps_Imagenes_ObtieneDatosEnvioActualizaExp.sql:111-126` |

---

## Detalle de SPs nuevos

### `Aud.Sps_ValidaPermisoAuditoria` (A2)

| **Parámetros** | `@p_Nomina INT`, `@p_Accion VARCHAR(20)` (`CONFIGURAR`, `GENERAR`, `ASIGNAR`, `VER_TODO`, `AUDITAR`, `FINALIZAR`, `REABRIR`, `VER_REPORTE`), `@p_IdMuestraFolio INT = NULL`, `@p_SinResultado BIT = 0`, `@o_Permitido BIT OUTPUT`, `@o_Mensaje VARCHAR(500) OUTPUT` |
| --- | --- |
| **Quién lo llama** | Todos los SPs `Aud.*` de escritura y los de consulta restringida (`Aud.Sps_CalibradoresDisponibles`, `Aud.Sps_MuestreoDiario`, `Aud.Sps_ExpedienteAuditoria`, `Aud.Sps_GeolocalizacionFolio`, `Aud.Sps_ReporteAuditorias`), con `@p_SinResultado = 1` (solo salidas `OUTPUT`, sin result sets). La API puede llamarlo con `@p_SinResultado = 0` |
| **Lógica** | 1) Lee `PerfilUsuarioId` de `dbo.tbl_Usuarios` por `Nomina` con `Activo = 1`. 2) Lo compara con `AUD_PERFIL_COORDINADOR_A_ID`, `_B_ID` y `AUD_PERFIL_CALIBRADOR_ID`. 3) Aplica la matriz de "26021 - Datos", sección 3. 4) Para `AUDITAR` y `FINALIZAR` con Calibrador, exige `Aud.tbl_MuestraFolio.NominaAsignado = @p_Nomina`. 5) Sin perfil del módulo: no permitido |
| **RS1** | `EjecucionCorrecta`, `Mensaje` (solo con `@p_SinResultado = 0`) |
| **RS2** | `PerfilUsuarioId`, `EsCoordinadorA`, `EsCoordinadorB`, `EsCalibrador`, `Permitido`, `FolioAsignado` (solo con `@p_SinResultado = 0`) |
| **Tablas** | Lee `dbo.tbl_Usuarios`, `dbo.tbl_Catalogo_Parametros`, `Aud.tbl_MuestraFolio` |
| **Garantía** | No escribe. Sin result sets cuando lo llama otro SP, para no ensuciar la respuesta del que llama |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Sps_IndicadoresMuestra` (B1)

| **Parámetros** | `@p_FechaDesde DATE`, `@p_FechaHasta DATE`, `@p_IncluyeAPK BIT = 1`, `@p_IncluyeUEAP BIT = 1` |
| --- | --- |
| **Quién lo llama** | API, al completar las dos fechas (Generación de muestreo) y al abrir el modal Editar (máximos disponibles) |
| **Lógica** | 1) Valida fechas (no futuras, desde ≤ hasta). 2) Prefiltra `dbo.tbl_Solicitud_RegistroTraspaso` por `FechaCreacion` en una ventana del periodo ampliada y por origen (`AUD_ORIGEN_*_ID`), y solo después calcula la fecha firma con `dbo.Fn_ObtenerFechaFirmaSolicitud` (función escalar por fila: el prefiltro evita recorrer toda la tabla). 3) Resultado IA del folio con el último estado por pantalla ("26021 - Datos", sección 2.2). 4) Cuenta validados, aceptados y rechazados. 5) Días usados: todos los días entre `PeriodoDesde` y `PeriodoHasta` de `Aud.tbl_Muestra` |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `FoliosValidados`, `FoliosAceptados`, `FoliosRechazados` |
| **RS3** | `Fecha` (días ya usados, para deshabilitarlos en el calendario) |
| **Tablas** | Lee `dbo.tbl_Solicitud_RegistroTraspaso`, `dbo.tbl_Bitacora_GeolocalizacionFirmas` (por la función), `ValidacionIA.tbl_ValidacionIA`, `dbo.tbl_Catalogo_Parametros`, `Aud.tbl_Muestra` |
| **Garantía** | Solo lectura. Las exclusiones de B5 (AP marcado, ProceSAR) no se aplican aquí: la HU pide en indicadores solo "validados por la IA" (ver pregunta P-03) |
| **Permisos** | Sin validación de perfil (solo lectura de conteos) |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Spi_ConfiguracionMuestra` (B3)

| **Parámetros** | `@p_Nomina INT`, `@p_IncluyeAPK BIT`, `@p_IncluyeUEAP BIT`, `@p_FoliosAceptados INT`, `@p_FoliosRechazados INT`, `@p_PeriodoDesde DATE`, `@p_PeriodoHasta DATE`, `@p_IdConfiguracionReutilizar INT = NULL` |
| --- | --- |
| **Quién lo llama** | API: Actualizar Muestra (modal Editar) y Reutilizar parámetros (modal Historial) |
| **Lógica** | 1) Permiso `CONFIGURAR`. 2) Si viene `@p_IdConfiguracionReutilizar`, toma orígenes y cantidades de ese registro (los parámetros de cantidades se ignoran) y marca `EsReutilizada = 1`. 3) Valida al menos un origen y que aceptados y rechazados no excedan lo disponible del periodo (mismo cálculo que B1). 4) En transacción: `EnCurso = 0` a todas; inserta la nueva con `EnCurso = 1` y `FechaVigencia` = hoy |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `IdConfiguracionMuestra` |
| **Tablas** | Escribe `Aud.tbl_ConfiguracionMuestra`; lee las de B1 |
| **Garantía** | Nunca borra ni edita una configuración anterior (solo cambia `EnCurso`). Siempre hay como máximo una `EnCurso = 1` |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Sps_ConfiguracionVigente` (B3)

| **Parámetros** | Ninguno |
| --- | --- |
| **Quién lo llama** | API: tarjeta "Muestra APK/UEAP" |
| **Lógica** | 1) Busca la `EnCurso = 1` cuya `FechaVigencia` + `AUD_DIAS_CONFIG_PERSONALIZADA` días cubra hoy. 2) Si existe: sus cantidades y "Última ejecución: dd/mm/yyyy hh:mm hrs por {nombre}" (nombre de `dbo.tbl_Usuarios`). 3) Si no: `AUD_MUESTRA_ACEPTADOS_DEFAULT` / `_RECHAZADOS_DEFAULT`, ambos orígenes y "Última ejecución: Configuración predeterminada" |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `IdConfiguracionMuestra` (NULL si predeterminada), `EsPredeterminada`, `IncluyeAPK`, `IncluyeUEAP`, `FoliosAceptados`, `FoliosRechazados`, `TotalFolios`, `UltimaEjecucion` (texto), `TotalConfiguraciones` (mismo conteo que `Aud.Sps_HistorialConfiguraciones`: sin reutilizadas ni predeterminada, para el botón Historial) |
| **Tablas** | Lee `Aud.tbl_ConfiguracionMuestra`, `dbo.tbl_Catalogo_Parametros`, `dbo.tbl_Usuarios` |
| **Garantía** | Solo lectura; no "apaga" la configuración vencida: la vigencia se calcula al leer |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Sps_HistorialConfiguraciones` (B3)

| **Parámetros** | `@p_Offset INT = NULL`, `@p_Limit INT = NULL` |
| --- | --- |
| **Quién lo llama** | API: modal Historial |
| **Lógica** | Lista `Aud.tbl_ConfiguracionMuestra` de la más reciente a la más antigua. Estatus "En curso" si es la vigente según B3, si no "Histórico". `TotalConfiguraciones` cuenta solo `EsReutilizada = 0` (ver pregunta P-09) |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `TotalRegistros`, `TotalConfiguraciones` |
| **RS3** | `IdConfiguracionMuestra`, `FechaConfiguracion` (dd/mm/yyyy hh:mm), `PeriodoAuditado` (dd/mm/yyyy - dd/mm/yyyy), `Origen` (APK, UEAP o ambos), `FoliosAceptados`, `FoliosRechazados`, `Usuario`, `Estatus`, `EsReutilizada` |
| **Tablas** | Lee `Aud.tbl_ConfiguracionMuestra`, `dbo.tbl_Usuarios` |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Spp_GenerarMuestra` (B5)

| **Parámetros** | `@p_Nomina INT`, `@p_FechaDesde DATE`, `@p_FechaHasta DATE` |
| --- | --- |
| **Quién lo llama** | API: botón Generar Muestra |
| **Lógica** | 1) Permiso `GENERAR`. 2) `sp_getapplock` exclusivo `Aud_GenerarMuestra` (una generación a la vez). 3) Valida: fechas no futuras y ningún día del periodo ya usado en `Aud.tbl_Muestra`. 4) Configuración: la vigente de `Aud.Sps_ConfiguracionVigente` (misma lógica, sin llamarlo). 5) Universo en tabla temporal: folios del periodo por fecha firma, de los orígenes de la configuración, validados en su totalidad por la IA, con su resultado (A/R), tipo de documento rechazado (pantallas en estado 5), AP, sucursal, zona y región. 6) Exclusiones: AP con `dbo.tbl_Investigacion_PromotorRiesgo.FechaVigencia >= GETDATE()` (ver pregunta P-01); folios con rechazo ProceSAR en `AUD_PROCESAR_RECHAZOS_EXCLUIDOS` (ver pregunta P-05). 7) Cuotas por día: fin de semana de 3 días con la predeterminada → `AUD_DISTRIBUCION_FIN_SEMANA`; cualquier otro caso → partes iguales por día, residuo a los primeros días (ver pregunta P-04). 8) Rechazados: primero un folio por cada tipo de documento rechazado (al azar dentro del tipo, en el día con más disponibilidad); luego completa la cuota de cada día al azar. 9) Aceptados: por día, mitad Norte y mitad Sur al azar (`ORDER BY NEWID()`); si una región no alcanza, completa con la otra (ver preguntas P-04 y P-06). 10) Si no alcanza la disponibilidad, toma lo que hay. 11) En transacción: inserta `Aud.tbl_Muestra`, `Aud.tbl_MuestraFolio` (estatus 1, sin asignar) y un renglón `GENERAR` por folio en `Aud.tbl_BitacoraEstatusFolio` |
| **RS1** | `EjecucionCorrecta`, `Mensaje` (con aviso si se seleccionaron menos folios que los solicitados) |
| **RS2** | `IdMuestra`, `AceptadosSolicitados`, `RechazadosSolicitados`, `AceptadosSeleccionados`, `RechazadosSeleccionados` |
| **RS3** | Por día: `DiaMuestra`, `Aceptados`, `Rechazados` |
| **Tablas** | Escribe `Aud.tbl_Muestra`, `Aud.tbl_MuestraFolio`, `Aud.tbl_BitacoraEstatusFolio`. Lee `dbo.tbl_Solicitud_RegistroTraspaso`, `dbo.Fn_ObtenerFechaFirmaSolicitud`, `dbo.tbl_OrigenTramite`, `ValidacionIA.tbl_ValidacionIA`, `dbo.tbl_Investigacion_PromotorRiesgo`, la tabla de respuestas ProceSAR que resulte de P-05, `dbo.tbl_Especialistas`, `dbo.tbl_Catalogo_Sucursales`, `dbo.tbl_Catalogo_Zonas`, `dbo.Tbl_Dia_Inhabil`, `dbo.tbl_Catalogo_Parametros`, `Aud.tbl_ConfiguracionMuestra` |
| **Garantía** | Un día no se muestrea dos veces y un folio no entra a dos muestras (índice único en `RegistroTraspasoId`). Si algo falla no queda muestra parcial. No escribe fuera de `Aud` |
| **Pruebas (H3)** | Entre semana, fin de semana 27/27/26, festivo con cuotas iguales, configuración personalizada, disponibilidad insuficiente, reutilización, día ya usado y dos generaciones simultáneas |
| **Reversa** | `DROP PROCEDURE`. Una muestra generada por error se borra por script con su `IdMuestra` (folios, bitácora y muestra), solo si ningún folio salió de Pendiente |

### `Aud.Sps_CalibradoresDisponibles` (B8)

| **Parámetros** | `@p_Nomina INT` |
| --- | --- |
| **Quién lo llama** | API: modal Auto-asignar folios |
| **Lógica** | 1) Permiso `ASIGNAR`. 2) Usuarios activos de `dbo.tbl_Usuarios` con perfil Calibrador, Coordinador A o Coordinador B. 3) Disponibilidad de `Aud.tbl_DisponibilidadCalibrador` (sin fila = disponible) (ver pregunta P-08) |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `Nomina`, `Nombre`, `Perfil`, `Disponible`, `FoliosPendientes` (asignados en Pendiente o En revisión) |
| **Tablas** | Lee `dbo.tbl_Usuarios`, `dbo.tbl_Catalogo_PerfilesUsuario`, `dbo.tbl_Catalogo_Parametros`, `Aud.tbl_DisponibilidadCalibrador`, `Aud.tbl_MuestraFolio` |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Spp_AsignarFolios` (B8)

| **Parámetros** | `@p_Nomina INT`, `@p_IdMuestra INT`, `@p_Nominas VARCHAR(2000)` (nóminas elegidas, separadas por coma) |
| --- | --- |
| **Quién lo llama** | API: Repartir automáticamente |
| **Lógica** | 1) Permiso `ASIGNAR`. 2) Parte la lista con `XML` y valida que cada nómina tenga perfil del módulo. 3) Toma los folios de la muestra en Pendiente, en orden `NEWID()`, y los reparte por turno entre las nóminas (también en orden aleatorio): partes iguales, el residuo uno a cada uno. 4) En transacción: actualiza `NominaAsignado` y `FechaAsignacion`; renglón `ASIGNAR` en la bitácora |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `IdMuestraFolio`, `NominaAsignado`, `NombreAsignado` |
| **Tablas** | Escribe `Aud.tbl_MuestraFolio`, `Aud.tbl_BitacoraEstatusFolio`; lee `dbo.tbl_Usuarios`, `dbo.tbl_Catalogo_Parametros` |
| **Garantía** | No reasigna folios En revisión ni Finalizado |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Sps_MuestreoDiario` (C1)

| **Parámetros** | `@p_Nomina INT`, `@p_IdMuestra INT = NULL`, `@p_SoloUltimaMuestra BIT = 0`, `@p_Folio VARCHAR(11) = NULL`, `@p_FechaDesde DATE = NULL`, `@p_FechaHasta DATE = NULL`, `@p_NominaAP INT = NULL`, `@p_IdEstatusAuditoria TINYINT = NULL`, `@p_OrdenarPor VARCHAR(30) = NULL`, `@p_Descendente BIT = 1`, `@p_Offset INT = NULL`, `@p_Limit INT = NULL` |
| --- | --- |
| **Quién lo llama** | API: bandeja Muestreo diario (HU-05) y tabla "Folios" de Generación de muestreo con `@p_IdMuestra` (HU-04 CA-04, CA-05; hallazgo HB-05) |
| **Lógica** | 1) Permiso: con `VER_TODO` (coordinadores) ve todo; un Calibrador, solo `NominaAsignado = @p_Nomina`, de muestras actuales y pasadas. 2) Muestra: con `@p_IdMuestra`, solo esa; sin él y con `@p_SoloUltimaMuestra = 1`, la de mayor `IdMuestra` (tabla Folios de Generación de muestreo); sin ninguno, todas (bandeja). Filtros opcionales; fechas sobre `FechaFirmaSolicitud`. 3) Orden por columna de una lista cerrada (`FechaSolicitud`, `Folio`, `NominaAP`, `ResultadoIA`, `Origen`, `Estatus`, `Asignacion`). 4) Paginado |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `TotalRegistros` |
| **RS3** | `IdMuestra`, `IdMuestraFolio`, `FechaSolicitud`, `FolioSolicitud`, `NominaAP`, `ResultadoIA` (Aceptado/Rechazado), `Origen`, `IdEstatusAuditoria`, `Estatus`, `NominaAsignado`, `Asignacion` (nombre), `PuedeReabrir` (Finalizado y Coordinador A) |
| **Tablas** | Lee `Aud.tbl_MuestraFolio`, `Aud.tbl_CatEstatusAuditoria`, `dbo.tbl_OrigenTramite`, `dbo.tbl_Usuarios` |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Sps_ExpedienteAuditoria` (D2)

| **Parámetros** | `@p_Nomina INT`, `@p_IdMuestraFolio INT` |
| --- | --- |
| **Quién lo llama** | API: pantalla Revisión documental (y su encabezado, compartido con Geolocalización) |
| **Lógica** | 1) Permiso `AUDITAR` (un Calibrador solo si el folio es suyo). 2) Encabezado: folio, origen, nombre del AP, zona, sucursal, estatus, marcas vigentes (una sola etiqueta con las observaciones concatenadas), solo lectura si Finalizado. 3) Documentos: los de `Aud.tbl_CatDocumentoExpediente` del tipo de trámite; qué documentos aplican a cada tipo de trámite es la pregunta P-28. Si el folio se canceló por intentos de recaptura, solo los que tienen renglón en `ValidacionIA.tbl_ValidacionIA`; el folio cancelado se reconoce según P-29, que no tiene definición en la HU-06 ni en el código (el estado IA 5 es Rechazo Definitivo y no distingue la cancelación). Mientras P-29 no se responda, la lista es la del tipo de trámite. Para cada uno, último resultado IA de su pantalla (criterio de `ValidacionIA.Sps_ResumenDetalleDocumentos`): Aceptado si 2, Rechazado si 4 o 5; diagnóstico "Sin observaciones" si Aceptado; estatus del documento por la evaluación vigente (Pendiente si no hay). 4) Hallazgos del folio: evaluaciones vigentes con hallazgo o marca y marcajes de geolocalización, o la leyenda `AUD_SIN_HALLAZGOS_LEYENDA`. 5) Contador evaluados / total y si se puede finalizar |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | Encabezado: `IdMuestraFolio`, `RegistroTraspasoId` (para pedir las rutas a `ICAP_Documental`; la API no lo muestra), `FolioSolicitud`, `Origen`, `NombreAP`, `Zona`, `Sucursal`, `IdEstatusAuditoria`, `Estatus`, `MarcaRiesgo`, `ObservacionesMarcaje`, `SoloLectura`, `RespuestaRiesgoGeo` |
| **RS3** | Documentos: `IdDocumentoExpediente`, `Documento`, `Orden`, `IdPantalla`, `ClaveDocumento` (para pedir el archivo, endpoint 12 de "26021 - APIs (REST)"), `PlantillaVisor`, `IdEstatusDocumento`, `EstatusDocumento`, `ResultadoIA`, `DiagnosticoIA`, `ResultadoRevision`, `IdTipoHallazgo`, `ComentarioHallazgo`, `MarcaRiesgo`, `IdObservacionMarcaje` |
| **RS4** | Hallazgos: `Documento`, `TipoHallazgo`, `ComentarioHallazgo`, `MarcaRiesgo`, `ObservacionMarcaje`, `Origen` (Revisión documental / Geolocalización) |
| **RS5** | `DocumentosEvaluados`, `DocumentosTotal`, `PuedeFinalizar`, `LeyendaSinHallazgos` |
| **RS6** | Catálogo de tipo de hallazgo activo: `IdTipoHallazgo`, `TipoHallazgo`, `Orden` (para el panel de evaluación, D7) |
| **RS7** | Catálogo de observaciones de marcaje activo: `IdObservacionMarcaje`, `ObservacionMarcaje`, `Orden` (para D7 y E4). Los catálogos van en este SP para no crear un SP ni un endpoint de catálogo que la estimación no tiene (hallazgo HA-03) |
| **Tablas** | Lee `Aud.tbl_MuestraFolio`, `Aud.tbl_CatDocumentoExpediente`, `Aud.tbl_EvaluacionDocumento`, `Aud.tbl_MarcajeFolio`, los catálogos `Aud.tbl_Cat*`, `ValidacionIA.tbl_ValidacionIA`, `Cap.tbl_Pantallas`, `dbo.tbl_Solicitud_RegistroTraspaso`, `dbo.tbl_Especialistas`, `dbo.tbl_Catalogo_Sucursales`, `dbo.tbl_Catalogo_Zonas`, `dbo.tbl_OrigenTramite`, `dbo.tbl_Catalogo_Parametros` |
| **Garantía** | Solo lectura (no cambia el estatus al abrir; ver `Aud.Spu_IniciarRevision`). No llama ni modifica `ValidacionIA.Sps_ResumenDetalleDocumentos`. Los documentos sin pantalla IA salen sin resultado (ver pregunta P-13) |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Spu_IniciarRevision` (propuesto, hallazgo HB-02)

| **Parámetros** | `@p_Nomina INT`, `@p_IdMuestraFolio INT` |
| --- | --- |
| **Quién lo llama** | API: Auditar Expediente desde Muestreo diario, antes de `Aud.Sps_ExpedienteAuditoria` |
| **Lógica** | 1) Permiso `AUDITAR`. 2) Si el folio está Pendiente: pasa a En revisión y deja renglón `INICIAR_REVISION`. 3) Si está En revisión o Finalizado: no cambia nada |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `IdEstatusAuditoria`, `SoloLectura` |
| **Tablas** | Escribe `Aud.tbl_MuestraFolio`, `Aud.tbl_BitacoraEstatusFolio` |
| **Garantía** | Idempotente: abrir dos veces no duplica bitácora |
| **Reversa** | `DROP PROCEDURE`. Sin este SP, la transición ocurre al guardar la primera evaluación (D6), como dice la estimación |

### `Aud.Spi_EvaluacionDocumento` (D6)

| **Parámetros** | `@p_Nomina INT`, `@p_IdMuestraFolio INT`, `@p_IdDocumentoExpediente SMALLINT`, `@p_ResultadoRevision BIT`, `@p_IdTipoHallazgo SMALLINT = NULL`, `@p_ComentarioHallazgo VARCHAR(500) = NULL`, `@p_MarcaRiesgo BIT = 0`, `@p_IdObservacionMarcaje TINYINT = NULL` |
| --- | --- |
| **Quién lo llama** | API: Guardar evaluación |
| **Lógica** | 1) Permiso `AUDITAR`. 2) Rechaza si el folio está Finalizado o si el documento no aplica al tipo de trámite. 3) Reglas: Correcto → sin hallazgo ni marca; Incorrecto → hallazgo o marca obligatorio; marca → observación obligatoria ("26021 - Datos", sección 4.4). 4) En transacción: la evaluación vigente anterior del documento pasa a `Vigente = 0` (y su marcaje, si tenía); inserta la nueva con `IdEstatusDocumento` 3 (Correcto) o 2 (Incorrecto) y `NumeroRevision` del folio; si hay marca, inserta `Aud.tbl_MarcajeFolio` con origen 1; si el folio estaba Pendiente pasa a En revisión con renglón `EVALUAR` en la bitácora. 5) Calcula el siguiente documento sin evaluar |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `IdEvaluacionDocumento`, `IdEstatusDocumento`, `IdEstatusAuditoria` (del folio, después de guardar), `DocumentosEvaluados`, `DocumentosTotal`, `SiguienteIdDocumentoExpediente` (NULL si no queda ninguno) |
| **Tablas** | Escribe `Aud.tbl_EvaluacionDocumento`, `Aud.tbl_MarcajeFolio`, `Aud.tbl_MuestraFolio`, `Aud.tbl_BitacoraEstatusFolio`; lee `Aud.tbl_CatDocumentoExpediente`, `Aud.tbl_CatTipoHallazgo`, `Aud.tbl_CatObservacionMarcaje` |
| **Garantía** | Nunca borra una evaluación: la anterior queda con `Vigente = 0`, también después de reabrir (ver pregunta P-17) |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Sps_GeolocalizacionFolio` (E1)

| **Parámetros** | `@p_Nomina INT`, `@p_IdMuestraFolio INT` |
| --- | --- |
| **Quién lo llama** | API: pestaña Geolocalización de documentos |
| **Lógica** | 1) Permiso `AUDITAR`. 2) Por documento capturado: fecha, hora y coordenadas. Fuente por documento firmado: `dbo.tbl_Bitacora_GeolocalizacionFirmas` (`ClaveDocumento`, texto "latitud,longitud", `Fecha`); fuente por proceso: `Geo.tbl_TramiteGeolocalizacion`. Orden, el del SP existente `dbo.Sps_Imagenes_ObtieneDatosEnvioActualizaExp` (líneas 111-126): primero `Geo.tbl_TramiteGeolocalizacion` del proceso y, si falta, la bitácora de firmas. Qué fuente y clave corresponde a cada documento está abierto (ver pregunta P-11). 3) Domicilio del AP: fuente pendiente (ver pregunta P-10). 4) Coincidencia: distancia con `geography::Point(...).STDistance(...)` menor o igual a `AUD_UMBRAL_COINCIDENCIA_METROS` |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | Documentos: `IdDocumentoExpediente`, `Documento`, `Fecha`, `Hora`, `Latitud`, `Longitud`, `DistanciaMetros`, `CoincideDomicilio` |
| **RS3** | Domicilio del AP: `Domicilio` (texto), `Latitud`, `Longitud`; fuente pendiente (P-10) |
| **RS4** | Marcaje de geolocalización: `RespuestaRiesgoGeo`, `ObservacionMarcaje`, `DocumentoEvidencia`, `SoloLectura` |
| **Tablas** | Lee `dbo.tbl_Bitacora_GeolocalizacionFirmas`, `Geo.tbl_TramiteGeolocalizacion`, `Geo.tbl_GeolocalizacionProceso`, `Aud.tbl_MuestraFolio`, `Aud.tbl_MarcajeFolio`, `Aud.tbl_CatDocumentoExpediente`, `dbo.tbl_Catalogo_Parametros` y la fuente del domicilio del AP |
| **Garantía** | Solo lectura. Coordenadas que no se pueden convertir a número salen vacías y sin coincidencia, sin error |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Spi_MarcajeGeolocalizacion` (E4)

| **Parámetros** | `@p_Nomina INT`, `@p_IdMuestraFolio INT`, `@p_MarcaRiesgo BIT`, `@p_IdObservacionMarcaje TINYINT = NULL`, `@p_IdDocumentoEvidencia SMALLINT = NULL` |
| --- | --- |
| **Quién lo llama** | API: radio No (confirmación) y Guardar Marcaje (Sí) |
| **Lógica** | 1) Permiso `AUDITAR`; rechaza si Finalizado. 2) Sí exige observación (y documento de evidencia). 3) En transacción: el marcaje de geolocalización vigente anterior pasa a `Vigente = 0`; con Sí inserta `Aud.tbl_MarcajeFolio` con origen 2; `RespuestaRiesgoGeo` = 0 o 1. Una respuesta por folio, no por documento |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `RespuestaRiesgoGeo`, `PuedeFinalizar` |
| **Tablas** | Escribe `Aud.tbl_MarcajeFolio`, `Aud.tbl_MuestraFolio`; lee `Aud.tbl_CatObservacionMarcaje` |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Spu_FinalizarAuditoria` (F1)

| **Parámetros** | `@p_Nomina INT`, `@p_IdMuestraFolio INT` |
| --- | --- |
| **Quién lo llama** | API: Finalizar auditoría |
| **Lógica** | 1) Permiso `FINALIZAR`. 2) Valida: folio En revisión; todos los documentos del tipo de trámite (o los capturados, si el folio está cancelado según P-29) con evaluación vigente; `RespuestaRiesgoGeo` no nula. 3) En transacción: estatus Finalizado, `FechaFinalizacion`, `NominaFinaliza`, renglón `FINALIZAR` |
| **RS1** | `EjecucionCorrecta`, `Mensaje` (qué falta, si no se puede) |
| **RS2** | `IdEstatusAuditoria` |
| **Tablas** | Escribe `Aud.tbl_MuestraFolio`, `Aud.tbl_BitacoraEstatusFolio`; lee `Aud.tbl_EvaluacionDocumento`, `Aud.tbl_CatDocumentoExpediente` |
| **Garantía** | Un folio Finalizado no acepta escrituras de D6 ni E4 hasta que se reabre |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Spu_ReabrirFolio` (F1)

| **Parámetros** | `@p_Nomina INT`, `@p_IdMuestraFolio INT` |
| --- | --- |
| **Quién lo llama** | API: Reabrir, desde Generación de muestreo y desde Muestreo diario |
| **Lógica** | 1) Permiso `REABRIR` (solo Coordinador A). 2) Valida que el folio esté Finalizado. 3) En transacción: estatus Pendiente, `NumeroRevision + 1`, limpia `FechaFinalizacion` y `NominaFinaliza`, renglón `REABRIR`. Evaluaciones, hallazgos y marcajes se conservan (ver pregunta P-17) |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `IdEstatusAuditoria`, `NumeroRevision` |
| **Tablas** | Escribe `Aud.tbl_MuestraFolio`, `Aud.tbl_BitacoraEstatusFolio` |
| **Garantía** | No borra nada de la auditoría anterior |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Sps_ReporteAuditorias` (G1)

| **Parámetros** | `@p_Nomina INT`, `@p_FechaDesde DATE = NULL`, `@p_FechaHasta DATE = NULL`, `@p_Observacion TINYINT = NULL` (1 Aceptado, 2 Rechazado), `@p_IdEstatusAuditoria TINYINT = NULL`, `@p_IdMuestra INT = NULL`, `@p_OrdenarPor VARCHAR(30) = NULL`, `@p_Descendente BIT = 1`, `@p_Offset INT = NULL`, `@p_Limit INT = NULL` |
| --- | --- |
| **Quién lo llama** | API: consulta del reporte (paginado) y exportación a Excel (`@p_Offset` y `@p_Limit` nulos: todos los registros del filtro) |
| **Lógica** | 1) Permiso `VER_REPORTE` (solo coordinadores). 2) Folios de todas las muestras, filtrados por fecha firma, estatus y muestra. 3) Observaciones: Aceptado si todas las evaluaciones vigentes son Correcto y no hay marcaje vigente; Rechazado si hay alguna Incorrecta o un marcaje; vacío sin evaluaciones (ver pregunta P-18). 4) Orden por omisión: muestra más reciente primero, luego fecha firma descendente |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **RS2** | `TotalRegistros` |
| **RS3** | `PeriodoMuestra` (dd/mm/yyyy - dd/mm/yyyy), `FolioSolicitud`, `FechaSolicitud`, `Zona` (Norte/Sur, ver pregunta P-06), `Sucursal`, `NSS`, `Observaciones`, `EstatusAuditoria` |
| **Tablas** | Lee `Aud.tbl_MuestraFolio`, `Aud.tbl_Muestra`, `Aud.tbl_EvaluacionDocumento`, `Aud.tbl_MarcajeFolio`, `Aud.tbl_CatEstatusAuditoria`, `dbo.tbl_Solicitud_RegistroTraspaso` (NSS), `dbo.tbl_Catalogo_Sucursales`, `dbo.tbl_Catalogo_Zonas` |
| **Garantía** | Solo lectura. El NSS no se copia a `Aud` |
| **Reversa** | `DROP PROCEDURE` |

### `Aud.Spi_DisponibilidadCalibrador` (propuesto, hallazgo HB-01)

| **Parámetros** | `@p_Nomina INT`, `@p_NominaCalibrador INT`, `@p_Disponible BIT` |
| --- | --- |
| **Quién lo llama** | Por definir: no hay pantalla en la estimación (ver pregunta P-08) |
| **Lógica** | Permiso `ASIGNAR`; inserta o actualiza `Aud.tbl_DisponibilidadCalibrador` |
| **RS1** | `EjecucionCorrecta`, `Mensaje` |
| **Tablas** | Escribe `Aud.tbl_DisponibilidadCalibrador` |
| **Reversa** | `DROP PROCEDURE` |

---

## Despliegue y reversa (H1)

Los SPs van en el paso 6 de los scripts por ambiente ("26021 - Tablas", sección final): un archivo por SP con `IF OBJECT_ID(...) IS NULL EXEC('CREATE PROCEDURE ... AS RETURN')` seguido de `ALTER PROCEDURE`, para que el script se pueda repetir. El `GRANT EXECUTE ON SCHEMA::Aud` va al final. La reversa (`rollback/`) hace `DROP PROCEDURE` de cada uno, antes de borrar tablas. Ningún SP existente cambia, así que la reversa no necesita restaurar versiones anteriores ni tiene prueba de regresión sobre otros módulos.

## Preguntas abiertas de esta página

| Id | Pregunta | Responde (rol) | Efecto si no se responde | Bloquea | Supuesto de la estimación |
| --- | --- | --- | --- | --- | --- |
| P-01 | Regla de 60 días de la HU-06 (productividad del AP marcado a calibrador por 60 días naturales, sin acumular, reiniciando con una marca posterior). ¿Entra en este proyecto? ¿Se apoya en `dbo.tbl_Investigacion_PromotorRiesgo` o en `Aud.tbl_MarcajeFolio`? ¿Las marcas del módulo excluyen al AP de muestras siguientes? | Operaciones y líder técnico | `Aud.Spp_GenerarMuestra` excluye solo por `dbo.tbl_Investigacion_PromotorRiesgo`; la regla de 60 días no se construye (cambiaría `ValidacionIA.ISpu_EvaluarResultado` y `Api_ValidacionIA`, fuera de este módulo) | No (fuera del total; decisión de alcance) | S-08: +24 a 40 h más QA si entra |
| P-02 | La API de la PCO llama a 8 SP que no están en ningún repo: `ConfigPrevia.Sps_ObtenerCatalogosPrevia`, `ConfigPrevia.Spp_GuardarConfiguracionPrevia`, `ConfigPrevia.Sps_ObtenerConfiguracionPrevia`, `ConfigPrevia.Sps_ObtenerConfiguracionPreviaActual`, `AFM.Sps_ConsultaSAFRE_Automatico`, `com.Sps_ValidaClaveFortia`, `com.Sps_ConsultarExistenciaIdPuesto`, `com.Spu_BajaCategoriaTemporal`. Tampoco `ValidacionIA.Spu_EnviaCalibrador`, cuyo efecto lee este módulo. ¿Dónde está su definición vigente y quién la versiona? | Líder técnico del equipo PCO y DBA | Ningún SP `Aud.*` los llama; el riesgo es que el criterio "enviado a calibrador" cambie sin aviso y que un ambiente armado desde el repo no tenga esos objetos | No | Línea base, sección 4.7 de la investigación 03; sin S |
| P-03 | ¿Qué es "validado en su totalidad por la IA" y cuándo un folio es aceptado o rechazado por la IA? ¿Cuenta un rechazo recuperable que luego se aceptó? ¿Los indicadores también excluyen AP marcados y rechazos ProceSAR, o solo la generación? | Operaciones (analista funcional) y equipo de validación IA | Se usa el criterio de "26021 - Datos", sección 2.2, y los indicadores no aplican exclusiones | Sí, B1 y B5 | S-02 |
| P-04 | Prioridad entre reglas de la muestra cuando no alcanza la disponibilidad, reparto por día de una configuración personalizada y si un día corto se completa con otro | Operaciones | Se usa el orden del diseño y no se completa entre días | Sí, B5 | S-11 (puede duplicar B5) |
| P-05 | ¿En qué respuesta de ProceSAR vienen 026, 027 y 494 y con qué `ServicioId`? | Equipo de datos de afiliación | Sin exclusión ProceSAR | Sí, B5 | S-12 |
| P-06 | ¿Qué zonas son Norte y cuáles Sur? | Operaciones | Sin balance Norte/Sur ni columna Zona del reporte | Sí, B5 y G1 | Sin S (hallazgo HB-03) |
| P-08 | ¿De dónde sale la disponibilidad del calibrador y quién la mantiene? | Operaciones | Todos disponibles; `Aud.Spi_DisponibilidadCalibrador` sin uso | No | S-09 |
| P-09 | ¿El modal Historial lista las reutilizaciones? | Analista funcional | Se listan marcadas y no se cuentan | No | S-10 |
| P-10 | ¿Dónde están las coordenadas del domicilio del AP y cuál es el umbral de coincidencia? | Operaciones y arquitectura | `Aud.Sps_GeolocalizacionFolio` sin domicilio ni coincidencia | Sí, E1 (y E2, E3) | S-03 |
| P-11 | ¿Qué fuente y qué `ClaveDocumento` o proceso dan la fecha y coordenadas de cada documento de la HU-07? | Equipo de datos de afiliación | Se usan las del proceso para todos | Sí, E1 | S-04 |
| P-13 | ¿Qué pantalla IA corresponde a cada documento y qué muestran los que la IA no valida? | Operaciones y equipo de validación IA | Documentos sin resultado IA en `Aud.Sps_ExpedienteAuditoria` | Sí, D2 | S-06 |
| P-17 | Al reabrir, ¿los documentos vuelven a Pendiente o conservan su estatus? ¿Se vuelve a preguntar el riesgo de geolocalización? | Analista funcional | Se conservan estatus y respuesta | No | Sin S |
| P-18 | ¿Qué muestra Observaciones en el reporte para un folio sin evaluaciones? | Analista funcional | Vacío | No | Sin S |
| P-21 | La API PCO solo tiene la conexión `AfiliacionDB`. ¿Cómo lee `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle`: cadena nueva (`ConnectionStrings:ICAP_DocumentalDB`, como `Api_ValidacionIA`) o un SP de `ICAP_Afiliacion` entre bases? ¿La cuenta del pool de la API lee el share del expediente en cada ambiente? | Líder técnico del equipo PCO, arquitectura, DBA e infraestructura | El visor del expediente no muestra archivos | Sí, D3 (y H2) | Sin S (riesgo de D3) |
| P-28 | ¿Qué documentos de los 15 de la HU-06 aplican a cada tipo de trámite (registro, traspaso)? La HU-06 dice que la lista y el contador "dependerán del tipo de trámite" pero no da la relación, y el código leído tampoco | Operaciones (analista funcional) | `Aud.tbl_CatDocumentoExpediente` no se puede llenar por tipo de trámite; lista, contador y Finalizar quedan sin definir | Sí, D2 y F1 | Sin S (D2: "lista de documentos según el tipo de trámite") |
| P-29 | ¿Cómo se reconoce un folio "cancelado por rebasar el máximo de intentos de recaptura" (HU-06)? Ni la HU-06 ni el código leído tienen ese dato: `IdEstadoResultadoIA = 5` (`EsCancelado` de `ValidacionIA.Sps_ResumenDetalleDocumentos`) es el estado de cualquier documento con Rechazo Definitivo, que es también lo que hace Rechazado a un folio ("26021 - Datos", sección 2.2), y `IntentosReenvioIA` cuenta reenvíos a la IA, no recapturas. ¿Qué dato o estatus del trámite marca esa cancelación? | Equipo de validación IA y equipo de datos de afiliación | La regla de folio cancelado no se aplica: todo folio lista los documentos de su tipo de trámite (P-28), y un folio cancelado no podría finalizarse | Sí, regla de cancelación de D2 y F1 | Sin S (D2: "si se canceló por intentos de recaptura, solo lo capturado") |
