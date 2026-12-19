# Auditoría › Geolocalización y cierre: recorrido completo en desa

Pedido 26021, tarea C.5. De un expediente a un folio finalizado, reabierto y finalizado otra vez. Los datos son reales. **Recorrido hecho por el dev el 2026-12-18.**

**Provisional hasta que se responda la P-10:**
- El **domicilio del AP** es la coordenada de la Constancia CURP del mismo folio: esa fila siempre sale *Coincide con domicilio*.
- *Coincide* significa 200 metros o menos.
- El **mapa** (casos M, probado por el dev el 2026-12-18) necesita la clave de Google en `libs/environments`; sin ella dice *El mapa no está configurado.*
- El *Reporte de auditorías* sigue con datos de ejemplo (flujo D).

## Antes

Una muestra generada y asignada (`QA_Guia_Pruebas_RevisionDocumental.md`, secciones 0 a 2). `QA_Reiniciar_Muestras.sql` también borra las marcas de geolocalización.

## 1. Consultar

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| C-01 | *Auditar* un folio y abrir *Geolocalización de documentos* | Tabla con los documentos del expediente, sin los tres de datos: fecha, hora, coordenadas y coincidencia | |
| C-02 | Revisar la fila *Constancia CURP* | Coincide con el domicilio; si no tiene captura, todas las filas dicen *Sin domicilio registrado* | |
| C-03 | Un documento sin captura | Fila sin fecha ni coordenadas y *Sin coincidencia* | |
| C-04 | Elegir otra fila | La tarjeta muestra la captura de ese documento junto al domicilio | |

## Mapa (C.6)

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| M-01 | Abrir *Geolocalización* con la clave puesta | Mapa con las etiquetas *Domicilio AP* (naranja) y *Evidencia* (verde) unidas por una línea naranja punteada, el círculo de 200 m y *A N m del domicilio* | |
| M-02 | Elegir una fila lejana, una cercana y la *Constancia CURP* | Los puntos se mueven sin recargar el mapa; en la CURP una etiqueta queda arriba del punto y otra abajo, sin taparse, y dice *A 0 m* | |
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

Evidencia en BD: `Calibrador.tbl_MarcajeFolio` (la marca de geolocalización no tiene `IdEvaluacionDocumento`; las anteriores quedan con `Vigente = 0`), `tbl_MuestraFolio.RespuestaRiesgoGeo` y `tbl_BitacoraEstatusFolio` (`FINALIZAR`, `REABRIR`). Las reglas se prueban sin guardar nada con `Pruebas/FlujoC/C4_Pruebas.sql`.

Para reportar un hallazgo: captura, perfil, folio, número de caso, qué esperaban y qué vieron.
