# Plan C.4 y C.6: geolocalización real, cierre del folio y mapa con Google Maps

**Objetivo:** que el calibrador vea dónde se capturó cada documento frente al domicilio del AP, marque riesgo, finalice y el coordinador reabra, todo con datos reales. El domicilio del AP y la tolerancia quedan dummy hasta que se responda la P-10. Cubre HU-07 y Reabrir de HU-04. Se trabaja en un chat nuevo.

**Aprobado por el dev el 2026-12-18** (proyecto de GCP, ahorro de costos, D-C1 a D-C3 y tareas). Cada tarea se sigue mostrando antes de escribirla donde así se indica (C.4.2: VoBo del pseudocódigo antes del SQL).

## Estado (2026-12-18)
**C.4.1 a C.4.5 y C.5 ✅ en desa. C.6 ✅ en desa. Plan terminado.** Las claves van en `libs/environments` sin commitear y manda el build del shell. Las secciones de abajo son el plan como se aprobó. Lo que cambió al construirlo:
- La Constancia CURP sale de la bitácora `58` con Geo 2 de respaldo, también para el domicilio dummy (VoBo tras el censo).
- Función nueva `Fn_CoordenadasFolio` (script 30): la regla vive ahí y `Fn_DomicilioAP` la usa.
- El script 17 no cambió: ya leía datos reales desde la B.4. `QA_Reiniciar_Muestras.sql` tampoco: ya borraba las marcas.
- Los campos nuevos del API (D-C3) pasan a C.6 junto con el front.

## Contexto para arrancar limpio
- Leer primero `Agent/CLAUDE.md`, SPEC §4.8 y §10.C (contrato congelado de la C.1) y la fila C.4/C.6 de `Agent/PLAN.md`.
- Los SPs 21 a 24 son esqueletos con folios de ejemplo 1 a 80; el front de C.3 ya está y `features/auditoria/ui/mapa-evidencia` es un texto fijo.
- Scripts nuevos a partir del 29. Front en `apps/calibrador`, rama `feature/calibrador-auditoria`.
- GCP: la cuenta compartida usa Maps en producción y no hay ambiente de pruebas. Tiene un proyecto con Distance Matrix y Geocoding y otro con Maps JavaScript API.

## Proyecto de GCP
- **Crear un proyecto nuevo** (ej. `pco-calibrador-maps`) en la misma cuenta de facturación. Así el tope de uso que pongamos no frena las apps de producción que ya usan Maps, el gasto se ve aparte en la factura y la clave se puede revocar sin afectar a nadie.
- **No usar el proyecto de Distance Matrix y Geocoding:** es un uso de servidor distinto y no necesitamos esas APIs.
- **Si no dejan crear proyectos:** usar el de Maps JavaScript con una **clave propia**. Nunca compartir la clave de la otra app.

## Ahorro de costos
- **Solo Maps JavaScript API**, una carga de mapa por folio al abrir la pestaña *Geolocalización*. Al cambiar de fila se mueven los puntos sin volver a cargar el mapa: es gratis.
- **Sin Geocoding ni Distance Matrix:** las coordenadas ya están en BD y la distancia la calcula SQL con `geography::STDistance`.
- **Volumen:** unos 80 folios al día, menos de 2 000 cargas al mes, dentro del uso gratuito mensual de Dynamic Maps. Hay que confirmar el tope vigente en la consola.
- **Topes:** cuota diaria de cargas en el proyecto (ej. 300) para que nunca se cobre de más, y alerta de presupuesto (la alerta avisa, no detiene el cobro).
- **Claves:** una de desa y una de producción, cada una limitada a los dominios de PCO y solo a Maps JavaScript API. El Map ID es gratis y permite los marcadores avanzados.

## Decisiones aprobadas
- **D-C1 Domicilio dummy:** una sola función `Fn_DomicilioAP(@RegistroTraspasoId)` devuelve las coordenadas de la Constancia CURP del folio, marcada `-- PENDIENTE (P-10)`. Cuando respondan, solo cambia esa función.
- **D-C2 Tolerancia dummy:** parámetro `AUD_GEO_TOLERANCIA_METROS = 200`. `Coincide = 1` (etiqueta roja) si la distancia es menor o igual a la tolerancia: capturar en casa del AP es el riesgo.
- **D-C3 Indicadores del mapa:** agregar `ToleranciaMetros` al RS2 y `DistanciaMetros` al RS3, al final, para dibujar el círculo de tolerancia y la distancia sin cálculos en el front. Cambia el contrato congelado: hay que ajustar el modelo del API y del front.

## Tareas
- **C.4.1 Verificación (solo lectura):** `Pruebas/FlujoC/C4_Verificacion_Coordenadas.sql`, un censo de las fuentes de §4.8 por documento, con folios sin coordenadas y texto mal formado en la bitácora. Lo corres tú y me pasas los result sets.
- **C.4.2 Pseudocódigo en SPEC §4.8 y §10.C** con ejemplos (D-C1 a D-C3), para VoBo antes de escribir SQL.
- **C.4.3 Coordenadas reales:** script nuevo con `Fn_DomicilioAP` y el parámetro; 21 `Sps_GeolocalizacionFolio` con las coordenadas de §4.8, la coincidencia y *Sin domicilio registrado*. Cada script con rollback y su fila en MANIFIESTO.
- **C.4.4 Escritura real:** 22 marcaje (transacción, la marca anterior a `Vigente = 0`, `RespuestaRiesgoGeo`); 23 finalizar (folio bloqueado, revalida y escribe `FINALIZAR`); 24 reabrir (a *Pendiente* y `REABRIR`); 17 revisado (`PuedeFinalizar`, `Marcado` y el renglón de la marca geo en RS5).
- **C.4.5 Pruebas:** `C4_Pruebas.sql` dentro de una transacción con rollback, y `QA_Reiniciar_Muestras.sql` cubre la marca geo.
- **C.6.1 GCP (lo haces tú):** proyecto, las dos claves restringidas, el Map ID, la cuota y la alerta; las respuestas se anotan en P-39.
- **C.6.2 Front:** `mapa-evidencia` carga Maps con el cargador oficial (sin dependencia nueva) una sola vez. Pinta el punto del domicilio, el de la evidencia (rojo si coincide), el círculo de tolerancia y la distancia. Si falla, la tabla sigue funcionando. La clave va en `libs/environments` por ambiente.
- **C.5 Recorrido en desa:** evaluar, responder, finalizar, ver en solo lectura, reabrir y finalizar otra vez; guía en `Docs/Flujo_Geolocalizacion/`.

## Riesgos
- No hay GCP de pruebas: desa usa la cuenta de producción, por eso los topes y las claves separadas.
- Si P-10 trae el domicilio como texto, habría que geocodificarlo una vez y guardarlo (Geocoding), no en cada consulta.
