# Auditoría › Revisión documental: recorrido completo en desa

Pedido 26021, tarea B.5. Del borrón y cuenta nueva a un expediente evaluado por completo. Los datos son reales.

**Todavía no funciona** (flujos C y D, con datos de ejemplo): la pestaña *Geolocalización* responde *El folio no existe o no está asignado a ti.*, *Finalizar auditoría* queda deshabilitado, no hay *Reabrir* y el *Reporte de auditorías* muestra datos de ejemplo.

## 0. Limpiar (solo desa)

`Pruebas/QA/QA_Reiniciar_Muestras.sql` con `@Todo = 1` borra **todas** las muestras (también las de otras personas), su avance y las configuraciones. Desa se comparte: avisen antes.

1. `@Todo = 1`, `@Confirmar = 0`: ejecutar y revisar *Antes de borrar*.
2. `@Confirmar = 1`: ejecutar. *Quedan* debe salir todo en 0.
3. Regresar `@Todo` y `@Confirmar` a 0.

## 1. Generar y repartir (perfil 29, `QA_Cambiar_Perfil.sql`)

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| R-01 | *Generación de muestreo*: elegir un periodo con folios (`QA_Buscar_Periodo.sql`) | Indicadores iguales al script; configuración predeterminada (40 y 40) | |
| R-02 | *Generar* y confirmar | Muestra generada; anotar el `IdMuestra` | |
| R-03 | *Auto-asignar folios* a calibradores (perfil 31) | Cada folio con su calibrador | |

## 2. Bandeja y expediente

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| R-04 | *Muestreo diario* como coordinador y como calibrador | El coordinador ve todos; el calibrador, solo los suyos. Todos *Pendiente* | |
| R-05 | *Auditar* un folio | Encabezado con Origen, AP, Zona y Sucursal; contador *0 de n*; estatus *Pendiente* | |
| R-06 | Recorrer la lista de documentos | Cada uno con su resultado IA y diagnóstico; un folio rechazado tiene al menos un *Rechazado* | |
| R-07 | Imagen y fotografía | Zoom, arrastre y giro a ambos lados; el giro se conserva al cambiar de documento | |
| R-08 | PDF y video | El PDF se lee con la INE arriba; el video se adelanta y muestra el script; no hay descarga | |
| R-09 | *CURP Datos*, *INE Anv - Datos*, *Com Dom - Datos* | Datos capturados junto al documento; la INE incluye la CURP | |

## 3. Evaluar

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| R-10 | Incorrecto sin hallazgo ni marca, *Guardar* | *Selecciona un tipo de hallazgo o marca al asesor como riesgo.* | |
| R-11 | Correcto, *Guardar* | *Evaluación guardada.*; contador *1 de n*; pasa al siguiente pendiente; estatus *En revisión* | |
| R-12 | Incorrecto con hallazgo y marca de riesgo | Aparece en *Hallazgos* y en la etiqueta *Marcado* del encabezado | |
| R-13 | Volver a ese documento y guardarlo Correcto | Se reemplaza: sale de *Hallazgos* y de *Marcado*; el contador no cambia | |
| R-14 | Evaluar todos | *n de n*; ya no cambia de documento solo | |
| R-15 | Volver a la bandeja y entrar otra vez | El folio está *En revisión* y conserva las evaluaciones | |

Evidencia en BD: `QA_Resumen_Muestra.sql` con el `IdMuestra` (estatus y bitácora) y `tbl_EvaluacionDocumento` del folio (el historial queda con `Vigente = 0`).

Para reportar un hallazgo: captura, perfil, folio, número de caso, qué esperaban y qué vieron.
