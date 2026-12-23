# SPEC: Pedido 26021, Calibrador › Auditoría

Versión 0.44 (2026-12-23). Los cuatro flujos con lógica real y probados en desa; Fase 3 (QA y liberación) en curso.

**Cómo se lee:** el diseño base es el DT del arquitecto (`Docs/26021-DefinicionTecnica/`). Este documento **no lo copia**: registra lo que cambia respecto al DT (§2), las decisiones del dev y de negocio (§3), y las reglas de datos ya cerradas (§4 a §7). Si el DT y este SPEC no coinciden, manda este SPEC.

---

## 1. Alcance

| HU | Pantalla | Quién la usa |
|---|---|---|
| HU-04 | Generación de muestreo: indicadores, configuración, historial, generar muestra, folios, asignación | Coordinador A y B |
| HU-05 | Muestreo diario: bandeja de folios asignados | Coordinadores y Calibrador |
| HU-06 | Revisión documental del expediente | Coordinadores y Calibrador |
| HU-07 | Geolocalización de documentos y marcaje | Coordinadores y Calibrador |
| HU-08 | Reporte de auditorías + Excel | Coordinadores |
| (A.3) | Consulta general (HU-02): las marcas de la auditoría se ven en *Folio marcado* y *Observaciones marcaje* | Quien ya la usa |
| (P-33) | Corrección en `fcw-tramites`: `PantallaIAEnum.FORMATO_ENROLAMIENTO` de 26 a 28 | Captura de trámites UEAP |

**Fuera de alcance:** regla de 60 días de productividad del AP marcado (DEC-A05); autenticación real del API; funcionalidad de *Seguimiento a promotor*, *Rechazos PROCESAR* y *Muestra Afore Móvil* (solo se pintan, como en la estimación); el selector rápido de usuario de los mockups HTML.

---

## 2. Ajustes al DT

| # | DT dice | Se hace | Motivo |
|---|---|---|---|
| AJ-01 | Esquema `Aud` | Esquema **`Calibrador`** para todo (tablas, SPs). Rollback: borra objetos, **nunca el esquema** | Acuerdo dev–arquitecto |
| AJ-02 | `AuditoriaController`, `/api/auditoria/...` | Un sub-módulo por pantalla, como HU-02: `CalibradorGeneracionMuestreoController` (`api/calibrador/generacion-muestreo`), `CalibradorMuestreoDiarioController` (`api/calibrador/muestreo-diario`), `CalibradorExpedienteController` (`api/calibrador/expediente`), `CalibradorReporteAuditoriasController` (`api/calibrador/reporte-auditorias`) | DEC-A02 |
| AJ-03 | Paginación y Excel en base64 | `@p_Pagina`/`@p_TamanioPagina`; Excel como archivo directo | DEC-A02 |
| AJ-04 | `invercap-datatable` | Tabla y paginador propios de `calibrador` | DEC-A02 |
| AJ-05 | Scripts del DT | Numeración propia desde 01 en `Liberacion/` de la carpeta del pedido, un script por acción | DEC-A02 |
| AJ-06 | Regla de resultado IA (DT Datos 2.2) | Regla de §4.2 | DEC-A01 |
| AJ-07 | Pantallas de firma 6, 23, 24, 25, 28 excluidas | Se incluyen; además el DT omitió la **26**. `ISpu_EvaluarResultado` siempre les pone estado 2, así que no cambian el resultado | Revisión del SP |
| AJ-08 | Fecha firma con `Fn_ObtenerFechaFirmaSolicitud` por fila | Misma tabla (DEC-15 de HU-02) pero en `JOIN` por conjunto, como el SP 02, para no llamar la función por fila | Rendimiento (HB-08) |
| AJ-09 | `Sps_ValidaPermisoAuditoria` (A2) | **Se quita.** En su lugar, la matriz de §5 vive en `Calibrador.Fn_PermisosAuditoria`: el front obedece banderas y los SPs filtran y rechazan con la misma función (§10.0, decisión de la A.1) | P-19; cambiar permisos solo en BD |
| AJ-10 | `Spu_IniciarRevision` | **Se quita.** Pasa a *En revisión* al guardar la primera evaluación | P-22 |
| AJ-11 | `tbl_DisponibilidadCalibrador`, `Spi_DisponibilidadCalibrador` | **Se quitan.** Todos los calibradores salen disponibles | P-08 |
| AJ-12 | `Tbl_Dia_Inhabil` y reparto automático por festivos | **Se quita.** El coordinador elige el rango; se reparte entre los días del rango | P-07 (sesión) |
| AJ-13 | Parámetro `AUD_ZONAS_NORTE` | **Se quita.** La zona sale del catálogo (§4.4) | P-06 |
| AJ-14 | `tbl_CatDocumentoExpediente` por tipo de trámite | Los documentos del folio = pantallas con registro en `tbl_ValidacionIA`. El catálogo solo mapea pantalla → nombre → plantilla del visor. **Desde la B.1 (§10.B, 2026-12-14):** la llave es el documento, no la pantalla | P-13, P-28, P-36 |
| AJ-15 | Prefijo `AUD_*` en parámetros | Se conserva el prefijo dentro de `dbo.tbl_Catalogo_Parametros` (se revisa en Fase 1) | — |
| AJ-16 | `Sps_ReporteDetallado` sin cambios | Se modifica para incluir las marcas de auditoría (§4.7) | DEC-A03 |

---

## 3. Decisiones

| ID | Decisión | Fecha |
|---|---|---|
| DEC-A01 | Regla de resultado IA del folio: §4.2 | 2026-12-10 |
| DEC-A02 | En todo el pedido se usa el patrón de HU-02 (BD, API, front, scripts) | 2026-12-09 |
| DEC-A03 | Las marcas de la auditoría se ven en *Folio marcado* y *Observaciones marcaje* de Consulta general | 2026-12-09 |
| DEC-A04 | Con *Incorrecto* es obligatorio un tipo de hallazgo **o** la marca de riesgo (regla de la HU) | 2026-12-09 |
| DEC-A05 | Regla de 60 días: fuera. La marca es por folio, no se hereda a otros folios del AP | 2026-12-09 |
| DEC-A06 | Origen: `IdOrigenTramite` 1 o NULL = **APK**; 2 = **UEAP** (UEAP y PCO son lo mismo) | 2026-12-10 |
| DEC-A07 | Universo: `EstatusId >= 23 AND EstatusId < 90` (concluidos, no cancelados) | 2026-12-10 |
| DEC-A08 | Mismos Ids de catálogo en todos los ambientes (P-15). Aplica a los catálogos nuevos del pedido; las filas de menú se buscan por URL como en HU-01. Los perfiles nuevos llevan Ids fijos 29 a 31 porque sus nombres no son únicos (§5; VoBo 2026-12-11) | 2026-12-10 |
| DEC-A09 | Mapa con Google Maps (Maps JavaScript API), en su propio componente (C.6). Cuenta pagada por la empresa y datos personales aprobados (P-39). Claves restringidas por sitio en `libs/environments`, sin commitear; como `environment` es compartido, manda el valor del build del shell | 2026-12-10, cambia 2026-12-14 y 2026-12-18 |
| DEC-A10 | Un usuario = un perfil. Perfiles nuevos: Coordinador A, Coordinador B, Calibrador (§5) | 2026-12-10 |
| DEC-A11 | Datos de prueba: folios existentes en desa; después, folios pedidos a QA | 2026-12-09 |
| DEC-A12 | Lo cerrado en la sesión de soluciones (ver `PRESENTACION-vs-DT.md`): P-07, P-09, P-17, P-22, P-27; regreso a la bandeja al finalizar; botón de Generación de muestreo **deshabilitado** para Calibrador; botón "Ir a Generación de muestreo" en el reporte | 2026-12-09 |
| DEC-A13 | Folio con algún documento en estado 3 (pasó por el calibrador) queda **fuera** del universo, aunque el calibrador lo haya aceptado. Corrige lo dicho antes el mismo día (P-30) | 2026-12-10 |
| DEC-A14 | Orden de reglas de la muestra cuando no alcanzan los folios: §6 (P-04). La HU pide "balance" Norte/Sur, no mitades exactas | 2026-12-10 |
| DEC-A15 | Visibilidad por perfil: tabla de §5 (P-32) | 2026-12-10 |
| DEC-A16 | Coordenadas por documento: §4.8 (P-11). Siempre el último registro por fecha | 2026-12-10 |
| DEC-A17 | Folio sin registros en `ValidacionIA.tbl_ValidacionIA` queda **fuera**: no fue validado por la IA (dev, cierre de la Fase 1) | 2026-12-11 |
| DEC-A18 | Folios sin zona (P-31): en los aceptados tienen una parte proporcional a los disponibles en el periodo; el resto se reparte mitad Norte y mitad Sur. En pantalla se omite lo que falte, sin "Sin zona" ni "Sin sucursal" (§4.4) | 2026-12-15 |
| DEC-A19 | Entran a la muestra, como **Rechazados**, los folios cancelados por la IA (`EstatusId = 91` con algún documento en estado 5), en el primer intento o al agotar las recapturas. Si el expediente quedó incompleto se muestran los documentos capturados hasta entonces, con el rechazado. Ajusta DEC-A07 (Soluciones). Los concluidos con un documento sin corregir (estado 4) siguen como Rechazados (dev). Sin firma se fechan por creación; la regla de estados 1 y 3 no cambia | 2026-12-16 |
| DEC-A20 | Los indicadores y los máximos del modal Editar cuentan solo los folios que la generación puede elegir: `Fn_UniversoMuestra` aplica las exclusiones (AP con riesgo vigente, rechazos PROCESAR, ya muestreado). Antes los indicadores no las aplicaban (DT B1) y se pedían más folios de los que salían (dev, 2026-12-17) | Dev, tras una prueba en desa |
| DEC-A21 | Domicilio del AP (P-10): sale de RH (`EPC.Synonym_DatosEspecialista`, `CLA_EMPRESA = 3`) y se convierte a coordenadas con Google Geocoding, una fila por AP con vigencia de 30 días y bitácora propia. Si Google solo ubica la calle se muestra la distancia con aviso; si solo la colonia, *Sin domicilio registrado* (§4.9) | 2026-12-21 |

---

## 4. Reglas de datos

### 4.1 Universo de folios
Un folio entra al universo de la muestra si:
1. `EstatusId >= 23 AND EstatusId < 90` (DEC-A07), **o** cancelado por la IA: `EstatusId = 91` con algún documento en estado 5 (DEC-A19).
2. Fecha firma de la solicitud dentro del rango que eligió el coordinador (misma fuente que DEC-15; respaldo `FechaCreacion` como en el DT). Para no recorrer la tabla, solo se buscan folios creados desde 30 días antes del periodo (máximo visto en producción: 11 días).
3. Origen APK o UEAP (DEC-A06), según la configuración vigente.
4. Su resultado IA (§4.2) no es "Fuera".
5. No está excluido: AP con marca de riesgo; rechazos PROCESAR 026, 027, 494; ya usado en una muestra anterior. Lo aplica `Fn_UniversoMuestra` (DEC-A20), así que indicadores, configuración y generación ven los mismos folios.

**Rechazos PROCESAR (P-05).** Las claves viven en el parámetro `AUD_PROCESAR_RECHAZOS_EXCLUIDOS` (`026,027,494`). Se buscan por `RegistroTraspasoId` en dos tablas de `ICAP_Afiliacion.dbo`:

| Trámite | Tabla | Es rechazo si | Clave en |
|---|---|---|---|
| Registro | `tbl_PROCESAR_RespuestaOP10` | `ResultadoOperacion = '02'` | `IdMotivos` |
| Traspaso | `tbl_Procesar_RespuestaCertificadoTraspasos` | `codigoRespuesta = '02'` | `Motivo` |

- Por ahora, **cualquier** respuesta de rechazo con esas claves excluye el folio, aunque después haya una aceptada.
- `IdMotivos` y `Motivo` guardan una sola clave por renglón (dev); se compara con `RTRIM` contra la lista del parámetro.

### 4.2 Resultado IA del folio (DEC-A01)
Para cada documento (pantalla) del folio se toma **su último registro** en `ValidacionIA.tbl_ValidacionIA` (mayor `IdValidacionIA`). Así un 4 que se recapturó y quedó en 2 cuenta como aceptado.

Estado efectivo del documento:
- 2 → aceptado.
- 3 → folio **fuera**, aunque el calibrador lo haya aceptado (DEC-A13). No se consulta `tbl_Solicitud_RegistroTraspaso_Validaciones`.
- 1 → folio **fuera**.
- 4 o 5 → rechazado.

Resultado del folio:

| Estados efectivos de sus documentos | Resultado |
|---|---|
| Alguno "fuera" | **Fuera** del universo |
| Todos aceptados | **Aceptado** |
| Alguno rechazado y ninguno "fuera" | **Rechazado** |

Pseudocódigo (base del SP de la A.4; se verifica en la tarea 1.5 con `Pruebas/Fase1/Verificacion_ResultadoIA.sql` contra producción):
```
para cada folio:
  docs = por cada IdPantalla del folio en ValidacionIA.tbl_ValidacionIA, el registro con mayor IdValidacionIA
  si algún doc.IdEstadoResultadoIA en (1, 3)   → Fuera
  si no, si algún doc en (4, 5)                → Rechazado   (tipo de documento rechazado = esas pantallas)
  si no, si todos en 2                         → Aceptado
  folio sin registros en tbl_ValidacionIA       → Fuera (DEC-A17)
  estado NULL u otro valor                      → sin regla: se decide antes de la A.4 si aparece
```

Notas:
- **Rechazado = rechazo definitivo** (P-40, confirmado por Soluciones el 2026-12-16): un rechazo que se recupera o recaptura y termina aceptado cuenta como aceptado.
- Las pantallas 6, 23, 24, 25, 26 y 28 siempre quedan en 2 (AJ-07).
- Se aplica sobre el último registro: un documento con un 3 viejo y un 2 posterior cuenta como aceptado. Regla verificada con folios de producción en la tarea 1.5 (2026-12-11): coincide con la revisión manual.
- Un 5 normalmente cancela el folio (`EstatusId = 91`) y lo saca por DEC-A07. En la práctica, los rechazados son los folios con algún documento en 4.
- "Tipo de documento rechazado" (para la regla de al menos uno por tipo) = la pantalla cuyo estado efectivo es 4 o 5.

### 4.3 Documentos del folio (expediente)
- Lista = documentos de las pantallas con registro en `tbl_ValidacionIA` para el folio (P-28) que estén en el mapeo de abajo; la 26 y la 29 no cuentan (P-33). Una pantalla puede traer varios documentos (§10.B): la 4 son dos y la 7 son tres. Contador "n de m": m = número de documentos.
- **Confirmado por el dev (2026-12-14):** lo que no se envió a la IA no sale en la lista ni en el contador. Los documentos de datos (CURP Datos, INE Anv - Datos) salen cuando se analizó su pantalla.
- **Apoyos del visor:** la INE y la fotografía se muestran junto al documento aunque la IA no las haya analizado, si existen en el expediente; sin ellas no hay contra qué comparar. No suman al contador. Se programa en la B.4: el RS4 de `Sps_ExpedienteAuditoria` y el permiso de `Sps_ArchivoExpediente` deben aceptarlas.
- **Apoyos (D3, 2026-12-18):** se listan siempre que su documento principal esté en la lista, sin consultar Documental; si el archivo no existe, el visor pinta *No se encontró el archivo.*
- **Resultado y diagnóstico de cada documento (P-36, 2026-12-14; pseudocódigo de la B.4.1 con VoBo, 2026-12-18).** Vive en `Calibrador.Fn_DocumentosFolio` (D1), que usan los SPs del expediente:
```
para cada documento del catálogo cuya pantalla tiene registro en el folio:
  p = último registro de la pantalla (mayor IdValidacionIA, §4.2)

  si p.estado = 2                → Aceptado, 'Sin observaciones'
  si no, si la pantalla no es 4 ni 7
                                 → Rechazado, p.Diagnostico
  si no, si es imagen (58, 081, 082)
                                 r = último renglón de tbl_ValidacionIAResultado de p con esa DocumentoAnalizado
                                 Rechazado solo si r.Valido = 0, con r.Diagnostico
  si no (documento de datos)     Rechazado solo si p.Diagnostico es 'Los datos contienen inconsistencias. Detalle: …'
                                 CON texto después (D2), o
                                 'Aviso: Inconsistencia en CURP capturado…' (dev, 2026-12-18), con p.Diagnostico
  lo que no salió rechazado      → Aceptado, 'Sin observaciones'

respaldo, por pantalla 4 o 7 con estado distinto de 2:
  si ninguna de sus partes salió rechazada → sus imágenes quedan Rechazado con p.Diagnostico;
  si p.Diagnostico es el de 'Detalle:' sin texto, con r.Diagnostico
diagnóstico vacío → 'Sin diagnóstico de la IA'
```
  - **D2:** la comparación de datos no se rehace: `ISpu_EvaluarResultado` ya la dejó escrita en `Diagnostico`. Sin detalle cuando el rechazo fue de imagen (pantalla 4: captura, iluminación, documento válido) o solo de género en la INE; esos casos los cubren las imágenes o el respaldo.
  - Estados 1, 3 o sin estado no llegan a una muestra (§4.2); si un folio se reevaluara después, se muestran como rechazo, nunca como *Aceptado*.
  - **Ejemplo** (desa, folio `2260002161`, rechazado definitivo en las pantallas 4 y 7):

| Documento | Resultado | Por qué |
|---|---|---|
| Constancia CURP | Aceptado | Su renglón `58` es válido; los datos sí difieren, así que no aplica el respaldo |
| CURP Datos | Rechazado | El diagnóstico de la pantalla 4 trae *Detalle:* con las diferencias |
| INE Anverso y Reverso | Aceptado | Sus renglones `081` y `082` son válidos |
| INE Anv - Datos | Rechazado | *Aviso: Inconsistencia en CURP capturado*: el error es del dato |

  - Censo en desa (2026-12-18): 127 folios con la pantalla 4 rechazada y 89 con la 7; la mayoría trae un diagnóstico distinto de *Detalle:*. Claves confirmadas: `58`, `081`, `082`.
- Datos capturados vs. extraídos (plantilla DATOS): mismas fuentes que `ISpu_EvaluarResultado`:
  - pantalla 4 (CURP): datos particulares vs. detalle CURP;
  - pantalla 7 (INE): datos particulares + CURP vs. `tbl_DetalleValidacionIdentificacion`, documento `081`;
  - pantalla 17 (domicilio): `ValidacionIA.tbl_Domicilio` (respaldo `tbl_Solicitud_RegistroTraspaso_Domicilio`) vs. `tbl_DetalleValidacionDomicilio`.
- Script del video: se llama `dbo.Sps_Video_ObtieneScript` tal cual (solo lectura; RS1 `EjecucionCorrecta`/`Mensaje`, RS2 `Script`).
- Archivos: se usa `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle(@p_RegistroTraspasoId)` tal cual (copia en `ReporteDetallado/StoredProcedures/`). Devuelve 3 result sets: RS1 `EjecucionCorrecta`/`Mensaje`; RS2 `TipoExpedienteId`, `TransferenciaPath` (ruta del share + folio, desde `tbl_Documental_ExpedienteRuta`); RS3 un renglón por archivo con `ClaveDocumento`, `DocumentoDesc`, `Consecutivo`, `Mascara`, `Path`. `Path` es la **carpeta** y `Mascara` el nombre del archivo: se unen los dos y se quitan las diagonales repetidas, como en ValidacionIA y FuerzaComercial. `Mascara` lleva la CURP: no sale del API ni se escribe en el log. Formatos en desa (2026-12-14, 300 folios): imágenes `.jpg`, documentos `.pdf`, video `.mp4` y algunos `.webm`; sin TIFF. La cuenta del API tiene permiso de lectura sobre el share (P-21b).

**Mapeo pantalla IA ↔ documento** (constantes del front `fcw-tramites/.../validacion-ia.constants.ts`). Es la base del catálogo `tbl_CatDocumentoExpediente` (AJ-14):

| Pantalla IA | Documento | `ClaveDocumento` |
|---|---|---|
| 4 | Constancia CURP | `58` |
| 6 | Aviso de privacidad | `INTAP` |
| 7 | Identificación oficial (INE) | `08`; `Consecutivo` 1 = anverso, 2 = reverso. En ValidacionIA la clave lleva el consecutivo pegado: `081` y `082` (P-38) |
| 16 | Comprobante de domicilio | `15` |
| 17 | Datos de domicilio | — (son datos, sin archivo) |
| 18 | Fotografía | `31` |
| 19 | Video de voluntad | `INTVD` |
| 23 | Solicitud | traspaso `01`, registro `68` |
| 24 | DRN | `34` |
| 25 | Formato excepción de video | `14` |
| 28 | Enrolamiento (P-33) | `96` |
| 26 | No hay ningún registro con la 26. El enum de PCO (`fcw-tramites`) la tenía para Enrolamiento por error y por eso UEAP no registraba el enrolamiento; se corrige a 28 en este pedido (tarea B.6) | — |
| 29 | Enrolamiento biométrico: **no es documento**, se ignora | — |

Consecuencia (P-34): APK ya registra la 28. Los folios UEAP anteriores a la corrección no tienen registro de enrolamiento, así que por P-28 su expediente sale sin ese documento (un documento menos en "n de m"). No lleva regla especial.

### 4.4 Zona y sucursal
- Zona: `tbl_Solicitud_RegistroTraspaso.SucursalPromotor` → `dbo.tbl_Catalogo_Sucursales.CveSucursal` → `CveZona` → `dbo.tbl_Catalogo_Zonas.Descripcion`. Las únicas zonas activas son **NORTE (112-3500)** y **SUR (112-3400)**. Comparar llaves con `RTRIM`.
- **No** se usa SAFRETCA (`com_nivel2`): ahí la región es comercial (NORESTE, OCCIDENTE, REGIONAL NORTE…), no Norte/Sur. Ejemplos: MONTERREY 7 (112-3156) es NORESTE en SAFRETCA y NORTE en el catálogo; QUERETARO 3 (112-3445) es OCCIDENTE y SUR.
- Consecuencia aceptada: en Consulta general la columna Zona sigue mostrando la región de SAFRETCA. En Auditoría muestra Norte/Sur.
- **Folios sin Norte/Sur (P-31, DEC-A18):** sucursal con zona NULL, REMOTA (000-0000) o inactiva (≈23 sucursales activas), y folios UEAP sin sucursal. `CveZona` queda NULL.
  - **Encabezado del expediente:** se omite lo que falte: sin zona, `Origen: APK · AP: Mario Perez · Sucursal: Monterrey 5`; UEAP sin sucursal, `Origen: UEAP · AP: Mario Perez`.
  - **Reporte y Excel:** celda vacía.
  - **Balance de aceptados:** ver §6.

### 4.5 Observaciones del folio (HU-08)
- **Rechazado:** en cuanto haya un documento Incorrecto o una marca de riesgo (documental o de geolocalización), aunque el folio no esté finalizado.
- **Aceptado:** todos los documentos evaluados Correcto, sin marcas y con la geolocalización respondida *No*.
- **Vacío** en cualquier otro caso: sin evaluaciones (P-18) o evaluado a medias sin nada incorrecto. VoBo del dev, 2026-12-14 (§10.D).

### 4.6 Estatus de auditoría del folio
- *Pendiente* al generarse la muestra.
- *En revisión* al guardar la primera evaluación.
- *Finalizado* al finalizar: todos los documentos evaluados más la respuesta de geolocalización.
- *Reabrir* (solo Coordinador A) lo regresa a *Pendiente* y conserva las evaluaciones (P-17, P-27).

### 4.7 Impacto en Consulta general (DEC-A03)
- *Folio marcado* = `Sí` si se cumple la regla actual (DEC-28: validación documental con `EsSospechoso = 1`, tipos 2 y 3) **o** si el folio tiene una marca vigente de la auditoría.
- *Observaciones marcaje* = las dos fuentes, sin repetir: primero la de la validación documental y luego cada observación de Auditoría (orden del catálogo), separadas por `, `, hasta 500 caracteres (VoBo 2026-12-18). La marca cuenta aunque el folio no esté finalizado, incluido el reabierto.
- El filtro `@p_FolioMarcado` aplica la misma regla.
- Es un `ALTER` del SP 02 en producción, con su propio script y un rollback que restaura la versión liberada.

### 4.8 Coordenadas por documento (DEC-A16)
Dos fuentes que se complementan. Por documento se toma **el último registro por fecha** (desempate por Id).
- `Geo.tbl_TramiteGeolocalizacion` (`idGeolocalizacionProceso`, `Latitud`, `Longitud`, `FechaCreacion`).
- `dbo.tbl_Bitacora_GeolocalizacionFirmas` (`ClaveDocumento`, `Geolocalizacion` como texto "latitud,longitud", `Fecha`).

| Documento | Manda | Respaldo |
|---|---|---|
| Constancia CURP | Bitácora `58` | Geo proceso 2 |
| INE (anverso y reverso) | Geo proceso 3 | — |
| Comprobante de domicilio | Geo proceso 5 | — |
| Fotografía | Bitácora `31` | Geo proceso 6 |
| Aviso de privacidad, Video, DRN, Excepción de video, Enrolamiento | Bitácora `INTAP`, `INTVD`, `34`, `14`, `96` | — |
| Solicitud | Bitácora `01` o `68`, la más reciente | — |

**Censo C.4.1 (2026-12-18, último mes en producción):** Geo 2 solo cubre 900 folios y la bitácora `58` cubre 16,462; por eso la Constancia CURP cambia de fuente (VoBo del dev). El único texto mal formado está en `58` (915 registros sin coma); no hubo vacíos, `0,0`, invertidas ni fuera de México.

**Pseudocódigo (C.4.2, con VoBo del 2026-12-18):**

```
LEER_TEXTO(texto):
  t = texto sin espacios a los lados
  si t no tiene coma y tiene un '-' después del primer carácter:
      insertar la coma antes de ese '-'                 -- "32.4734-116.8392" -> "32.4734,-116.8392"
  si no quedan exactamente dos números separados por coma,
     o |latitud| > 90, o |longitud| > 180, o son 0,0:   -> ilegible
  -> (latitud, longitud) a 6 decimales

COORDENADAS(folio, documento):
  b = último registro de bitácora del folio con las claves del documento (Fecha, desempate Id)
  si b existe y se puede leer:  -> (b.Fecha, coordenadas de b)
  g = último registro Geo del proceso del documento (FechaCreacion, desempate Id)
  si g existe:                  -> (g.FechaCreacion, coordenadas de g)
  -> sin fecha ni coordenadas

DOMICILIO(folio):                                        -- C.7 (P-10 resuelta): §4.9
  -> coordenadas guardadas del domicilio de RH del AP (Fn_DomicilioAP); ya no la Constancia CURP

COMPARAR(documento, domicilio):                          -- D-C2
  si no hay domicilio:          -> sin distancia, Coincide = 0, "Sin domicilio registrado"
  si no hay coordenadas:        -> sin distancia, Coincide = 0, "Sin coincidencia"
  metros = distancia entre los dos puntos (geography), redondeada a entero
  Coincide = 1 si metros <= AUD_GEO_TOLERANCIA_METROS (30)
  -> "Coincide con domicilio" o "Sin coincidencia"
```

**Ejemplo** (domicilio = Constancia CURP en 25.785259, -100.300981):

| Documento | Coordenadas | Metros | Coincidencia |
|---|---|---|---|
| Constancia CURP | 25.785259, -100.300981 | 0 | Coincide con domicilio |
| Video | 25.786000, -100.300000 | ≈ 130 | Coincide con domicilio |
| Fotografía | 25.790000, -100.301000 | ≈ 525 | Sin coincidencia |
| Aviso de privacidad | sin registro | — | Sin coincidencia |

Consecuencia del domicilio dummy: la fila de la Constancia CURP siempre sale *Coincide con domicilio*.

Desde la C.7 el domicilio del AP es el real: §4.9. El `DOMICILIO(folio)` de arriba y su ejemplo quedan como referencia de la C.4.

### 4.9 Domicilio del AP con Google (DEC-A21, P-10): VoBo 2026-12-21
Enfoque aprobado por el dev el 2026-12-21, con ajustes del mismo día: el domicilio sale como texto de `EPC.Synonym_DatosEspecialista` (RH), el API lo convierte en coordenadas con la Geocoding API y se guarda **una fila por AP con vigencia de 30 días** (Google no permite guardar coordenadas más tiempo). Tareas en `PLAN_C7.md`.

**Censo (2026-12-21, AP con trámites en el último mes, `CLA_EMPRESA = 3`):** 801 AP; 0 sin registro, 0 con varios registros (sin filtrar empresa eran 13), 676 con `NUM_EXT` y 0 sin número en ningún lado. 18 traen el CP de 4 dígitos: les falta el cero inicial. `CP_STR` no ayuda (19 inválidos) y no se usa.

```
DIRECCION(nómina AP):                                    -- Sps_DireccionAP (interno)
  r = último registro por FECHA_ING con CLA_TRAB = nómina y CLA_EMPRESA = 3
  si no existe r, o r no tiene CALLE:   -> sin domicilio
  calle = CALLE; si NUM_EXT tiene valor (no 0) y CALLE no termina en él: calle = CALLE + ' ' + NUM_EXT
  cp    = CP de 4 o 5 dígitos, con el cero inicial si le falta; vacío en otro caso
  -> calle, COLONIA, cp, CIUDAD, ESTADO                  -- sin las partes vacías; nunca nómina ni nombre

PREPARAR(folio):                                         -- Spp_PrepararDomicilioAP; valida permiso y folio como el SP 21
  borrar de la tabla las filas con 30 días o más         -- de todos los AP
  d = DIRECCION(AP del folio)
  si no hay d:                          borrar la fila del AP; bitácora SIN_DOMICILIO; no se llama a Google
  si hay fila del AP con la misma dirección:
                                        bitácora GUARDADO; no se llama a Google
  si no:                                -> dirección y cp; el API llama a Google
  si la consulta a RH falla:            bitácora ERROR; no se llama a Google

CLASIFICAR(respuesta de Google):                         -- API; solo cuenta el primer resultado
  sin respuesta, o estatus distinto de OK y ZERO_RESULTS                      -> ERROR
  ZERO_RESULTS                                                                -> SIN_RESULTADO
  ROOFTOP o RANGE_INTERPOLATED, o tipo street_address, premise o subpremise   -> UBICADO
  tipo route o intersection                                                   -> CALLE
  cualquier otro (colonia, CP, ciudad)                                        -> COLONIA

AL ABRIR LA PESTAÑA (API):
  d = PREPARAR(folio)
  si hay d: respuesta = Google(d, solo México y solo su CP), tiempo límite 5 s
            GUARDAR(folio, d, CLASIFICAR(respuesta))
  si algo de esto falla: se registra en el log y la pestaña abre igual
  ejecutar el SP 21 como hoy

GUARDAR(folio, dirección, resultado):                    -- Spi_DomicilioAP, en una transacción
  bitácora: un renglón con el resultado
  UBICADO o CALLE:           fila del AP con coordenadas
  COLONIA o SIN_RESULTADO:   fila del AP con coordenadas NULL, para no repetir la llamada en 30 días
  ERROR:                     no se guarda y se reintenta en la siguiente consulta;
                             si la fila que había es de otra dirección, se borra

Fn_DomicilioAP(folio):
  -> coordenadas de la fila del AP y Aproximado (1 = CALLE), si no son NULL y tiene menos de 30 días;
     si no, sin renglones
```

El filtro por CP evita ubicar una calle con el mismo nombre en otra colonia o ciudad: si la calle no está en ese CP, Google regresa a lo más el CP (`COLONIA`).

| Caso | `Resultado` en la bitácora | Llama a Google | Qué se ve |
|---|---|---|---|
| La nómina no existe en RH con empresa 3, o no tiene calle | `SIN_DOMICILIO` | No | *Sin domicilio registrado* |
| Mismo domicilio con menos de 30 días | `GUARDADO` | No | Lo mismo que cuando se guardó |
| Domicilio nuevo, cambiado o vencido; ubica el número | `UBICADO` | Sí | Distancia y coincidencia |
| Solo ubica la calle | `CALLE` | Sí | Distancia y coincidencia, desde el centro de la calle |
| Solo ubica la colonia, el CP o la ciudad | `COLONIA` | Sí, una vez cada 30 días | *Sin domicilio registrado* |
| No encuentra nada | `SIN_RESULTADO` | Sí, una vez cada 30 días | *Sin domicilio registrado* |
| Falla Google o la consulta a RH | `ERROR` | Se reintenta en cada consulta | *Sin domicilio registrado*, o la distancia si sigue vigente la fila de esa dirección |

**Tablas nuevas:**
- `Calibrador.tbl_DomicilioAP`: `NominaAP` PK, `Direccion`, `Latitud`, `Longitud` (`NULL` = colonia o sin resultado), `Resultado`, `FechaConsulta`.
- `Calibrador.tbl_BitacoraDomicilioAP` (solo inserción, un renglón **por cada vez que se abre la pestaña**): `NominaAP`, `IdMuestraFolio`, `Resultado`, `ConsultoGoogle BIT` (para contar las llamadas que cobran), `Detalle` (precisión y tipo que dio Google, o el error; sin la clave ni la URL), `Nomina` (quien abrió el folio), `Fecha`. **Sin coordenadas ni dirección:** la bitácora no vence y las coordenadas no se pueden conservar más de 30 días. No se usa `tbl_BitacoraEstatusFolio`: es solo de cambios de estatus.

**Aviso de domicilio aproximado (VoBo 2026-12-21):** con `CALLE` el punto está sobre la calle y puede quedar a más de 200 m de la casa. El SP 21 entrega `DomicilioAproximado BIT` al final del RS2 y la tarjeta del domicilio dice *Ubicación aproximada (calle)*.

**Contratos nuevos:**
- `Spp_PrepararDomicilioAP` (`@p_Nomina`, `@p_IdMuestraFolio`): RS1; RS2 `Direccion VARCHAR(500)`, `CodigoPostal VARCHAR(5)`, **vacío si no hay que llamar a Google**.
- `Spi_DomicilioAP` (`@p_Nomina`, `@p_IdMuestraFolio`, `@p_Direccion` tal como la entregó el anterior, `@p_Resultado`, `@p_Latitud`, `@p_Longitud`, `@p_Detalle`, `@p_ConsultoGoogle BIT = 1`): solo RS1. `@p_ConsultoGoogle = 0` si no se llegó a llamar (ej. falta la clave).

**Tolerancia (2026-12-23, C.7.4): 30 m** (`AUD_GEO_TOLERANCIA_METROS` en `dbo.tbl_Catalogo_Parametros`, script 29). Soluciones respondió que negocio marca coincidencia solo con *el mismo domicilio*. Una coincidencia exacta no se puede medir: el GPS varía de 10 a 50 m y el punto de Google cae en el centro del predio. Por eso el dev fijó 30 m, que equivale al mismo predio con el margen del GPS. Con `CALLE` casi nunca coincidirá; queda así, con el aviso de la C.7.5. Cambiarla es un dato, no código.

**Claves de Geocoding (2026-12-22):** sin restricción de aplicación, por decisión del dev; solo Geocoding API y tope diario. En git `Google:GeocodingApiKey` va vacío; en el servidor la clave va en el `appsettings.json` del sitio (en producción la coloca Infraestructura según el Formato de Liberación). También se puede dar con la variable de entorno `Google__GeocodingApiKey`.

---

## 5. Perfiles y permisos (DEC-A10)

**Cómo funciona hoy PCO** (scripts 03 a 05 de HU-01, en `ReporteDetallado/Liberacion`):
- `dbo.tbl_Usuarios.PerfilUsuarioId` guarda un perfil por usuario. El catálogo es `dbo.tbl_catalogo_PerfilesUsuario`.
- La visibilidad es **por menú**: `bo.tbl_MenuPerfilesUsuario (PerfilUsuarioId, IdMenu)`. Los submenús (`bo.tbl_Submenu`) no tienen perfil.
- `bo.Sps_ObtenerInfoUsuario` entrega el `PerfilUsuarioId` al front.

**Qué se hace en este pedido (mismo mecanismo):**
1. Alta de 3 perfiles en `dbo.tbl_catalogo_PerfilesUsuario`.
2. Esos perfiles reciben el menú *Calibrador* en `bo.tbl_MenuPerfilesUsuario`.
3. Alta del submenú *Auditoría* bajo *Calibrador*.
4. Como el submenú no filtra por perfil, **el front decide** qué pestañas y botones ver según el `PerfilUsuarioId` (P-19, DEC-A15).

**Pestañas de Calibrador:**

| Perfil | Consulta general | Auditoría |
|---|---|---|
| 1 Administrador | Sí | Sí, todo (como Coordinador A) |
| 2, 3 y Operaciones Supervisor (actuales; 25 en desa, 24 en producción, P-35) | Sí | **No** |
| Coordinador A, Coordinador B (nuevos) | Sí | Sí |
| Calibrador (nuevo) | **No** | Sí |

**Acciones dentro de Auditoría:**

| Acción | Administrador / Coord. A | Coord. B | Calibrador |
|---|---|---|---|
| Generación de muestreo (configurar, generar, asignar) | Sí | Sí | Botón deshabilitado |
| Muestreo diario | Todos los folios | Todos los folios | Solo los asignados |
| Auditar expediente | Sí | Sí | Sí (sus folios) |
| Reabrir | Sí | No | No |
| Reporte de auditorías | Sí | Sí | No |

- Los Ids de los perfiles nuevos los necesita el front, así que deben ser iguales en desa y producción (DEC-A08). `PerfilUsuarioId` es IDENTITY y hay descripciones repetidas (§9.6), así que los perfiles se identifican por Id, no por nombre. **29 Coordinador A, 30 Coordinador B, 31 Calibrador** con `SET IDENTITY_INSERT` (VoBo 2026-12-11); libres en desa y producción (§9.6). En el catálogo se llaman `COORDINADOR A`, `COORDINADOR B` y `CALIBRADOR` (VoBo de Soluciones, 2026-12-11; script 04).
- Los Ids de los perfiles **existentes** no coinciden entre desa y producción (§9.6). Por eso las reglas de visibilidad solo usan Ids iguales en los dos: *Auditoría* para 1, 29, 30 y 31; *Consulta general* oculta solo para 31; *Reporte de auditorías* para 1, 29 y 30. Ninguna regla nombra al 24 ni al 25. Decidido en la A.1: salen de `Calibrador.Fn_PermisosAuditoria` (§10.0); cambiar quién ve qué es solo de BD.
- Asignación de usuarios (P-32b): por script, al final, en la liberación. Se piden las nóminas a Operaciones y se arma el script en la tarea 3.3. En desa se prueba con usuarios de prueba.

---

## 6. Generación de la muestra (A.4.3): propuesta para VoBo

Entrada: `@Desde`, `@Hasta` (los elige el coordinador; el SP no deduce días festivos ni "el día anterior", AJ-12) y la configuración vigente (§10.A): A aceptados, R rechazados y orígenes. Si no hay personalizada de hoy, la predeterminada (`IdConfiguracionMuestra` NULL en la muestra).

### 6.1 Pseudocódigo
```
1. UNIVERSO = Fn_UniversoMuestra(@Desde, @Hasta, orígenes)                         (§4.1 puntos 1 a 4, §4.2)
   Cada folio trae: día = fecha firma, ResultadoIA, zona (§4.4: Norte | Sur | Sin zona) y las pantallas rechazadas

2. EXCLUSIONES (nunca se rompen; las aplica Fn_UniversoMuestra, igual que en los indicadores): quitar de UNIVERSO los folios
     a) cuyo AP (UsuarioCreacion) tiene marca vigente en tbl_Investigacion_PromotorRiesgo (FechaVigencia >= hoy)
     b) con rechazo PROCESAR de AUD_PROCESAR_RECHAZOS_EXCLUIDOS (§4.1)
     c) que ya están en tbl_MuestraFolio
   → CANDIDATOS. Lo "disponible" del mensaje final se cuenta aquí.

3. CUPOS POR DÍA. d = número de días del rango (todos los días del calendario, aunque algún día no tenga folios)
     aceptados:  cupoA[i] = A div d, y +1 a los primeros (A mod d) días
     rechazados: cupoR[i] = R div d, y +1 a los siguientes (R mod d) días, dando la vuelta al final
   Cada día recibe una parte igual y el sobrante se reparte de uno en uno. El de los rechazados empieza donde terminó el de los
   aceptados, así los totales de los días no se separan más de 1:
     3 días, 40/40: aceptados 14/13/13, rechazados 13/14/13 (27/27/26, tabla de la HU)    4 días, 40/40: 10 y 10 por día
     3 días, 41/40: aceptados 14/14/13, rechazados 13/13/14 (27 por día)                  4 días, 50/30: 13/13/12/12 y 7/7/8/8 (20 por día)
   Un día sin folios no pierde su cupo: lo cubren los otros días (4b y 5c).

4. RECHAZADOS (R folios)
   a) Un rechazado por tipo de documento: TIPOS = pantallas rechazadas entre los CANDIDATOS rechazados.
      Ordenar los tipos del que tiene menos folios al que tiene más. Para cada tipo aún sin cubrir, mientras no se llegue a R:
        elegir al azar un folio candidato rechazado que tenga ese tipo;
        marcar como cubiertos todos los tipos rechazados de ese folio; IdPantallaRechazo = el tipo por el que se eligió;
        cupoR[día del folio] -= 1   (puede quedar negativo)
   b) Completar hasta R: repetir, mientras falten folios y haya candidatos rechazados sin elegir:
        tomar el día con mayor cupoR pendiente (empate: el más antiguo; sin cupo pendiente con candidatos, el día con más
        candidatos sin elegir = "otro día del rango") y elegir al azar uno de sus folios; cupoR[día] -= 1.

5. ACEPTADOS (A folios)
   a) Por cada día i: dentro de cupoA[i], con disponibles N (Norte), S (Sur) y Z (Sin zona) de ese día:
        z = redondeo(cupoA[i] × Z ÷ (N + S + Z))                      folios sin zona, proporcional (DEC-A18)
        resto = cupoA[i] − z; Norte = resto div 2; Sur = resto div 2; si resto es impar, el sobrante va a la zona
        con más disponibles ese día (empate: Norte)
        elegir al azar en cada grupo hasta su cupo (o hasta los que haya)
   b) Si en un día faltan folios: completar con folios aceptados de ese mismo día, primero de la otra zona (Norte o Sur)
      y después de Sin zona.
   c) Si aún faltan folios en total: tomar de otros días, siempre del día con más aceptados sin elegir, preferido el
      grupo (Norte o Sur) que lleve menos folios elegidos en toda la muestra.

6. GUARDAR (todo o nada, bajo sp_getapplock): tbl_Muestra (lo solicitado A y R), un renglón de tbl_MuestraFolio por folio
   con su foto (Pendiente, sin asignar) y un renglón GENERAR en la bitácora por folio.
   Mensaje: completa → "Muestra generada con 80 folios (40 aceptados y 40 rechazados)."; incompleta → "Muestra generada con
   72 de 80 folios: en el periodo solo había 35 aceptados y 37 rechazados disponibles." (disponibles = CANDIDATOS del paso 2)
```

### 6.2 Orden de prioridad cuando no alcanzan los folios (DEC-A14)
1. Las exclusiones nunca se rompen. 2. Uno por tipo de documento rechazado (paso 4a). 3. Cuota por día. 4. Balance Norte/Sur con la otra zona del mismo día (5b). 5. Otro día del rango (4b, 5c). 6. Si en todo el rango no alcanza, la muestra sale con menos folios y se avisa.

### 6.3 Ejemplos
1. **Fin de semana, 40/40, abundancia.** Viernes a domingo: aceptados 14, 13 y 13; rechazados 13, 14 y 13; totales 27, 27 y 26.
2. **Un día entre semana, 40/40, con 480 aceptados y 33 rechazados disponibles.** Salen 40 aceptados y los 33 rechazados: *Muestra generada con 73 de 80 folios: en el periodo solo había 33 rechazados disponibles.* (el mensaje nombra solo lo que no alcanzó)
3. **Zona.** Un día con cupo de 14 aceptados y disponibles 200 Norte, 190 Sur y 20 Sin zona: z = redondeo(14 × 20 ÷ 410) = redondeo(0,68) = 1; resto 13 (impar): Norte 7 y Sur 6 (Norte tiene más disponibles). Con 40 aceptados en un día y 10 % sin zona: 4 sin zona, 18 Norte y 18 Sur.
4. **Un rechazado por tipo.** Cupo de 13 rechazados en un día; hay rechazados de 6 tipos con 7, 1, 2, 3, 5 y 20 folios (pantallas 4, 7, 16, 17, 18, 19). Se eligen primero los de los tipos más raros: 7, 16, 17, 18, 4 y 19 (un folio de cada uno; si un folio trae dos tipos, cubre ambos y se pasa al siguiente). Esos folios cuentan en el cupo del día, y los que falten hasta 13 se eligen al azar. Con R = 4 y 6 tipos, solo se cubren los 4 más raros.
5. **Falta una zona.** Cupo de 14 aceptados, 3 Sur disponibles y 400 Norte: Sur aporta 3, Norte lo que le toca (7) y los 4 que faltan salen de la otra zona del mismo día.
6. **Falta un día.** Rango de 3 días con 30, 0 y 25 aceptados disponibles y cupos 14/13/13: el día 1 aporta 14 y el día 3 aporta 13; el día 2 no tiene folios, así que faltan 13. Se toman del día que tenga más aceptados sin elegir (16 y 12 sobran al inicio), pasando de uno a otro: 9 más del día 1 y 4 más del día 3. La muestra queda con 23, 0 y 17 aceptados (40 en total).

---

## 7. Inventario de objetos (nombres en `Calibrador`)

Se toma el DT, cambiando `Aud.` por `Calibrador.` y aplicando las bajas de §2.

| Tipo | Objetos | Contrato | Lógica real |
|---|---|---|---|
| Catálogos | `tbl_CatEstatusAuditoria`, `tbl_CatTipoHallazgo`, `tbl_CatObservacionMarcaje`, `tbl_CatDocumentoExpediente` (reducido, AJ-14) | 1 | 1 |
| Tablas | `tbl_ConfiguracionMuestra`, `tbl_Muestra`, `tbl_MuestraFolio`, `tbl_EvaluacionDocumento`, `tbl_MarcajeFolio`, `tbl_BitacoraEstatusFolio` | 1 | 1 |
| Datos | Parámetros `AUD_*`, 3 perfiles, submenú Auditoría, menú–perfil | 1 | 1 |
| SPs muestreo | `Sps_IndicadoresMuestra`, `Sps_ConfiguracionVigente`, `Spi_ConfiguracionMuestra`, `Sps_HistorialConfiguraciones`, `Spp_GenerarMuestra`, `Sps_CalibradoresDisponibles`, `Spp_AsignarFolios` | A.1 | A.4 |
| SP bandeja | `Sps_MuestreoDiario` (tabla Folios y bandeja) | A.1 | A.4 |
| SPs expediente | `Sps_ExpedienteAuditoria`, `Spi_EvaluacionDocumento`, `Sps_DatosCapturadosDocumento` (nuevo: capturados vs. extraídos, endpoint 13 del DT) | B.1 | B.4 |
| SPs geolocalización y cierre | `Sps_GeolocalizacionFolio`, `Spi_MarcajeGeolocalizacion`, `Spu_FinalizarAuditoria`, `Spu_ReabrirFolio` | C.1 | C.4 |
| Funciones de geolocalización | `Fn_CoordenadasFolio`, `Fn_DomicilioAP` | — | C.4, C.7 |
| Domicilio del AP | `tbl_DomicilioAP`, `tbl_BitacoraDomicilioAP`, `Sps_DireccionAP` (interno), `Spp_PrepararDomicilioAP`, `Spi_DomicilioAP` (§4.9) | C.7 | C.7 |
| SP reporte | `Sps_ReporteAuditorias` | D.1 | D.4 |
| SP modificado | `Calibrador.Sps_ReporteDetallado` (§4.7) | sin cambio | D.4 |

Los contratos (parámetros y result sets) se fijan en el SPEC **en la subtarea .1 de cada flujo**, partiendo del DT, y se congelan al cerrar su esqueleto (PLAN, regla 4).

---

## 8. Código existente (tarea 0.4, leído el 2026-12-10)

### 8.1 Cómo recibe el front el perfil
- `LoginService.getUser()` → `GET application/obtener-info-usuario/{usuarioRed}` → `bo.Sps_ObtenerInfoUsuario` → `InfoUserInterface` (`perfilUsuarioId`, `perfilDesc`, `nomina`). Queda en `UserService.user`.
- Se guarda en `sessionStorage` (`userData`; el menú en `userMenu`): **al cambiar el perfil de un usuario hay que cerrar sesión** (importa al probar).
- Quien no está en `dbo.tbl_Usuarios` entra como perfil 21 (FAP). El script de la tarea 3.3 puede necesitar altas, no solo `UPDATE` de perfil.
- `calibrador-layout.component.ts` ya llama `getUser()` y `getMenu(perfilUsuarioId)`: ahí está el perfil sin código nuevo.

### 8.2 Varios result sets en el API
Sí. `ExecuteStoredProcedureAsync<T>` + `TranslateMapper` lee **un result set por propiedad de `T`, en orden de declaración** (`List<>` = todas las filas; objeto = la primera). Cuidados:
- Más result sets que propiedades: excepción. Menos: las propiedades sobrantes quedan con su valor inicial.
- `DataMapper` empareja columna = nombre de propiedad y **se traga los errores**: un nombre mal escrito llega vacío sin avisar.
- No sirve para `List<string>` o `List<int>`: cada fila va a una clase.
- Un SP de otra base (`ICAP_Documental.dbo...`) se llama con nombre de tres partes por la misma conexión.

### 8.3 Cómo se arma la pestaña en `calibrador`
- Nivel 1 (pestañas): filas de `bo.tbl_Submenu` que pinta `invercap-custom-tabs`; cada `UrlSubmenu` necesita una ruta hija con el mismo `path` en `calibrador.routes.ts`.
- Nivel 2 (botones): constante `PESTANIAS` del contenedor (`reporte-detallado-contenedor`). *Reporte de auditorías* va ahí; Auditoría usa el mismo patrón.
- `bo.Sps_ObtenerMenu` no filtra submenús por perfil, así que para §5 el front debe:
  1. En el layout, quitar de `subMenus` lo que el perfil no ve. El componente de pestañas navega solo a la primera visible si la URL actual no está en la lista, así que el redirect por defecto a `reporte-detallado` no estorba al Calibrador. Ojo: `activeTab` del layout debe caer en la primera visible, si no, ninguna queda resaltada (visto en código, falta probar).
  2. En el contenedor de Reporte Detallado, mostrar *Reporte de auditorías* solo a los perfiles 1, 29 y 30 (§5). Escribir la URL a mano la seguiría abriendo (riesgo de P-19, se decide en la tarea D.3).

### 8.4 Otros hallazgos
- La nómina del AP es `UsuarioCreacion` del trámite (así la usa el SP 02). Cierra la segunda parte de P-12 del DT.
- `ReporteDetallado/StoredProcedures/bo.Sps_ObtenerMenu.sql` ya no mapea el perfil 26 al 19 (está comentado), a diferencia de lo que dice el DT.

---

## 9. Modelo de datos (tarea 1.1) — VoBo 2026-12-11

Base: DT "Tablas". Regla: **se guarda la foto de lo que viene de fuera** al generar la muestra; **no se guarda lo que se puede calcular** de nuestras propias tablas.

### 9.1 Diagrama

```
tbl_ConfiguracionMuestra 1──0..n tbl_Muestra 1──n tbl_MuestraFolio ──(sin FK)── dbo.tbl_Solicitud_RegistroTraspaso
        └─ IdConfiguracionOrigen (reutilizada)            │
                                                          ├─n tbl_EvaluacionDocumento ──0..1 tbl_MarcajeFolio
                                                          ├─n tbl_MarcajeFolio (geolocalización: sin evaluación)
                                                          └─n tbl_BitacoraEstatusFolio
```

Todas en `Calibrador`. `NN` = NOT NULL. Nóminas `INT`. Fechas de registro `DATETIME NN DEFAULT GETDATE()`.

### 9.2 Catálogos (Ids fijos, sin IDENTITY)

| Tabla | Columnas | Filas |
|---|---|---|
| `tbl_CatEstatusAuditoria` | `IdEstatusAuditoria TINYINT` PK, `EstatusAuditoria VARCHAR(30) NN` | 1 Pendiente, 2 En revisión, 3 Finalizado |
| `tbl_CatTipoHallazgo` | `IdTipoHallazgo SMALLINT` PK, `TipoHallazgo VARCHAR(100) NN` único, `Orden SMALLINT NN`, `Activo BIT NN DEFAULT 1` | 20 (DT Datos 5.1) |
| `tbl_CatObservacionMarcaje` | `IdObservacionMarcaje TINYINT` PK, `ObservacionMarcaje VARCHAR(100) NN` único, `Orden TINYINT NN`, `Activo BIT NN DEFAULT 1` | 6 (DT Datos 5.2) |
| `tbl_CatDocumentoExpediente` | `IdDocumentoExpediente TINYINT` PK, `NombreCorto VARCHAR(30) NN`, `Documento VARCHAR(60) NN`, `IdPantalla INT NN`, `ClaveDocumento VARCHAR(30) NN`, `Consecutivo TINYINT NULL`, `PlantillaVisor VARCHAR(20) NN`, `DocumentosApoyo VARCHAR(10) NULL`, `Orden TINYINT NN` | 14, en §10.B |

Las filas, las claves y la plantilla de cada documento están en §10.B. `PlantillaVisor` tiene un `CHECK` con los 5 valores del visor (DATOS, FOTOGRAFIA, VIDEO, PDF, IMAGEN), porque el front elige la plantilla por ese texto. Script: `01_Calibrador_Catalogos_Auditoria.sql` (tareas 1.2 y B.1).

### 9.3 Tablas de negocio

**`tbl_ConfiguracionMuestra`**

| Columna | Tipo | Nota |
|---|---|---|
| `IdConfiguracionMuestra` | `INT IDENTITY` PK | |
| `IdConfiguracionOrigen` | `INT NULL` FK a sí misma | No nulo = nació de *Reutilizar* |
| `IncluyeAPK`, `IncluyeUEAP` | `BIT NN` | `CHECK` al menos uno |
| `FoliosAceptados`, `FoliosRechazados` | `INT NN` | `CHECK` ambos >= 0 y suma > 0 |
| `PeriodoDesde`, `PeriodoHasta` | `DATE NN` | `CHECK` hasta >= desde |
| `NominaRegistro`, `FechaRegistro` | `INT NN`, `DATETIME NN` | |

Calculado: **En curso** = el último registro, solo si es de hoy; los demás, *Histórico*. El contador del botón Historial = filas sin `IdConfiguracionOrigen`.

**`tbl_Muestra`**

| Columna | Tipo | Nota |
|---|---|---|
| `IdMuestra` | `INT IDENTITY` PK | |
| `IdConfiguracionMuestra` | `INT NULL` FK | NULL = predeterminada |
| `PeriodoDesde`, `PeriodoHasta` | `DATE NN` | Días usados; no se traslapan (lo cuida el SP con `sp_getapplock`) |
| `IncluyeAPK`, `IncluyeUEAP` | `BIT NN` | Lo que se aplicó |
| `AceptadosSolicitados`, `RechazadosSolicitados` | `INT NN` | Lo que se pidió; lo logrado se cuenta en los folios |
| `NominaGenera`, `FechaGeneracion` | `INT NN`, `DATETIME NN` | |

**`tbl_MuestraFolio`**

| Columna | Tipo | Nota |
|---|---|---|
| `IdMuestraFolio` | `INT IDENTITY` PK | |
| `IdMuestra` | `INT NN` FK | |
| `RegistroTraspasoId` | `INT NN` | Único: un folio entra a una sola muestra. Sin FK a `dbo` |
| `FolioSolicitud` | `VARCHAR(11) NN` | Foto |
| `FechaFirmaSolicitud` | `DATETIME NN` | Foto; su fecha es el "día" del folio |
| `NominaAP` | `INT NN` | Foto (`UsuarioCreacion`, NN en el origen) |
| `IdOrigenTramite` | `TINYINT NN` | Ya normalizado: 1 APK (incluye NULL), 2 UEAP. `CHECK IN (1,2)` |
| `ResultadoIA` | `TINYINT NN` | 1 Aceptado, 2 Rechazado. `CHECK IN (1,2)` |
| `IdPantallaRechazo` | `INT NULL` | Tipo de documento por el que se cubrió "uno por tipo" |
| `CveSucursal`, `CveZona` | `VARCHAR(10) NULL` | Foto. `CveZona` NULL = sin zona (DEC-A18) |
| `IdEstatusAuditoria` | `TINYINT NN DEFAULT 1` FK | |
| `NominaAsignado` | `INT NULL` | |
| `RespuestaRiesgoGeo` | `BIT NULL` | NULL sin responder, 0 No, 1 Sí |

Índices: único (`RegistroTraspasoId`); (`IdMuestra`); (`NominaAsignado`, `IdEstatusAuditoria`).

**`tbl_EvaluacionDocumento`**

| Columna | Tipo | Nota |
|---|---|---|
| `IdEvaluacionDocumento` | `INT IDENTITY` PK | |
| `IdMuestraFolio` | `INT NN` FK | |
| `IdDocumentoExpediente` | `TINYINT NN` FK `tbl_CatDocumentoExpediente` | |
| `ResultadoRevision` | `BIT NN` | 1 Correcto, 0 Incorrecto |
| `IdTipoHallazgo` | `SMALLINT NULL` FK | |
| `ComentarioHallazgo` | `VARCHAR(500) NULL` | |
| `MarcaRiesgo` | `BIT NN DEFAULT 0` | |
| `Vigente` | `BIT NN DEFAULT 1` | Al reevaluar, la anterior queda en 0 (historial) |
| `NominaEvalua`, `FechaEvaluacion` | `INT NN`, `DATETIME NN` | |

`CHECK` (DEC-A04): Correcto sin hallazgo ni marca; Incorrecto con hallazgo o marca. Índice único filtrado (`IdMuestraFolio`, `IdDocumentoExpediente`) `WHERE Vigente = 1`.
Calculado: estatus del documento = sin fila vigente *Pendiente*, Correcto *Evaluado*, Incorrecto *Registrado*.

**`tbl_MarcajeFolio`**

| Columna | Tipo | Nota |
|---|---|---|
| `IdMarcajeFolio` | `INT IDENTITY` PK | |
| `IdMuestraFolio` | `INT NN` FK | |
| `IdEvaluacionDocumento` | `INT NULL` FK | Marca de revisión documental |
| `IdDocumentoEvidencia` | `TINYINT NULL` FK `tbl_CatDocumentoExpediente` | Marca de geolocalización |
| `IdObservacionMarcaje` | `TINYINT NN` FK | |
| `Vigente` | `BIT NN DEFAULT 1` | |
| `NominaRegistra`, `FechaRegistro` | `INT NN`, `DATETIME NN` | |

`CHECK`: exactamente una de `IdEvaluacionDocumento` / `IdDocumentoEvidencia`. Índices: (`IdMuestraFolio`, `Vigente`); único filtrado (`IdMuestraFolio`) `WHERE Vigente = 1 AND IdEvaluacionDocumento IS NULL` (una marca geo vigente por folio).

**`tbl_BitacoraEstatusFolio`** (solo inserción)

| Columna | Tipo | Nota |
|---|---|---|
| `IdBitacoraEstatusFolio` | `INT IDENTITY` PK | |
| `IdMuestraFolio` | `INT NN` FK, índice | |
| `Accion` | `VARCHAR(20) NN` | GENERAR, ASIGNAR, EVALUAR, FINALIZAR, REABRIR |
| `IdEstatusAnterior` | `TINYINT NULL` FK | |
| `IdEstatusNuevo` | `TINYINT NN` FK | |
| `NominaAsignadoNuevo` | `INT NULL` | Solo ASIGNAR |
| `Nomina`, `Fecha` | `INT NN`, `DATETIME NN` | |

Agregados en la tarea 1.3 (script `03_Calibrador_Tablas_Auditoria.sql`): `tbl_Muestra` lleva los mismos `CHECK` de origen y periodo que la configuración; `Accion` de la bitácora solo acepta las 5 acciones. Los índices únicos filtrados exigen `QUOTED_IDENTIFIER` y `ANSI_NULLS` ON en quien escribe (los SPs del pedido se crean así).

### 9.4 Parámetros (tarea 1.2)
`AUD_MUESTRA_ACEPTADOS_DEFAULT` = 40, `AUD_MUESTRA_RECHAZADOS_DEFAULT` = 40, `AUD_DISTRIBUCION_FIN_SEMANA` = `14,13;13,14;13,13` (**sin uso**: el reparto de §6 paso 3 da la misma tabla; se deja en el script 02 por decisión del dev, 2026-12-17), `AUD_PROCESAR_RECHAZOS_EXCLUIDOS` = `026,027,494`. La tarea C.4 agrega `AUD_GEO_TOLERANCIA_METROS` = 200, provisional (P-10).

### 9.5 Cambios respecto al DT
| Se quita | Por qué |
|---|---|
| `tbl_CatEstatusDocumento` e `IdEstatusDocumento` | Sale de `ResultadoRevision` |
| `EnCurso`, `FechaVigencia`, `EsReutilizada`, parámetro `AUD_DIAS_CONFIG_PERSONALIZADA` | Se calculan; la HU fija 1 día |
| `AceptadosSeleccionados`, `RechazadosSeleccionados`, `DiaMuestra` | Se calculan de los folios |
| `Region` | La zona sale del catálogo (AJ-13) |
| `NumeroRevision` (en 4 tablas) | El historial se lee con `Vigente`, fechas y bitácora |
| `FechaAsignacion`, `FechaFinalizacion`, `NominaFinaliza` | Están en la bitácora |
| `IdOrigenMarcaje`, `NominaAP` del marcaje | Se deducen; la consulta por AP era para los 60 días (DEC-A05) |
| FK de `RegistroTraspasoId` a `dbo` | No crear dependencias sobre la tabla central en producción |
| Índice por fecha firma | Volumen chico (≈80 folios por muestra) |
| `IdDocumentoExpediente`, `TipoTramiteId` | `TipoTramiteId` no hace falta: los documentos salen de las pantallas IA del folio (AJ-14). `IdDocumentoExpediente` regresó en la B.1 |
| Parámetros `AUD_ORIGEN_*`, `AUD_ZONAS_NORTE`, `AUD_PERFIL_*`, `AUD_SIN_HALLAZGOS_LEYENDA` | Valores fijos (DEC-A06, DEC-A08) o ya sin uso |

### 9.6 Antes del SQL (el dev lo corre en desa y producción; solo lectura; no hay ambiente de QA)
```sql
SELECT OBJECT_NAME(object_id) AS Tabla, name, TYPE_NAME(user_type_id) AS Tipo, max_length, is_nullable, is_identity
FROM sys.columns
WHERE (object_id = OBJECT_ID('dbo.tbl_Solicitud_RegistroTraspaso')
       AND name IN ('RegistroTraspasoId','FolioSolicitud','UsuarioCreacion','SucursalPromotor','IdOrigenTramite'))
   OR object_id = OBJECT_ID('dbo.tbl_catalogo_PerfilesUsuario');

SELECT * FROM dbo.tbl_catalogo_PerfilesUsuario ORDER BY PerfilUsuarioId;
```

**Resultado (2026-12-11, desa y producción):**
- Los tipos son iguales en los dos ambientes y coinciden con §9.3: `RegistroTraspasoId INT IDENTITY`, `FolioSolicitud VARCHAR(11) NN`, `SucursalPromotor VARCHAR(10) NN`, `UsuarioCreacion INT NN` (por eso `NominaAP` queda NN), `IdOrigenTramite INT NULL`.
- `PerfilUsuarioId INT IDENTITY`, `Descripcion VARCHAR(50) NN`. Hay descripciones repetidas en ambos (19 y 21 FAP; 20 y 22 GERENTE DE SERVICIOS), así que buscar perfiles por nombre no es confiable.
- **Los Ids de los perfiles existentes no coinciden entre ambientes** desde el 24 (del 1 al 23 son iguales):

| Id | Desa | Producción |
|---|---|---|
| 24 | — | OPERACIONES SUPERVISOR |
| 25 | OPERACIONES SUPERVISOR | COORDINADOR DE MESA VALIDACION DOCUMENTAL |
| 26 | — | MERCADOTECNIA |
| 28 | MERCADOTECNIA | — |

- 29, 30 y 31 están libres en los dos (desa llega a 28; producción, a 26). No se reusan huecos: un usuario o menú puede seguir apuntando a un perfil borrado.
- El script 05 de HU-01 dio el menú Calibrador al perfil **25 por Id**: en producción ese Id es COORDINADOR DE MESA VALIDACION DOCUMENTAL, no OPERACIONES SUPERVISOR (P-35).

**Verificado por el dev en desa y producción (2026-12-11): 29, 30 y 31 libres.** Consulta de referencia:
```sql
SELECT IDENT_CURRENT('dbo.tbl_catalogo_PerfilesUsuario') AS IdentidadActual, MAX(PerfilUsuarioId) AS MaxId
FROM dbo.tbl_catalogo_PerfilesUsuario;

-- Filas que apuntan a 29-31 o a un perfil que ya no existe
SELECT 'tbl_Usuarios' AS Tabla, PerfilUsuarioId, COUNT(*) AS Filas
FROM dbo.tbl_Usuarios
WHERE PerfilUsuarioId BETWEEN 29 AND 31
   OR PerfilUsuarioId NOT IN (SELECT PerfilUsuarioId FROM dbo.tbl_catalogo_PerfilesUsuario)
GROUP BY PerfilUsuarioId
UNION ALL
SELECT 'tbl_MenuPerfilesUsuario', PerfilUsuarioId, COUNT(*)
FROM bo.tbl_MenuPerfilesUsuario
WHERE PerfilUsuarioId BETWEEN 29 AND 31
   OR PerfilUsuarioId NOT IN (SELECT PerfilUsuarioId FROM dbo.tbl_catalogo_PerfilesUsuario)
GROUP BY PerfilUsuarioId;
```
---

## 10. Contratos de los SPs

Se fija en la subtarea .1 de cada flujo y se congela al cerrar su esqueleto (.3). Después, solo cambia el interior de los SPs (.4).

### 10.0 Reglas comunes

- **Parámetros:** prefijo `@p_`. Todos reciben `@p_Nomina INT` (la manda el API; de ella sale el perfil). Fechas `VARCHAR(10)` `'yyyymmdd'`; vacío = `NULL`. Paginado `@p_Pagina` (1) y `@p_TamanioPagina` (10), como HU-02.
- **RS1 siempre** `EjecucionCorrecta BIT`, `Mensaje VARCHAR(500)`. Error de negocio: `0` y en `Mensaje` el texto para el usuario, que el front muestra tal cual. Error técnico: `0` y `'[Calibrador].[Sp] ERROR: …'`. Con error se devuelven igual todos los result sets, vacíos, para no romper el `TranslateMapper` (§8.2).
- **Front sin cálculos:** fechas ya en `dd/mm/yyyy`, textos, estatus y banderas `Puede…`/`Ver…` los entrega el SP. El front no decide nada por perfil ni por estatus: obedece banderas. Los combos de catálogos con Id fijo (estatus 1 a 3) pueden ir como constante en el front (DEC-A08).
- **Permisos (decisión A.1, reemplaza AJ-09):** la matriz de §5 vive en un solo lugar, `Calibrador.Fn_PermisosAuditoria`. Los SPs la usan para dar banderas al front, filtrar datos (el Calibrador solo ve lo suyo) y rechazar escrituras sin permiso. Cambiar quién ve qué = `ALTER` de la función, sin tocar API ni front.
- **Esqueleto (A.1):** los SPs de lectura arman filas de ejemplo fijas en una variable de tabla y aplican sobre ellas, de verdad, filtros, orden y paginado. Los de escritura validan de verdad y **no escriben**; su mensaje de éxito termina en `[EJEMPLO]`. Permisos y validaciones de entrada son reales desde el esqueleto. Las validaciones que dependen de datos (que exista la muestra o la configuración, días ya muestreados, disponibles, pendientes) se hacen contra los mismos datos de ejemplo, que cuadran entre SPs (muestra 1, días de hace 3 a 5, configuraciones 1 a 12, nóminas ficticias 999991 a 999994). En la A.4 cambian los datos de ejemplo por los reales y se quita `[EJEMPLO]`; las pruebas de la A.1 están en `Pruebas/FlujoA/A1_Pruebas_SPs_Muestreo.sql`.
- **Mensajes:** los textos de esta sección son los finales.

### 10.A Flujo A: Muestreo (HU-04 y bandeja de HU-05)

**Congelado el 2026-12-14.** Desde aquí solo cambia el interior de los SPs (A.4).

**Qué SP usa cada momento de la pantalla** (el front vuelve a consultar después de guardar, regla 3 del contrato completo):

| Momento | SP |
|---|---|
| Entrar a Calibrador (pestañas) y a Auditoría (botones) | `Sps_PermisosAuditoria` |
| Abrir Generación de muestreo | `Sps_ConfiguracionVigente`; `Sps_IndicadoresMuestra` sin fechas (calendario); `Sps_MuestreoDiario` vista 1 |
| Elegir las dos fechas | `Sps_IndicadoresMuestra` |
| Modal Editar: abrir y cambiar orígenes (máximos) | `Sps_IndicadoresMuestra` con los orígenes del modal |
| Modal Editar: Actualizar muestra | `Spi_ConfiguracionMuestra` → `Sps_ConfiguracionVigente` |
| Modal Historial; Reutilizar parámetros | `Sps_HistorialConfiguraciones`; `Spi_ConfiguracionMuestra` con `@p_IdConfiguracionReutilizar` → los dos de nuevo |
| Generar Muestra (el front pide confirmación antes; no está en la HU, lo aprobó el dev 2026-12-14) | `Spp_GenerarMuestra` → `Sps_MuestreoDiario` vista 1 y `Sps_IndicadoresMuestra` |
| Modal Auto-asignar: abrir; Repartir automáticamente | `Sps_CalibradoresDisponibles`; `Spp_AsignarFolios` → `Sps_MuestreoDiario` vista 1 |
| Ver Reporte de Auditorías | Abre el reporte sin filtros (§10.D, decisión 1); `PuedeVerReporte` habilita el botón |
| Muestreo diario: entrar, Consultar histórico, Limpiar | `Sps_MuestreoDiario` vista 2 |
| Reabrir | `Spu_ReabrirFolio` (contrato en la C.1; aquí solo la bandera `PuedeReabrir`) |

**Scripts:** 07 `Fn_PermisosAuditoria`, 08 `Sps_PermisosAuditoria`, 09 `Sps_IndicadoresMuestra`, 10 `Sps_ConfiguracionVigente`, 11 `Spi_ConfiguracionMuestra`, 12 `Sps_HistorialConfiguraciones`, 13 `Spp_GenerarMuestra`, 14 `Sps_CalibradoresDisponibles`, 15 `Spp_AsignarFolios`, 16 `Sps_MuestreoDiario`. Cada uno con su rollback (`DROP`).

#### `Calibrador.Fn_PermisosAuditoria(@p_Nomina INT)` — función en línea
Devuelve **siempre una fila**, aunque la nómina no exista. Real desde el esqueleto.

| Columna | Tipo | Regla (§5) |
|---|---|---|
| `PerfilUsuarioId` | `INT` | `dbo.tbl_Usuarios` por `Nomina` con `Activo = 1`; `NULL` si no existe |
| `VerConsultaGeneral` | `BIT` | Todos menos 31 |
| `VerAuditoria` | `BIT` | 1, 29, 30, 31 |
| `PuedeGenerarMuestreo` | `BIT` | 1, 29, 30 (configurar, generar y asignar). Con 0 el botón Generación de muestreo se ve deshabilitado (DEC-A12) |
| `VerTodosLosFolios` | `BIT` | 1, 29, 30. El 31 solo ve los asignados a su nómina |
| `PuedeAuditar` | `BIT` | 1, 29, 30, 31 |
| `PuedeReabrir` | `BIT` | 1, 29 |
| `VerReporteAuditorias` | `BIT` | 1, 29, 30 |

#### `Calibrador.Sps_PermisosAuditoria`
- **Parámetros:** `@p_Nomina`.
- **RS2 (una fila):** las columnas de la función.
- **Uso:** layout de `calibrador` (pestañas Consulta general y Auditoría, botón *Reporte de auditorías*) y botones de Auditoría.

#### `Calibrador.Sps_IndicadoresMuestra`
- **Parámetros:** `@p_Nomina`, `@p_FechaDesde`, `@p_FechaHasta` (ambas `NULL` = solo datos del calendario), `@p_IncluyeAPK BIT = 1`, `@p_IncluyeUEAP BIT = 1`.
- **Validaciones:** una fecha sin la otra → *Selecciona la fecha desde y la fecha hasta.* · fecha inválida → *La fecha no es válida.* · desde > hasta → *La fecha desde no puede ser mayor que la fecha hasta.* · fecha futura → *No se pueden consultar fechas futuras.* · ningún origen → *Selecciona al menos un origen.*
- **RS2 (una fila):**

| Columna | Tipo | Nota |
|---|---|---|
| `FoliosValidados`, `FoliosAceptados`, `FoliosRechazados` | `INT` | `NULL` sin fechas |
| `PeriodoDisponible` | `BIT` | 0 si el rango incluye días ya muestreados |
| `MensajePeriodo` | `VARCHAR(500)` | `NULL` o *El periodo incluye días que ya se muestrearon: 15/11/2026, 16/11/2026.* |
| `PuedeGenerar` | `BIT` | `PuedeGenerarMuestreo` y fechas completas y `PeriodoDisponible` y `FoliosValidados > 0` |
| `FechaMaxima` | `VARCHAR(10)` `yyyymmdd` | Último día seleccionable (hoy) |

- **RS3 (calendario):** `Fecha VARCHAR(10)` `yyyymmdd`, un renglón por día ya muestreado.
- **Lógica real (A.4):** §4.1 puntos 1 a 5 y §4.2 (con DEC-A17), sobre los orígenes recibidos, **con** las exclusiones del punto 5 (DEC-A20; el DT B1 las dejaba fuera): las cifras son lo que la generación puede elegir. Días usados: todos los días entre `PeriodoDesde` y `PeriodoHasta` de `tbl_Muestra`.
- **Ejemplo:** varios días, 130 validados (85 aceptados, 45 rechazados); un solo día, 72 (35 y 37); solo hoy, 0. Con un solo origen, APK 3/4 de las cifras y UEAP el resto, para ver cambiar los máximos del modal. Tres días usados (hace 3, 4 y 5 días) para probar el calendario y el aviso.

#### `Calibrador.Sps_ConfiguracionVigente`
- **Parámetros:** `@p_Nomina`.
- **RS2 (una fila):**

| Columna | Tipo | Nota |
|---|---|---|
| `IdConfiguracionMuestra` | `INT` | `NULL` = predeterminada |
| `IncluyeAPK`, `IncluyeUEAP` | `BIT` | Para precargar el modal Editar |
| `FoliosAceptados`, `FoliosRechazados`, `TotalFolios` | `INT` | |
| `UltimaEjecucion` | `VARCHAR(200)` | *Última ejecución: 08/11/2026 10:30 hrs por Martha Ruiz* o *Última ejecución: Configuración predeterminada* |
| `MuestraConfigurada` | `VARCHAR(100)` | *Muestra configurada 80 folios (40 . 40)*. La pantalla usa las cantidades, como pide el mockup |
| `TotalConfiguraciones` | `INT` | Número del botón Historial: sin reutilizadas ni predeterminada (HU-04) |
| `PuedeEditar` | `BIT` | `PuedeGenerarMuestreo` |

- **Lógica real (A.4):** vigente = la última configuración, solo si se registró hoy (la HU fija 1 día); si no, la predeterminada de los parámetros `AUD_MUESTRA_*_DEFAULT` con ambos orígenes.
- **Ejemplo:** una configuración personalizada de hoy. El front no distingue los casos: pinta los textos.

#### `Calibrador.Spi_ConfiguracionMuestra`
- **Parámetros:** `@p_Nomina`, `@p_FechaDesde`, `@p_FechaHasta` (el periodo de la pantalla, que se guarda como periodo auditado), `@p_IncluyeAPK BIT`, `@p_IncluyeUEAP BIT`, `@p_FoliosAceptados INT`, `@p_FoliosRechazados INT`, `@p_IdConfiguracionReutilizar INT = NULL` (con él, orígenes y cantidades salen de esa configuración y se ignoran los recibidos).
- **Validaciones, en orden:** sin permiso → *Tu perfil no permite configurar la muestra.* · sin fechas → *Selecciona el periodo antes de configurar la muestra.* · fechas (mismos mensajes de Indicadores) · reutilizar inexistente → *La configuración que quieres reutilizar no existe.* · sin origen → *Selecciona al menos un origen.* · negativos o suma 0 → *Captura al menos un folio aceptado o rechazado.* · excede lo disponible → *Hay 85 folios aceptados disponibles; no puedes pedir 90.* (igual para rechazados).
- **RS2 (una fila):** `IdConfiguracionMuestra INT` (`NULL` en el esqueleto).
- **Éxito:** *Configuración guardada.* o *Se reutilizó la configuración.*
- **Lógica real (A.4):** inserta en `tbl_ConfiguracionMuestra`; al reutilizar, con `IdConfiguracionOrigen`. Nunca edita ni borra registros anteriores.

#### `Calibrador.Sps_HistorialConfiguraciones`
- **Parámetros:** `@p_Nomina`, `@p_Pagina`, `@p_TamanioPagina`.
- **RS2 (una fila):** `TotalRegistros INT`.
- **RS3:** de la más reciente a la más antigua; incluye las reutilizadas (P-09).

| Columna | Tipo | Formato |
|---|---|---|
| `IdConfiguracionMuestra` | `INT` | |
| `FechaConfiguracion` | `VARCHAR(16)` | `dd/mm/yyyy hh:mm` |
| `PeriodoAuditado` | `VARCHAR(23)` | `dd/mm/yyyy - dd/mm/yyyy` |
| `Origen` | `VARCHAR(20)` | `APK`, `UEAP` o `APK, UEAP` |
| `Muestra` | `VARCHAR(50)` | `80 folios (40/40)` |
| `Usuario` | `VARCHAR(150)` | Nombre completo de quien configuró |
| `Estatus` | `VARCHAR(20)` | `En curso` (la vigente) o `Histórico` |
| `PuedeReutilizar` | `BIT` | `Histórico` y `PuedeGenerarMuestreo` |

- **Ejemplo:** 12 filas (una *En curso*, una reutilizada) para probar el paginado.

#### `Calibrador.Spp_GenerarMuestra`
- **Parámetros:** `@p_Nomina`, `@p_FechaDesde`, `@p_FechaHasta`.
- **Validaciones, en orden:** sin permiso → *Tu perfil no permite generar la muestra.* · fechas (mismos mensajes; aquí son obligatorias) · días usados → *El periodo incluye días que ya se muestrearon: 15/11/2026.* · otra generación en curso → *Otro usuario está generando una muestra. Intenta de nuevo en unos segundos.* · sin folios → *No hay folios disponibles en el periodo para generar la muestra.*
- **RS2 (una fila):** `IdMuestra INT` (`NULL` en el esqueleto).
- **Éxito:** *Muestra generada con 80 folios (40 aceptados y 40 rechazados).* Si no alcanzó: *Muestra generada con 72 de 80 folios: en el periodo solo había 35 aceptados y 37 rechazados disponibles.*
- **Lógica real (A.4):** §6, con la configuración vigente; bloqueo con `sp_getapplock`; inserta muestra, folios (*Pendiente*, sin asignar, con su foto) y un renglón `GENERAR` por folio en la bitácora; si algo falla no queda muestra parcial.

#### `Calibrador.Sps_CalibradoresDisponibles`
- **Parámetros:** `@p_Nomina`, `@p_IdMuestra INT`.
- **Validaciones:** sin permiso → *Tu perfil no permite asignar folios.* · muestra inexistente → *La muestra no existe.*
- **RS2 (una fila):** `FoliosPorAsignar INT` (folios *Pendiente* de la muestra; es el número del texto del modal).
- **RS3:** `Nomina INT`, `Nombre VARCHAR(150)`, `Perfil VARCHAR(50)` (siempre `Calibrador`; se conserva la columna por el contrato), `Disponible BIT` (siempre 1 por P-08; el front pinta verde o rojo). Orden por nombre.
- **Lógica real (A.4):** usuarios activos con perfil 31 (solo calibradores, P-42).
- **Ejemplo:** 4 personas ficticias (nóminas 999991 a 999994), 50 folios por asignar en la muestra 1.

#### `Calibrador.Spp_AsignarFolios`
- **Parámetros:** `@p_Nomina`, `@p_IdMuestra INT`, `@p_Nominas VARCHAR(2000)` (nóminas separadas por coma).
- **Validaciones, en orden:** sin permiso → *Tu perfil no permite asignar folios.* · muestra inexistente → *La muestra no existe.* · lista vacía → *Selecciona al menos un calibrador.* · un valor no numérico o una nómina que no es de un calibrador activo (perfil 31) → *La nómina 1234 no es de un calibrador.* · sin pendientes → *La muestra no tiene folios pendientes por asignar.*
- **Sin RS2.** Éxito: *Se repartieron 80 folios entre 3 calibradores.*
- **Lógica real (A.4):** los folios *Pendiente* de la muestra (asignados o no), en orden aleatorio, por turnos entre las nóminas, también en orden aleatorio; renglón `ASIGNAR` en la bitácora. No toca *En revisión* ni *Finalizado*.

#### `Calibrador.Sps_MuestreoDiario`
- **Parámetros:** `@p_Nomina`, `@p_Vista TINYINT` (1 = tabla Folios de Generación de muestreo; 2 = bandeja de Muestreo diario), `@p_IdMuestra INT = NULL` (vista 1; `NULL` = la última), `@p_Folio VARCHAR(11)`, `@p_FechaDesde`, `@p_FechaHasta` (sobre la fecha firma), `@p_NominaAP INT`, `@p_IdEstatusAuditoria TINYINT` (1 a 3), `@p_OrdenarPor VARCHAR(30) = 'FechaSolicitud'` (lista cerrada: `FechaSolicitud`, `Folio`, `NominaAP`, `ResultadoIA`, `Origen`, `Estatus`, `Asignacion`; otro valor = `FechaSolicitud`), `@p_Descendente BIT = 1`, `@p_Pagina`, `@p_TamanioPagina`.
- **Qué folios:** vista 1, todos los de la muestra; vista 2, los asignados de todas las muestras. Con `VerTodosLosFolios = 0` (Calibrador), en las dos vistas solo los asignados a su nómina. Desempate del orden: `IdMuestraFolio DESC`.
- **Validaciones:** sin `VerAuditoria` → *Tu perfil no tiene acceso a Auditoría.* · fechas (mismos mensajes; aquí sí se permiten fechas pasadas de cualquier día).
- **RS2 (una fila):**

| Columna | Tipo | Nota |
|---|---|---|
| `TotalRegistros` | `INT` | Para el paginado |
| `IdMuestra` | `INT` | Vista 1: la muestra mostrada (Auto-asignar y Ver reporte); `NULL` en vista 2 o sin muestras |
| `PuedeAutoAsignar` | `BIT` | Vista 1: `PuedeGenerarMuestreo` y la muestra tiene folios *Pendiente* |
| `PuedeVerReporte` | `BIT` | Vista 1: `VerReporteAuditorias` y hay muestra |

- **RS3:**

| Columna | Tipo | Nota |
|---|---|---|
| `IdMuestraFolio` | `INT` | |
| `FechaSolicitud` | `VARCHAR(10)` | `dd/mm/yyyy`, fecha firma |
| `FolioSolicitud` | `VARCHAR(11)` | |
| `NominaAP` | `INT` | |
| `ResultadoIA` | `VARCHAR(10)` | `Aceptado` o `Rechazado` |
| `Origen` | `VARCHAR(5)` | `APK` o `UEAP` |
| `IdEstatusAuditoria`, `Estatus` | `TINYINT`, `VARCHAR(30)` | Del catálogo |
| `Asignacion` | `VARCHAR(150)` | Nombre del responsable o `Sin asignar` |
| `PuedeAuditar` | `BIT` | `PuedeAuditar` del perfil (con *Finalizado* también: abre en solo lectura, HU-05 CA-04) |
| `PuedeReabrir` | `BIT` | *Finalizado* y `PuedeReabrir` del perfil |

- **Lógica real (A.4):** lee `tbl_MuestraFolio` (la foto) con estatus y nombre del asignado; no consulta tablas de `dbo` salvo `tbl_Usuarios` para nombres.
- **Ejemplo:** 80 folios de la muestra 1 (40 aceptados y 40 rechazados, para cuadrar con la generación de ejemplo) que cubren *Pendiente* sin asignar, *Pendiente* asignado, *En revisión* y *Finalizado*; APK y UEAP. Los asignados se turnan entre la nómina que consulta y tres ficticias, así que con perfil Calibrador salen solo los suyos.

**Cambios respecto al DT en este flujo:**

| DT | Contrato | Por qué |
|---|---|---|
| `Sps_ValidaPermisoAuditoria` (quitado en AJ-09) | `Fn_PermisosAuditoria` + `Sps_PermisosAuditoria` | Cambiar permisos solo en BD |
| Fechas `DATE`, `@p_Offset`/`@p_Limit` | `VARCHAR(10)` `yyyymmdd`, `@p_Pagina`/`@p_TamanioPagina` | Patrón de HU-02 (DEC-A02, AJ-03) |
| Indicadores: solo conteos y días usados | Más `PeriodoDisponible`, `MensajePeriodo`, `PuedeGenerar`, `FechaMaxima` | El front no calcula el estado del botón ni la fecha máxima |
| Configuración vigente: `EsPredeterminada` | Textos `UltimaEjecucion` y `MuestraConfigurada` listos; `PuedeEditar` | Front sin cálculos |
| Historial: `TotalConfiguraciones`, `EsReutilizada` | `Muestra` y `PuedeReutilizar`; el contador va en la configuración vigente | Lo que pinta el modal |
| Generar: aceptados y rechazados por separado y RS3 por día | Solo `IdMuestra`; el resultado va en `Mensaje` | Ninguna pantalla muestra el detalle por día |
| Calibradores: `FoliosPendientes` | `FoliosPorAsignar` de la muestra (RS2) | Es el número del modal; la HU no pide pendientes por persona |
| Asignar: RS2 por folio | Sin RS2 | El front vuelve a consultar la tabla |
| Muestreo diario: `@p_SoloUltimaMuestra`, `IdMuestra` y `NominaAsignado` por fila | `@p_Vista`; `IdMuestra` y banderas en RS2; `PuedeAuditar` por fila | Una sola forma para las dos pantallas |

La zona no se muestra en ninguna pantalla de este flujo: solo la usa por dentro `Spp_GenerarMuestra` (A.4, DEC-A18). La columna Zona del reporte va en el contrato de la D.1.

**Endpoints (tarea A.2).** Todas las respuestas son `ResultadoEjecucion` con HTTP 200. Con `EjecucionCorrecta = false`, `FriendlyMessage` trae el `Mensaje` del SP tal cual; si es un error técnico (empieza con `[Calibrador]`), el API lo registra en el log y manda un mensaje genérico (`CalibradorAuditoriaRespuesta`). El API valida solo la forma: página ≥ 1, tamaño 10, 25, 50 o 100, folio de máximo 11 posiciones y lista de nóminas de máximo 2000 caracteres. Fechas en `yyyy-MM-dd` (query o body), al SP como `yyyymmdd`.

| Endpoint | SP | `Data` |
|---|---|---|
| `GET api/calibrador/permisos?nomina=` | `Sps_PermisosAuditoria` | RS2 |
| `GET api/calibrador/generacion-muestreo/indicadores` (`nomina`, `fechaDesde`, `fechaHasta`, `incluyeAPK`, `incluyeUEAP`) | `Sps_IndicadoresMuestra` | `{ indicadores, diasMuestreados: ['yyyymmdd'] }` |
| `GET …/configuracion-vigente?nomina=` | `Sps_ConfiguracionVigente` | RS2 |
| `POST …/configuracion` (con `idConfiguracionReutilizar` = reutilizar) | `Spi_ConfiguracionMuestra` | `{ idConfiguracionMuestra }` |
| `GET …/historial` (`nomina`, `pagina`, `tamanioPagina`) | `Sps_HistorialConfiguraciones` | `{ totalRegistros, registros }` |
| `POST …/generar` | `Spp_GenerarMuestra` | `{ idMuestra }` |
| `GET …/calibradores` (`nomina`, `idMuestra`) | `Sps_CalibradoresDisponibles` | `{ foliosPorAsignar, calibradores }` |
| `POST …/asignar` (`nominas: number[]`) | `Spp_AsignarFolios` | `null` |
| `POST api/calibrador/muestreo-diario/consulta` (`vista` 1 o 2 y filtros) | `Sps_MuestreoDiario` | `{ totalRegistros, idMuestra, puedeAutoAsignar, puedeVerReporte, registros }` |

Cambios respecto al DT: endpoint de permisos nuevo y en su propio controlador (lo usa el layout para las dos pestañas); guardar y reutilizar configuración en un solo endpoint; tabla Folios y bandeja en un solo endpoint con `vista`; asignar sin filas de respuesta.

### 10.B Flujo B: Revisión documental (HU-06)

**Con VoBo del dev (2026-12-14).** Se congela al cerrar la B.3. Basada en la HU-06 y en los mockups de `Docs/Mockups/flujo-B/`.

**Qué SP usa cada momento de la pantalla:**

| Momento | SP |
|---|---|
| Muestreo diario: bandeja, filtros, *Auditar* | `Sps_MuestreoDiario` vista 2 (§10.A, ya probado). *Auditar* navega con el `IdMuestraFolio` |
| Abrir el folio | `Sps_ExpedienteAuditoria` |
| Elegir un documento: imágenes, PDF o video | `Sps_ArchivoExpediente` → el API abre el archivo |
| Elegir un documento con plantilla DATOS | `Sps_DatosCapturadosDocumento` |
| Elegir el video: texto del script | `Sps_ArchivoExpediente` → el API llama a `dbo.Sps_Video_ObtieneScript` |
| Guardar evaluación | `Spi_EvaluacionDocumento` → `Sps_ExpedienteAuditoria` y el front pasa al siguiente documento |
| Volver a bandeja | Solo navega: cada evaluación ya quedó guardada |

#### Cambio de modelo: la llave deja de ser la pantalla IA
La HU y los mockups evalúan **por separado** documentos que comparten pantalla IA (confirmado por el dev, 2026-12-14): la pantalla 4 valida la constancia y, dentro de la misma validación, los datos de CURP; la 7 valida INE anverso (`081`), INE reverso (`082`) y los datos de la INE. Solo los datos de domicilio tienen pantalla propia (17). Con `IdPantalla` como llave (AJ-14) solo cabría una evaluación por pantalla. P-28 no cambia: si la pantalla tiene registro en `tbl_ValidacionIA`, el folio muestra **todos** sus documentos.

| Tabla | Hoy | Propuesta |
|---|---|---|
| `tbl_CatDocumentoExpediente` | PK `IdPantalla`, 11 filas | PK `IdDocumentoExpediente TINYINT` (Id fijo), `IdPantalla INT NN` sin ser única, `Documento` (título del visor), `NombreCorto VARCHAR(30) NN` (lista), `Consecutivo TINYINT NULL`, `DocumentosApoyo VARCHAR(10) NULL`; 14 filas |
| `tbl_EvaluacionDocumento` | `IdPantalla`, y en el índice único filtrado | `IdDocumentoExpediente` |
| `tbl_MarcajeFolio` | `IdPantallaEvidencia` | `IdDocumentoEvidencia` |

`tbl_MuestraFolio.IdPantallaRechazo` no cambia (la muestra sí trabaja por pantalla). Los scripts 01 y 03 no se han liberado y sus tablas de negocio están vacías: se corrigen en su lugar y se vuelven a ejecutar en desa (rollback 03 y 01, luego 01 y 03), con `Pruebas/Fase1/03_Pruebas_Tablas_Auditoria.sql`.

| Id y orden | `NombreCorto` | `Documento` | `IdPantalla` | `ClaveDocumento` | `Consecutivo` | `PlantillaVisor` | `DocumentosApoyo` |
|---|---|---|---|---|---|---|---|
| 1 | Constancia CURP | Constancia CURP | 4 | `58` |  | IMAGEN | |
| 2 | CURP Datos | CURP Datos | 4 | `58` |  | DATOS | |
| 3 | Aviso Privacidad | Aviso Privacidad | 6 | `INTAP` |  | PDF | 4,5 |
| 4 | INE Anverso | INE Anverso | 7 | `08` | 1 | IMAGEN | |
| 5 | INE Reverso | INE Reverso | 7 | `08` | 2 | IMAGEN | |
| 6 | INE Anv - Datos | INE Anverso Datos | 7 | `08` | 1 | DATOS | |
| 7 | Com Dom | Comprobante Domicilio | 16 | `15` |  | IMAGEN | |
| 8 | Com Dom - Datos | Comprobante Domicilio Datos | 17 | `15` |  | DATOS | |
| 9 | Fotografía | Fotografía | 18 | `31` |  | FOTOGRAFIA | 4 |
| 10 | Video | Video | 19 | `INTVD` |  | VIDEO | 4,9 |
| 11 | Solicitud | Solicitud de Registro / Traspaso | 23 | `01,68` |  | PDF | 4,5 |
| 12 | DRN | DRN | 24 | `34` |  | PDF | 4,5 |
| 13 | Ex. Video | Excepción de Video | 25 | `14` |  | PDF | 4,5 |
| 14 | Enrolamiento | Enrolamiento | 28 | `96` |  | PDF | 4,5 |

- `ClaveDocumento`: lista en orden de preferencia; se usa la primera que exista en el expediente.
- `Consecutivo`: qué archivo de esa clave se abre. La INE es una sola clave (`08`) con dos archivos: 1 anverso, 2 reverso. `NULL` = la clave trae un solo archivo. Las claves `081` y `082` solo existen en ValidacionIA (`DocumentoAnalizado`) y se usan para el resultado IA (P-38).
- `DocumentosApoyo`: documentos que se pintan junto al principal. IMAGEN = uno; FOTOGRAFIA = apoyo y principal lado a lado; VIDEO = apoyos, video y script; PDF = dos apoyos arriba y el documento abajo; DATOS = documento y formulario.
- "INE Anv - Rev" está en la HU-06, pero no en los mockups ni en el recorrido de la sesión: **no se incluye** (P-37). El contador sale de la lista real, no del "15" del mockup.
- Apoyos según la sesión (27:58): fotografía = INE contra foto; video = INE contra foto más el script; PDF = INE anverso y reverso más el documento. En Video el mockup solo pinta la INE y el video; la foto es el apoyo 9 y quitarla es un `UPDATE`.

#### `Calibrador.Sps_ExpedienteAuditoria`
- **Parámetros:** `@p_Nomina`, `@p_IdMuestraFolio INT`.
- **Validaciones:** sin `PuedeAuditar` → *Tu perfil no permite auditar folios.* · folio inexistente, o de otra persona con `VerTodosLosFolios = 0` → *El folio no existe o no está asignado a ti.*
- **RS2 Encabezado (una fila):**

| Columna | Tipo | Nota |
|---|---|---|
| `IdMuestraFolio`, `FolioSolicitud` | `INT`, `VARCHAR(11)` | |
| `IdEstatusAuditoria`, `Estatus` | `TINYINT`, `VARCHAR(30)` | |
| `DatosFolio` | `VARCHAR(300)` | *Origen: APK · AP: Mario Perez · Zona: Norte · Sucursal: Monterrey 7* |
| `Marcado` | `VARCHAR(500)` | *Marcado: Copia de Documentos - Suplantación*: una sola etiqueta, sin repetir; `NULL` sin marcas |
| `DocumentosEvaluados`, `DocumentosTotal` | `INT` | Contador |
| `PuedeEvaluar` | `BIT` | 0 con el folio *Finalizado*: abre en solo lectura (HU-05 CA-04) |
| `PuedeFinalizar` | `BIT` | Regla en §10.C (script 17, tarea C.1) |

- **RS3 Documentos (en orden):** `IdDocumentoExpediente`, `NombreCorto`, `Documento`, `PlantillaVisor`, `IdEstatusDocumento TINYINT` y `EstatusDocumento` (1 Pendiente, 2 Registrado, 3 Evaluado), `ResultadoIA VARCHAR(10)` (`Aceptado` o `Rechazado`), `DiagnosticoIA VARCHAR(1000)` (*Sin observaciones* si fue aceptado) y la evaluación vigente para precargar el panel: `ResultadoRevision BIT` (`NULL` = sin evaluar), `IdTipoHallazgo`, `ComentarioHallazgo`, `MarcaRiesgo`, `IdObservacionMarcaje`.
- **RS4 Archivos del visor:** `IdDocumentoExpediente` (documento de la lista), `Orden`, `IdDocumentoArchivo` (el que se pide al endpoint de archivo; los documentos que usan el mismo archivo traen el mismo, para bajarlo una sola vez), `Etiqueta` (p. ej. *INE Anverso*), `EsPrincipal BIT`.
- **RS5 Hallazgos de este folio:** `Documento`, `TipoHallazgo`, `ComentarioHallazgo`, `Riesgo VARCHAR(150)` (*Riesgo: Copia de Documentos* o `NULL`). Sin filas, el front muestra *No se han registrado hallazgos ni marcajes en este expediente.*
- **RS6 y RS7 Catálogos activos:** `IdTipoHallazgo`, `TipoHallazgo` · `IdObservacionMarcaje`, `ObservacionMarcaje`.
- **Lógica real (B.4):** §4.3, con el resultado y el diagnóstico de cada documento (P-36).
- **Ejemplo:** cuadra con la bandeja: folios 31 a 50 *Pendiente* (0 evaluados, sin hallazgos); 51 a 65 *En revisión* (del 51 al 59 todos menos el último, del 60 al 65 todos; con los cuatro casos de la sesión: solo hallazgo, solo marca, hallazgo con marca repetida y con marca distinta); 66 a 80 *Finalizado* (todos, solo lectura; los nones sin hallazgos). Los múltiplos de 4 son UEAP. Los pares salen sin Enrolamiento, como si la IA no lo hubiera analizado: total 13 en lugar de 14. Los pares traen documentos rechazados por la IA con su diagnóstico.

#### `Calibrador.Sps_ArchivoExpediente` (nuevo respecto al plan)
- **Para qué:** comprobar el permiso y decir al API qué archivo abrir, sin armar el expediente completo por cada imagen. Uso interno: nada de esto llega al front.
- **Parámetros:** `@p_Nomina`, `@p_IdMuestraFolio INT`, `@p_IdDocumentoExpediente TINYINT`.
- **Validaciones:** las dos del expediente · *El documento no pertenece al expediente del folio.*
- **RS2 (una fila):** `RegistroTraspasoId INT`, `ClaveDocumento VARCHAR(30)`, `Consecutivo TINYINT` (`NULL` = el único de la clave).
- **Después, el API:** llama a `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle`, toma `Path` + `Mascara` de la primera clave de la lista que exista, con su `Consecutivo`, y lo transmite. Para el script llama a `dbo.Sps_Video_ObtieneScript` con nómina 0 (el SP la toma del folio).
- **Ejemplo:** el `RegistroTraspasoId` de un folio real de desa, el mismo para todos, para probar desde la B.2 el permiso sobre el share y el video. Folio `10000479` (`@RegistroTraspasoEjemplo` del script 18); el bloque 1 de `Pruebas/FlujoB/B1_Pruebas_SPs_Expediente.sql` muestra qué documentos trae.
- **Comprobado por el dev (2026-12-14):** en 20 folios, la INE siempre viene como `08` con dos archivos; CURP, domicilio, foto y video traen uno por clave (P-38).

#### `Calibrador.Sps_DatosCapturadosDocumento`
- **Parámetros y validaciones:** los mismos del archivo.
- **RS2 Campos (en orden):** `Etiqueta VARCHAR(50)`, `Valor VARCHAR(200)`, `MediaColumna BIT` (1 = comparte renglón: No. Ext y No. Int).

| Documento | Campos del mockup |
|---|---|
| CURP Datos | Nombre(s), Apellido Paterno, Apellido Materno, Fecha Nacimiento (`aaaa/mm/dd`), Género, CURP capturada |
| INE Anv - Datos | Los mismos, con CURP capturada (dev, 2026-12-18: el rechazo de la INE puede ser por la CURP; el mockup no la trae). |
| Com Dom - Datos | Estado, Municipio, Código Postal, Colonia, Calle, No. Ext, No. Int |

- **Lógica real (B.4):** solo lo **capturado**, de las fuentes de §4.3: es lo que pinta el mockup. Lo extraído por la IA se usa en la comparación y sus diferencias se leen en el Diagnóstico IA del expediente.
- **Fuentes (B.4.3):** nombre y fecha de los datos particulares (sin fecha, la de la CURP); género, la letra 11 de la CURP en `tbl_Genero`, como lo compara la IA; domicilio de `ValidacionIA.tbl_Domicilio` del último registro de la 17 o, si no hay, el de la solicitud. Otros documentos: sin filas.

#### `Calibrador.Spi_EvaluacionDocumento`
- **Parámetros:** `@p_Nomina`, `@p_IdMuestraFolio INT`, `@p_IdDocumentoExpediente TINYINT`, `@p_ResultadoRevision BIT`, `@p_IdTipoHallazgo SMALLINT = NULL`, `@p_ComentarioHallazgo VARCHAR(500) = NULL`, `@p_MarcaRiesgo BIT = 0`, `@p_IdObservacionMarcaje TINYINT = NULL`.
- **Validaciones, en orden:** las tres del archivo · *Finalizado* → *El folio ya está finalizado. Solo se puede consultar.* · sin resultado → *Selecciona el resultado de revisión.* · Incorrecto sin hallazgo ni marca (DEC-A04) → *Selecciona un tipo de hallazgo o marca al asesor como riesgo.* · hallazgo fuera de catálogo → *El tipo de hallazgo no es válido.* · marca sin observación → *Selecciona la observación del marcaje.* · observación fuera de catálogo → *La observación del marcaje no es válida.* Con Correcto se ignoran hallazgo, comentario y marca.
- **RS2 (una fila):** `SiguienteIdDocumento TINYINT`: el siguiente *Pendiente* en el orden de la lista, y si ya no hay adelante, el primero; `NULL` si no queda ninguno (el front se queda en el actual).
- **Éxito:** *Evaluación guardada.*
- **Lógica real (B.4):** en una transacción, la evaluación vigente del documento y su marca pasan a `Vigente = 0`; inserta la nueva y, si aplica, su marca; si el folio está *Pendiente* pasa a *En revisión* (P-22), incluido el reabierto, que conserva sus evaluaciones (D5). `EVALUAR` se escribe en la bitácora solo cuando cambia el estatus (D4): el historial de evaluaciones ya queda en `tbl_EvaluacionDocumento`.

**Cambios respecto al DT en este flujo:**

| DT | Contrato | Por qué |
|---|---|---|
| Encabezado con columnas sueltas y `SoloLectura` | `DatosFolio` y `Marcado` como texto; `PuedeEvaluar` | Front sin cálculos |
| `RegistroTraspasoId` y claves en el expediente | En `Sps_ArchivoExpediente` | No salen del API |
| Archivo por `claveDocumento` y `consecutivo` | Por `idDocumentoExpediente` | El front no conoce claves |
| Datos capturados con `Script` | Script en su propio endpoint | Sale de un SP existente |
| Guardar: contador y estatus | Solo `SiguienteIdDocumento` | El front vuelve a consultar el expediente |
| `Spu_IniciarRevision` | No se crea | P-22: cambia al guardar la primera evaluación |

**Endpoints (tarea B.2)**, en `api/calibrador/expediente`: `GET` (`nomina`, `idMuestraFolio`) · `GET …/datos-capturados`, `GET …/script-video` y `GET …/archivo` (los tres con `idDocumentoExpediente`) · `POST …/evaluacion`. Responden `ResultadoEjecucion`, salvo el de archivo.

**Entrega de archivos (con VoBo, 2026-12-14):**
- **API:** `/archivo` responde el binario (no base64), por partes cuando el navegador lo pide, para que el video empiece pronto y se pueda adelantar. 404 si no existe o la persona no puede verlo; 500 si falla el SP o el share, con el detalle en el log. `Cache-Control: no-store`: no queda copia en el disco.
- **Front (B.3):** imágenes y PDF se bajan como `blob` y se guardan en memoria mientras el folio está abierto; el video usa la URL directa. Al abrir un documento se adelanta la descarga del siguiente pendiente, salvo el video. Reproductor del navegador sin descarga; PDF con `ngx-extended-pdf-viewer`, cargado al abrir el primero.
- **Rotar imágenes (B.7, pedido del dev 2026-12-18):** en cada imagen del visor, girar 90° a la izquierda o a la derecha, conservando el zoom. El giro se recuerda por archivo mientras el folio está abierto; no se guarda ni cambia el archivo. Sin PDF ni video. No cambia contrato, API ni BD. El front genera en memoria la imagen girada (así el zoom y el arrastre funcionan igual).
- **Por comprobar:** que un `.webm` se pueda adelantar (suelen no traer la duración).

**Scripts:** 17 `Sps_ExpedienteAuditoria`, 18 `Sps_ArchivoExpediente`, 19 `Sps_DatosCapturadosDocumento`, 20 `Spi_EvaluacionDocumento`, cada uno con su rollback.

**Diferencias entre mockups y HU:** hallazgo y comentario van como *(Opcional)*; algunos mockups los marcan con asterisco, pero la HU-06 y DEC-A04 mandan. Los textos de hallazgo del mockup (*Documento firmas*) no están en el catálogo de 20: son ilustrativos. La HU dice que el visor podrá descargar y también que no: manda **sin descarga** (P-25).

### 10.C Flujo C: Geolocalización y cierre (HU-07 y Reabrir de HU-04)

**Congelado el 2026-12-14** (C.3 probada). Desde aquí solo cambia el interior de los SPs (C.4). **C.4 y C.5 cerradas el 2026-12-18**; el único cambio de contrato son `ToleranciaMetros` y `DistanciaMetros`. Basado en la HU-07, la sesión (35:04 a 42:34) y los mockups de `Docs/Mockups/flujo-C/`.

**Qué SP usa cada momento de la pantalla:**

| Momento | SP |
|---|---|
| Entrar a *Geolocalización de documentos* | `Sps_GeolocalizacionFolio`. El encabezado, el contador y el catálogo de observaciones ya los trajo `Sps_ExpedienteAuditoria` |
| Elegir una fila | Ninguno: la tarjeta y el mapa usan lo que ya está en la fila |
| Responder *No* | `Spi_MarcajeGeolocalizacion` en ese momento (la HU deja *Guardar Marcaje* deshabilitado con *No*) |
| Responder *Sí*, elegir observación y *Guardar Marcaje* | `Spi_MarcajeGeolocalizacion` |
| Después de guardar | `Sps_ExpedienteAuditoria` (etiqueta y *Finalizar auditoría*) y `Sps_GeolocalizacionFolio` |
| *Finalizar auditoría* | `Spu_FinalizarAuditoria` y regresa a la bandeja |
| *Reabrir*, en Generación de muestreo y en Muestreo diario | `Spu_ReabrirFolio` y se vuelve a consultar la tabla |

**Reglas del flujo:**
- **Una sola respuesta por folio**, no por documento (sesión, 41:17 a 42:16). Guardar otra vez reemplaza la anterior; la marca anterior queda como historial con `Vigente = 0`.
- **La evidencia es la fila seleccionada** en la tabla al guardar *Sí*.
- **Documentos de la tabla:** los mismos del expediente (solo los analizados por la IA, §4.3), menos los de plantilla DATOS, que no se capturan (CURP Datos, INE Anv - Datos, Com Dom - Datos). El mockup tampoco los trae. Máximo 11.
- **Responder no cambia el estatus del folio:** pasa a *En revisión* solo con la primera evaluación (P-22). Tampoco escribe en la bitácora, que no tiene esa acción (§9.3).
- **Finalizar** pide todos los documentos evaluados y la respuesta de riesgo. Acepta un folio *Pendiente*: es el caso del folio reabierto, que conserva todo.
- **Reabrir** conserva evaluaciones, marcas, respuesta de riesgo y calibrador asignado (P-17); solo cambia el estatus a *Pendiente* (P-27).

#### `Calibrador.Sps_GeolocalizacionFolio`
- **Parámetros:** `@p_Nomina`, `@p_IdMuestraFolio INT`.
- **Validaciones:** las dos del expediente: *Tu perfil no permite auditar folios.* · *El folio no existe o no está asignado a ti.*
- **RS2 Domicilio y respuesta (una fila):**

| Columna | Tipo | Nota |
|---|---|---|
| `CoordenadasDomicilio` | `VARCHAR(50)` | *20.5543, -100.8019*, con 4 decimales como el mockup: la misma en la tabla y en la tarjeta. `NULL` = sin domicilio |
| `LatitudDomicilio`, `LongitudDomicilio` | `DECIMAL(9,6)` | Para el mapa (C.6) |
| `RespuestaRiesgoGeo` | `BIT` | `NULL` = sin responder: *Sí* y *No* sin selección. 0 = No, 1 = Sí |
| `IdObservacionMarcaje`, `IdDocumentoEvidencia` | `TINYINT` | Para precargar una marca guardada; `NULL` sin marca |
| `Marcaje` | `VARCHAR(250)` | *Geolocalización-Residencia AP (Evidencia: Enrolamiento)*; `NULL` sin marca. El título *Marcaje de riesgo en este folio:* lo pone el front |
| `ToleranciaMetros` | `INT` | Se agrega en la C.4 (D-C3): radio del círculo en el mapa |
| `DomicilioAproximado` | `BIT` | Se agrega en la C.7: 1 = Google solo ubicó la calle; la tarjeta dice *Ubicación aproximada (calle)* |

- **RS3 Documentos (en el orden del expediente):**

| Columna | Tipo | Nota |
|---|---|---|
| `IdDocumentoExpediente`, `Documento` | `TINYINT`, `VARCHAR(60)` | |
| `Fecha`, `Hora` | `CHAR(10)`, `CHAR(5)` | `dd/mm/aaaa` y `hh:mm`; `NULL` sin captura |
| `Coordenadas` | `VARCHAR(50)` | *20.5241, -100.8117*; `NULL` sin coordenadas |
| `Latitud`, `Longitud` | `DECIMAL(9,6)` | Para el mapa (C.6) |
| `Coincide` | `BIT` | 1 = etiqueta roja |
| `Coincidencia` | `VARCHAR(30)` | *Coincide con domicilio* · *Sin coincidencia* · *Sin domicilio registrado* |
| `DistanciaMetros` | `INT` | Se agrega en la C.4 (D-C3); `NULL` sin domicilio o sin coordenadas |

- **Solo lectura:** no lleva bandera propia; el front usa `PuedeEvaluar` del expediente, que es 0 con el folio *Finalizado*.
- **Sin domicilio del AP:** la columna sale vacía y la coincidencia dice *Sin domicilio registrado*. Poner *Sin coincidencia* afirmaría una comparación que no se hizo. Documento sin coordenadas: fila vacía y *Sin coincidencia* (P-11c).
- **API:** si todas las columnas del RS2 son `NULL`, el `TranslateMapper` entrega el objeto nulo: lleva `??=`.
- **Lógica real (C.4):** coordenadas y coincidencia con el pseudocódigo de §4.8. La regla de lectura vive una sola vez, en la función nueva `Calibrador.Fn_CoordenadasFolio` (un renglón por documento del catálogo); `Fn_DomicilioAP` toma de ella la Constancia CURP. La tabla muestra los documentos analizados por la IA menos los de plantilla DATOS. Respuesta y marca: `tbl_MuestraFolio.RespuestaRiesgoGeo` y la marca vigente sin evaluación de `tbl_MarcajeFolio`.

#### `Calibrador.Spi_MarcajeGeolocalizacion`
- **Parámetros:** `@p_Nomina`, `@p_IdMuestraFolio INT`, `@p_MarcaRiesgo BIT`, `@p_IdObservacionMarcaje TINYINT = NULL`, `@p_IdDocumentoEvidencia TINYINT = NULL`.
- **Validaciones, en orden:** las dos del expediente · *Finalizado* → *El folio ya está finalizado. Solo se puede consultar.* · sin respuesta → *Indica si quieres marcar al asesor como riesgo.* · *Sí* sin observación → *Selecciona la observación del marcaje.* · observación fuera de catálogo → *La observación del marcaje no es válida.* · *Sí* sin evidencia → *Selecciona el documento de evidencia.* · evidencia que no está en la tabla → *El documento no pertenece al expediente del folio.* Con *No* se ignoran observación y evidencia.
- **Éxito:** *Marcaje guardado.* con *Sí*; *Geolocalización confirmada.* con *No*. Solo RS1.
- **Lógica real (C.4):**

```
validar en el orden de arriba (la evidencia debe estar en la tabla de §4.8)
transacción:
  bloquear el folio y volver a leer su estatus; si está Finalizado, salir con su mensaje
  marca de geolocalización vigente -> Vigente = 0        -- las de revisión documental no se tocan
  si Sí: insertar la marca (observación, documento de evidencia, nómina)
  folio.RespuestaRiesgoGeo = respuesta
                                                         -- no cambia estatus ni escribe bitácora
```

#### `Calibrador.Spu_FinalizarAuditoria`
- **Parámetros:** `@p_Nomina`, `@p_IdMuestraFolio INT`.
- **Validaciones, en orden:** las dos del expediente · *Finalizado* → *El folio ya está finalizado. Solo se puede consultar.* · documentos sin evaluar → *Documentos pendientes de evaluar: 3.* · sin respuesta → *Responde si quieres marcar al asesor como riesgo en Geolocalización de documentos.*
- **Éxito:** *Auditoría finalizada.* Solo RS1.
- **Lógica real (C.4):**

```
permiso y folio
transacción:
  bloquear el folio                                      -- dos personas a la vez
  si está Finalizado: mensaje
  pendientes = documentos analizados por la IA sin evaluación vigente
  si pendientes > 0: mensaje con el número
  si RespuestaRiesgoGeo es NULL: mensaje
  estatus -> Finalizado; bitácora FINALIZAR (estatus anterior -> 3)
```

#### `Calibrador.Spu_ReabrirFolio`
- **Parámetros:** `@p_Nomina`, `@p_IdMuestraFolio INT`.
- **Validaciones, en orden:** `PuedeReabrir = 0` → *Tu perfil no permite reabrir folios.* · *El folio no existe o no está asignado a ti.* · no está *Finalizado* → *Solo se pueden reabrir folios finalizados.*
- **Éxito:** *Folio reabierto.* Solo RS1.
- **Lógica real (C.4):**

```
PuedeReabrir y folio visible para el perfil
transacción:
  bloquear el folio; si no está Finalizado: mensaje
  estatus -> Pendiente; bitácora REABRIR (3 -> 1)        -- no toca evaluaciones, marcas, respuesta ni asignado
```

**Script 17:** no cambia. `PuedeFinalizar`, `Marcado` y el renglón de la marca de geolocalización en RS5 ya leen datos reales desde la B.4.

#### Cambios a scripts del flujo B (mismas columnas; su contrato sigue congelado)

| Script | Cambio |
|---|---|
| 17 `Sps_ExpedienteAuditoria` | `PuedeFinalizar` = 1 si el folio no está *Finalizado*, tiene todo evaluado y la respuesta de riesgo. `Marcado` suma la observación de geolocalización, sin repetir. RS5 agrega la marca como un renglón con el documento de evidencia y sin hallazgo: si no, un folio que solo tiene esa marca diría *No se han registrado hallazgos ni marcajes* |
| 20 `Spi_EvaluacionDocumento` | Solo el ejemplo: los folios 60 a 65 ya no tienen documentos pendientes |

**Ejemplo del esqueleto (C.1 a C.3; desde la C.4 los datos son reales y estos folios no existen):**

| Folios | Evaluación | Respuesta | Qué se ve |
|---|---|---|---|
| 31 a 50 *Pendiente* | Ninguna | Sin responder | *Finalizar* deshabilitado |
| 51 a 59 *En revisión* | Falta el último documento | Sin responder | *Finalizar* deshabilitado |
| 60 y 61 *En revisión* | Completa | Sin responder | Mockup *default*: *Finalizar* deshabilitado |
| 62 y 63 *En revisión* | Completa | No | Mockup *no marcar*: *Finalizar* habilitado |
| 64 y 65 *En revisión* | Completa | Sí, *Geolocalización-Residencia AP* | Mockup *marcar*: etiquetas y *Finalizar* habilitado |
| 66 a 80 *Finalizado* | Completa | Nones No, pares Sí | Solo lectura; *Reabrir* en la bandeja para 1 y 29 |

Coordenadas: las del mockup. El último documento del folio coincide con el domicilio y es la evidencia de las marcas. En los pares, Aviso Privacidad sale sin coordenadas. El folio 53 sale sin domicilio del AP. Los del Calibrador son los múltiplos de 4: el 60 y el 64 le dan dos de los tres casos.

**En la pantalla (C.3):**
- Al entrar queda seleccionada la evidencia guardada; si no hay, la primera fila.
- Con *Sí* elegido y sin guardar, *Finalizar auditoría* se deshabilita aunque hubiera un *No* guardado (HU-07).
- Pedir confirmación antes de *Finalizar* (el calibrador no puede deshacerlo) y de *Reabrir*, como en Generar Muestra. No está en la HU.
- Las instrucciones dicen *todos los documentos* en lugar de *los 15 documentos*: el total cambia por folio.

**Cambios respecto al DT en este flujo:**

| DT | Contrato | Por qué |
|---|---|---|
| `DistanciaMetros` | No se entrega | Ninguna pantalla la muestra |
| Domicilio del AP como texto | Solo coordenadas | La HU y el mockup solo pintan coordenadas |
| Guardar marcaje devuelve `PuedeFinalizar` | Solo RS1 | El front vuelve a consultar el expediente, como en el flujo B |
| Finalizar exige *En revisión* | También acepta *Pendiente* | Folio reabierto sin cambios |
| `NumeroRevision`, `FechaFinalizacion`, `NominaFinaliza` | No existen | Están en la bitácora (§9.5) |

**Endpoints (tarea C.2)**, en `api/calibrador/expediente`: `GET …/geolocalizacion` (`nomina`, `idMuestraFolio`) · `POST …/marcaje-geolocalizacion` · `POST …/finalizar` · `POST …/reabrir`. Responden `ResultadoEjecucion`; el `GET` entrega `comparacion` (RS2) y `documentos` (RS3), y los `POST` van sin `data`.

**Scripts (tarea C.1):** 21 `Sps_GeolocalizacionFolio`, 22 `Spi_MarcajeGeolocalizacion`, 23 `Spu_FinalizarAuditoria`, 24 `Spu_ReabrirFolio`, cada uno con su rollback; ajustes a 17 y 20; pruebas en `Pruebas/FlujoC/C1_Pruebas_SPs_Geolocalizacion.sql`. **Tarea C.4:** scripts 29 a 31 nuevos y 21 a 24 con datos reales; pruebas en `Pruebas/FlujoC/C4_Pruebas.sql`.

---

### 10.D Flujo D: Reporte de auditorías (HU-08)

**Con VoBo del dev (2026-12-14).** Se congela al cerrar la D.3. Basado en la HU-08, el DT (G1 a G3) y los mockups de `Docs/Mockups/flujo-D/`.

**Qué SP usa cada momento de la pantalla:**

| Momento | SP |
|---|---|
| Entrar a *Reporte Detallado* (botón *Reporte de auditorías*) | `Sps_PermisosAuditoria` (`VerReporteAuditorias`, ya existe) |
| Entrar al reporte, *Consultar*, *Limpiar filtros*, ordenar y paginar | `Sps_ReporteAuditorias` modo 1 |
| *Exportar a Excel* | `Sps_ReporteAuditorias` modo 2, con los filtros y el orden de la última consulta correcta |
| *Ver Reporte de Auditorías* (Generación de muestreo) | Abre el reporte **sin filtros**: la muestra recién generada sale primero por el orden (CA-02). Sin `idMuestra` (decisión 1) |
| *← Ir a Generación de muestreo* | Ninguno: navega |

**Decisiones del flujo (VoBo 2026-12-14):**
1. Sin filtro por muestra. El DT proponía `idMuestra` escondido, que el usuario no ve ni puede quitar.
2. Observaciones con evaluaciones a medias: regla de §4.5. Cierra P-18.
3. El Excel lleva las 8 columnas de la tabla, en el mismo orden y con Estatus. El mockup del Excel (7 columnas, otro orden, zonas que no existen) no manda.
4. Exportar sin datos responde *No se encontraron resultados.*, como HU-02; el DT decía Excel vacío. El botón ya se deshabilita sin registros.

#### `Calibrador.Sps_ReporteAuditorias`
- **Parámetros:** `@p_Nomina`, `@p_Modo TINYINT` (1 = tabla, una página; 2 = Excel, todo lo filtrado; otro valor = 1), `@p_FechaDesde`, `@p_FechaHasta` (sobre la fecha firma; vacías = sin filtro), `@p_Observaciones VARCHAR(10)` (`Aceptado`, `Rechazado`; vacío o `NULL` = todos, incluidos los que no tienen), `@p_IdEstatusAuditoria TINYINT` (1 a 3; `NULL` o 0 = todos), `@p_OrdenarPor VARCHAR(30) = 'PeriodoMuestra'` (lista cerrada: `PeriodoMuestra`, `Folio`, `FechaSolicitud`, `Zona`, `Sucursal`, `NSS`, `Observaciones`, `Estatus`; otro valor = `PeriodoMuestra`), `@p_Descendente BIT = 1`, `@p_Pagina`, `@p_TamanioPagina` (en modo 2 no se usan).
- **Qué folios:** los de todas las muestras (HU-08: por defecto, todos los que salieron en una muestra).
- **Orden:** por defecto la muestra más reciente primero. *Periodo de muestra* ordena por la fecha inicial del periodo; *Estatus*, por el orden del flujo; los vacíos van juntos. Desempate: `IdMuestra DESC, IdMuestraFolio DESC`.
- **Validaciones, en orden:** sin `VerReporteAuditorias` → *Tu perfil no tiene acceso al Reporte de auditorías.* · fechas (los mismos 4 mensajes de `Sps_MuestreoDiario`) · observación fuera de la lista → *La observación no es válida.*
- **RS2 (una fila):** `TotalRegistros INT`.
- **RS3:** una fila por folio (modo 1, la página; modo 2, todas):

| Columna | Tipo | Nota |
|---|---|---|
| `IdMuestraFolio` | `INT` | Llave de la fila en la tabla; no va al Excel |
| `PeriodoMuestra` | `VARCHAR(23)` | `dd/mm/yyyy - dd/mm/yyyy` |
| `FolioSolicitud` | `VARCHAR(11)` | |
| `FechaSolicitud` | `VARCHAR(10)` | `dd/mm/yyyy`, fecha firma |
| `Zona` | `VARCHAR(10)` | `Norte` o `Sur`; `NULL` sin zona (DEC-A18) |
| `Sucursal` | `VARCHAR(100)` | Descripción del catálogo; `NULL` sin sucursal (UEAP) |
| `NSS` | `VARCHAR(11)` | Dato personal: solo perfiles 1, 29 y 30; nunca al log |
| `Observaciones` | `VARCHAR(10)` | `Aceptado`, `Rechazado` o `NULL` (§4.5) |
| `IdEstatusAuditoria`, `Estatus` | `TINYINT`, `VARCHAR(30)` | Del catálogo; `IdEstatusAuditoria` no va al Excel |

- **Lógica real (D.4, escrita el 2026-12-18):** *Aceptado* sin finalizar exige al menos una evaluación y ningún documento de `Fn_DocumentosFolio` pendiente. Lee `tbl_Muestra` y `tbl_MuestraFolio` (la foto), las evaluaciones y marcas vigentes para Observaciones (§4.5), zona y sucursal con §4.4 y el NSS de `dbo.tbl_Solicitud_RegistroTraspaso`.
- **Ejemplo (esqueleto D.1; desde la D.4 los datos son reales):** los 80 folios de la muestra 1, los mismos de `Sps_MuestreoDiario` y con los estados del expediente: 1 a 50 *Pendiente* sin observaciones; 51 a 65 *En revisión* y *Rechazado* (ya tienen documentos incorrectos); 66 a 80 *Finalizado*, nones *Aceptado* y pares *Rechazado*. Múltiplos de 4 (UEAP) sin zona ni sucursal; del resto, nones *Norte* / `MONTERREY 7` y pares *Sur* / `QUERETARO 3`. NSS ficticio `99` + número.

**Endpoints (tarea D.2)**, `CalibradorReporteAuditoriasController`, `api/calibrador/reporte-auditorias`, mismo patrón que la Consulta general (HU-02):

| Endpoint | SP | Respuesta |
|---|---|---|
| `POST …/consulta` (`nomina`, `fechaDesde`, `fechaHasta` en `yyyy-MM-dd`, `observaciones`, `idEstatusAuditoria`, `ordenarPor`, `descendente`, `pagina`, `tamanioPagina`) | modo 1 | `ResultadoEjecucion` con `{ totalRegistros, registros }` |
| `POST …/exportar` (los mismos, sin página ni tamaño) | modo 2 | Archivo `.xlsx` (ClosedXML): las 8 columnas de la tabla en su orden, encabezados verdes, Folio y NSS como texto. Sin filas o con error: `ResultadoEjecucion` JSON (*No se encontraron resultados.* o el mensaje del SP) |

El API valida la forma (página ≥ 1, tamaño 10, 25, 50 o 100, observaciones de máximo 10 posiciones) y manda los mensajes del SP con `CalibradorAuditoriaRespuesta`.

**En la pantalla (D.3):**
- Botón *Reporte de auditorías* junto a *Consulta general* en *Reporte Detallado*, solo con `verReporteAuditorias`; ruta `reporte-detallado/reporte-auditorias`. Escribir la URL a mano sin permiso muestra el mensaje del SP (P-19, riesgo aceptado).
- Cintillo *Reporte de auditorías realizadas* y *← Ir a Generación de muestreo*, solo con `puedeGenerarMuestreo`.
- Filtros: las dos fechas, *Observaciones* (*Todos (Aceptados y Rechazados)*, Aceptado, Rechazado) y *Estatus* (Todos, Pendiente, En revisión, Finalizado); *Limpiar filtros* y *Consultar*. Al entrar consulta sin filtros.
- Tabla con las 8 columnas, todas con orden; paginado 10, 25, 50 o 100. Observaciones como etiqueta verde o roja; vacíos como `—`. *Exportar a Excel* deshabilitado sin registros.
- *Ver Reporte de Auditorías* de Generación de muestreo se habilita con `puedeVerReporte`.

**Cambios respecto al DT en este flujo:**

| DT | Contrato | Por qué |
|---|---|---|
| `GET` con `offset`/`limit` | `POST` con `pagina`/`tamanioPagina` | Patrón de HU-02 (DEC-A02, AJ-03) |
| Excel en base64 | Archivo directo | AJ-03 |
| `idMuestra` desde *Ver Reporte de Auditorías* | No existe | Decisión 1 |
| Excel vacío sin registros | Mensaje *No se encontraron resultados.* | Decisión 4 |

**Scripts (tarea D.1):** 25 `Sps_ReporteAuditorias` con su rollback; pruebas en `Pruebas/FlujoD/D1_Pruebas_SPs_Reporte.sql`.

---

## 11. Historial

| Versión | Fecha | Cambio |
|---|---|---|
| 0.1 | 2026-12-10 | Borrador inicial: ajustes al DT, decisiones del dev, reglas de universo, IA, zona y perfiles |
| 0.2 | 2026-12-10 | Respuestas P-04, P-11, P-21b, P-30, P-32: estado 3 fuera, orden de reglas de la muestra, mapeo pantalla ↔ documento, SP de Documental, coordenadas por documento (§4.8), visibilidad por perfil |
| 0.3 | 2026-12-10 | P-11b (manda la bitácora; firmas, video y aviso salen de la bitácora), P-21b (el SP da la ruta completa), P-32b (usuarios por script en la liberación), P-33 parcial (29 no es documento) |
| 0.4 | 2026-12-10 | P-33: Enrolamiento = pantalla 28; la 26 es un error de PCO y se ignora. P-05: tablas candidatas de respuestas PROCESAR |
| 0.5 | 2026-12-10 | P-05 cerrada (OP10 `IdMotivos` y CertificadoTraspasos `Motivo`). Corrección del enum de enrolamiento 26 → 28 entra al pedido; P-34 nueva |
| 0.6 | 2026-12-10 | `IdMotivos` y `Motivo` traen una clave; P-34 replanteada: la 26 aparece en folios APK, no en UEAP |
| 0.7 | 2026-12-10 | P-34 cerrada: no hay registros con la 26; APK registra la 28; UEAP no registraba el enrolamiento hasta la corrección |
| 0.8 | 2026-12-10 | §8 notas del código existente (tarea 0.4); §9 propuesta de modelo de datos (tarea 1.1), pendiente de VoBo |
| 0.9 | 2026-12-10 | Referencias a tareas según el PLAN 0.8 (contratos en Fase 2, lógica en 4A a 4D); §7 con `Sps_DatosCapturadosDocumento` y sin `tbl_CatEstatusDocumento` |
| 0.10 | 2026-12-11 | Resultado de §9.6 en un ambiente: tipos confirmados, `NominaAP` NN, perfiles 29 a 31 (§5, DEC-A08); falta QA y producción. VoBo de §9. Referencias a tareas según el PLAN 0.9 (flujos A a D) |
| 0.11 | 2026-12-11 | §9.6 en producción (no hay QA): los Ids de perfiles existentes difieren desde el 24; reglas de visibilidad solo con 1, 29, 30 y 31 (§5, §8.3); P-35 |
| 0.12 | 2026-12-11 | El pedido pasa a su carpeta (`Pedidos/CalibradorAuditoria`) con numeración de scripts desde 01 (AJ-05); referencias a Reporte Detallado con su ruta; 29 a 31 verificados libres |
| 0.13 | 2026-12-11 | §9.2: `CHECK` de `PlantillaVisor`; catálogos y parámetros escritos en los scripts 01 y 02 (tarea 1.2) |
| 0.14 | 2026-12-11 | §9.3: agregados de la tarea 1.3 (`CHECK` de origen y periodo en `tbl_Muestra`, `CHECK` de `Accion`) y nota de los índices filtrados |
| 0.15 | 2026-12-11 | §4.2 verificada en producción (tarea 1.5); DEC-A17: folio sin validación IA queda fuera |
| 0.16 | 2026-12-11 | §10 Contratos: reglas comunes y flujo A (tarea A.1, pendiente VoBo). Permisos en `Fn_PermisosAuditoria` (AJ-09, §5). Historial pasa a §11 |
| 0.17 | 2026-12-11 | VoBo del contrato del flujo A. §10.0: las validaciones que dependen de datos usan los datos de ejemplo; §10.A: ejemplos alineados con los scripts 07 a 16 |
| 0.18 | 2026-12-11 | §10.A: endpoints del flujo A (tarea A.2), regla de mensajes del API y cambios respecto al DT |
| 0.19 | 2026-12-14 | §10.A: textos de `Origen` y `Muestra` del historial según el mockup (script 12, tarea A.3.2) |
| 0.20 | 2026-12-14 | Contrato del flujo A (§10.A) **congelado**: pantalla probada y comparada con la HU-04 y el Figma; confirmación antes de Generar Muestra |
| 0.21 | 2026-12-14 | Contrato del flujo B (§10.B) **propuesto**, con los mockups: 14 documentos con llave propia en lugar de la pantalla IA (cambia AJ-14). §8 con VoBo. P-36 y P-37 respondidas: resultado IA por documento (§4.3) y sin "INE Anv - Rev" |
| 0.22 | 2026-12-14 | §10.B con VoBo. §9.2 y §9.3: documentos del expediente con llave propia (14), evaluación y marcaje apuntan al documento |
| 0.23 | 2026-12-14 | P-38: en documental la INE es `08` con `Consecutivo` 1 y 2. Columna `Consecutivo` en el catálogo de documentos y en `Sps_ArchivoExpediente` |
| 0.24 | 2026-12-14 | §4.3: `Path` es la carpeta y `Mascara` el archivo. §10.B: entrega de archivos en binario y por partes; endpoints de la B.2 |
| 0.25 | 2026-12-14 | §4.3: confirmado que solo se listan los documentos analizados por la IA; los apoyos del visor se muestran aunque no se hayan analizado. DEC-A09: Google Maps o Leaflet según la cuenta de la empresa (P-39), en su propia tarea (C.6) |
| 0.26 | 2026-12-14 | §10.C: contrato del flujo C **propuesto** (geolocalización, marcaje, finalizar y reabrir), con los mockups; pendiente VoBo |
| 0.27 | 2026-12-14 | §10.C con VoBo: la tabla trae solo lo analizado por la IA, el folio reabierto conserva la respuesta, *Sin domicilio registrado*, confirmación antes de Finalizar y Reabrir, y domicilio de ejemplo |
| 0.28 | 2026-12-14 | §10.C congelado (C.3 probada). §10.D: contrato del flujo D con VoBo (reporte sin filtro por muestra, Excel con las 8 columnas de la tabla, mensaje sin datos). §4.5: Observaciones con evaluaciones a medias; cierra P-18 |
| 0.29 | 2026-12-15 | DEC-A18, cierra P-31: balance proporcional para folios sin zona; el encabezado omite zona y sucursal cuando faltan |
| 0.30 | 2026-12-16 | DEC-A19: los cancelados por la IA entran como Rechazados (§4.1). Rechazo definitivo, confirmado (§4.2) |
| 0.31 | 2026-12-17 | §6 reescrita: pseudocódigo de la generación de la muestra con ejemplos (A.4.3), propuesto para VoBo |
| 0.32 | 2026-12-17 | §10.A: los folios se asignan solo a calibradores, perfil 31 (P-42); cambia el mensaje de la nómina inválida |
| 0.33 | 2026-12-17 | DEC-A20: los indicadores y la configuración ya no cuentan los folios excluidos (AP con riesgo, PROCESAR, ya muestreados); cambia lo que dice el DT (B1) |
| 0.34 | 2026-12-18 | §4.3: pseudocódigo del resultado y diagnóstico por documento (B.4.1). VoBo de D1 a D5: función `Fn_DocumentosFolio`, datos leídos del diagnóstico de la IA, apoyos siempre listados, `EVALUAR` solo al cambiar el estatus, el folio reabierto vuelve a *En revisión* |
| 0.35 | 2026-12-18 | §4.3 con VoBo y ejemplo de desa. B.4.2: script 28 `Fn_DocumentosFolio` (devuelve la lista y los apoyos, columna `EnLista`); 17 y 18 con datos reales. El encabezado muestra la sucursal como viene en el catálogo (mayúsculas) |
| 0.36 | 2026-12-18 | §4.3: el aviso de CURP capturada rechaza el documento de datos, no las imágenes. §10.B: fuentes de los datos capturados (B.4.3) |
| 0.37 | 2026-12-18 | §10.B: CURP capturada en *INE Anv - Datos* y rotación de imágenes en el visor (B.7), propuestas en el plan |
| 0.38 | 2026-12-18 | B.4.4 (script 20 real), CURP en *INE Anv - Datos* y rotación de imágenes (B.7), escritos |
| 0.39 | 2026-12-18 | §4.8: censo C.4.1; la Constancia CURP pasa a bitácora `58` con Geo 2 de respaldo (VoBo). Pseudocódigo de C.4.2 en §4.8 y §10.C (D-C1 a D-C3), propuesto para VoBo |
| 0.40 | 2026-12-18 | C.4 implementada y probada en desa (pseudocódigo con VoBo); C.5, recorrido del flujo C en el portal |
| 0.41 | 2026-12-18 | C.6: mapa de la evidencia con Google Maps, probado en desa; DEC-A09 y P-39 cerradas |
| 0.42 | 2026-12-21 | D.4 implementada y probada en desa: reporte con datos reales y marcas de Auditoría en Consulta general (§4.7, §10.D) |
| 0.43 | 2026-12-21 | D.5: recorrido del flujo D en desa; los cuatro flujos cerrados |
| 0.44 | 2026-12-23 | §4.9 (C.7): domicilio real del AP con Google Geocoding, probado en desa; tolerancia 30 m; P-10 cerrada |
