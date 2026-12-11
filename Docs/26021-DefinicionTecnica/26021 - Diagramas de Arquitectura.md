# 26021 \- Diagramas de Arquitectura

> **Borrador para revisión.**

Esta página trae siete diagramas del módulo de Auditoría y asignación de muestras de la PCO: (1) la arquitectura de componentes, con lo nuevo separado de lo existente; (2a, 2b) la generación y asignación de la muestra (HU-04) y el reporte de auditorías (HU-08); (3a, 3b) la auditoría del expediente: bandeja, revisión documental, geolocalización, finalizar y reabrir (HU-05 a HU-07); y (4, 5) los estados del folio y del documento. Al final va el despliegue por pieza.

Debajo de cada diagrama va la lista numerada que lo explica; entre paréntesis, la actividad de la estimación ("26021 - Estimación") de cada paso. Los nombres de tablas, SPs, endpoints y pantallas son los de la estimación; su detalle está en "26021 - Tablas", "26021 - Procedimientos Almacenados", "26021 - APIs (REST)" y "26021 - Interfaz de Usuario".

Ambientes y servidores se nombran por rol: servidor web del front, servidor de la API PCO, servidor de base de datos de afiliación y share de archivos del expediente. Desarrollo, QA y producción tienen cada uno los suyos.

## Resumen de piezas

| **Pieza** | **Tipo** | **Estado** | **Actividad** |
| --- | --- | --- | --- |
| App de la sección Calibrador: pestaña Auditoría (Generación de muestreo, Muestreo diario, expediente) y sección Reporte de auditorías | Front Angular | Nuevo (la sección existe fuera de `develop`, ver pregunta P-23) | B0, B2, B4, B7, B9, C3, D4, D5, D7, E2, E3, E4, F2, G3, A3 |
| `AuditoriaController` y `AuditoriaRepositorio` | API .NET 6 | Nuevo | B6, C2, D3, F3, G2 |
| Esquema `Aud` de `ICAP_Afiliacion`: tablas, catálogos y SPs `Aud.Sp*` | Base de datos | Nuevo | A2, B1, B3, B5, B8, C1, D1, D2, D6, E1, E4, F1, G1 |
| Filas de perfiles, menú y parámetros en `dbo` y `bo` | Base de datos | Modificado (solo filas nuevas) | A1, B3 |
| Host de la PCO (shell Angular con Module Federation) | Front Angular | Existente (se reutiliza sin cambio) | — |
| `MenuController` y `bo.Sps_ObtenerMenu` / `bo.Sps_ObtenerInfoUsuario` | API y base | Existente (se reutiliza sin cambio) | — |
| Esquemas `ValidacionIA` y `Geo`, tablas `dbo` de origen, zonas, usuarios y riesgo | Base de datos | Existente (solo lectura) | — |
| `ICAP_Documental` y share de archivos del expediente | Base de datos y archivos | Existente (solo lectura) | — |

Lo existente, leído en el código:

| **Objeto** | **Dónde** |
| --- | --- |
| Rutas remotas del host | `PlataformaComercialOperativa/apps/plataforma-comercial-operativa/src/app/app.routes.ts:20` (`loadRemoteModule`) |
| API sin autenticación | `Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa/Program.cs:41` (`UseAuthorization` sin esquema de autenticación registrado) |
| Menú y perfil del usuario | `Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa/Controllers/MenuController.cs:28` (`get-menu`) y `:50` (`obtener-info-usuario`); `Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa.Datos/Repositorios/Backoffice/MenuRepositorio.cs:20` (`bo.Sps_ObtenerMenu`) y `:62` (`bo.Sps_ObtenerInfoUsuario`) |
| Ejecutor de SPs (Dapper) | `Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa.Datos/Repositorios/BaseDatos/AfiliacionRepositorio.cs:77` (`ExecuteStoredProcedureDapperAsync`) |
| Única cadena de conexión de la API | `Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa.Datos/Conexion/AfiliacionConexion.cs:18` (parámetro `AfiliacionDB`) |
| Lectura de archivos del expediente | `Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa.Datos/Repositorios/MesaAclaracion/MesaAclaracionRepositorio.cs:241-297`; `Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa.Datos/Utilerias/UtilFile.cs:12` (`GetFileDataBase64`) |
| Excel | `Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa.Datos/Repositorios/MesaAclaracion/MesaAclaracionRepositorio.cs:305` (ClosedXML 0.102.2, `Api_PlataformaComercialOperativa/Api_PlataformaComercialOperativa.Datos/Api_PlataformaComercialOperativa.Datos.csproj:13`) |
| Rutas del expediente en `ICAP_Documental` | `Api_ValidacionIA/ValidacionIA.Infrastructure/Repositories/Documental/DocumentalRepository.cs:32` (`dbo.Sps_Documental_ExpedienteDetalle`) |
| Resultado IA por documento | `backoffice/docs/despliegue/2026-09-22/prioridad1/01_ALTER_PROCEDURE_Sps_ResumenDetalleDocumentos.sql:20` (`ValidacionIA.Sps_ResumenDetalleDocumentos`, lee `ValidacionIA.tbl_ValidacionIA` en `:148`) |
| Coordenadas por trámite | `ICAP_Afiliacion/ICAP_Afiliacion/Geo/Tables/tbl_TramiteGeolocalizacion.sql:1` (`Latitud`, `Longitud`, `FechaCreacion` por `idGeolocalizacionProceso`) |
| Fecha firma, origen, riesgo, zonas, usuarios, parámetros, perfiles y menú | `ICAP_Afiliacion/ICAP_Afiliacion/dbo/Functions/Fn_ObtenerFechaFirmaSolicitud.sql:2`, `dbo/Tables/tbl_OrigenTramite.sql:1`, `dbo/Tables/tbl_Investigacion_PromotorRiesgo.sql:1`, `dbo/Tables/tbl_Catalogo_Zonas.sql:1`, `dbo/Tables/tbl_Usuarios.sql:1`, `dbo/Tables/tbl_Catalogo_Parametros.sql:1`, `dbo/Tables/tbl_Catalogo_PerfilesUsuario.sql:1`, `bo/Tables/tbl_MenuPerfilesUsuario.sql:1` (rutas relativas a `ICAP_Afiliacion/ICAP_Afiliacion`) |

## 1. Situación actual

Hoy no existe el módulo de Auditoría. La validación IA fase dos deja el resultado de cada documento en `ValidacionIA.tbl_ValidacionIA`; los folios con algún documento dudoso los envía a calibrador `ValidacionIA.Spu_EnviaCalibrador` (lo invoca, por ejemplo, `backoffice/docs/despliegue/2026-11-03/prioridad1/01_EnviaCalibrador_Video_IdValidacionIA_459072.sql:140`). Los folios que la IA validó en su totalidad pasan sin revisión humana. La PCO tiene el host Angular con sus apps remotas y la API PCO, que ejecuta SPs de `ICAP_Afiliacion` sin autenticar al usuario. Ese flujo no cambia: el módulo nuevo solo **lee** la validación IA, la geolocalización y el expediente, y escribe en su propio esquema `Aud`.

## 2. Solución propuesta: arquitectura de componentes

1. **Acceso (A1, A3).** El usuario (Coordinador A, Coordinador B o Calibrador) entra al host de la PCO por HTTPS. El host pide su perfil y su menú a `MenuController` (existente), que lee `bo.Sps_ObtenerInfoUsuario` y `bo.Sps_ObtenerMenu`; los tres perfiles y el menú de la sección Calibrador son filas nuevas en `dbo.tbl_Catalogo_PerfilesUsuario` y `bo.tbl_MenuPerfilesUsuario` (A1). El front decide qué ve cada perfil a partir de `perfilUsuarioId` (A3).
2. **App de la sección Calibrador (B0, G3).** El host carga la app de la sección Calibrador por Module Federation, como a sus demás remotos. Ahí van la pestaña Auditoría (B0) y la sección Reporte de auditorías dentro de Reporte detallado (G3). Dónde vive hoy esa app es la pregunta P-23 (S-01).
3. **API (B6, C2, D3, F3, G2).** La app llama por REST/JSON a `AuditoriaController` (nuevo), que con `AuditoriaRepositorio` (nuevo) ejecuta los SPs `Aud.Sp*` con el ejecutor Dapper existente. La API sigue sin autenticar: la nómina viaja en el request.
4. **Permisos en la base (A2).** Cada SP de escritura (configurar, generar, asignar, evaluar, marcar, finalizar y reabrir) y cada consulta que devuelve folios, expediente, geolocalización o reporte llama a `Aud.Sps_ValidaPermisoAuditoria` (extensión sobre la estimación, pregunta P-19), que resuelve el perfil de la nómina y si el folio le está asignado. Es el control real; el menú y el front solo ocultan.
5. **Esquema **`Aud`** (D1 y SPs de cada bloque).** Guarda configuración, muestra, folios, evaluaciones, marcajes y bitácora. Sus SPs leen, sin escribir, `ValidacionIA` (resultado IA), `Geo` (coordenadas) y `dbo` (origen, fecha firma, riesgo del AP, zonas, usuarios y parámetros).
6. **Expediente (D3).** Para mostrar imagen, PDF y video, la API obtiene la ruta de cada archivo de `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle` y lee el archivo del share; el video se sirve en streaming, no en base64. Hoy la API PCO solo tiene la conexión `AfiliacionDB`: cómo llega a `ICAP_Documental` está abierto (ver pregunta P-21).
7. **Reporte (G1, G2, G3).** `Aud.Sps_ReporteAuditorias` devuelve la consulta paginada y la API arma el Excel con ClosedXML, como ya lo hace en Mesa de aclaración. Su flujo está en el diagrama 2b.

- Lo nuevo se reconoce en el diagrama por la etiqueta `NUEVO`; lo que se reutiliza sin cambio, por `EXISTENTE`. Las flechas punteadas son lecturas de datos existentes.

## 3. Flujo de generación de la muestra (HU-04): consulta y configuración

1. **Fechas (B2).** El coordinador elige Fecha desde y Fecha hasta; el calendario deshabilita fechas futuras y días ya muestreados. Al completar las dos fechas la app consulta sola (sin botón Consultar).
2. **Indicadores (B6, B1).** La app pide los indicadores a `AuditoriaController`, que ejecuta `Aud.Sps_IndicadoresMuestra`. El SP lee los folios del rango por fecha firma (`dbo.Fn_ObtenerFechaFirmaSolicitud`), de origen APK o UEAP (`dbo.tbl_OrigenTramite`) y validados en su totalidad por la IA (`ValidacionIA.tbl_ValidacionIA`), y devuelve total, aceptados, rechazados y los días ya usados en muestras anteriores. Qué es "validado en su totalidad" a nivel folio está abierto (ver pregunta P-03).
3. **Configuración vigente (B6, B3).** La app pide la configuración vigente; `Aud.Sps_ConfiguracionVigente` devuelve la última ejecución o, si no hay, la predeterminada 40 aceptados y 40 rechazados, que lee de `dbo.tbl_Catalogo_Parametros`. La app la pinta en la tarjeta "Muestra APK/UEAP" (B4).
4. **Editar, Historial y Reutilizar (B4, B6, B3).** Desde los modales de la tarjeta, el coordinador cambia orígenes y cantidades (sin pasar la disponibilidad) o reutiliza una configuración anterior. La app consulta el historial (`Aud.Sps_HistorialConfiguraciones`) y guarda con `Aud.Spi_ConfiguracionMuestra`, que crea un registro nuevo En curso, pasa los demás a Histórico y valida el permiso (A2). La configuración personalizada dura un día.

## 4. Flujo de generación de la muestra (HU-04): generar, asignar y reporte (HU-08)

1. **Generar Muestra (B4, B6, B5).** El coordinador da clic en Generar Muestra; la API ejecuta `Aud.Spp_GenerarMuestra`, que valida el permiso (A2) y aplica la configuración vigente sin pasar la disponibilidad. Reparte por día (entre semana el día anterior; fin de semana 27/27/26; festivos acumulados), excluye al AP con marca de riesgo (`dbo.tbl_Investigacion_PromotorRiesgo`) y los rechazos de ProceSAR 026, 027 y 494 (ver pregunta P-05), balancea Norte y Sur en aceptados (`dbo.tbl_Catalogo_Zonas`) y mete al menos un rechazado por tipo de documento, con selección aleatoria. Qué regla manda cuando no alcanzan todas está abierto (ver pregunta P-04). Escribe `Aud.tbl_Muestra` y `Aud.tbl_MuestraFolio`, deja cada folio en Pendiente y sin asignar, y marca los días como usados.
2. **Tabla Folios (B7).** La app muestra los folios de la muestra con orden y paginación de 10. La alimenta `Aud.Sps_MuestreoDiario` (C1) filtrado por la muestra: la estimación no nombra un SP para esta tabla (hallazgo HB-05).
3. **Auto-asignar (B9, B6, B8).** El coordinador abre el modal de asignación automática; la API ejecuta `Aud.Sps_CalibradoresDisponibles` (usuarios con perfil Calibrador o Coordinador de `dbo.tbl_Usuarios` y su disponibilidad, ver pregunta P-08) y, con los seleccionados, `Aud.Spp_AsignarFolios`, que reparte en partes iguales y al azar y valida el permiso (A2). La app refresca la columna Asignación.
4. **Ver Reporte de Auditorías (B7, G3).** El botón lleva a la sección Reporte de auditorías de la pestaña Reporte detallado, filtrada por la muestra. Solo la ven los coordinadores (A3).
5. **Consulta y Excel (G2, G1).** La app pide la consulta o el Excel; la API ejecuta `Aud.Sps_ReporteAuditorias` con los filtros (fecha de solicitud, observaciones, estatus y muestra) y, para el Excel, arma el archivo con todos los registros del filtro, no solo la página.

## 5. Flujo de auditoría del expediente (HU-05, HU-06): bandeja y revisión documental

1. **Bandeja (C2, C1, C3).** La pantalla Muestreo diario pide la bandeja; `Aud.Sps_MuestreoDiario` devuelve al calibrador solo lo que tiene asignado (de muestras actuales y pasadas) y al coordinador todo, con filtros, orden y paginación.
2. **Auditar Expediente (C3).** Abrir el folio no cambia su estatus; uno Finalizado se abre en solo lectura. El diseño pasa el folio de Pendiente a En revisión al guardar la primera evaluación (D6), para que una consulta no escriba. La estimación dice también que pasa al abrirlo (C3); si se decide así, se agrega `Aud.Spu_IniciarRevision` (hallazgo HB-02, pregunta P-22).
3. **Encabezado y documentos (F3, D2).** La API ejecuta `Aud.Sps_ExpedienteAuditoria`: encabezado (folio, origen, AP, zona, sucursal, estatus y marcas) y la lista de documentos según el tipo de trámite, con su estatus, Resultado IA y Diagnóstico IA leídos de la validación IA. La app pinta el encabezado, el contador, las pestañas y la lista lateral (D4).
4. **Archivos (D3).** Para el visor, la app pide cada archivo a la API, que obtiene la ruta del expediente (ver pregunta P-21) y lee el archivo del share; imagen y PDF se devuelven completos y el video en streaming. El visor por tipo de documento (D5) solo muestra, sin descarga.
5. **Guardar evaluación (D7, F3, D6).** El calibrador marca Correcto o Incorrecto y, si es Incorrecto, tipo de hallazgo, comentario y, si marca al asesor, la observación obligatoria. La API ejecuta `Aud.Spi_EvaluacionDocumento`, que valida las reglas de obligatoriedad y el permiso (A2), guarda en `Aud.tbl_EvaluacionDocumento` (y la marca en `Aud.tbl_MarcajeFolio`) y deja el documento en Evaluado o Registrado. La app pasa al siguiente documento y actualiza la sección Hallazgos de este folio.

## 6. Flujo de auditoría del expediente (HU-05, HU-07): geolocalización, finalizar y reabrir

1. **Geolocalización (F3, E1).** La pestaña Geolocalización pide los datos; `Aud.Sps_GeolocalizacionFolio` devuelve por documento fecha, hora, latitud y longitud (de `Geo.tbl_TramiteGeolocalizacion`, que las guarda por proceso, y, si faltan, de `dbo.tbl_Bitacora_GeolocalizacionFirmas` por documento firmado, en el orden del SP existente `dbo.Sps_Imagenes_ObtieneDatosEnvioActualizaExp`; qué fuente corresponde a cada documento es la pregunta P-11), las coordenadas del domicilio del AP y si coinciden por distancia (ver pregunta P-10).
2. **Tabla y mapa (E2, E3).** La app pinta la tabla, la tarjeta del documento y la del domicilio, y el mapa con los dos puntos. La librería y el proveedor de mapas están por aprobar (ver pregunta P-24).
3. **Marcaje (E4).** El calibrador responde Sí o No (sin selección inicial); con Sí, la observación es obligatoria. La API ejecuta `Aud.Spi_MarcajeGeolocalizacion`, que valida el permiso (A2) y guarda la respuesta con su documento de evidencia. El efecto de la marca sobre la productividad futura del AP (60 días) queda fuera de este módulo (ver pregunta P-01).
4. **Finalizar (F2, F3, F1).** Con todos los documentos del trámite evaluados y el marcaje respondido, la app habilita Finalizar auditoría. La API ejecuta `Aud.Spu_FinalizarAuditoria`, que vuelve a validar las dos condiciones y el permiso, deja el folio Finalizado y lo bloquea; las tres pantallas lo muestran en solo lectura.
5. **Reabrir (F2, F3, F1).** Solo el Coordinador A ve Reabrir, con confirmación, en Generación de muestreo y en Muestreo diario. La API ejecuta `Aud.Spu_ReabrirFolio`, que valida el perfil (A2), pasa el folio de Finalizado a Pendiente conservando evaluaciones y hallazgos y lo anota en la bitácora.

## 7. Estados del folio

- **Camino normal.** Generar muestra (B5) → Pendiente → En revisión (C3 o D6, ver pregunta P-22) → validación de Finalizar (F1) → Finalizado (solo lectura). La asignación (B8) no cambia el estatus.
- **Falta evaluar.** Si faltan documentos o el marcaje de geolocalización, Finalizar sigue deshabilitado (F2) y el folio sigue En revisión.
- **Reapertura.** Solo el Coordinador A reabre un folio Finalizado (`Aud.Spu_ReabrirFolio`, F1); el folio vuelve a Pendiente con sus evaluaciones. "Reabierto" no es un estatus del catálogo (ver pregunta P-27).
- **Bitácora.** Cada cambio de estatus se escribe en `Aud.tbl_BitacoraEstatusFolio` (D1, F1).
- **Catálogo.** Estatus de auditoría: Pendiente, En revisión, Finalizado (D1).

## 8. Estados del documento

- **Correcto.** Pendiente → Resultado Correcto → Evaluado (D6, D7).
- **Incorrecto.** Pendiente → Resultado Incorrecto con hallazgo o marca → Registrado; el registro aparece en Hallazgos de este folio (D6, D7).
- **Cierre.** Al finalizar el folio, todos sus documentos quedan en solo lectura (F1).
- **Reapertura.** Al reabrir el folio, el documento se puede volver a evaluar conservando la evaluación anterior (D6): cada reevaluación inserta una nueva y deja la anterior con `Vigente = 0` ("26021 - Tablas"). Si al reabrir los documentos vuelven a Pendiente o conservan su estatus es la pregunta P-17.
- **Catálogo.** Estatus de documento: Pendiente, Registrado, Evaluado (D1).

## 9. Despliegue

| **Pieza** | **Dónde corre** | **Cómo se activa** | **Corte / reversa** |
| --- | --- | --- | --- |
| Esquema `Aud` (tablas, catálogos y SPs), parámetros 40/40, perfiles y menú (H1) | Servidor de base de datos de afiliación (`ICAP_Afiliacion`), en desarrollo, QA y producción, en ese orden | Script de despliegue por ambiente | Script de rollback por ambiente: borra los objetos `Aud` y las filas nuevas de `dbo` y `bo`; no toca tablas existentes |
| `AuditoriaController` y `AuditoriaRepositorio` (H2) | Servidor de la API PCO | Publicación de la API con su configuración por ambiente (parámetro de conexión a `ICAP_Documental` y ruta del share por confirmar, ver pregunta P-21) | Publicar la versión anterior de la API |
| App de la sección Calibrador (H2) | Servidor web del front | Publicación del remoto y de su URL en la configuración del host | Publicar la versión anterior del remoto; sin las filas de menú (H1) la sección no aparece |

## Preguntas abiertas de esta página

| Id | Pregunta | Responde (rol) | Efecto si no se responde | Bloquea | Supuesto de la estimación |
| --- | --- | --- | --- | --- | --- |
| P-01 | La marca de riesgo envía la productividad futura del AP a calibrador por 60 días naturales (HU-06). ¿Entra en este proyecto? ¿Se registra en `dbo.tbl_Investigacion_PromotorRiesgo` o en una tabla propia? | Operaciones y líder técnico | La marca queda registrada en `Aud` pero no tiene efecto sobre el AP | No (fuera del total; decisión de alcance) | S-08 (fuera del total) |
| P-03 | ¿Qué es, a nivel folio, "validado en su totalidad por la IA" y "aceptado o rechazado por la IA" con los cinco estados de la IA? | Operaciones y equipo de validación IA | Indicadores y muestra pueden tomar folios equivocados | Sí, B1 y B5 | S-02 |
| P-04 | Si la disponibilidad no alcanza para cumplir a la vez las cuotas por día, Norte/Sur y al menos un rechazado por tipo de documento, ¿qué regla manda? ¿Cómo se reparte por día una configuración personalizada? | Operaciones | `Aud.Spp_GenerarMuestra` aplica un orden de reglas no acordado | Sí, B5 | S-11 |
| P-05 | ¿En qué respuesta de ProceSAR vienen las claves 026, 027 y 494? | Equipo de datos de afiliación | La exclusión de rechazos ProceSAR no se puede programar | Sí, B5 | S-12 |
| P-08 | ¿De dónde sale la disponibilidad (verde o rojo) de cada calibrador en el modal de autoasignación? | Operaciones | La disponibilidad queda como una bandera manual por usuario | No | S-09 |
| P-10 | ¿Dónde están las coordenadas del domicilio del AP y cuál es el umbral de "coincide con domicilio"? | Operaciones y arquitectura | No hay punto del domicilio en el mapa ni etiqueta de coincidencia | Sí, E1 (y E2, E3) | S-03 |
| P-11 | `Geo.tbl_TramiteGeolocalizacion` guarda coordenadas por proceso. ¿Cada documento tiene su propia fecha, hora y coordenadas, o se toman las del proceso? | Equipo de datos de afiliación | La tabla de geolocalización muestra datos por proceso, no por documento | Sí, E1 | S-04 |
| P-17 | ¿El calibrador puede cambiar la evaluación de un documento ya guardado antes de finalizar? Al reevaluar tras reabrir, ¿se guarda la anterior como historial o se sobrescribe? | Analista funcional | Se construye como en "26021 - Tablas": se puede reevaluar antes de finalizar y cada evaluación anterior se conserva con `Vigente = 0` | No | Sin supuesto (D6 dice "conserva la evaluación anterior") |
| P-19 | La estimación dice que A2 lo llaman los SPs de escritura. Con una API que no autentica, el diseño lo extiende a la configuración, al marcaje de geolocalización y a las consultas que devuelven folios, expediente, archivos, datos capturados, geolocalización o reporte. ¿Se confirma, o basta el filtro de pantalla (A3) para las consultas? | Seguridad de la información y líder técnico | Se construye como está en el diseño (A2 en escrituras y consultas con datos del folio) | No | Sin S (A2, A3) |
| P-21 | La API PCO solo tiene la conexión `AfiliacionDB`. ¿Cómo obtiene las rutas del expediente de `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle`: con un parámetro de conexión nuevo en la API, o con un SP de `ICAP_Afiliacion` que consulte `ICAP_Documental`? ¿Qué cuenta del proceso lee el share en cada ambiente? | Líder técnico del equipo PCO e infraestructura | El visor del expediente (D3, D5) no muestra archivos | Sí, D3 (y H2) | Riesgo de D3 (sin supuesto) |
| P-22 | ¿El folio pasa de Pendiente a En revisión al abrirlo con Auditar Expediente (C3) o al guardar la primera evaluación (D6)? | Analista funcional | Se construye al guardar la primera evaluación (D6) | No | Sin supuesto (la estimación dice las dos) |
| P-23 | ¿En qué rama o repositorio vive la sección Calibrador (menú, Consulta general y Reporte detallado)? ¿Es una app remota del host? | Líder técnico del equipo PCO | No se sabe dónde se monta la pestaña Auditoría ni la sección Reporte de auditorías | Sí, B0 y G3 | S-01 |
| P-24 | ¿Qué librería y proveedor de mapas se aprueban y si la red interna permite salir a ellos? | Infraestructura y seguridad | No hay mapa en la pestaña Geolocalización | Sí, E3 | S-05 |
| P-27 | ¿Un folio reabierto se distingue en bandeja y reporte (estatus "Reabierto" o una marca), o solo vuelve a Pendiente? | Analista funcional | Se pierde de vista qué folios se reabrieron; queda solo en la bitácora | No | Sin supuesto (F1 lo regresa a Pendiente) |
