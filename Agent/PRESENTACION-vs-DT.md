# Sesión de soluciones (2026-11-23) vs. DT

**Fuente:** `Docs/26021-Presentacion/` (grabación de 44 min y `transcripcion.txt`). Se revisaron la transcripción completa y 24 cuadros del video. Los mockups eran HTML de demostración; su selector rápido de usuario no aplica.

## Preguntas del DT que respondió la sesión
| P-xx | Lo que se dijo o se vio | Minuto |
|---|---|---|
| P-22 | Pasa a *En revisión* al guardar la primera evaluación; se ve en el encabezado, en Generación de muestreo y en el reporte | 26:54–27:29 |
| P-17 | Al reabrir "se queda guardado todo lo que yo evalué" | 02:56, 40:42 |
| P-27 | Al reabrir vuelve a *Pendiente* | 02:47, 40:30 |
| P-09 | El historial lista la reutilizada ("En curso") y las demás ("Histórico") | 15:22–16:30 |
| P-07 | El coordinador elige el rango a mano (día vencido, fin de semana, festivo) | 06:07–08:08 |
| Supuesto 6 | Una sola respuesta Sí/No de geolocalización por folio | 41:17–42:16 |
| E4 | La evidencia del marcaje es la fila seleccionada; al volver a guardar se reemplaza | 38:50–39:17 |
| Etiqueta AP | La marca es por folio, no se hereda a otros folios del AP; si se repite la observación se muestra una vez | 32:57, 33:42, 34:26 |
| P-06 | El reporte muestra Zona Norte/Sur | 21:05 (imagen) |

## Confirmado sin cambios
- Indicadores informativos; la consulta se lanza al completar las dos fechas.
- Default 80 folios (40/40); en la sesión se editó a 60/60.
- Reparto en partes iguales entre coordinadores y calibradores.
- Reporte solo para coordinadores, con filtros, Excel y 8 columnas. Operaciones lo comparte con Contraloría.
- El calibrador ve solo sus folios (actuales e históricos).
- Visor con las mismas comparativas que Backoffice.
- Finalizar exige todos los documentos y la respuesta de geolocalización; después no se edita.
- Reabrir solo para Coordinador A.

## Diferencias y cómo quedaron
| # | Presentación | DT / HU | Decisión |
|---|---|---|---|
| 1 | Calibrador ve el botón de Generación de muestreo **deshabilitado** | DT A3 sin precisar | Deshabilitado (DEC-A12) |
| 2 | El número de documentos depende del tipo de trámite y de cancelaciones | Catálogo por tipo de trámite | Documentos = pantallas en `tbl_ValidacionIA` (P-28) |
| 3 | Con Incorrecto, los campos son "opcionales entre sí" | HU: hallazgo o marca obligatorio | Se mantiene la HU (DEC-A04) |
| 4 | Al finalizar regresa a Muestreo diario | DT: solo lectura | Regresa a la bandeja (DEC-A12) |
| 5 | En el historial la reutilizada conserva el periodo original | HU y DT: periodo actual | HU y DT (mockup inconsistente) |
| 6 | El modal Editar no muestra "Máximo N disponibles" | HU sí | HU |
| 7 | Botón "← Ir a Generación de muestreo" en el reporte | No está en el DT | Se agrega (DEC-A12) |
| 8 | Punto verde de disponibilidad en la asignación | P-08 | Todos disponibles (P-08) |

## No se trató en la sesión
ProceSAR, AP de riesgo, coordenadas por documento y domicilio del AP, acceso a archivos del expediente, librería de mapas, regla de 60 días.
