# 26021 \- Información General del Diseño Técnico

> **Borrador para revisión.**

Motor de Auditoría y Asignación de Muestras - PCO. Borrador para revisión, publicado el 2026-12-07.

## Objetivo y Alcance

### Objetivo

Agregar a la Plataforma Comercial Operativa (PCO), dentro de la sección Calibrador, el módulo de Auditoría: los coordinadores generan cada día una muestra de folios que la validación IA aceptó o rechazó en su totalidad sin pasar por calibrador, la reparten entre calibradores, y estos auditan el expediente (revisión documental contra lo que dijo la IA, hallazgos, marcaje del asesor y geolocalización de la captura) hasta finalizar cada folio. Los coordinadores consultan el resultado en el Reporte de auditorías y lo exportan a Excel. El módulo solo lee la validación IA, la geolocalización y el expediente; escribe únicamente en su esquema nuevo `Aud`.

Prerrequisitos: la sección Calibrador con su menú y la Consulta general de la pestaña Reporte detallado (HU-01, HU-02) ya desarrolladas (ver pregunta P-23), y la validación IA fase dos en operación. Sale de las historias HU-04 a HU-08 del espacio AFI (página 1331101927 y hermanas, bajo "Validación IA fase 2 / Comercial Operativa"), de la presentación funcional del 2026-11-23 y de "26021 - Estimación".

### Alcance

| **Dentro del alcance** |
| --- |
| - **HU-04. Generación de muestreo.** Consulta por fechas con indicadores, muestra predeterminada 40 aceptados / 40 rechazados, edición, historial y reutilización de la configuración, generación con reparto por día y reglas de selección, tabla de folios y asignación automática entre calibradores. - **HU-05. Muestreo diario.** Bandeja por perfil (el calibrador ve lo suyo, el coordinador todo), filtros, Auditar expediente y Reabrir (solo Coordinador A). - **HU-06. Revisión documental del expediente.** Encabezado, lista de documentos por tipo de trámite, visor por tipo de documento sin descarga con Resultado y Diagnóstico IA, evaluación del calibrador con hallazgos y marcaje del asesor. - **HU-07. Geolocalización de documentos.** Tabla, tarjetas, mapa, coincidencia con el domicilio del AP y marcaje obligatorio; Finalizar y reabrir. - **HU-08. Reporte de auditorías.** Sección en Reporte detallado con filtros, tabla y exportación a Excel, solo para coordinadores. - **Perfiles.** Coordinador A, Coordinador B y Calibrador, con su menú y la validación de permisos en la base (la API no autentica). - **Pestañas vecinas.** Seguimiento a promotor, Rechazos PROCESAR y la tarjeta Muestra Afore Móvil, pintadas sin funcionalidad. - **Despliegue.** Scripts de base por ambiente con su reversa, publicación de la API y del front. |

| **Fuera del alcance** |
| --- |
| - Efecto de la marca del asesor sobre su productividad futura (60 días en revisión por calibrador, HU-06): cambia la validación IA, no este módulo; decisión pendiente (P-01, S-08). - Autenticación de la API PCO: afecta a toda la API. - Funcionalidad de Seguimiento a promotor, Rechazos PROCESAR y Muestra Afore Móvil (sin HU). - Reglas pendientes de la Consulta general (HU-02). - Geocodificación de domicilios de AP, si no existen coordenadas (P-10, S-03). - Integrar a `develop` la rama de la Consulta general (P-23, S-01). - Cualquier cambio a la validación IA, a la validación documental de Backoffice o a tablas existentes: el módulo solo lee. |

### Resumen de la solución

- **Base de datos (**`ICAP_Afiliacion`**).** Esquema nuevo `Aud` con 12 tablas (5 catálogos, configuración, muestra, folios, evaluación, marcaje, bitácora y la de disponibilidad propuesta) y 16 SPs nuevos más 2 propuestos. En tablas existentes solo se agregan filas por script: 13 parámetros `AUD_*`, 3 perfiles y su menú. Ningún SP ni tabla existente cambia.
- **API (**`Api_PlataformaComercialOperativa`**).** Controlador nuevo `AuditoriaController` con 20 endpoints y repositorio `AuditoriaRepositorio`, con el ejecutor Dapper y el contrato `ResultadoEjecucion` existentes. Los archivos del expediente se sirven por endpoint; el video en streaming.
- **Front (**`PlataformaComercialOperativa`**).** Pestaña Auditoría (Generación de muestreo, Muestreo diario, Auditar expediente con Revisión documental y Geolocalización) y sección Reporte de auditorías, en la app de la sección Calibrador. Reutiliza la tabla, el paginador, los modales, el reproductor de video IA y el visor PDF existentes; agrega una librería de mapas.
- **Seguridad.** El control de permisos está en la base: `Aud.Sps_ValidaPermisoAuditoria` (A2) resuelve el perfil de la nómina que llega en el request y si el folio le está asignado. El front solo oculta (A3).

### Componentes impactados

| **Componente** | **Repo / base** | **Cambio** | **Actividades** |
| --- | --- | --- | --- |
| App de la sección Calibrador | `PlataformaComercialOperativa` (rama no ubicada, P-23) | Nuevo: pantallas, servicio HTTP, permisos por perfil; modificado: rutas y pestaña Reporte detallado | A3, B0, B2, B4, B7, B9, C3, D4, D5, D7, E2, E3, E4, F2, G3 |
| Host de la PCO | `PlataformaComercialOperativa` | Sin cambio, salvo si la sección Calibrador no es app remota (P-23) | B0, H2 |
| `package.json` del front | `PlataformaComercialOperativa` | Librería de mapas nueva (P-24) | E3 |
| `AuditoriaController`, `AuditoriaRepositorio` y tipos | `Api_PlataformaComercialOperativa` | Nuevo | B6, C2, D3, F3, G2 |
| `ServiciosExtension.cs`, `appsettings*.json` | `Api_PlataformaComercialOperativa` | Modificado: una línea de DI; clave de conexión nueva si P-21 lo decide | B6, D3, H2 |
| Esquema `Aud` | `ICAP_Afiliacion` | Nuevo: tablas, catálogos y SPs | A2, B1, B3, B5, B8, C1, D1, D2, D6, E1, E4, F1, G1 |
| `dbo.tbl_Catalogo_Parametros`, `dbo.tbl_Catalogo_PerfilesUsuario`, `bo.tbl_MenuPerfilesUsuario`, `bo.tbl_Submenu` | `ICAP_Afiliacion` | Solo filas nuevas por script | A1, B3, B5, E1, H1 |
| `ValidacionIA`, `Geo`, `Cap` y tablas `dbo` de trámite, AP, zonas y riesgo | `ICAP_Afiliacion` | Solo lectura | B1, B5, D2, E1, G1 |
| `dbo.Sps_Documental_ExpedienteDetalle` y share del expediente | `ICAP_Documental` | Solo lectura, desde la API | D3 |

### Impactos

| **Tipo** | **Impacto** |
| --- | --- |
| **Datos** | Datos nuevos solo en `Aud`. En tablas existentes, filas nuevas por script con su reversa (parámetros, perfiles, menú). El módulo no escribe en ejecución fuera de `Aud`. No se copia el NSS ni las coordenadas a `Aud`; se guardan nóminas de AP y calibradores y el comentario libre del hallazgo ("26021 - Datos", sección 8) |
| **Plataforma** | Un controlador nuevo en la API y una app (o pantallas) nuevas en el front; ningún endpoint ni pantalla existente cambia de comportamiento. Posible conexión nueva de la API a `ICAP_Documental` y una librería de mapas con salida a internet, ambas por aprobar (P-21, P-24) |
| **Disponibilidad y rendimiento** | `Aud.Spp_GenerarMuestra` recorre el universo de folios del periodo con una función escalar de fecha firma (prefiltro por `FechaCreacion`, hallazgo HB-08) y corre con el timeout de 30 s de Dapper (HA-05); una generación a la vez por bloqueo de aplicación. El video se sirve en streaming para no cargarlo en memoria de la API |
| **Seguridad** | La API no autentica (`Api_PlataformaComercialOperativa/Program.cs:28-45`): el usuario llega como nómina en el request, igual que hoy. El control es A2: `Aud.Sps_ValidaPermisoAuditoria` en cada SP de escritura y en las consultas que devuelven folios, expediente o reporte (extensión sobre la estimación, P-19). El front no tiene guards de autorización: A3 solo oculta. Quien llame a la API con otra nómina actúa como ella; eso no se corrige en este proyecto (fuera de alcance) |
| **Otros sistemas** | Ninguno cambia. La validación IA, Backoffice y los servicios del gateway FCW siguen igual; si cambian dónde guardan documentos, coordenadas o resultados IA, cambia lo que ve el calibrador ("26021 - Servicios Web (SOAP)") |

### Relación de páginas

| **Página** | **Qué trae** |
| --- | --- |
| 26021 - Información General del Diseño Técnico | Esta página: alcance, impactos, preguntas abiertas P-01 a P-29, matriz de trazabilidad y hallazgos |
| 26021 - Diagramas de Arquitectura | Componentes, cuatro flujos de secuencia, estados del folio y del documento, despliegue |
| 26021 - Datos | Bases, reglas de la muestra, permisos por perfil, estados, catálogos, parámetros, perfiles y menú, datos personales y de prueba |
| 26021 - Tablas | Esquema `Aud` columna por columna, tablas existentes que se leen, scripts por ambiente y reversa |
| 26021 - Procedimientos Almacenados | 16 SPs nuevos y 2 propuestos, SPs existentes que se reutilizan, despliegue |
| 26021 - APIs (REST) | `AuditoriaController` con sus 20 endpoints, validación de permisos, dependencia de `ICAP_Documental` |
| 26021 - Servicios Web (SOAP) | No aplica en esta fase, con la evidencia y los impactos indirectos |
| 26021 - Interfaz de Usuario | Pantallas, modales, vista por perfil, componentes reutilizados, configuración del front |

# Acrónimos y Abreviaciones

| **Texto** | **Descripción** |
| --- | --- |
| PCO | Plataforma Comercial Operativa |
| AP | Agente promotor (asesor) que capturó el trámite |
| IA | Validación IA fase dos: resultado automático por documento del expediente |
| HU, CA | Historia de usuario y su criterio de aceptación |
| SP | Procedimiento almacenado de SQL Server |
| `Aud` | Esquema nuevo de `ICAP_Afiliacion` para el módulo (nombre por aprobar, P-16) |
| API | `Api_PlataformaComercialOperativa`, API REST de la PCO (.NET 6, Dapper) |
| FRONT | `PlataformaComercialOperativa`, front de la PCO (Angular 16, Nx, Module Federation) |
| BD | Proyecto SQL `ICAP_Afiliacion` |
| BO | Backoffice, visor de validación documental `VTelAsp` (WebForms) |
| APK, UEAP | Orígenes del trámite que entran a la muestra (`dbo.tbl_OrigenTramite`) |
| ProceSAR | Operadora de la base de datos nacional SAR; sus claves de rechazo 026, 027 y 494 excluyen folios |
| NSS, CURP, INE | Número de seguridad social, clave única de registro de población, credencial de elector |
| DRN | Documento del expediente listado en la HU-06 |
| Coordinador A / B, Calibrador | Perfiles nuevos del módulo (A1) |
| Folio | Solicitud de registro o traspaso (`dbo.tbl_Solicitud_RegistroTraspaso.RegistroTraspasoId`) |
| Muestra | Conjunto de folios seleccionados por `Aud.Spp_GenerarMuestra` para un periodo |
| Hallazgo, marcaje | Observación del calibrador sobre un documento; marca de riesgo sobre el AP |
| A1..H5 | Actividades de "26021 - Estimación" |
| S-01..S-15 | Supuestos de "26021 - Estimación" |
| P-01..P-29 | Preguntas abiertas de este diseño |
| HB, HA, HG, HI | Hallazgos contra la estimación (BD, API y UI, diagramas, integración) |

# Equipo Técnico

|  |  |
| --- | --- |
| @ Líder Técnico | @ Arquitecto de Software |

# Supuestos del diseño

Lo que el diseño toma como base. Lo que no está definido no va aquí: es una pregunta abierta.

1. La API identifica al usuario por la nómina del request, igual que hoy; no se agrega autenticación (A2).
2. Un usuario tiene un solo `PerfilUsuarioId` (`dbo.tbl_Usuarios`); los tres perfiles nuevos se dan de alta como filas (A1). Quién mueve a los usuarios es P-14.
3. Lo existente se lee y no se modifica: validación IA (`ValidacionIA.*`), geolocalización (`Geo.*`), expediente (`ICAP_Documental`), perfiles y menú (`bo.Sps_ObtenerMenu`, `bo.Sps_ObtenerInfoUsuario`) y los componentes del front de `fcw-tramites`, que se copian sin tocar los originales.
4. Los catálogos de `Aud` llevan Id fijos en el script; los Id de perfil, que son `IDENTITY`, se guardan en parámetros `AUD_PERFIL_*` (P-15).
5. Las comparativas del visor toman el diseño de Backoffice, no su código ni sus servicios: la PCO no consume SOAP.
6. La pregunta de riesgo de geolocalización se responde una vez por folio, no por documento (transcripción del 2026-11-23).

# Riesgos

| **Riesgo** | **Efecto** | **Mitigación en el diseño** | **Pregunta** |
| --- | --- | --- | --- |
| Las reglas de la muestra chocan entre sí (cuotas por día, Norte/Sur, uno por tipo de documento, disponibilidad) | Puede duplicar B5 | Orden de aplicación explícito en "26021 - Datos", sección 2.4; la generación informa solicitados contra seleccionados | P-04, P-06 |
| Objetos que el módulo lee y no están versionados (`ValidacionIA.tbl_ValidacionIA`, `Cap.tbl_Pantallas`, `ValidacionIA.Spu_EnviaCalibrador`) | Un cambio sin aviso rompe B1, B5 y D2 | Columnas tomadas de su uso en los scripts de despliegue de Backoffice | P-02 |
| La sección Calibrador no está en `develop` | No se sabe dónde montar las pantallas; hasta 20 h | Rutas `CAL/` propuestas | P-23 |
| Sin fuente de datos capturados, domicilio del AP o coordenadas por documento | Visor de datos y geolocalización incompletos | Fuentes candidatas identificadas | P-20, P-10, P-11 |
| Sin acceso de la API a `ICAP_Documental` o al share | El visor no muestra archivos | Endpoint 12 responde 404 sin tumbar la pantalla | P-21 |
| Rendimiento de la generación | Timeout a los 30 s | Prefiltro por `FechaCreacion`; medir en H3 | HB-08, HA-05 |
| Reversa en producción con auditorías ya registradas | Borrar tablas pierde datos | Respaldo antes del `DROP` ("26021 - Tablas", scripts por ambiente) | — |
| Mapa con salida a internet | El mapa no carga en la red interna | Tabla y tarjetas funcionan sin mapa | P-24 |

# Pruebas (H3, H4)

- **H3, muestra.** Datos de prueba solo en desa y casos de `Aud.Spp_GenerarMuestra` ("26021 - Datos", sección 9; "26021 - Procedimientos Almacenados", ficha de `Aud.Spp_GenerarMuestra`, fila Pruebas).
- **H4, punta a punta por perfil.** Con un usuario de cada perfil, siguiendo los flujos de "26021 - Diagramas de Arquitectura" (secciones 3 a 6) y la matriz de permisos de "26021 - Datos", sección 3:
    1. Coordinador A: consultar, editar y reutilizar configuración, generar, asignar, auditar un folio, geolocalizar, finalizar, reabrir, ver el reporte y exportar a Excel.
    2. Coordinador B: lo mismo, salvo Reabrir, que no debe ver ni poder llamar (la API responde sin permiso).
    3. Calibrador: solo Muestreo diario con sus folios; auditar y finalizar uno suyo; intento de abrir o evaluar un folio de otro calibrador y de llamar Generar, Asignar, Reabrir y Reporte: el SP responde sin permiso.
    4. Folio Finalizado: ninguna escritura aceptada hasta reabrir; tras reabrir, la evaluación anterior se conserva con `Vigente = 0`.

# Preguntas abiertas

Una sola numeración para todas las páginas: cada página cita el mismo P-nn en el texto y en su tabla "Preguntas abiertas de esta página". Las que repetían la misma pregunta en varias páginas se unieron.

| **Id** | **Pregunta** | **Responde (rol)** | **Efecto si no se responde** | **Bloquea** | **Supuesto de la estimación** | **Páginas** |
| --- | --- | --- | --- | --- | --- | --- |
| P-01 | Regla de 60 días de la HU-06: un AP marcado pasa toda su productividad a calibrador por 60 días naturales, sin acumular y reiniciando con una marca posterior. ¿Entra en este proyecto? ¿Se registra en `dbo.tbl_Investigacion_PromotorRiesgo` (ya tiene 60 días de vigencia) o en `Aud.tbl_MarcajeFolio`? ¿Las marcas del módulo excluyen al AP de muestras siguientes? ¿La pantalla avisa al calibrador del efecto al marcar? | Operaciones y líder técnico | La marca queda registrada en `Aud` sin efecto sobre el AP; la exclusión de la muestra lee solo `dbo.tbl_Investigacion_PromotorRiesgo` | No (fuera del total; decisión de alcance) | S-08: +24 a 40 h más QA si entra | Datos, Tablas, Procedimientos Almacenados, Interfaz de Usuario, Diagramas (y diagrama 3b) |
| P-02 | La API de la PCO llama a 8 SP que no están en ningún repo: `ConfigPrevia.Sps_ObtenerCatalogosPrevia`, `ConfigPrevia.Spp_GuardarConfiguracionPrevia`, `ConfigPrevia.Sps_ObtenerConfiguracionPrevia`, `ConfigPrevia.Sps_ObtenerConfiguracionPreviaActual`, `AFM.Sps_ConsultaSAFRE_Automatico`, `com.Sps_ValidaClaveFortia`, `com.Sps_ConsultarExistenciaIdPuesto`, `com.Spu_BajaCategoriaTemporal`. Tampoco tienen `CREATE` versionado `ValidacionIA.tbl_ValidacionIA`, `ValidacionIA.Spu_EnviaCalibrador` ni `Cap.tbl_Pantallas` (el proyecto de BD no tiene esquema `Cap`; sí `MA/Tables/tbl_Pantallas.sql`), que este módulo lee. ¿Dónde está su definición vigente y quién la versiona? | Líder técnico del equipo PCO y DBA | Ningún SP `Aud.*` llama a los 8; el riesgo es que un ambiente armado desde el repo no reproduzca producción y que cambie sin aviso lo que leen B1, B5 y D2 | No | Sin S (línea base, investigación 03, sección 4.7) | Datos, Tablas, Procedimientos Almacenados, APIs (REST) |
| P-03 | ¿Qué es, a nivel folio, "validado en su totalidad por la IA" y "aceptado o rechazado por la IA" con los cinco estados de la IA? Diseño: último estado por pantalla; Aceptado si todos en 2; Rechazado si ninguno en 1, 3 o 4 y alguno en 5. ¿Cuenta un rechazo recuperable que luego se aceptó? ¿Un folio cancelado entra? ¿Los indicadores aplican las exclusiones de la generación (AP marcado, ProceSAR)? | Operaciones (analista funcional) y equipo de validación IA | Se construye con el criterio del diseño; los indicadores sin exclusiones | Sí, B1 y B5 | S-02 (±8 h en B1 y B5) | Datos, Procedimientos Almacenados, Diagramas |
| P-04 | Si la disponibilidad no alcanza para cumplir a la vez las cuotas por día, Norte/Sur y un rechazado por tipo de documento, ¿qué regla manda? ¿Cómo se reparte por día una configuración personalizada? ¿Un día corto se completa con otro? | Operaciones | Se construye con el orden de "26021 - Datos", sección 2.4, sin completar entre días | Sí, B5 | S-11 (puede duplicar B5) | Datos, Procedimientos Almacenados, Diagramas (y diagrama 2b) |
| P-05 | ¿En qué respuesta de ProceSAR vienen las claves 026, 027 y 494 y con qué `ServicioId` de `dbo.tbl_Catalogo_Rechazos`? | Equipo de datos de afiliación | No se puede aplicar la exclusión ProceSAR | Sí, B5 | S-12 (±4 h en B5) | Datos, Tablas, Procedimientos Almacenados, Diagramas (y diagrama 2b) |
| P-06 | ¿Qué zonas son Norte y cuáles Sur? `dbo.tbl_Catalogo_Zonas` no tiene atributo de región. ¿Lista fija (parámetro `AUD_ZONAS_NORTE`) u otro sistema? | Operaciones | Sin balance Norte/Sur y sin columna Zona del reporte | Sí, B5 y G1 | Sin S (hallazgo HB-03) | Datos, Tablas, Procedimientos Almacenados |
| P-07 | ¿Los festivos y puentes de la muestra son los de `dbo.Tbl_Dia_Inhabil` o hay otro calendario? ¿Quién lo mantiene? | Operaciones | Se usa `dbo.Tbl_Dia_Inhabil` | No | Sin S | Datos |
| P-08 | ¿De dónde sale la disponibilidad (verde o rojo) de cada calibrador en la asignación? Diseño: bandera por usuario (`Aud.tbl_DisponibilidadCalibrador`, fuera de la estimación) sin pantalla para mantenerla | Operaciones | Todos aparecen disponibles | No | S-09 (+4 h si sale de calendario o asistencia) | Datos, Tablas, Procedimientos Almacenados, APIs (REST), Interfaz de Usuario, Diagramas |
| P-09 | El historial no cuenta las reutilizaciones, pero cada reutilización crea un registro En curso. ¿El modal Historial las lista? | Analista funcional | Se listan marcadas como reutilizadas y no se cuentan | No | S-10 | Datos, Procedimientos Almacenados, APIs (REST), Interfaz de Usuario |
| P-10 | ¿Dónde están las coordenadas del domicilio del AP (`dbo.tbl_Especialistas` no las tiene) y cuál es el umbral de "Coincide con domicilio"? | Operaciones y arquitectura | Sin domicilio ni coincidencia en la geolocalización | Sí, E1 (y E2, E3) | S-03 (+16 a 24 h si hay que geocodificar) | Datos, Tablas, Procedimientos Almacenados, APIs (REST), Diagramas (y diagrama 3b) |
| P-11 | ¿Qué fuente da la fecha, hora y coordenadas de cada documento de la HU-07? `Geo.tbl_TramiteGeolocalizacion` las guarda por proceso; `dbo.tbl_Bitacora_GeolocalizacionFirmas`, por documento firmado (`ClaveDocumento`). ¿Qué clave o proceso corresponde a cada documento? | Equipo de datos de afiliación | Se muestran las del proceso para todos los documentos | Sí, E1 | S-04 (±6 h en E1) | Tablas, Procedimientos Almacenados, Diagramas (y diagrama 3b) |
| P-12 | ¿Qué `IdOrigenTramite` son APK y UEAP? ¿`UsuarioCreacion` de `dbo.tbl_Solicitud_RegistroTraspaso` es la nómina del AP? ¿Se pueden insertar folios de prueba en desa o se usan folios reales de desa? | Equipo de datos de afiliación | Sin universo de folios ni exclusión por AP marcado | Sí, B1 y B5 | S-15 | Datos, Tablas |
| P-13 | De los 15 documentos de la HU-06, ¿qué pantalla IA y qué `ClaveDocumento` del expediente corresponde a cada uno? ¿Qué muestran en Resultado y Diagnóstico IA los que la IA no valida (Aviso Privacidad, Solicitud, DRN, Ex. Video, Enrolamiento)? | Operaciones (analista funcional) y equipo de validación IA | `Aud.tbl_CatDocumentoExpediente` sin mapeo; esos documentos sin bloque IA | Sí, D2 | S-06 (±8 h en D2 y D5) | Datos, Tablas, Procedimientos Almacenados, Interfaz de Usuario |
| P-14 | Un usuario tiene un solo perfil en la PCO. ¿Quién da de alta a coordinadores y calibradores en los perfiles nuevos? ¿Alguno usa otro módulo de la PCO con otro perfil que perdería? | Seguridad y Operaciones | Nadie ve el módulo; la reversa de perfiles se complica si hay usuarios movidos | Sí, A1 | S-13 (+8 h si hay varios perfiles por usuario) | Datos, Tablas |
| P-15 | ¿Se acepta que los Id de perfil y menú sean distintos por ambiente (resueltos con los parámetros `AUD_PERFIL_*` en la base y una clave de `environment` en el front), o el DBA exige el mismo Id en desa, QA y producción? | DBA | Se usan parámetros | No | Riesgo de H1 ("confirmar que los Id de perfiles y menús sean los mismos en producción") | Tablas, Interfaz de Usuario |
| P-16 | ¿Se aprueba el nombre de esquema `Aud` (no existe hoy en `ICAP_Afiliacion`) o hay una convención que lo cambie? | Arquitectura y DBA | Se crea `Aud` | No | Enfoque de la estimación ("nombre de trabajo `Aud`, por confirmar en el DT") | Tablas |
| P-17 | ¿El calibrador puede cambiar la evaluación de un documento ya guardada antes de finalizar? Al reabrir un folio Finalizado, ¿los documentos vuelven a Pendiente o conservan su estatus? ¿Se vuelve a preguntar el riesgo de geolocalización? | Analista funcional | Se puede reevaluar; cada evaluación anterior se conserva con `Vigente = 0`; al reabrir se conservan estatus y respuesta | No | Sin S (D6: "conserva la evaluación anterior") | Datos, Procedimientos Almacenados, Diagramas (y diagrama 5) |
| P-18 | En el reporte, ¿qué muestra Observaciones para un folio sin ninguna evaluación? | Analista funcional | Vacío | No | Sin S | Datos, Procedimientos Almacenados |
| P-19 | La estimación dice que A2 lo llaman los SPs de escritura. Con una API que no autentica, el diseño lo extiende a la configuración, al marcaje de geolocalización y a las consultas que devuelven folios, expediente, archivos, datos capturados, geolocalización o reporte. ¿Se confirma, o basta el filtro de pantalla (A3) para las consultas? | Seguridad de la información y líder técnico | Se construye como está en el diseño (A2 en escrituras y consultas con datos del folio) | No | Sin S (A2, A3) | APIs (REST), Diagramas |
| P-20 | ¿Qué SP o tablas dan los datos capturados por documento (CURP, INE, domicilio) y el script del video? En Backoffice llegan por los webMethods `WS_ValidacionesSolicitud` y `WS_EspedienteMultimedia`. Si no hay SP de fondo, hace falta un SP `Aud.*` nuevo o un cliente SOAP, que la estimación no tiene | Equipo de datos de afiliación | El endpoint 13 no tiene fuente; sin comparativas de datos ni script del video | Sí, D3 y D5 | Sin S (riesgo de D3) | APIs (REST), Servicios Web (SOAP) |
| P-21 | La API PCO solo tiene la conexión `AfiliacionDB`. ¿Cómo lee `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle`: cadena nueva (`ConnectionStrings:ICAP_DocumentalDB`, como `Api_ValidacionIA`) o un SP de `ICAP_Afiliacion` entre bases? ¿La cuenta del pool de la API lee el share del expediente en cada ambiente? | Líder técnico del equipo PCO, arquitectura, DBA e infraestructura | El visor del expediente no muestra archivos | Sí, D3 (y H2) | Sin S (riesgo de D3) | Datos, Procedimientos Almacenados, APIs (REST), Diagramas (y diagramas 1 y 3a) |
| P-22 | ¿El folio pasa de Pendiente a En revisión al abrirlo con Auditar Expediente (C3, HU-05 CA-04) o al guardar la primera evaluación (D6)? La estimación dice las dos. Diseño: al guardar, para que una consulta no escriba | Analista funcional | Se construye al guardar (D6); si es al abrir, entra `Aud.Spu_IniciarRevision` (HB-02) | No | Sin S (C3 y D6) | Datos, APIs (REST), Interfaz de Usuario, Diagramas (y diagramas 3a y 4) |
| P-23 | ¿En qué rama o repo vive la sección Calibrador con el menú, la Consulta general y la pestaña Reporte detallado (HU-01, HU-02)? ¿Es una app remota del host? | Líder técnico del equipo PCO | No se sabe dónde montar la pestaña Auditoría ni el Reporte de auditorías | Sí, B0 y G3 | S-01 (+16 h FE y +4 h BE si no es app remota) | Interfaz de Usuario, Diagramas |
| P-24 | ¿Qué librería y proveedor de mapas se aprueban (libre o con licencia)? ¿La red interna deja salir a los mapas? ¿Lleva clave por ambiente? | Infraestructura y seguridad | Sin mapa; tabla y tarjetas sí | Sí, E3 | S-05 (±8 h en E3) | Interfaz de Usuario, Diagramas (y diagrama 3b) |
| P-25 | La HU-06 dice "podrá guardar o descargar" y luego "sin permitir su descarga". Se diseñó sin descarga (sin botones, sin `controls`, sin menú contextual). ¿Basta o se pide más (marca de agua, bloqueo de captura)? | Analista funcional | Se construye sin descarga con esos controles | No | S-07 | Interfaz de Usuario |
| P-26 | Los prototipos de Figma no se revisaron. ¿Coinciden pantallas, modales y las cinco plantillas del visor con el prototipo? | Quien revise el diseño, contra el prototipo | Diferencias de forma en las filas FE | No | S-14 (±10 a 20 % en FE) | Interfaz de Usuario |
| P-27 | ¿Un folio reabierto se distingue en bandeja y reporte (estatus "Reabierto" o una marca), o solo vuelve a Pendiente? | Analista funcional | Solo la bitácora dice qué folios se reabrieron | No | Sin S (F1 lo regresa a Pendiente) | Diagramas (y diagrama 4) |
| P-28 | ¿Qué documentos de los 15 de la HU-06 aplican a cada tipo de trámite (registro, traspaso)? La HU-06 dice que la lista y el contador "dependerán del tipo de trámite" pero no da la relación, y el código leído tampoco | Operaciones (analista funcional) | `Aud.tbl_CatDocumentoExpediente` no se puede llenar por tipo de trámite; lista, contador y Finalizar quedan sin definir | Sí, D2 y F1 | Sin S (D2: "lista de documentos según el tipo de trámite") | Datos, Procedimientos Almacenados |
| P-29 | ¿Cómo se reconoce un folio "cancelado por rebasar el máximo de intentos de recaptura" (HU-06)? Ni la HU-06 ni el código leído tienen ese dato: `IdEstadoResultadoIA = 5` (`EsCancelado` de `ValidacionIA.Sps_ResumenDetalleDocumentos`) es el estado de cualquier documento con Rechazo Definitivo, que es también lo que hace Rechazado a un folio ("26021 - Datos", sección 2.2), y `IntentosReenvioIA` cuenta reenvíos a la IA, no recapturas. ¿Qué dato o estatus del trámite marca esa cancelación? | Equipo de validación IA y equipo de datos de afiliación | La regla de folio cancelado no se aplica: todo folio lista los documentos de su tipo de trámite (P-28), y un folio cancelado no podría finalizarse | Sí, regla de cancelación de D2 y F1 | Sin S (D2: "si se canceló por intentos de recaptura, solo lo capturado") | Datos, Procedimientos Almacenados |

Bloquean construcción: P-03, P-04, P-05, P-06, P-10, P-11, P-12, P-13, P-14, P-20, P-21, P-23, P-24, P-28 y P-29 (esta última, solo la regla de folio cancelado de D2 y F1). P-01 no bloquea el módulo pero es una decisión de alcance pendiente.

# Matriz de trazabilidad

Cada actividad de "26021 - Estimación" y dónde queda en este diseño. Las 38 tienen destino.

| **Actividad** | **Página(s)** | **Objeto(s) del DT** |
| --- | --- | --- |
| A1 | Datos (6, 7), Tablas, Procedimientos Almacenados, Diagramas (2) | Filas en `dbo.tbl_Catalogo_PerfilesUsuario`, `bo.tbl_MenuPerfilesUsuario`, `bo.tbl_Submenu`; parámetros `AUD_PERFIL_*`; `bo.Sps_ObtenerMenu`, `bo.Sps_ObtenerInfoUsuario` y `MenuController` (reutilizados) |
| A2 | Procedimientos Almacenados, Datos (3), APIs (REST) (2), Diagramas (2) | `Aud.Sps_ValidaPermisoAuditoria` y su matriz de permisos por perfil |
| A3 | Interfaz de Usuario (2), Diagramas (2) | `permisos-auditoria.service.ts` y su guard de ruta; `LoginService.getUser` (reutilizado) |
| B0 | Interfaz de Usuario (3.1) | `CAL/auditoria/auditoria-layout`; rutas `auditoria/...` de la app Calibrador |
| B1 | Procedimientos Almacenados, Datos (2.1, 2.2), APIs (REST) (endpoint 1), Diagramas (3) | `Aud.Sps_IndicadoresMuestra`; parámetros `AUD_ORIGEN_APK_ID`, `AUD_ORIGEN_UEAP_ID` |
| B2 | Interfaz de Usuario (3.2) | Filtros de fecha e indicadores de `CAL/auditoria/generacion-muestreo` |
| B3 | Tablas, Procedimientos Almacenados, Datos (2.5, 6), Diagramas (3) | `Aud.tbl_ConfiguracionMuestra`; `Aud.Spi_ConfiguracionMuestra`, `Aud.Sps_ConfiguracionVigente`, `Aud.Sps_HistorialConfiguraciones`; parámetros `AUD_MUESTRA_ACEPTADOS_DEFAULT`, `AUD_MUESTRA_RECHAZADOS_DEFAULT`, `AUD_DIAS_CONFIG_PERSONALIZADA` |
| B4 | Interfaz de Usuario (3.2) | Tarjetas "Muestra APK/UEAP" y "Muestra Afore Móvil"; `modal-editar-muestra`, `modal-historial-configuraciones` |
| B5 | Tablas, Procedimientos Almacenados, Datos (2.3, 2.4, 6), Diagramas (4, 7) | `Aud.tbl_Muestra`, `Aud.tbl_MuestraFolio`; `Aud.Spp_GenerarMuestra`; parámetros `AUD_DISTRIBUCION_FIN_SEMANA`, `AUD_PROCESAR_RECHAZOS_EXCLUIDOS`, `AUD_ZONAS_NORTE` |
| B6 | APIs (REST) (1, endpoints 1 a 9), Diagramas (2) | `AuditoriaController`, `IAuditoriaRepositorio`, `AuditoriaRepositorio`, requests y tipos `Auditoria`; línea de DI en `ServiciosExtension.cs` |
| B7 | Interfaz de Usuario (3.2), APIs (REST) (endpoint 7), Diagramas (4) | Tabla Folios y botón Ver Reporte de Auditorías; `Aud.Sps_MuestreoDiario` con `@p_IdMuestra` |
| B8 | Procedimientos Almacenados, Datos (2.6), Tablas | `Aud.Sps_CalibradoresDisponibles`, `Aud.Spp_AsignarFolios`; columnas `NominaAsignado`, `FechaAsignacion` de `Aud.tbl_MuestraFolio` |
| B9 | Interfaz de Usuario (3.2) | `modal-asignacion-automatica` |
| C1 | Procedimientos Almacenados, Diagramas (5) | `Aud.Sps_MuestreoDiario` |
| C2 | APIs (REST) (endpoint 10) | `ObtenerMuestreoDiario` |
| C3 | Interfaz de Usuario (3.3), Diagramas (5) | `CAL/auditoria/muestreo-diario` |
| D1 | Tablas, Datos (4, 5.1, 5.2) | `Aud.tbl_EvaluacionDocumento`, `Aud.tbl_MarcajeFolio`, `Aud.tbl_BitacoraEstatusFolio`, `Aud.tbl_CatEstatusAuditoria`, `Aud.tbl_CatEstatusDocumento`, `Aud.tbl_CatTipoHallazgo`, `Aud.tbl_CatObservacionMarcaje` |
| D2 | Procedimientos Almacenados, Tablas, Datos (5.3, 6), Diagramas (5) | `Aud.Sps_ExpedienteAuditoria`; `Aud.tbl_CatDocumentoExpediente`; parámetro `AUD_SIN_HALLAZGOS_LEYENDA` |
| D3 | APIs (REST) (3, endpoints 12 y 13), Datos (1), Diagramas (2, 5) | `ObtenerArchivoExpediente`, `ObtenerDatosCapturados`; métodos `ObtenerRutaArchivo` y `AbrirArchivo`; lectura de `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle`; clave `ConnectionStrings:ICAP_DocumentalDB` si P-21 la aprueba |
| D4 | Interfaz de Usuario (3.4) | `CAL/auditoria/expediente` (encabezado, contador, pestañas, lista lateral, hallazgos) |
| D5 | Interfaz de Usuario (3.4) | `CAL/auditoria/expediente/visor-comparativa` y sus cinco plantillas; columna `PlantillaVisor`; `invercap-reproductor-video-ia`, `invercap-invercap-validacion-ia-views`, `ngx-extended-pdf-viewer`, `@meddv/ngx-pinch-zoom` (reutilizados) |
| D6 | Procedimientos Almacenados, Datos (4.4), Diagramas (5, 8) | `Aud.Spi_EvaluacionDocumento` |
| D7 | Interfaz de Usuario (3.4) | `CAL/auditoria/expediente/evaluacion-calibrador` |
| E1 | Procedimientos Almacenados, Datos (6), Diagramas (6) | `Aud.Sps_GeolocalizacionFolio`; parámetro `AUD_UMBRAL_COINCIDENCIA_METROS` |
| E2 | Interfaz de Usuario (3.5) | Tabla y tarjetas de `CAL/auditoria/expediente/geolocalizacion` |
| E3 | Interfaz de Usuario (3.5) | Mapa de `CAL/auditoria/expediente/geolocalizacion`; librería de mapas en `package.json` |
| E4 | Procedimientos Almacenados, Tablas, Interfaz de Usuario (3.5), Diagramas (6) | `Aud.Spi_MarcajeGeolocalizacion`; columna `RespuestaRiesgoGeo`; marcaje Sí/No en pantalla |
| F1 | Procedimientos Almacenados, Datos (4.1), Diagramas (6, 7) | `Aud.Spu_FinalizarAuditoria`, `Aud.Spu_ReabrirFolio`; columnas `NumeroRevision`, `FechaFinalizacion`, `NominaFinaliza` |
| F2 | Interfaz de Usuario (3.2, 3.3, 3.4), Diagramas (6) | Botón Finalizar auditoría, modo solo lectura, Reabrir con confirmación |
| F3 | APIs (REST) (endpoints 11, 14 a 18) | `ObtenerExpedienteAuditoria`, `GuardarEvaluacionDocumento`, `ObtenerGeolocalizacionFolio`, `GuardarMarcajeGeolocalizacion`, `FinalizarAuditoria`, `ReabrirFolio` |
| G1 | Procedimientos Almacenados, Datos (4.3) | `Aud.Sps_ReporteAuditorias` |
| G2 | APIs (REST) (endpoints 19 y 20) | `ObtenerReporteAuditorias`, `ExportarReporteAuditorias`; método `GenerarExcelReporteAuditorias` |
| G3 | Interfaz de Usuario (3.6), Diagramas (4) | `CAL/reporte-detallado/reporte-auditorias`; entrada en la pestaña Reporte detallado |
| H1 | Tablas (scripts por ambiente y reversa), Procedimientos Almacenados (despliegue), Diagramas (9) | Scripts de creación y `rollback/` del esquema `Aud`, filas de parámetros, perfiles y menú, `GRANT EXECUTE ON SCHEMA::Aud` |
| H2 | APIs (REST) (5), Interfaz de Usuario (4), Diagramas (9) | Publicación de la API y del front por ambiente; claves de configuración |
| H3 | Datos (9), Procedimientos Almacenados (`Aud.Spp_GenerarMuestra`, fila Pruebas), esta página (Pruebas) | Script de datos de prueba de desa y su borrado; casos de la muestra |
| H4 | Esta página (Pruebas), Datos (3), Diagramas (3 a 6) | Recorrido punta a punta por perfil |
| H5 | Las ocho páginas de este diseño | Este DT |

**Objetos del diseño sin actividad en la estimación.** No se agregan en silencio: van como hallazgo y dependen de su pregunta.

| **Objeto** | **Página** | **Hallazgo** | **Pregunta** |
| --- | --- | --- | --- |
| `Aud.tbl_DisponibilidadCalibrador` | Tablas | HB-01 | P-08 |
| `Aud.Spi_DisponibilidadCalibrador` | Procedimientos Almacenados | HB-01 | P-08 |
| `Aud.Spu_IniciarRevision` | Procedimientos Almacenados | HB-02 | P-22 |

Todos los demás objetos de las páginas llevan su actividad.

# Hallazgos contra la estimación

La estimación no se cambió. Lo que el diseño encontró que no cuadra con ella. Esta tabla es la misma, fila por fila, que el archivo de hallazgos consolidado de la integración; Origen dice qué tarea lo encontró.

| Id | Origen | Hallazgo | Actividad | Qué se hizo en el diseño | Efecto en horas (juicio de quien lo encontró) | Pregunta |
| --- | --- | --- | --- | --- | --- | --- |
| HB-01 | BD | Disponibilidad verde/rojo del calibrador sin tabla, SP de escritura ni pantalla | B8, B9 | `Aud.tbl_DisponibilidadCalibrador` y `Aud.Spi_DisponibilidadCalibrador`, fuera de la estimación; sin fila = disponible | +2 h BE y +2 a 4 h FE si se confirma la bandera | P-08 |
| HB-02 | BD, API-UI (H-05), diagramas (2) | C3/HU-05 CA-04: En revisión al abrir; D6: al guardar. No hay SP de escritura al abrir | C3, D2, D6 | Al guardar (D6); `Aud.Spu_IniciarRevision` propuesto fuera de la estimación | +1 a 2 h BE si es al abrir | P-22 |
| HB-03 | BD | No existe qué zona es Norte o Sur (`dbo.tbl_Catalogo_Zonas` sin región; `dbo.v_PromotoresActivos` usa otras regiones) | B5, G1 | Parámetro `AUD_ZONAS_NORTE`, columna `Aud.tbl_MuestraFolio.Region` | Sin horas si es lista fija | P-06 |
| HB-04 | BD | `PerfilUsuarioId` es `IDENTITY`; en el menú es `VARCHAR(40)`; `bo.Sps_ObtenerMenu` mapea 26 a 19. La estimación solo nombra los parámetros 40/40 | A1, A2, H1 | 13 claves `AUD_*`, entre ellas `AUD_PERFIL_*` | Sin horas | P-15 |
| HB-05 | BD, API-UI (H-03), diagramas (3) | Endpoint "folios de la muestra" (B6) y tabla Folios (B7) sin SP | B6, B7, C1 | `Aud.Sps_MuestreoDiario` con `@p_IdMuestra` | Sin horas (diagramas estimó 2 a 3 h si fuera SP propio) | — |
| HB-06 | BD | `ValidacionIA.tbl_ValidacionIA`, `Cap.tbl_Pantallas`, `ValidacionIA.Spu_EnviaCalibrador` sin `CREATE` en ningún repo | B1, B5, D2 | Columnas tomadas de su uso en scripts de despliegue de Backoffice | Riesgo | P-02 |
| HB-07 | BD | Geolocalización por documento firmado en `dbo.tbl_Bitacora_GeolocalizacionFirmas`, no citada en E1/S-04 | E1 | E1 lee las dos fuentes | Puede bajar el riesgo de S-04 | P-11 |
| HB-08 | BD | `dbo.Fn_ObtenerFechaFirmaSolicitud` escalar, lenta en rangos | B1, B5 | Prefiltro por `FechaCreacion` | Riesgo de rendimiento | — |
| HB-09 | BD | `dbo.Sps_Catalogo_ObtieneParametros` sin `EjecucionCorrecta/Mensaje` y con SQL dinámico | B3 | SPs `Aud.*` leen la tabla directo | Sin horas | — |
| HB-10 | BD | `dbo.typ_Ids` no existe en el proyecto de BD | B8 | Lista como texto separado por comas, partida con `XML` | Sin horas | — |
| HB-11 | BD | HU-05: "los perfiles Coordinador" reabren; HU-04 y estimación: solo Coordinador A | F1 | Solo Coordinador A | Sin horas | — |
| HB-12 | BD | Mapeo de pantallas IA a los 15 documentos necesita catálogo no nombrado | D1, D2 | `Aud.tbl_CatDocumentoExpediente` | Sin horas (cabe en D2) | P-13 |
| HB-13 | BD | No se dice si los indicadores aplican las exclusiones de la generación | B1, B3, B5 | Indicadores sin exclusiones | Sin horas | P-03 |
| HA-01 | API-UI (H-01) | D3 no nombra fuente de datos capturados (CURP, INE, domicilio) ni del script del video; en BO salen por webMethods | D3, D5 | Endpoint 13 con SP por definir | SP `Aud.*` nuevo o cliente SOAP sin estimar si no hay SP de fondo | P-20 |
| HA-02 | API-UI (H-02), diagramas (1) | La API PCO no tiene conexión a `ICAP_Documental` | D3, H2 | Cadena nueva o SP entre bases, por decidir | 2 a 4 h BE en D3/H2 (diagramas); cabe en D3 si es la cadena (API-UI) | P-21 |
| HA-03 | API-UI (H-04) | Catálogos de hallazgo y observaciones sin SP ni endpoint de lectura | D1, D2, D7 | RS6 y RS7 de `Aud.Sps_ExpedienteAuditoria` (agregados en la integración) | Sin horas | — |
| HA-04 | API-UI (H-06), diagramas (4) | A2 lista cinco escrituras; también escriben configuración (B3) y marcaje (E4), y las consultas devuelven datos personales sin validar | A2 | A2 en escrituras y en consultas con datos del folio | Sin horas (cabe en A2) | P-19 |
| HA-05 | API-UI (H-07) | `ExecuteStoredProcedureDapperAsync` sin timeout (30 s) | B5, H3 | Medir en H3 | Cambio a código existente fuera de la estimación si no alcanza | — |
| HA-06 | API-UI (H-08) | Endpoint 12 usa HTTP 404 | D3 | Documentado | Sin horas | — |
| HA-07 | API-UI (H-09) | Entrada `videoBase64` del reproductor acepta URL | D5 | Se reutiliza sin cambio | Sin horas | — |
| HA-08 | API-UI (H-10) | El visor PDF existente tiene la descarga comentada | D5 | Se configura sin descarga | Sin horas | P-25 |
| HG-01 | Diagramas (5) | "Reabierto" no es estatus del catálogo | F1, F2 | Transición a Pendiente | Sin horas | P-27 |
| HG-02 | Diagramas (6) | D6 no dice si se guarda historial ni si se puede cambiar una evaluación antes de finalizar | D6 | Historial con `Vigente` | Sin horas | P-17 |
| HG-03 | Diagramas (7) | El proyecto de BD no tiene esquema `Cap`; sí `MA/Tables/tbl_Pantallas.sql` (verificado en el clon de `ICAP_Afiliacion` en la integración) | D2 | Se conserva `Cap.tbl_Pantallas` como en el script vigente de la IA | Riesgo | P-02 |
| HI-01 | Integración | APIs y SPs no coincidían en parámetros: reutilizar (`idConfiguracionOrigen` / `@p_IdConfiguracionReutilizar`), generar (`idConfiguracion` que el SP no recibe), asignar (TVP `dbo.typ_Ids` / texto), bandeja (`historico` sin parámetro), evaluación y marcaje (`claveDocumento` / `IdDocumentoExpediente`) | B6, C2, F3 | APIs alineada a Procedimientos Almacenados | Sin horas | — |
| HI-02 | Integración | APIs decía "consultas sin A2"; Procedimientos Almacenados las valida (C1, D2, E1, G1, B8) | A2 | APIs alineada a los SPs | Sin horas | P-19 |
| HI-03 | Integración | API y UI usaban "plantilla de comparativa" por documento y `claveDocumento` del expediente; el catálogo no las tenía | D2, D5 | Columnas `ClaveDocumento` y `PlantillaVisor` en `Aud.tbl_CatDocumentoExpediente` y RS3 de `Aud.Sps_ExpedienteAuditoria` | Sin horas | P-13 |
| HI-04 | Integración | Datos (sección 1) y Procedimientos Almacenados no citaban `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle` | D3 | Agregado | Sin horas | P-21 |
| HI-05 | Integración | Interfaz de Usuario citaba el endpoint 19 para Reabrir (es el 18) | F2 | Corregido | Sin horas | — |
| HI-06 | Integración | Diagramas y Datos decían que el folio pasa a En revisión al abrir; API y UI, al guardar | C3, D6 | Alineado al diseño (al guardar) con la alternativa `Aud.Spu_IniciarRevision` | Sin horas | P-22 |
| HI-07 | Integración | H4 (pruebas punta a punta) no tenía destino en ninguna página | H4 | Sección "Pruebas" en Información General | Sin horas | — |
| HI-08 | Integración | Salida del endpoint 9 (`Folio`, `Asignacion`) no coincidía con RS2 de `Aud.Spp_AsignarFolios` (`NominaAsignado`, `NombreAsignado`, sin folio) | B6, B8 | Corregido en la verificación 1: el endpoint 9 devuelve `IdMuestraFolio`, `NominaAsignado`, `Asignacion` (= `NombreAsignado`) | Sin horas | — |
| HI-09 | Integración (verificación 1) | Contratos endpoint-SP incompletos: el endpoint 12 usaba un `RegistroTraspasoId` que `Aud.Sps_ExpedienteAuditoria` no devolvía; el endpoint 4 y el modal Historial no traían periodo, usuario ni conteo (HU-04); el endpoint 7 prometía "la última muestra" sin parámetro y sin `IdMuestra` en las filas (el endpoint 9 lo exige); los endpoints 11, 14 y 15 no reflejaban `PuedeFinalizar`, contadores, estatus del folio, siguiente documento ni domicilio | B3, B6, C1, D2, D6, E1, F3 | `RegistroTraspasoId` en RS2 de D2; `TotalConfiguraciones` en `Aud.Sps_ConfiguracionVigente` y en los endpoints 2 y 4 con `PeriodoAuditado` y `Usuario`; `@p_SoloUltimaMuestra` e `IdMuestra` en `Aud.Sps_MuestreoDiario`; salidas de 11, 14 y 15 iguales a los RS; `IdEstatusAuditoria` en RS2 de D6; `Domicilio` en RS3 de E1 | Sin horas (dentro de sus actividades) | P-10 |
| HI-10 | Integración (verificación 1) | Diagramas ponía primero la bitácora de firmas y luego `Geo`; el SP existente que se toma de patrón hace lo contrario | E1 | Diagramas y la ficha de `Aud.Sps_GeolocalizacionFolio`: primero `Geo.tbl_TramiteGeolocalizacion`, si falta, `dbo.tbl_Bitacora_GeolocalizacionFirmas` | Sin horas | P-11 |
| HI-11 | Integración (verificación 1) | Las tablas de preguntas de las páginas no tenían todas las P-nn que citaba su texto y su columna Bloquea no coincidía con Información General | — | Filas agregadas (Servicios Web (SOAP) estrena su tabla) y Bloquea igual a Información General, con script | Sin horas | — |
| HI-12 | Integración (verificación 1) | Ni la HU-06 ni el código dicen qué documentos aplican a cada tipo de trámite ni cómo se reconoce un folio cancelado por intentos de recaptura (el código solo marca el documento en estado 5 como `EsCancelado`) | D2, F1 | Preguntas nuevas P-28 y P-29; el diseño no supone cómo se reconoce la cancelación (el estado 5 es Rechazo Definitivo, no cancelación): mientras P-29 no se responda, la lista es la del tipo de trámite (corregido en la verificación 2) | Sin horas si la relación es un catálogo; más si sale de otro sistema | P-28, P-29 |
| HI-13 | Integración (verificación 1) | Procedimientos Almacenados citaba `AfiliacionRepositorio.cs:62-101` (fin del método ADO) para la lectura por result set | — | Cita corregida a `:77-113` (`ExecuteStoredProcedureDapperAsync`) | Sin horas | — |
