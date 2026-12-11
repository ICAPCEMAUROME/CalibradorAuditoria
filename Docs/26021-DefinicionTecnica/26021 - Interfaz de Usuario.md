# 26021 \- Interfaz de Usuario

> **Borrador para revisión.**

# Resumen de Interfaces de Usuario (Desarrollo)

El módulo de Auditoría agrega pantallas a la **Plataforma Comercial Operativa** (front `PlataformaComercialOperativa`, Angular 16 + Nx con microfrontends, commit `51be0df`), dentro de la **sección Calibrador**:

- **Pestaña Auditoría**, con Generación de muestreo, Muestreo diario, Auditar expediente (Revisión documental y Geolocalización), y los botones Seguimiento a promotor y Rechazos PROCESAR pintados sin funcionalidad.
- **Sección Reporte de auditorías**, en la pestaña Reporte detallado, junto a la Consulta general que ya existe.

Todas las pantallas llaman solo a la API PCO (`apiUrl`), al controlador nuevo `AuditoriaController` (ver "26021 - APIs (REST)"; los números entre paréntesis, como "endpoint 7", son los de esa página). Los prototipos de Figma no se revisaron: esta página sale de las historias HU-04 a HU-08, de la transcripción de la presentación funcional y del código (ver pregunta P-26, supuesto S-14).

Abreviaturas de rutas (relativas a la raíz del repo `PlataformaComercialOperativa`):

- `SUI/` = `libs/shared-ui/src/lib/components/`
- `TRA/` = `apps/fcw-tramites/src/app/tramites/components/`
- `CAL/` = la app de la sección Calibrador, donde vive la Consulta general. No está en `develop` del clon leído (ver pregunta P-23, supuesto S-01). Las rutas `CAL/...` de esta página son propuestas.

## 1. Pantallas, modales y componentes

### Nuevos

| **Objeto** | **Tipo** | **Actividad** |
| --- | --- | --- |
| `CAL/auditoria/auditoria-layout` | Pestaña Auditoría: título, instrucción y cuatro botones con rutas hijas | B0 |
| `CAL/auditoria/generacion-muestreo` | Pantalla: filtros de fecha, indicadores, tarjetas de muestra y tabla Folios | B2, B4, B7 |
| `CAL/auditoria/generacion-muestreo/modal-editar-muestra` | Modal Editar | B4 |
| `CAL/auditoria/generacion-muestreo/modal-historial-configuraciones` | Modal Historial | B4 |
| `CAL/auditoria/generacion-muestreo/modal-asignacion-automatica` | Modal "Asignación automática de muestra" | B9 |
| `CAL/auditoria/muestreo-diario` | Pantalla: filtros, tabla y acciones | C3 |
| `CAL/auditoria/expediente` | Pantalla Auditar expediente: encabezado, contador, pestañas, lista lateral, hallazgos, Finalizar | D4, F2 |
| `CAL/auditoria/expediente/visor-comparativa` | Visor por tipo de documento, unas cinco plantillas (sección 3.4) | D5 |
| `CAL/auditoria/expediente/evaluacion-calibrador` | Panel "Evaluación del calibrador" | D7 |
| `CAL/auditoria/expediente/geolocalizacion` | Pestaña Geolocalización: tabla, tarjetas, mapa y marcaje | E2, E3, E4 |
| `CAL/reporte-detallado/reporte-auditorias` | Sección Reporte de auditorías | G3 |
| `CAL/auditoria/services/auditoria.service.ts` | Servicio HTTP de los 20 endpoints, sobre `ApiService` | B2 a G3 (cada pantalla usa los suyos) |
| `CAL/auditoria/services/permisos-auditoria.service.ts` y su guard de ruta | Vista por perfil (sección 2) | A3 |
| Librería de mapas | Dependencia nueva en `package.json`; cuál, lo decide S-05 (ver pregunta P-24) | E3 |

### Modificados

| **Objeto** | **Qué cambia** | **Actividad** |
| --- | --- | --- |
| Rutas de la app de la sección Calibrador (`CAL/`) | Se agregan las rutas `auditoria/...` y `reporte-detallado/reporte-auditorias` (sección 3) | B0, G3 |
| Pestaña Reporte detallado (`CAL/`, Consulta general, HU-02) | Se agrega la entrada a la sección Reporte de auditorías, visible solo para coordinadores. La Consulta general no cambia | G3 |
| `package.json` | La librería de mapas (E3). Nada más | E3 |
| `apps/plataforma-comercial-operativa/src/app/app.routes.ts`, `libs/environments/src/lib/environment*.ts`, `scripts/deploy-config.json` | Solo si la sección Calibrador todavía no es una app remota (S-01): ruta nueva en el host con `loadRemoteModule` (patrón de `app.routes.ts:54-60`), clave de URL del remote en los cuatro `environment*.ts` y entrada de despliegue. Si ya existe, no se tocan | B0, H2 (P-23) |

### Existentes que se reutilizan sin cambio

| **Componente o servicio** | **Dónde** | **Para qué en el módulo** |
| --- | --- | --- |
| `invercap-datatable` | `SUI/datatable/datatable.component.ts:8` (selector), `:14-23` (entradas `datasource`, `dataTableDefinitions`, `tableSizeOptions`, `initialTableSize`; salidas `onRowClick`, `onPageChange`) | Tablas Folios, Muestreo diario, Historial, Geolocalización y Reporte de auditorías, con paginación de 10 ajustable |
| `invercap-custom-paginator` | `SUI/custom-paginator/custom-paginator.component.ts:10`, `:16-37` | Paginación del lado del servidor (`offset`, `limit`) |
| `invercap-modal-dialog` | `SUI/modal-dialog/modal-dialog.component.ts:10`, `:26-27` (`MatDialogRef`, `MAT_DIALOG_DATA`) | Confirmaciones: Reabrir, Finalizar auditoría, Generar Muestra, salir con cambios sin guardar |
| `invercap-custom-tabs` | `SUI/custom-tabs/custom-tabs.component.ts:8`, `:17`, `:32` | Pestañas Revisión documental y Geolocalización, si su forma (submenús) sirve; si no, `mat-tab-group` de Material |
| `invercap-reproductor-video-ia` | `TRA/reproductor-video-ia/reproductor-video-ia.component.ts:4`, `:10-11` (entradas `videoBase64` y `script`); plantilla `reproductor-video-ia.component.html:7` | Comparativa de video con su script. La plantilla enlaza `[src]="videoBase64"` sin `controls`, así que recibe la URL del endpoint 12 (streaming) sin cambiar el componente y no muestra el menú nativo de descarga |
| `invercap-invercap-validacion-ia-views` | `TRA/invercap-validacion-ia-views/invercap-validacion-ia-views.component.ts:6` | Solo su presentación del diagnóstico IA (marcado y estilos) en el bloque Diagnóstico IA del visor. Sus botones y estados (`status-validacion-ia.constants.ts`, `EnProceso`, `Recapturar`...) son del flujo de captura y no se usan |
| `ngx-extended-pdf-viewer` | `package.json:63`; uso existente en `TRA/dialog-firma/dialog-firma.component.html:40-46` (`[enablePrint]="false"`) | Plantilla PDF, con `[showDownloadButton]="false"` y `[enablePrint]="false"` (S-07, ver P-25) |
| `@meddv/ngx-pinch-zoom` | `package.json:46` | Zoom sobre imágenes del expediente en las comparativas |
| `file-saver` | `package.json:55`; patrón `apps/comisiones/src/app/comisiones/components/layout-comisiones/layout-comisiones.component.ts:6` y `:136` (`saveAs`) | Exportar a Excel del Reporte de auditorías (endpoint 20) |
| `ApiService` | `libs/common-services/src/lib/api.service.ts:15` (`baseUrl = environment.apiUrl`) | Cliente HTTP de `AuditoriaService` |
| `LoginService.getUser` e `InfoUserInterface` | `libs/common-services/src/lib/login.service.ts:27-31` (lee `userData` de `sessionStorage`); `libs/common-interfaces/src/lib/interfaces/user/info-user-interface.ts:3` (`nomina`), `:9-10` (`perfilUsuarioId`, `perfilDesc`) | Perfil y nómina del usuario para la vista por perfil y para cada request |
| `MenuService.getMenu` | `libs/common-services/src/lib/menu.service.ts:12` | Menú de la sección Calibrador; los perfiles y el menú nuevos son filas en BD (A1) |
| Componentes Material | `libs/shared-ui/src/lib/modules/material.module.ts` | Datepicker con `matDatepickerFilter`, radios, selects, checks, tarjetas |

`TRA/resultado-validacion-video-ia/` no se reutiliza: orquesta la recaptura del flujo de captura. `TRA/resumen-detalle-documentos-ia/` (`resumen-detalle-documentos-ia.component.ts:13`) sirve de referencia visual del resultado IA, pero no se reutiliza como componente: pertenece al trámite en curso.

**Cómo se reutilizan los componentes de **`fcw-tramites`**.** `ReproductorVideoIaComponent` e `InvercapValidacionIaViewsComponent` están declarados en el módulo de trámites (`apps/fcw-tramites/src/app/tramites/tramites.module.ts:106-107` y `:191-192`), no en una librería. Se copian a la app de la sección Calibrador sin modificar los originales; moverlos a `libs/shared-ui` cambiaría código existente y queda fuera (estimación, decisión "Componentes de validación IA del FRONT").

## 2. Vista por perfil (A3)

El front no tiene guards de autorización: el menú decide qué se ve (`apps/plataforma-comercial-operativa/src/app/app.routes.ts` no declara `canActivate`). El módulo agrega `PermisosAuditoriaService`, que lee `perfilUsuarioId` y `nomina` de `userData` con `LoginService.getUser`, más un guard de ruta que manda a `notAccess` si el perfil no tiene la pantalla. Esto es solo presentación: el control real está en la base (A2, ver "26021 - APIs (REST)", sección 2).

Los Id de los tres perfiles salen de A1 y van en una constante del módulo. H1 pide que sean los mismos en desarrollo, QA y producción. Si no lo son, pasan a una clave de `environment` (H2); en la base ya van en los parámetros `AUD_PERFIL_*` ("26021 - Datos", sección 6). Cuál de los dos casos aplica es la pregunta P-15.

| **Pantalla o acción** | **Coordinador A** | **Coordinador B** | **Calibrador** |
| --- | --- | --- | --- |
| Pestaña Auditoría | Sí | Sí | Sí |
| Generación de muestreo (botón y ruta) | Sí | Sí | No |
| Muestreo diario | Sí, todos los folios | Sí, todos los folios | Sí, solo los asignados (filtro en el SP) |
| Auditar expediente | Sí | Sí | Sí, folios asignados |
| Reabrir (en Generación de muestreo y en Muestreo diario) | Sí | No | No |
| Ver Reporte de Auditorías y sección Reporte de auditorías | Sí | Sí | No |
| Seguimiento a promotor, Rechazos PROCESAR | Pintados y deshabilitados | Pintados y deshabilitados | Pintados y deshabilitados |
| Tarjeta "Muestra Afore Móvil" | Pintada y deshabilitada | Pintada y deshabilitada | No ve Generación de muestreo |

Origen: HU-04 CA-07 y CA-08, HU-05 CA-05, y la transcripción (el reporte no lo ven los calibradores).

## 3. Pantallas

Rutas propuestas dentro de la app de la sección Calibrador (el host usa `useHash`, así que la URL final lleva `#`). El prefijo de la sección depende de S-01 (P-23).

| **Ruta** | **Pantalla** | **Perfil** |
| --- | --- | --- |
| `auditoria` | Pestaña Auditoría; redirige a `generacion-muestreo` o a `muestreo-diario` según el perfil | Todos |
| `auditoria/generacion-muestreo` | 3.2 | Coordinadores |
| `auditoria/muestreo-diario` | 3.3 | Todos |
| `auditoria/expediente/:idMuestraFolio` | 3.4 y 3.5 | Todos |
| `auditoria/seguimiento-promotor`, `auditoria/rechazos-procesar` | Sin ruta: botones deshabilitados | n/a |
| `reporte-detallado/reporte-auditorias` | 3.6 (acepta `?idMuestra=` desde Ver Reporte de Auditorías) | Coordinadores |

Estados comunes a todas las pantallas:

- **Cargando:** componente `SUI/loading` existente mientras responde la API.
- **Vacío:** leyenda en la tabla ("No hay folios para los filtros seleccionados").
- **Error:** si `ejecucionCorrecta` es falso, alerta con `friendlyMessage` (`libs/shared-ui/src/lib/services/alert.service.ts`, existente). El `errorMessage` no se muestra.

### 3.1 Pestaña Auditoría (B0)

|  |  |
| --- | --- |
| **Qué cambia** | Nueva. Título, instrucción y cuatro botones: Generación de muestreo, Muestreo diario, Seguimiento a promotor y Rechazos PROCESAR. Los dos últimos se pintan deshabilitados, sin ruta ni llamada (estimación, "Fuera de la estimación") |
| **Datos** | Ninguno. La visibilidad sale de `PermisosAuditoriaService` (A3) |
| **Actividad** | B0, A3 |

### 3.2 Generación de muestreo (B2, B4, B7, B9, F2)

|  |  |
| --- | --- |
| **Filtros e indicadores (B2)** | Fecha desde y hasta (`dd/mm/yyyy`) con datepicker de Material. Deshabilita fechas futuras y los días de `DiasMuestreados`. Sin botón Consultar: al completar las dos fechas llama al endpoint 1 (`Aud.Sps_IndicadoresMuestra`) y pinta tres tarjetas: total, aceptados y rechazados por la IA |
| **Tarjeta "Muestra APK/UEAP" (B4)** | Última ejecución o "Configuración predeterminada", muestra configurada (aceptados, rechazados, total) y botones Editar, Historial (con la cantidad de configuraciones, sin reutilizadas ni predeterminada: `TotalConfiguraciones`) y Generar Muestra. Datos: endpoint 2 (`Aud.Sps_ConfiguracionVigente`). Generar Muestra pide confirmación y llama al endpoint 6 (`Aud.Spp_GenerarMuestra`). Luego recarga indicadores y tabla |
| **Tarjeta "Muestra Afore Móvil" (B4)** | Pintada y deshabilitada. Sin datos ni llamadas |
| **Modal Editar (B4)** | Orígenes (APK, UEAP), aceptados y rechazados con su máximo disponible (de los indicadores), total y distribución calculados en pantalla, Actualizar Muestra. Llama al endpoint 3 (`Aud.Spi_ConfiguracionMuestra`). Valida en pantalla que no se supere el disponible; el SP lo vuelve a validar |
| **Modal Historial (B4)** | Tabla (`invercap-datatable`) con fecha, periodo auditado, orígenes, cantidades, usuario y estatus (En curso o Histórico), y Reutilizar parámetros por fila. Datos: endpoint 4 (`Aud.Sps_HistorialConfiguraciones`). Reutilizar: endpoint 5 (`Aud.Spi_ConfiguracionMuestra`). Si las reutilizaciones se listan es S-10 (P-09) |
| **Tabla Folios (B7)** | `invercap-datatable`: fecha solicitud, folio, nómina AP, resultado IA, origen, estatus, Reabrir y asignación. Orden en todas las columnas y paginación de 10 ajustable, del lado del servidor. Datos: endpoint 7 (`Aud.Sps_MuestreoDiario` con `@p_IdMuestra`). Botón Ver Reporte de Auditorías, que navega a `reporte-detallado/reporte-auditorias?idMuestra=` (solo coordinadores) |
| **Modal "Asignación automática de muestra" (B9)** | Lista de calibradores y coordinadores con indicador verde o rojo de disponibilidad (de dónde sale es S-09, P-08), checks, Cancelar y Repartir automáticamente. Datos: endpoint 8 (`Aud.Sps_CalibradoresDisponibles`). Repartir: endpoint 9 (`Aud.Spp_AsignarFolios`), que refresca la columna Asignación |
| **Reabrir (F2)** | Solo Coordinador A y folios Finalizados. Confirmación con `invercap-modal-dialog` y endpoint 18 (`Aud.Spu_ReabrirFolio`) |
| **Estados** | Sin fechas: indicadores en cero y Generar Muestra deshabilitado. Sin disponibilidad: Generar Muestra deshabilitado con leyenda. Muestra generada sin asignar: columna Asignación vacía |

### 3.3 Muestreo diario (C3, F2)

|  |  |
| --- | --- |
| **Qué cambia** | Nueva. Filtros Folio, Fecha desde y hasta, Nómina AP y Estatus; botones Limpiar y Consultar histórico. Tabla con orden y paginación (`invercap-datatable`) |
| **Datos** | Endpoint 10 (`Aud.Sps_MuestreoDiario`). El calibrador recibe solo lo asignado a su nómina, de muestras actuales y pasadas |
| **Acciones** | Auditar Expediente navega a `auditoria/expediente/:idMuestraFolio`. Un folio Finalizado se abre en solo lectura. El paso de Pendiente a En revisión lo hace la primera evaluación guardada, no la navegación (ver "26021 - APIs (REST)", P-22). Reabrir (F2): solo Coordinador A, igual que en 3.2 |
| **Estados** | Sin folios asignados: leyenda vacía. Filtros sin resultados: leyenda vacía y Limpiar |

### 3.4 Auditar expediente: Revisión documental (D4, D5, D7, F2)

|  |  |
| --- | --- |
| **Encabezado (D4)** | Folio, origen, AP, zona, sucursal, estatus y la etiqueta de asesor marcado: una sola, con todas las observaciones. Instrucciones y contador de evaluados ("n de m"). Datos: endpoint 11 (`Aud.Sps_ExpedienteAuditoria`) |
| **Navegación (D4)** | Pestañas Revisión documental y Geolocalización. Lista lateral de documentos con su estatus (Pendiente, Registrado, Evaluado). Volver a bandeja conserva el progreso (lo guardado ya está en la base). Sección "Hallazgos de este folio" con su leyenda cuando está vacía |
| **Visor (D5)** | Rehace en Angular las comparativas del visor de Backoffice (diseño de `VTelAsp/UI/ValidacionDocumental/*.aspx` y `VTelAsp/Scripts/UI/ValidacionDocumental/*.js`, no su código). Plantillas: **datos** (documento contra formulario: imagen con zoom y los campos del endpoint 13), **fotografía** (INE contra foto: dos imágenes), **video** (INE contra foto más `invercap-reproductor-video-ia` con el script del endpoint 13 y el video del endpoint 12 en streaming), **PDF** (INE anverso y reverso más el documento en `ngx-extended-pdf-viewer`) y **imagen sola** para los documentos sin contraparte. Qué plantilla usa cada documento lo devuelve el endpoint 11. Cuántas plantillas hacen falta se confirma con el prototipo (P-26) |
| **Resultado y Diagnóstico IA (D5)** | Resultado IA en verde (Aceptado) o rojo (rechazo) y Diagnóstico IA con la presentación de `invercap-invercap-validacion-ia-views`; "Sin observaciones" si es Aceptado. Qué muestran los documentos que la IA no valida es S-06 (P-13) |
| **Sin descarga (D5)** | Sin botón de descarga ni impresión en el PDF, video sin `controls` nativos y menú contextual deshabilitado sobre imágenes y video. Las imágenes y el PDF llegan por la URL del endpoint 12, sin `Content-Disposition: attachment`. Ocultar los botones no impide que alguien guarde lo que ve en pantalla; si "sin descarga" exige más, ver P-25 (S-07) |
| **Evaluación del calibrador (D7)** | Correcto o Incorrecto. Con Incorrecto se despliegan tipo de hallazgo (20 opciones), comentario, "¿Marcar al asesor?" y, con Sí, observación obligatoria (6 opciones). Catálogos en la respuesta del endpoint 11. Guardar evaluación llama al endpoint 14 (`Aud.Spi_EvaluacionDocumento`), refresca el contador y la lista, y avanza al siguiente documento. Las reglas de obligatoriedad se validan en el formulario y en el SP |
| **Finalizar auditoría (F2)** | Deshabilitado hasta que todos los documentos estén evaluados y la geolocalización esté confirmada (`PuedeFinalizar`). Confirmación con `invercap-modal-dialog`. Llama al endpoint 17 (`Aud.Spu_FinalizarAuditoria`) y deja la pantalla en solo lectura |
| **Solo lectura (F2)** | Folio Finalizado: panel de evaluación y marcaje deshabilitados, con la evaluación guardada visible |
| **Estados** | Archivo que no carga: el visor muestra "No se pudo cargar el documento" (el endpoint 12 responde 404) y el resto de la pantalla sigue. Folio de otro calibrador o sin permiso: el SP rechaza la escritura y se muestra `friendlyMessage` |

### 3.5 Auditar expediente: Geolocalización (E2, E3, E4)

|  |  |
| --- | --- |
| **Tabla y tarjetas (E2)** | `invercap-datatable` con documento, fecha, hora, coordenadas, domicilio del asesor y la etiqueta roja "Coincide con domicilio". Tarjeta del documento seleccionado y tarjeta fija del domicilio del AP. Datos: endpoint 15 (`Aud.Sps_GeolocalizacionFolio`). El origen de las coordenadas del domicilio es S-03 y la granularidad por documento S-04 (ver "26021 - Datos") |
| **Mapa (E3)** | Punto de captura y domicilio del AP; se actualiza al elegir una fila. Librería nueva: el front no trae ninguna (`package.json` sin `leaflet` ni Google Maps). Librería, proveedor, licencia y salida a internet: S-05 (P-24). Si el mapa no carga, la tabla y las tarjetas siguen funcionando |
| **Marcaje obligatorio (E4, parte front)** | Radios Sí o No sin selección inicial. Con Sí: observación obligatoria y Guardar Marcaje. Con No: geolocalización confirmada. Llama al endpoint 16 (`Aud.Spi_MarcajeGeolocalizacion`). La etiqueta de asesor marcado se actualiza en el encabezado y en la comparación de evidencia. Habilita Finalizar si los documentos ya están evaluados. Una sola respuesta por folio. El efecto de 60 días de la marca sobre el AP no está en esta pantalla (P-01, S-08) |
| **Estados** | Sin coordenadas para un documento: fila con "Sin geolocalización" y sin punto en el mapa |

### 3.6 Reporte de auditorías (G3)

|  |  |
| --- | --- |
| **Qué cambia** | Sección nueva en la pestaña Reporte detallado, junto a Consulta general, con el mismo patrón de filtros, tabla y exportación (HU-02, S-01). Visible solo para coordinadores (A3) |
| **Filtros** | Fecha de solicitud desde y hasta, Observaciones (Aceptado o Rechazado), Estatus; Limpiar y Consultar. Si se entra desde Ver Reporte de Auditorías, llega filtrada por la muestra (`idMuestra`) |
| **Tabla** | Periodo de muestra, folio, fecha, zona, sucursal, NSS, observaciones y estatus; más recientes primero; orden y paginación. Datos: endpoint 19 (`Aud.Sps_ReporteAuditorias`) |
| **Exportar a Excel** | Endpoint 20: todos los registros del filtro, no solo la página. El front convierte `data.archivo` a `Blob` y lo guarda con `saveAs` de `file-saver`, con nombre `ReporteAuditorias_{fecha}.xlsx` |
| **Estados** | Sin registros: leyenda vacía y Exportar deshabilitado |

## 4. Configuración por ambiente y despliegue (H2, parte front)

| **Pieza** | **Qué se hace** | **Reversa** |
| --- | --- | --- |
| Build | `build:desa:*` y `build:prd:*` de `package.json` (patrón de `:20-21`), con `--baseHref=/PlataformaComercialOperativa/` | Volver a publicar el build anterior de la app |
| Publicación en desarrollo | `scripts/deploy.ps1` con la entrada de la app en `scripts/deploy-config.json` | Igual |
| Claves de `environment` que usa el módulo | `apiUrl` (existente). Si la sección Calibrador es un remote nuevo, su clave de URL (nombre por definir con S-01, P-23). La clave de la librería de mapas, si el proveedor la pide (P-24). Ningún valor se escribe en esta página | Quitar la clave nueva |
| Menú y perfiles | Filas de A1 en BD; el front no se recompila para que aparezcan | Scripts de rollback de H1 |

## 5. Fuera de alcance (propuesta para una fase posterior)

- Funcionalidad de Seguimiento a promotor, Rechazos PROCESAR y Muestra Afore Móvil: solo se pintan.
- Mover `reproductor-video-ia` e `invercap-validacion-ia-views` a `libs/shared-ui` para no tener dos copias.
- Guards de autorización en las demás apps de la PCO.

## Preguntas abiertas de esta página

| **Id** | **Pregunta** | **Responde (rol)** | **Efecto si no se responde** | **Bloquea** | **Supuesto de la estimación** |
| --- | --- | --- | --- | --- | --- |
| P-01 | La marca al asesor tiene, según la HU-06, un efecto de 60 días naturales en su productividad. La estimación lo dejó fuera. ¿Entra en este proyecto? Si entra, ¿la pantalla debe avisar al calibrador de ese efecto al marcar? | Operaciones y líder técnico | La pantalla marca sin aviso y el efecto no ocurre | No (fuera del total; decisión de alcance) | S-08 |
| P-08 | ¿De dónde sale la disponibilidad (verde o rojo) de cada calibrador en el modal de asignación? Se asumió una bandera por usuario que mantiene el coordinador | Operaciones | El indicador muestra la bandera simple | No | S-09 |
| P-09 | El historial no debe contar las reutilizaciones, pero cada reutilización crea un registro En curso. ¿El modal Historial las muestra? | Analista funcional | Se muestran todas las filas | No | S-10 |
| P-13 | De los 15 documentos de la HU-06, ¿qué muestran Resultado IA y Diagnóstico IA para los que la IA no valida (Aviso Privacidad, Solicitud, DRN, Ex. Video, Enrolamiento)? | Analista funcional (Operaciones) | Esos documentos se muestran sin bloque IA | Sí, D2 | S-06 |
| P-15 | ¿Se acepta que los Id de perfil y menú sean distintos por ambiente (resueltos con los parámetros `AUD_PERFIL_*` en la base y una clave de `environment` en el front), o el DBA exige el mismo Id en desa, QA y producción? | DBA | Se usan parámetros | No | Riesgo de H1 ("confirmar que los Id de perfiles y menús sean los mismos en producción") |
| P-22 | ¿El folio pasa de Pendiente a En revisión al abrirlo con Auditar Expediente (C3, HU-05 CA-04) o al guardar la primera evaluación (D6)? La estimación dice las dos. Diseño: al guardar, para que una consulta no escriba | Analista funcional | Se construye al guardar (D6); si es al abrir, entra `Aud.Spu_IniciarRevision` (HB-02) | No | Sin S (C3 y D6) |
| P-23 | ¿Dónde vive la sección Calibrador con la Consulta general, el menú Calibrador y la pestaña Reporte detallado (HU-01, HU-02)? No están en `develop` del front ni de la API leídos. ¿Es una app remota del front? ¿En qué rama o repo? | Líder técnico del equipo PCO | No se sabe dónde se montan las pantallas ni si hay que crear el remote (+16 h FE y +4 h BE según la estimación) | Sí, B0 y G3 | S-01 |
| P-24 | ¿Qué librería y proveedor de mapas se aprueba (libre con mapas de internet o con licencia)? ¿La red interna deja salir a los mapas? ¿Lleva clave por ambiente? | Infraestructura y seguridad | El mapa no se construye; tabla y tarjetas sí | Sí, E3 | S-05 |
| P-25 | La HU-06 dice "podrá guardar o descargar" y luego "sin permitir su descarga". Se diseñó sin descarga: sin botones, sin `controls` y sin menú contextual. ¿Es suficiente o se pide algo más (marca de agua, bloqueo de captura)? | Analista funcional | Se construye sin descarga, con los controles de 3.4 | No | S-07 |
| P-26 | Los prototipos de Figma no se revisaron. ¿Coinciden las pantallas, los modales y las cinco plantillas del visor con el prototipo? | Quien revise el diseño, contra el prototipo | Diferencias de forma en las filas FE (±10 a 20 %) | No | S-14 |
