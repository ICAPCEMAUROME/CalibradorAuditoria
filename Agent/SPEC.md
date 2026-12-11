# SPEC: Pedido 26021, Calibrador › Auditoría

Versión 0.9 (2026-12-10). Borrador para VoBo del dev.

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
| AJ-09 | `Sps_ValidaPermisoAuditoria` (A2) | **Se quita.** Permisos solo en el front (§5) | P-19 |
| AJ-10 | `Spu_IniciarRevision` | **Se quita.** Pasa a *En revisión* al guardar la primera evaluación | P-22 |
| AJ-11 | `tbl_DisponibilidadCalibrador`, `Spi_DisponibilidadCalibrador` | **Se quitan.** Todos los calibradores salen disponibles | P-08 |
| AJ-12 | `Tbl_Dia_Inhabil` y reparto automático por festivos | **Se quita.** El coordinador elige el rango; se reparte entre los días del rango | P-07 (sesión) |
| AJ-13 | Parámetro `AUD_ZONAS_NORTE` | **Se quita.** La zona sale del catálogo (§4.4) | P-06 |
| AJ-14 | `tbl_CatDocumentoExpediente` por tipo de trámite | Los documentos del folio = pantallas con registro en `tbl_ValidacionIA`. El catálogo solo mapea pantalla → nombre → plantilla del visor | P-13, P-28 |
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
| DEC-A09 | Mapa con librería libre (Leaflet + mosaicos OpenStreetMap). Operaciones tiene salida a internet | 2026-12-10 |
| DEC-A10 | Un usuario = un perfil. Perfiles nuevos: Coordinador A, Coordinador B, Calibrador (§5) | 2026-12-10 |
| DEC-A11 | Datos de prueba: folios existentes en desa; después, folios pedidos a QA | 2026-12-09 |
| DEC-A12 | Lo cerrado en la sesión de soluciones (ver `PRESENTACION-vs-DT.md`): P-07, P-09, P-17, P-22, P-27; regreso a la bandeja al finalizar; botón de Generación de muestreo **deshabilitado** para Calibrador; botón "Ir a Generación de muestreo" en el reporte | 2026-12-09 |
| DEC-A13 | Folio con algún documento en estado 3 (pasó por el calibrador) queda **fuera** del universo, aunque el calibrador lo haya aceptado. Corrige lo dicho antes el mismo día (P-30) | 2026-12-10 |
| DEC-A14 | Orden de reglas de la muestra cuando no alcanzan los folios: §6 (P-04). La HU pide "balance" Norte/Sur, no mitades exactas | 2026-12-10 |
| DEC-A15 | Visibilidad por perfil: tabla de §5 (P-32) | 2026-12-10 |
| DEC-A16 | Coordenadas por documento: §4.8 (P-11). Siempre el último registro por fecha | 2026-12-10 |
| DEC-A17 | Folio sin registros en `ValidacionIA.tbl_ValidacionIA` queda **fuera**: no fue validado por la IA (dev, cierre de la Fase 1) | 2026-12-11 |

---

## 4. Reglas de datos

### 4.1 Universo de folios
Un folio entra al universo de la muestra si:
1. `EstatusId >= 23 AND EstatusId < 90` (DEC-A07).
2. Fecha firma de la solicitud dentro del rango que eligió el coordinador (misma fuente que DEC-15; respaldo `FechaCreacion` como en el DT).
3. Origen APK o UEAP (DEC-A06), según la configuración vigente.
4. Su resultado IA (§4.2) no es "Fuera".
5. No está excluido: AP con marca de riesgo; rechazos PROCESAR 026, 027, 494; ya usado en una muestra anterior.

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

Pseudocódigo (base del SP de la A.4; se verifica en la tarea 1.5 con `Pruebas/Verificacion_ResultadoIA.sql` contra producción):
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
- Las pantallas 6, 23, 24, 25, 26 y 28 siempre quedan en 2 (AJ-07).
- Se aplica sobre el último registro: un documento con un 3 viejo y un 2 posterior cuenta como aceptado. Regla verificada con folios de producción en la tarea 1.5 (2026-12-11): coincide con la revisión manual.
- Un 5 normalmente cancela el folio (`EstatusId = 91`) y lo saca por DEC-A07. En la práctica, los rechazados son los folios con algún documento en 4.
- "Tipo de documento rechazado" (para la regla de al menos uno por tipo) = la pantalla cuyo estado efectivo es 4 o 5.

### 4.3 Documentos del folio (expediente)
- Lista = pantallas con registro en `tbl_ValidacionIA` para el folio (P-28) que estén en el mapeo de abajo; la 26 y la 29 no cuentan (P-33). Contador "n de m": m = número de esas pantallas.
- Resultado IA y Diagnóstico IA de cada documento: su último registro.
- Datos capturados vs. extraídos (plantilla DATOS): mismas fuentes que `ISpu_EvaluarResultado`:
  - pantalla 4 (CURP): datos particulares vs. detalle CURP;
  - pantalla 7 (INE): datos particulares + CURP vs. `tbl_DetalleValidacionIdentificacion`, documento `081`;
  - pantalla 17 (domicilio): `ValidacionIA.tbl_Domicilio` (respaldo `tbl_Solicitud_RegistroTraspaso_Domicilio`) vs. `tbl_DetalleValidacionDomicilio`.
- Script del video: se llama `dbo.Sps_Video_ObtieneScript` tal cual (solo lectura; RS1 `EjecucionCorrecta`/`Mensaje`, RS2 `Script`).
- Archivos: se usa `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle(@p_RegistroTraspasoId)` tal cual (copia en `ReporteDetallado/StoredProcedures/`). Devuelve 3 result sets: RS1 `EjecucionCorrecta`/`Mensaje`; RS2 `TipoExpedienteId`, `TransferenciaPath` (ruta del share + folio, desde `tbl_Documental_ExpedienteRuta`); RS3 un renglón por archivo con `ClaveDocumento`, `DocumentoDesc`, `Consecutivo`, `Mascara`, `Path`. `Path` ya es la ruta completa: no se arma nada. La cuenta del API tiene permiso de lectura sobre el share (P-21b).

**Mapeo pantalla IA ↔ documento** (constantes del front `fcw-tramites/.../validacion-ia.constants.ts`). Es la base del catálogo `tbl_CatDocumentoExpediente` (AJ-14):

| Pantalla IA | Documento | `ClaveDocumento` |
|---|---|---|
| 4 | Constancia CURP | `58` |
| 6 | Aviso de privacidad | `INTAP` |
| 7 | Identificación oficial (INE) | `08`, anverso `081`, reverso `082` |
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
- **PENDIENTE P-31:** folios sin Norte/Sur, es decir sucursal con zona NULL, REMOTA (000-0000) o inactiva (≈23 sucursales activas), y folios UEAP sin sucursal.

### 4.5 Observaciones del folio (HU-08)
- **Aceptado:** todos los documentos evaluados Correcto y sin marca de riesgo.
- **Rechazado:** algún documento Incorrecto o alguna marca de riesgo (documental o de geolocalización).
- Vacío mientras no tenga evaluaciones.

### 4.6 Estatus de auditoría del folio
- *Pendiente* al generarse la muestra.
- *En revisión* al guardar la primera evaluación.
- *Finalizado* al finalizar: todos los documentos evaluados más la respuesta de geolocalización.
- *Reabrir* (solo Coordinador A) lo regresa a *Pendiente* y conserva las evaluaciones (P-17, P-27).

### 4.7 Impacto en Consulta general (DEC-A03)
- *Folio marcado* = `Sí` si se cumple la regla actual (DEC-28: validación documental con `EsSospechoso = 1`, tipos 2 y 3) **o** si el folio tiene una marca vigente de la auditoría.
- *Observaciones marcaje* = las dos fuentes, sin repetir.
- El filtro `@p_FolioMarcado` aplica la misma regla.
- Es un `ALTER` del SP 02 en producción, con su propio script y un rollback que restaura la versión liberada.

### 4.8 Coordenadas por documento (DEC-A16)
Dos fuentes que se complementan. Por documento se toma **el último registro por fecha** (desempate por Id).
- `Geo.tbl_TramiteGeolocalizacion` (`idGeolocalizacionProceso`, `Latitud`, `Longitud`, `FechaCreacion`).
- `dbo.tbl_Bitacora_GeolocalizacionFirmas` (`ClaveDocumento`, `Geolocalizacion` como texto "latitud,longitud", `Fecha`).

| Documento | Fuente |
|---|---|
| Constancia CURP | Geo proceso 2 |
| INE (anverso y reverso) | Geo proceso 3 |
| Comprobante de domicilio y Datos de domicilio | Geo proceso 5 |
| Fotografía | Bitácora `ClaveDocumento = '31'`; **manda la bitácora**. Solo si no hay, Geo proceso 6 (siempre existe) |
| Aviso de privacidad, Video, Solicitud, DRN, Excepción de video, Enrolamiento | Bitácora de firmas con su `ClaveDocumento` (`INTAP`, `INTVD`, `01`/`68`, `34`, `14`, `96`), ligada a la pantalla IA con la tabla de §4.3 |
| Sin coordenadas en ninguna fuente | Propuesta: la fila se muestra vacía y "Sin coincidencia" (P-11c, no bloquea) |

Domicilio del AP y tolerancia de "coincide": **PENDIENTE P-10**.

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
- Los Ids de los perfiles **existentes** no coinciden entre desa y producción (§9.6). Por eso las reglas de visibilidad solo usan Ids iguales en los dos: *Auditoría* para 1, 29, 30 y 31; *Consulta general* oculta solo para 31; *Reporte de auditorías* para 1, 29 y 30. Ninguna regla nombra al 24 ni al 25. En la A.1 se decide si estas reglas viven en el front o salen de un SP (así, cambiar quién ve qué sería solo de BD).
- Asignación de usuarios (P-32b): por script, al final, en la liberación. Se piden las nóminas a Operaciones y se arma el script en la tarea 3.3. En desa se prueba con usuarios de prueba.

---

## 6. Generación de la muestra (B5): esquema

Se detalla en pseudocódigo con ejemplos en la tarea A.4 y se aprueba antes del SQL.
1. Universo del rango (§4.1) con resultado IA (§4.2) y zona (§4.4).
2. Exclusiones.
3. Rechazados: primero uno por cada tipo de documento rechazado; después se completa la cuota.
4. Aceptados: cuota por día del rango y mitad Norte / mitad Sur.
5. Al azar dentro de cada grupo.
6. Si faltan folios, orden de prioridad (DEC-A14):
   1. las exclusiones nunca se rompen;
   2. uno por tipo de documento rechazado;
   3. cuota por día;
   4. balance Norte/Sur: si una zona no alcanza, se completa con la otra zona del mismo día;
   5. si aún falta, con otro día del rango;
   6. si en todo el rango no alcanza, la muestra sale con menos folios y se avisa cuántos se lograron.
7. Bloqueo para que dos coordinadores no generen a la vez (`sp_getapplock`, como el DT).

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
| `tbl_CatDocumentoExpediente` | `IdPantalla INT` PK, `Documento VARCHAR(60) NN`, `ClaveDocumento VARCHAR(30) NULL`, `PlantillaVisor VARCHAR(20) NN`, `Orden TINYINT NN` | 11, abajo |

`ClaveDocumento` es una lista separada por comas: el expediente de un folio solo trae las claves que le tocan, así que no hace falta distinguir registro de traspaso.

| Orden | `IdPantalla` | `Documento` | `ClaveDocumento` | `PlantillaVisor` |
|---|---|---|---|---|
| 1 | 4 | Constancia CURP | `58` | DATOS |
| 2 | 6 | Aviso de privacidad | `INTAP` | PDF |
| 3 | 7 | Identificación oficial (INE) | `08,081,082` | DATOS |
| 4 | 16 | Comprobante de domicilio | `15` | IMAGEN |
| 5 | 17 | Datos de domicilio | NULL | DATOS |
| 6 | 18 | Fotografía | `31` | FOTOGRAFIA |
| 7 | 19 | Video de voluntad | `INTVD` | VIDEO |
| 8 | 23 | Solicitud | `01,68` | PDF |
| 9 | 24 | DRN | `34` | PDF |
| 10 | 25 | Formato excepción de video | `14` | PDF |
| 11 | 28 | Enrolamiento | `96` | PDF |

La plantilla de cada documento se confirma contra el Figma en la tarea B.3 (P-26); cambiarla es un `UPDATE`. `PlantillaVisor` tiene un `CHECK` con los 5 valores del visor (DATOS, FOTOGRAFIA, VIDEO, PDF, IMAGEN), porque el front elige la plantilla por ese texto. Script: `01_Calibrador_Catalogos_Auditoria.sql` (tarea 1.2).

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
| `CveSucursal`, `CveZona` | `VARCHAR(10) NULL` | Foto. `CveZona` NULL = "Sin zona" (P-31) |
| `IdEstatusAuditoria` | `TINYINT NN DEFAULT 1` FK | |
| `NominaAsignado` | `INT NULL` | |
| `RespuestaRiesgoGeo` | `BIT NULL` | NULL sin responder, 0 No, 1 Sí |

Índices: único (`RegistroTraspasoId`); (`IdMuestra`); (`NominaAsignado`, `IdEstatusAuditoria`).

**`tbl_EvaluacionDocumento`**

| Columna | Tipo | Nota |
|---|---|---|
| `IdEvaluacionDocumento` | `INT IDENTITY` PK | |
| `IdMuestraFolio` | `INT NN` FK | |
| `IdPantalla` | `INT NN` FK `tbl_CatDocumentoExpediente` | |
| `ResultadoRevision` | `BIT NN` | 1 Correcto, 0 Incorrecto |
| `IdTipoHallazgo` | `SMALLINT NULL` FK | |
| `ComentarioHallazgo` | `VARCHAR(500) NULL` | |
| `MarcaRiesgo` | `BIT NN DEFAULT 0` | |
| `Vigente` | `BIT NN DEFAULT 1` | Al reevaluar, la anterior queda en 0 (historial) |
| `NominaEvalua`, `FechaEvaluacion` | `INT NN`, `DATETIME NN` | |

`CHECK` (DEC-A04): Correcto sin hallazgo ni marca; Incorrecto con hallazgo o marca. Índice único filtrado (`IdMuestraFolio`, `IdPantalla`) `WHERE Vigente = 1`.
Calculado: estatus del documento = sin fila vigente *Pendiente*, Correcto *Evaluado*, Incorrecto *Registrado*.

**`tbl_MarcajeFolio`**

| Columna | Tipo | Nota |
|---|---|---|
| `IdMarcajeFolio` | `INT IDENTITY` PK | |
| `IdMuestraFolio` | `INT NN` FK | |
| `IdEvaluacionDocumento` | `INT NULL` FK | Marca de revisión documental |
| `IdPantallaEvidencia` | `INT NULL` FK `tbl_CatDocumentoExpediente` | Marca de geolocalización |
| `IdObservacionMarcaje` | `TINYINT NN` FK | |
| `Vigente` | `BIT NN DEFAULT 1` | |
| `NominaRegistra`, `FechaRegistro` | `INT NN`, `DATETIME NN` | |

`CHECK`: exactamente una de `IdEvaluacionDocumento` / `IdPantallaEvidencia`. Índices: (`IdMuestraFolio`, `Vigente`); único filtrado (`IdMuestraFolio`) `WHERE Vigente = 1 AND IdEvaluacionDocumento IS NULL` (una marca geo vigente por folio).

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
`AUD_MUESTRA_ACEPTADOS_DEFAULT` = 40, `AUD_MUESTRA_RECHAZADOS_DEFAULT` = 40, `AUD_DISTRIBUCION_FIN_SEMANA` = `14,13;13,14;13,13` (se confirma en la tarea A.4), `AUD_PROCESAR_RECHAZOS_EXCLUIDOS` = `026,027,494`. La tolerancia de geolocalización se agrega en la tarea C.4 (P-10).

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
| `IdDocumentoExpediente`, `TipoTramiteId` | La llave del documento es la pantalla IA (AJ-14) |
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

## 10. Historial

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
