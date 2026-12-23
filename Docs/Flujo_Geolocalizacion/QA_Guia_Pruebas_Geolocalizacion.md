# Auditoría › Geolocalización y cierre: recorrido completo en desa

Pedido 26021, tareas C.5 a C.7. De un expediente a un folio finalizado, reabierto y finalizado otra vez. Los datos son reales. **Recorrido hecho por el dev el 2026-12-18; domicilio real del AP probado el 2026-12-23.**

**Reglas:**
- El **domicilio del AP** es el de RH (último registro de la nómina en la empresa 3). Al abrir la pestaña, el API lo convierte en coordenadas con Google y lo guarda 30 días; mientras no cambie, no se vuelve a consultar.
- *Coincide con domicilio* significa **30 metros o menos** entre la captura y el domicilio (`AUD_GEO_TOLERANCIA_METROS`): el mismo predio con el margen del GPS.
- Si Google solo ubica la calle, se compara desde el punto de la calle y la tarjeta avisa *Ubicación aproximada (calle)*. Si solo ubica la colonia, el CP o nada, o la nómina no está en RH, todo dice *Sin domicilio registrado*.
- El **mapa** necesita la clave de Google en `libs/environments`; sin ella dice *El mapa no está configurado.* El domicilio necesita además la clave de Geocoding en el `appsettings.json` del API.

## Antes

Una muestra generada y asignada (`QA_Guia_Pruebas_RevisionDocumental.md`, secciones 0 a 2). `QA_Reiniciar_Muestras.sql` también borra las marcas de geolocalización y la bitácora del domicilio, pero **no** el domicilio guardado: un AP consultado en los últimos 30 días sale `GUARDADO` desde la primera apertura. Para forzar otra consulta a Google, solo en desa: `DELETE Calibrador.tbl_DomicilioAP WHERE NominaAP = <nómina del AP>`.

## 1. Consultar

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| C-01 | *Auditar* un folio y abrir *Geolocalización de documentos* | Tabla con los documentos del expediente, sin los tres de datos: fecha, hora, coordenadas y coincidencia | |
| C-02 | Revisar la columna de coincidencia | *Coincide con domicilio* solo en las filas a 30 m o menos; las demás, *Sin coincidencia* | |
| C-03 | Un documento sin captura | Fila sin fecha ni coordenadas y *Sin coincidencia* | |
| C-04 | Elegir otra fila | La tarjeta muestra la captura de ese documento junto al domicilio | |

## Domicilio del AP (C.7)

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| D-01 | Abrir *Geolocalización* de un folio cuyo AP no se ha consultado en 30 días | La tarjeta muestra las coordenadas del domicilio; en la bitácora, `UBICADO` o `CALLE` con `ConsultoGoogle = 1` | |
| D-02 | Volver a abrir la pestaña del mismo folio | Lo mismo que en D-01; en la bitácora, `GUARDADO` con `ConsultoGoogle = 0` | |
| D-03 | Un AP con resultado `CALLE` | La tarjeta dice *Ubicación aproximada (calle)*; con `UBICADO` no aparece | |
| D-04 | Pegar las coordenadas del domicilio en Google Maps | El punto cae en la dirección de RH (`Calibrador.tbl_DomicilioAP.Direccion`) o, con `CALLE`, sobre esa calle | |
| D-05 | Un AP sin domicilio en RH, o con resultado `COLONIA` o `SIN_RESULTADO` (si hay alguno en desa) | Todas las filas dicen *Sin domicilio registrado*; la pestaña se puede responder y finalizar | |

Bitácora: `SELECT TOP 10 Fecha, NominaAP, Resultado, ConsultoGoogle, Detalle FROM Calibrador.tbl_BitacoraDomicilioAP ORDER BY IdBitacoraDomicilioAP DESC`. Se agrega un renglón cada vez que se abre la pestaña. Un `ERROR` se reporta con su `Detalle`. Los casos que desa no tiene (D-05) se prueban sin guardar nada con `Pruebas/FlujoC/C7_Pruebas.sql`.

## Mapa (C.6)

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| M-01 | Abrir *Geolocalización* con la clave puesta | Mapa con las etiquetas *Domicilio AP* (naranja) y *Evidencia* (verde) unidas por una línea naranja punteada, el círculo de 30 m y *A N m del domicilio* | |
| M-02 | Elegir una fila lejana y una cercana | Los puntos se mueven sin recargar el mapa; con los puntos muy juntos, una etiqueta queda arriba y otra abajo, sin taparse | |
| M-03 | Elegir un documento sin captura | Solo el domicilio y sin distancia | |
| M-04 | Folio sin domicilio registrado | Solo la captura, sin círculo; si tampoco hay captura, *Sin coordenadas que mostrar.* | |
| M-05 | Clave vacía y después una inventada | *El mapa no está configurado.* y *Google rechazó la clave del mapa.*; se puede marcar y finalizar | |

Comparar la distancia con `DistanciaMetros` de `Calibrador.Sps_GeolocalizacionFolio`.

## 2. Responder y marcar

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| C-05 | Con documentos sin evaluar o sin responder | *Finalizar auditoría* deshabilitado | |
| C-06 | Elegir *No* | *Geolocalización confirmada.*; se guarda al elegirlo | |
| C-07 | Elegir *Sí* sin guardar | *Finalizar auditoría* se deshabilita | |
| C-08 | *Guardar Marcaje* sin observación | *Selecciona la observación del marcaje.* | |
| C-09 | Elegir una fila y una observación, y guardar | *Marcaje guardado.*; aparece el marcaje con la evidencia, la etiqueta *Marcado* y el renglón en *Hallazgos* | |
| C-10 | Cambiar a *No* | Se quita el marcaje; las marcas de la revisión documental se conservan | |

## 3. Finalizar y reabrir

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| C-11 | Con todo evaluado y respondido, *Finalizar auditoría* y confirmar | *Auditoría finalizada.*; regresa a la bandeja con estatus *Finalizado* | |
| C-12 | Volver a entrar al folio | Solo lectura: no se puede evaluar ni responder | |
| C-13 | Con perfil 30 o 31 | No aparece *Reabrir* | |
| C-14 | Con perfil 29 o 1, *Reabrir* y confirmar | *Folio reabierto.*; estatus *Pendiente* con evaluaciones, respuesta y calibrador | |
| C-15 | Entrar y *Finalizar auditoría* sin cambiar nada | Finaliza | |

Evidencia en BD: `Calibrador.tbl_MarcajeFolio` (la marca de geolocalización no tiene `IdEvaluacionDocumento`; las anteriores quedan con `Vigente = 0`), `tbl_MuestraFolio.RespuestaRiesgoGeo` y `tbl_BitacoraEstatusFolio` (`FINALIZAR`, `REABRIR`). Las reglas se prueban sin guardar nada con `Pruebas/FlujoC/C4_Pruebas.sql` y `C7_Pruebas.sql`.

Para reportar un hallazgo: captura, perfil, folio, número de caso, qué esperaban y qué vieron.
