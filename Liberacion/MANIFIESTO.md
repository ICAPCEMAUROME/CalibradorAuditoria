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
