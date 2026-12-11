# 26021 \- Servicios Web \(SOAP\)

> **Borrador para revisión.**

**No aplica en esta fase.** El módulo de Auditoría no crea, no cambia y no consume ningún servicio SOAP ni WCF. Todo lo que necesita lo sirve la API REST de la Plataforma Comercial Operativa (ver "26021 - APIs (REST)"), que lee la base de datos con SPs del esquema `Aud` y no tiene clientes SOAP.

## Por qué no aplica (evidencia en el código)

| **Pieza** | **Qué se revisó** | **Resultado** |
| --- | --- | --- |
| API PCO (`Api_PlataformaComercialOperativa`, commit `1f48a54`) | Búsqueda de `ServiceReference`, `soap`, `webMethods` y `System.ServiceModel` en `*.cs` y `*.csproj` | Sin resultados. La única llamada a un servicio WCF es un `POST` JSON a `AforeMovilService.svc/RegistrarValidacionDocumental` desde Mesa de aclaración (`Api_PlataformaComercialOperativa.Datos/Repositorios/MesaAclaracion/MesaAclaracionRepositorio.cs:65-146`), que este módulo no usa |
| Controlador nuevo `AuditoriaController` | Diseño de "26021 - APIs (REST)" | Sus 20 endpoints llaman solo a SPs (`Aud.*` en `ICAP_Afiliacion` y `dbo.Sps_Documental_ExpedienteDetalle` en `ICAP_Documental`) y leen archivos del recurso compartido del expediente |
| Front de la sección Calibrador (`PlataformaComercialOperativa`, commit `51be0df`) | Diseño de "26021 - Interfaz de Usuario" | Las pantallas nuevas llaman solo a `apiUrl` (API PCO). No usan `HelperApiService` ni el gateway FCW (`libs/common-services/src/lib/common/helper-api.service.ts:9-19`) |
| Validación IA | Estimación, decisión "Validación IA fase dos" | El módulo lee `ValidacionIA.tbl_ValidacionIA` en la base. No llama a `Api_ValidacionIA` ni a `Api_TramitesManager` |

## Impactos indirectos (sin cambio de contrato)

Ningún servicio cambia. Se dejan anotados los que tocan los datos que el módulo lee, para quien pruebe o mantenga:

- **Servicios **`.svc`** de Fuerza Comercial vía el gateway FCW** (`gatewayFCW_GestionRegistroTraspaso`, `gatewayFCW_AutenticacionINE`, `gatewayFCW_Registro` y demás; `libs/common-services/src/lib/tramites/*.service.ts` del front). Son los que **escriben** el trámite que el módulo audita: documentos del expediente (`AltaDocumentoExpediente.svc`, `AltaDocumento.svc`), geolocalización de la firma (`RegistraGeolocalizacionFirma.svc`) y estatus. El módulo solo lee lo que dejaron. Si alguno cambia dónde guarda un documento o una coordenada, cambia lo que ve el calibrador. Sin cambio en esta fase.
- **webMethods de Backoffice que usa el visor de validación documental** (`VTelAsp`, commit `adc9fca`):
    - `WS_Documental` (endpoint `DOCUMENTAL_PUB_WS_WS_Documental_Port`, `VTelAsp/Web.config:168`), operación `ObtieneExpedienteDetalle`, que llama el webMethod de página `ObtenerDocumento` (`VTelAsp/UI/ValidacionDocumental/Identificacion_Anv_Doc.aspx.cs:38-46`) para obtener las rutas del expediente.
    - `WS_ValidacionesSolicitud` (endpoint `REGISTRO_TRASPASO_pub_WS_WS_ValidacionesSolicitud_Port`, `VTelAsp/Web.config:170`), operaciones `ObtenerDatosRevDoc` (webMethod de página `ObtenerDomicilio`, `VTelAsp/UI/ValidacionDocumental/Identificacion_Anv_Datos.aspx.cs:62-70`), `ObtenerValSolicitudPreguntas` (`Identificacion_Anv_Doc.aspx.cs:16-24`) y `GuardaEvaluacionPreguntas` (`Identificacion_Anv_Doc.aspx.cs:61-69`).
    - `WS_EspedienteMultimedia` (endpoint `REGISTRO_TRASPASO_pub_WS_WS_EspedienteMultimedia_Port`, `VTelAsp/Web.config:167`), operación `ObtenerScriptGrabacion`, que usa la comparativa de video (`VTelAsp/UI/ValidacionDocumental/Audio_Lectura.aspx.cs:40-43`) para el script.

  El módulo toma de Backoffice el **diseño** de las comparativas, no su código ni sus servicios (estimación, decisión "Comparativas del visor de Backoffice"). En lugar de `WS_Documental`, la API PCO lee `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle`, que ya usa `Api_ValidacionIA`. En lugar de `WS_ValidacionesSolicitud` y `WS_EspedienteMultimedia`, lee los datos capturados y el script en la base. Qué SPs hay detrás de ese webMethods está abierto (ver "26021 - APIs (REST)", pregunta P-20). La evaluación del calibrador se guarda en las tablas nuevas `Aud.*`, no con `GuardaEvaluacionPreguntas`: la validación documental de Backoffice no se toca.
- `AforeMovilService.svc`** (ICAP\_AfiliacionServices) y **`WS_AforeMovil`**.** Sin relación con el módulo: concluyen expedientes de Afore Móvil. La tarjeta "Muestra Afore Móvil" solo se pinta, deshabilitada, sin llamar a nada (ver "26021 - Interfaz de Usuario").

## Corte y estado

No hay nada que construir, desplegar ni revertir en esta página. Si una respuesta de P-20 obliga a consumir `WS_ValidacionesSolicitud` desde la API PCO (porque los datos solo salen de ese webMethods), esta página deja de ser "No aplica": haría falta un cliente SOAP nuevo en la API y horas que la estimación no tiene, y se reporta como cambio de alcance.

## Preguntas abiertas de esta página

| Id | Pregunta | Responde (rol) | Efecto si no se responde | Bloquea | Supuesto de la estimación |
| --- | --- | --- | --- | --- | --- |
| P-20 | ¿Qué SP o tablas dan los datos capturados por documento (CURP, INE, domicilio) y el script del video? En Backoffice llegan por los webMethods `WS_ValidacionesSolicitud` y `WS_EspedienteMultimedia`. Si no hay SP de fondo, hace falta un SP `Aud.*` nuevo o un cliente SOAP, que la estimación no tiene | Equipo de datos de afiliación | El endpoint 13 no tiene fuente; sin comparativas de datos ni script del video | Sí, D3 y D5 | Sin S (riesgo de D3) |
