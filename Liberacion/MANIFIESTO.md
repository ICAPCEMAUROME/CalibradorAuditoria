# Manifiesto de liberación – Pedido 26021, Calibrador › Auditoría

Inventario de todo lo que se entrega al equipo de liberaciones. Se llena en el mismo paso en que se escribe cada objeto (`Agent/PLAN.md`).

- Rama `feature/calibrador-auditoria` en API y front.
- Scripts de BD con numeración propia desde **01**, uno por acción, cada uno con su rollback. El rollback **nunca borra el esquema `Calibrador`**: lo creó Reporte Detallado y ahí vive `Sps_ReporteDetallado`.
- Compilados esperados: API, micro app `calibrador` y micro app `fcw-tramites` (tarea B.6). El shell no cambia.

## Estructura del paquete
```
Liberacion/
├─ MANIFIESTO.md
├─ Scripts/      scripts SQL en orden de ejecución (NN_Descripcion.sql)
├─ Rollback/     reversa de cada script (NN_Descripcion_Rollback.sql)
└─ Compilados/   builds generados por el dev
```

## Base de datos (`ICAP_Afiliacion`)
| Orden | Script | Objeto | Tipo | Acción | Rollback | Tarea | Estado |
|---|---|---|---|---|---|---|---|
| 01 | `01_Calibrador_Catalogos_Auditoria.sql` | `Calibrador.tbl_CatEstatusAuditoria` (3), `tbl_CatTipoHallazgo` (20), `tbl_CatObservacionMarcaje` (6), `tbl_CatDocumentoExpediente` (11) | Tablas + datos | NUEVO (si no existen; Ids fijos; re-ejecutable). UTF-8 con BOM | `01_Calibrador_Catalogos_Auditoria_Rollback.sql` (después del rollback de las tablas de negocio) | 1.2 | ✅ ejecutado en desa (2026-12-11) |
| 02 | `02_Parametros_Auditoria.sql` | `dbo.tbl_Catalogo_Parametros`: `AUD_MUESTRA_ACEPTADOS_DEFAULT`, `AUD_MUESTRA_RECHAZADOS_DEFAULT`, `AUD_DISTRIBUCION_FIN_SEMANA`, `AUD_PROCESAR_RECHAZOS_EXCLUIDOS` | Datos | NUEVO (insert por clave; re-ejecutable). UTF-8 con BOM | `02_Parametros_Auditoria_Rollback.sql` | 1.2 | ✅ ejecutado en desa (2026-12-11) |
| 03 | `03_Calibrador_Tablas_Auditoria.sql` | `Calibrador.tbl_ConfiguracionMuestra`, `tbl_Muestra`, `tbl_MuestraFolio`, `tbl_EvaluacionDocumento`, `tbl_MarcajeFolio`, `tbl_BitacoraEstatusFolio` | Tablas | NUEVO (si no existen; re-ejecutable). Llaves, `CHECK` e índices (2 únicos filtrados: requieren `QUOTED_IDENTIFIER` y `ANSI_NULLS` ON, el script los fija). UTF-8 con BOM. Depende del 01 | `03_Calibrador_Tablas_Auditoria_Rollback.sql` (antes del rollback del 01; borra también los datos) | 1.3 | ✅ ejecutado y probado en desa (2026-12-11) |

## API – `Api_PlataformaComercialOperativa`
| Archivo / componente | Acción | Tarea | Estado |
|---|---|---|---|

## Front – `PlataformaComercialOperativa`
| Proyecto / archivo | Acción | Tarea | Estado |
|---|---|---|---|

## Historial
| Fecha | Cambio | Tarea |
|---|---|---|
| 2026-12-11 | Manifiesto propio del pedido, separado del de Reporte Detallado; numeración desde 01 | 0.5 |
| 2026-12-11 | Scripts 01 (catálogos de Auditoría con Ids fijos; `CHECK` de `PlantillaVisor` y `UNIQUE` en hallazgos y observaciones) y 02 (4 parámetros `AUD_*`) con sus rollbacks. Escritos, pendientes de ejecutar en desa | 1.2 |
| 2026-12-11 | 01 y 02 ejecutados en desa por el dev | 1.2 |
| 2026-12-11 | Script 03 (6 tablas de negocio con sus reglas) y su rollback. Pruebas en `Pruebas/03_Pruebas_Tablas_Auditoria.sql` (no se libera). Escrito, pendiente de ejecutar en desa | 1.3 |
| 2026-12-11 | 03 ejecutado y probado en desa por el dev | 1.3 |
