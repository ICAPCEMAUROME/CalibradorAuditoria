# PREGUNTAS: Pedido 26021

Los números P-01…P-29 son los del DT. Del P-30 en adelante son preguntas nuevas.
Las da seguimiento el dev junto con el arquitecto.

## Abiertas

| ID | Pregunta | Quién responde | Bloquea | Mientras tanto |
|---|---|---|---|---|
| P-10 | ¿Dónde están las coordenadas del domicilio del AP y cuál es la tolerancia para "Coincide con domicilio"? | Dev con el arquitecto | La liberación (ya no frena la C.4) | Provisional desde el 2026-12-18: el domicilio es la coordenada de la Constancia CURP del folio (`Fn_DomicilioAP`, esa fila siempre coincide) y la tolerancia 200 m (`AUD_GEO_TOLERANCIA_METROS`). **2026-12-21:** el domicilio existe como texto en `EPC.Synonym_DatosEspecialista` (`CLA_EMPRESA = 3`); enfoque con Geocoding aprobado, reglas en SPEC §4.9 y tareas en `PLAN_C7.md`, con VoBo. Base de datos (C.7.2) probada en desa el 2026-12-22. El dev confirmó que la aprobación de datos personales (P-39) cubre enviar el domicilio escrito del AP a Google, y que el servidor del API sale a `maps.googleapis.com`. **2026-12-22:** probado en desa con la clave de Geocoding (claves sin restricción de aplicación, por decisión del dev). **2026-12-23:** tolerancia de 30 m. Soluciones pidió *el mismo domicilio* y el dev lo tradujo a 30 m: el mismo predio con el margen del GPS (script 29). Falta el cierre (C.7.6) |
| P-11c | Documento sin coordenadas en ninguna fuente: ¿fila vacía y "Sin coincidencia"? | Analista funcional | No | Así |
| P-25 | Visor sin descarga: ¿basta con quitar botones y menú contextual? | Analista funcional | No | Así |
| P-26 | Revisar el Figma contra las pantallas al llegar al front | Dev | No | Se revisa en cada fase de front |
| P-35 | Los Ids de perfil difieren entre desa y producción (SPEC §9.6). El script 05 de HU-01 dio el menú Calibrador al **25 por Id**: en producción es COORDINADOR DE MESA VALIDACION DOCUMENTAL y OPERACIONES SUPERVISOR es el 24. ¿Quién debe ver Calibrador en producción? Revisar `bo.tbl_MenuPerfilesUsuario` del menú `calibrador` en producción | Dev con Operaciones | No bloquea 26021 (sus reglas no usan 24 ni 25). Afecta a Consulta general en producción | En pausa por decisión del dev (2026-12-11) |

### Detalle de P-04 (resuelta, se conserva como referencia)
**De dónde viene:** la HU-04 pide que la muestra cumpla **al mismo tiempo**:
1. N aceptados y M rechazados (configuración; por default 40 y 40);
2. repartidos por día del rango (fin de semana: 14/13/13);
3. aceptados mitad Norte y mitad Sur;
4. al menos un rechazado por cada tipo de documento;
5. sin folios de AP marcados ni rechazos PROCESAR.

**El problema:** con datos reales no siempre alcanza.
- *Ejemplo 1:* el sábado tocan 14 aceptados (7 Norte y 7 Sur), pero ese día solo hubo 3 aceptados de Norte.
- *Ejemplo 2:* tocan 40 rechazados, pero en todo el rango solo hubo 25.
- *Ejemplo 3:* hay 9 tipos de documento con rechazos y tocan 13 rechazados el domingo.

**Qué se decide:** cuando no se pueden cumplir todas, cuál se cumple primero y cómo se rellena.

**Propuesta:**
1. Exclusiones (nunca se rompen).
2. Uno por tipo de documento rechazado.
3. Cuota por día.
4. Norte/Sur.
5. Si falta en una zona, se completa con la otra zona del mismo día.
6. Si aún falta, con otro día del rango.
7. Si en todo el rango no alcanza, la muestra sale con menos folios y se avisa cuántos se lograron.

---

## Resueltas

| ID | Resolución | Fecha | En SPEC |
|---|---|---|---|
| P-01 | Regla de 60 días fuera del proyecto; la marca es por folio | 2026-12-09 | DEC-A05 |
| P-02 | No aplica (era del ambiente del arquitecto) | 2026-12-09 | — |
| P-03 | Resultado IA: último registro por documento; 2 = aceptado; 4 y 5 = rechazado; 1 y 3 = fuera (ver P-30); pantallas de firma incluidas | 2026-12-10 | §4.2 |
| P-06 | Norte/Sur sale de `tbl_Catalogo_Sucursales` → `tbl_Catalogo_Zonas` (solo NORTE y SUR activas), no de SAFRETCA. Queda P-31 | 2026-12-10 | §4.4 |
| P-07 | No hay festivos automáticos: el coordinador elige el rango | 2026-11-23 (sesión) | AJ-12 |
| P-08 | Todos los calibradores salen disponibles | 2026-12-09 | AJ-11 |
| P-09 | El historial lista las reutilizaciones | 2026-11-23 (sesión) | — |
| P-12 | `IdOrigenTramite` 1 o NULL = APK, 2 = UEAP (= PCO) | 2026-12-10 | DEC-A06 |
| P-13 | Todos los documentos pasan por la IA | 2026-12-09 | §4.3 |
| P-14 | Un usuario, un perfil; mismo mecanismo de PCO. Queda P-32 | 2026-12-10 | §5 |
| P-15 | Mismos Ids en todos los ambientes | 2026-12-09 | DEC-A08 |
| P-16 | Esquema `Calibrador` | 2026-12-08 | AJ-01 |
| P-17 | Al reabrir se conservan las evaluaciones | 2026-11-23 (sesión) | §4.6 |
| P-19 | Basta con el filtro de pantalla (riesgo aceptado: el API no valida perfil) | 2026-12-09 | AJ-09 |
| P-20 | Datos capturados: mismas fuentes que `ISpu_EvaluarResultado`; script: `Sps_Video_ObtieneScript` | 2026-12-09 | §4.3 |
| P-21 | Sí hay acceso a `ICAP_Documental` (por SP entre bases). Queda P-21b | 2026-12-09 | §4.3 |
| P-22 | *En revisión* al guardar la primera evaluación | 2026-11-23 (sesión) | AJ-10 |
| P-23 | La app `calibrador` existe (HU-01/02 en producción) | 2026-12-08 | — |
| P-24 | Librería libre (Leaflet + OpenStreetMap); Operaciones tiene internet. **Se reabre el 2026-12-14 en P-39:** la empresa tiene cuenta de Google | 2026-12-10 | DEC-A09 |
| P-27 | Reabrir regresa a *Pendiente*, sin estatus nuevo | 2026-11-23 (sesión) | §4.6 |
| P-28 | Documentos = pantallas con registro en `tbl_ValidacionIA` del folio. Confirmado el 2026-12-14: lo que no se envió a la IA no se lista | 2026-12-09 | AJ-14 |
| P-29 | Cancelado = `EstatusId >= 90` | 2026-12-09 | DEC-A07 |
| P-04 | Orden de reglas cuando no alcanzan los folios: la propuesta de arriba. La HU pide "balance" Norte/Sur: si una zona no alcanza, se completa con la otra | 2026-12-10 | DEC-A14, §6 |
| P-11 | Coordenadas por documento: se complementan Geo (procesos 2, 3, 5, 6) y la bitácora de firmas; último registro por fecha. Queda P-11b. **Cambia el 2026-12-18:** la Constancia CURP sale de la bitácora `58` con Geo 2 de respaldo, porque Geo 2 cubría 900 folios y la bitácora 16,462 (último mes en producción). La `58` trae registros sin coma (915), que se leen igual; conviene avisar a quien la escribe | 2026-12-10 | DEC-A16, §4.8 |
| P-21b | `ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle` devuelve la carpeta (`Path`) y el nombre del archivo (`Mascara`), corregido el 2026-12-14; la cuenta del API tiene permiso sobre el share | 2026-12-10 | §4.3 |
| P-30 | Folio con algún documento en estado 3 queda **fuera**, aunque el calibrador lo haya aceptado (corrige la respuesta anterior del mismo día) | 2026-12-10 | DEC-A13, §4.2 |
| P-32 | Administrador ve todo; perfiles 2, 3 y 25 solo Consulta general; Coordinador A y B ven Consulta general y Auditoría; Calibrador solo Auditoría. Queda P-32b | 2026-12-10 | DEC-A15, §5 |
| P-11b | Manda la bitácora de firmas: foto (`31`, respaldo Geo 6), video (`INTVD`), aviso (`INTAP`) y firmas por `ClaveDocumento` ligada a la pantalla IA | 2026-12-10 | §4.8 |
| P-32b | Usuarios a los perfiles nuevos por script, al final en la liberación, con las nóminas que se pidan a Operaciones | 2026-12-10 | §5, tarea 3.3 |
| P-33 | Enrolamiento = pantalla 28. La 26 es un error del enum de PCO: se corrige en este pedido (tarea B.6). La 29 (biométrico) se ignora | 2026-12-10 | §4.3 |
| P-05 | Registro: `tbl_PROCESAR_RespuestaOP10`, rechazo si `ResultadoOperacion = '02'`, clave en `IdMotivos`. Traspaso: `tbl_Procesar_RespuestaCertificadoTraspasos`, rechazo si `codigoRespuesta = '02'`, clave en `Motivo`. Cualquier rechazo con esas claves excluye | `IdMotivos` y `Motivo` traen una sola clave | 2026-12-10 | §4.1 |
| P-34 | No existe ningún registro con la pantalla 26. APK registra el enrolamiento en la 28; UEAP no lo registraba por el error del enum. Folios UEAP previos a la corrección salen sin Enrolamiento, sin regla especial | 2026-12-10 | §4.3 |
| P-36 | Cada documento lleva su propio resultado IA. Pantalla 4 = constancia y datos de CURP; pantalla 7 = INE `081`, `082` y sus datos; los datos se comparan con la lógica de `ISpu_EvaluarResultado`. Solo domicilio tiene pantalla de datos (17) | 2026-12-14 | §4.3, §10.B |
| P-37 | "INE Anv - Rev" no se incluye: no está en el mockup. Quedan 14 documentos | 2026-12-14 | §10.B |
| P-18 | Vacío sin evaluaciones o evaluado a medias sin nada incorrecto; *Rechazado* en cuanto haya un Incorrecto o una marca; *Aceptado* con todo Correcto y geolocalización *No* (VoBo del dev) | 2026-12-14 | §4.5, §10.D |
| P-38 | En documental la INE es una sola clave, `08`: `Consecutivo` 1 = anverso, 2 = reverso. `081` y `082` solo existen en ValidacionIA (clave + consecutivo) | 2026-12-14 | §4.3, §10.B |
| P-31 | Sin corrección del catálogo: en la muestra, los folios sin zona tienen una parte proporcional de los aceptados. En pantalla se omite la zona (y la sucursal en UEAP); en el reporte la celda va vacía | 2026-12-15 | DEC-A18, §4.4, §6 |
| P-40 | Solo cuentan los rechazos definitivos: un folio recuperado o recapturado que termina aceptado es aceptado (Carolina Mtz, Soluciones). Confirma DEC-A01 | 2026-12-16 | §4.2 |
| P-42 | Los folios se asignan solo a calibradores (perfil 31). La HU-04 habla solo de calibradores; la presentación y la estimación (B8) hablaban de coordinadores y calibradores. Decisión del dev; sin confirmar con Soluciones | 2026-12-17 | §10.A |
| P-41 | Los folios cancelados por la IA (primer intento o recapturas agotadas) entran como Rechazados; con expediente incompleto se muestra lo capturado hasta entonces | 2026-12-16 | DEC-A19 |
| P-39 | Google Maps. La cuenta la paga la empresa y los datos personales están aprobados (dev, 2026-12-18). Claves de desa y producción y Map ID creados. Las claves no se commitean: se ponen en `libs/environments` al compilar. Falta comprobar la salida a internet desde Operaciones (se ve al probar el mapa) | 2026-12-18 | DEC-A09 |
