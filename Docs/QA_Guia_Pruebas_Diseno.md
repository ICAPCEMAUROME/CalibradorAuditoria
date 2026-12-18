# Calibrador › Auditoría: guía de revisión de diseño (QA)

> **Ya no aplica a muestreo, expediente ni geolocalización (2026-12-18):** usan datos reales y los folios `EJ…` de abajo ya no existen. Usar las guías de `Docs/Flujo_GeneracionMuestreo/`, `Docs/Flujo_RevisionDocumental/` y `Docs/Flujo_Geolocalizacion/`. Lo de diseño sigue valiendo, y solo el *Reporte de auditorías* conserva datos de ejemplo.

## Qué se revisa y qué no

Esta versión es **solo para revisar el diseño**: que las pantallas se vean como los mockups (`Docs/Mockups`, `https://www.figma.com/design/yknOsCMAKVampc9PaQrRGT/Pantallas-Calibrador?node-id=0-1&p=f&t=nYsHPEZLxgi6NS78-0`).

- Revisen colores, tipografía, tamaños, alineación, textos, etiquetas, botones habilitados o deshabilitados y cómo se ve una tabla sin datos.
- **Los datos son de ejemplo (dummy).** Los folios `EJ000000001` a `EJ000000080` no son reales y nada se guarda: al guardar, generar, finalizar o reabrir, el mensaje termina en *[EJEMPLO]* y la pantalla vuelve a su estado de ejemplo. Es lo esperado.
- La lógica real (cálculos, asignación, validaciones con la IA) se prueba en otra etapa.

## Diferencias con el mockup que son a propósito

No las reporten como error:

1. **Los modales no llevan el encabezado verde del mockup** (Configuración de la muestra, Historial de configuraciones y Asignación de calibradores). Usan el modal estándar de la plataforma, con el mismo contenido y los mismos botones.
2. **La tarjeta *Muestra Afore Móvil* aparece deshabilitada**, aunque el mockup la muestre activa.
3. **El mapa de Geolocalización es un recuadro con el texto *Aquí se mostrará el mapa…***. El mapa real llega en una etapa posterior.
4. **El Excel del reporte de auditorías trae las mismas 8 columnas que la tabla**, en el mismo orden (incluido *Estatus*). El mockup del Excel muestra 7.

## Cómo cambiar de perfil

Ejecuten `Pruebas/QA/QA_Cambiar_Perfil.sql` en desaiis01: capturen su nómina y el perfil, ejecuten, **anoten el *PerfilOriginal* que muestra el resultado**, cierren sesión y vuelvan a entrar. Para regresar a su perfil, vuelvan a ejecutarlo con el *PerfilOriginal*.

| Perfil | Qué debe ver |
|---|---|
| **29** Coordinador A | Pestañas *Reporte Detallado* y *Auditoría*; reporte de auditorías; genera muestreo; puede *Reabrir* |
| **30** Coordinador B | Igual que el 29, pero **sin** botón *Reabrir* |
| **31** Calibrador | Solo la pestaña *Auditoría*; sin *Reporte de auditorías*; sin el botón *Generación de muestreo* (entra directo a *Muestreo diario*); ve solo sus folios (los múltiplos de 4) |
| **1** Administrador | Igual que el 29 |

Revisen cada pantalla al menos con el 29 y con el 31.

## Qué revisar

### 1. Auditoría › Generación de muestreo (perfiles 1, 29 y 30)
- Los botones *Seguimiento a promotor* y *Rechazos PROCESAR* solo se pintan: todavía no abren pantalla.
- Indicadores, tarjetas de configuración y tabla de folios.
- Abrir y cerrar los tres modales: Configuración, Historial y Asignación.
- Botón *Ver Reporte de Auditorías*: lleva al reporte y la pestaña activa cambia a *Reporte Detallado*.

### 2. Auditoría › Muestreo diario
- Filtros, tabla, etiquetas de estatus (*Pendiente*, *En revisión*, *Finalizado*) y paginado.
- *Reabrir* en un folio *Finalizado* (solo 1 y 29): pide confirmación.

### 3. Expediente (botón *Auditar expediente*)

| Folio | Qué muestra |
|---|---|
| `EJ000000061` | Evaluación completa, sin responder el marcaje: *Finalizar auditoría* deshabilitado |
| `EJ000000062` | Marcaje en *No*: *Finalizar auditoría* habilitado |
| `EJ000000065` | Marcaje en *Sí*: etiquetas de marcado en el encabezado y en la comparación |
| `EJ000000053` | Sin domicilio del asesor registrado |
| `EJ000000068` | Folio finalizado, solo lectura |

- Pestaña *Revisión documental*: lista de documentos, visor, formularios de datos y hallazgos.
- Pestaña *Geolocalización de documentos*: tabla (la etiqueta roja *Coincide con domicilio*), tarjetas de comparación y recuadro del mapa.
- Si un documento no abre en el visor, avisen al dev: depende del archivo en el servidor, no del diseño.

### 4. Reporte Detallado › Reporte de auditorías (perfiles 1, 29 y 30)
- Filtros, tabla de 8 columnas (etiquetas *Aceptado* verde y *Rechazado* rojo, `—` en vacíos), orden por columna y paginado.
- Un filtro sin resultados (por ejemplo *Pendiente* con *Aceptado*): debe verse *No se encontraron resultados*.
- *Exportar a Excel*: baja el archivo con encabezados verdes.

## Cómo reportar

Para cada hallazgo envíen: captura de pantalla, perfil usado, pantalla (y folio si aplica) y qué esperaban ver según el mockup.
