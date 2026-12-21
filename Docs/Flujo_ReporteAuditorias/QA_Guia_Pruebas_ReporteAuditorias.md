# Auditoría › Reporte de auditorías: recorrido completo en desa

Pedido 26021, tarea D.5. De una marca puesta en el expediente a lo que se ve en el reporte y en Consulta general. Los datos son reales. **Recorrido hecho por el dev el 2026-12-21.**

El reporte y el Excel traen **NSS**: no adjuntar capturas ni archivos con datos personales fuera del equipo.

## Antes

Una muestra generada, asignada y con folios en distintos estados (guías de `Docs/Flujo_RevisionDocumental/` y `Docs/Flujo_Geolocalizacion/`): uno sin revisar, uno con un documento Incorrecto o marcado, uno finalizado todo Correcto con geolocalización *No*. El script 32 ejecutado.

## 1. Entrar

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| P-01 | Con perfil 29, 30 o 1, *Reporte Detallado* y botón *Reporte de auditorías* | Abre sin filtros, con la muestra más reciente primero | |
| P-02 | Con perfil 31 | No aparece el botón; escribiendo la URL sale *Tu perfil no tiene acceso al Reporte de auditorías.* | |
| P-03 | *Generación de muestreo* › *Ver Reporte de Auditorías* | Abre el mismo reporte | |
| P-04 | *Ir a Generación de muestreo* (solo quien puede generar) | Regresa y queda marcada la pestaña *Auditoría* | |

## 2. Tabla y filtros

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| P-05 | Revisar las columnas | Periodo de muestra, Folio, fecha de solicitud, Zona, Sucursal, NSS, Observaciones y Estatus; vacíos con `—` | |
| P-06 | Comparar un folio APK y uno UEAP con su expediente | Misma zona y sucursal; UEAP sin sucursal sale `—` | |
| P-07 | Ver los tres folios preparados | Sin revisar: `—`; con Incorrecto o marca: *Rechazado*; finalizado todo Correcto y *No*: *Aceptado* | |
| P-08 | Filtrar por *Aceptado*, *Rechazado* y por cada estatus | Solo lo pedido; el total coincide con la consulta de abajo | |
| P-09 | Filtrar por un rango de fechas de solicitud | Solo folios de esas fechas, con ambos días incluidos | |
| P-10 | Solo una de las dos fechas | *Selecciona la fecha desde y la fecha hasta.* | |
| P-11 | Ordenar por cada columna, en los dos sentidos | Ordena todo el resultado, no solo la página | |
| P-12 | Cambiar de página y de tamaño (10, 25, 50, 100) | El total no cambia y no se repiten folios | |
| P-13 | Un filtro sin resultados y *Limpiar filtros* | *No se encontraron resultados* y *Exportar a Excel* deshabilitado; al limpiar vuelve todo | |

## 3. Excel

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| P-14 | Con un filtro y un orden puestos, *Exportar a Excel* | Las 8 columnas en el orden de la tabla y **todos** los folios filtrados, no solo la página | |
| P-15 | Abrir el archivo | Folio y NSS completos como texto, con sus ceros a la izquierda | |

## 4. Marcas en Consulta general

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| P-16 | Marcar al asesor en un documento del folio y consultarlo por folio en *Consulta general* | *Folio marcado* = Sí, con la observación elegida | |
| P-17 | Agregar la marca de geolocalización con otra observación, y luego con la misma | Las dos observaciones separadas por coma; la repetida sale una vez | |
| P-18 | Filtro *Folio marcado* = Sí y = No | El folio sale con Sí y no sale con No | |
| P-19 | Quitar las marcas (guardar el documento *Correcto* y responder *No*; si el folio está finalizado, *Reabrir* antes) | *Folio marcado* vuelve a lo que era antes | |
| P-20 | Exportar *Consulta general* | Las mismas columnas de siempre | |

## Consulta para comparar (solo lee)

```sql
-- Total del reporte sin filtros y por estatus
SELECT IdEstatusAuditoria, COUNT(*) AS Folios
FROM ICAP_Afiliacion.Calibrador.tbl_MuestraFolio
GROUP BY IdEstatusAuditoria WITH ROLLUP;

-- Con rango de fechas de solicitud (ajustar; el segundo límite es el día siguiente)
SELECT COUNT(*) AS Folios
FROM ICAP_Afiliacion.Calibrador.tbl_MuestraFolio
WHERE FechaFirmaSolicitud >= '20261201' AND FechaFirmaSolicitud < '20261216';
```

Para *Aceptado* y *Rechazado* se compara folio por folio contra el expediente; la regla se prueba con `Pruebas/FlujoD/D4_Pruebas.sql` (deshace lo que escribe).

Para reportar un hallazgo: captura sin datos personales, perfil, folio, número de caso, qué esperaban y qué vieron.
