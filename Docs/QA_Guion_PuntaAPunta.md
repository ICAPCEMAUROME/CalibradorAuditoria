# Calibrador › Auditoría: guion de prueba de punta a punta (QA)

Pedido 26021, tarea 3.1. **Es la guía oficial de QA del pedido.** Recorre un día completo de auditoría con cada perfil, en el orden en que ocurre en Operaciones: generar y repartir la muestra, auditar, revisar el reporte y reabrir.

El detalle de cada caso está en las guías por flujo; aquí se citan por número y no se repiten:

| Letra | Guía |
|---|---|
| G | `Docs/Flujo_GeneracionMuestreo/QA_Guia_Pruebas_GeneracionMuestreo.md` |
| R | `Docs/Flujo_RevisionDocumental/QA_Guia_Pruebas_RevisionDocumental.md` |
| C, D y M | `Docs/Flujo_Geolocalizacion/QA_Guia_Pruebas_Geolocalizacion.md` |
| P | `Docs/Flujo_ReporteAuditorias/QA_Guia_Pruebas_ReporteAuditorias.md` |

Los casos **PF** (permisos por perfil) y **U** (Enrolamiento de UEAP) solo están aquí. Marquen ✅ o ❌ en cada guía y en este guion.

---

## 0. Preparación

**Ambiente (lo confirma desarrollo):** desa con el API, `calibrador`, `fcw-tramites` y el shell publicados; la clave del mapa en el shell y la de Geocoding en el API.

**Un solo usuario de QA que cambia de perfil.** Con `Pruebas/QA/QA_Cambiar_Perfil.sql`:
1. La primera vez, **anoten el *PerfilOriginal*** que devuelve el script.
2. Cada cambio: capturen su nómina y el perfil, ejecuten, **cierren sesión y vuelvan a entrar** (el perfil se lee al iniciar sesión).
3. Al terminar el guion, regresen al *PerfilOriginal* (sección 6).

Las secciones van en este orden para cambiar de perfil lo menos posible: **29 → 31 → 30 → 29 → 1 → perfil original**. El 29 vuelve en la sección 4 porque *Reabrir* necesita un folio ya finalizado.

**Ayuda de otra persona (una sola vez, sección 2).** Los folios solo se reparten a usuarios con perfil 31, y quien reparte necesita perfil 29 o 30. Por eso, para que el usuario de QA reciba folios como calibrador, alguien de desarrollo con perfil 29 reparte mientras QA ya tiene el 31.

**Datos:**
- Reiniciar las muestras propias (guía G, sección 4) o, con acuerdo del equipo, todas (guía R, sección 0).
- Elegir el periodo con `QA_Buscar_Periodo.sql` (guía G, sección 1.3) y anotarlo: ____________________
- Al menos tres usuarios activos con perfil 31 en desa, además del de QA.

| # | Perfil | Pasos | Resultado esperado | ✔ |
|---|---|---|---|---|
| U-01 | Original (el que captura trámites) | Capturar en `fcw-tramites` un trámite **UEAP** nuevo hasta terminarlo. Anotar el folio: ____________ | La captura pasa por las mismas pantallas que antes y termina sin errores | |
| U-02 | — | Consultar en BD (abajo) | El folio tiene un renglón con `IdPantalla = 28` (Enrolamiento) | |

```sql
-- U-02: pantallas que la IA registró para el folio (solo lee)
SELECT v.IdPantalla, v.IdEstadoResultadoIA, v.IdValidacionIA
FROM ICAP_Afiliacion.ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
INNER JOIN ICAP_Afiliacion.dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK) ON s.RegistroTraspasoId = v.RegistroTraspasoId
WHERE s.FolioSolicitud = '<folio de U-01>'
ORDER BY v.IdPantalla;
```

Se captura al principio para que, cuando lleguen a la sección 5, la IA ya haya evaluado el folio.

---

## 1. Coordinador A (perfil 29): generar y repartir

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| PF-01 | Entrar a *Calibrador* | Ve las pestañas *Consulta general* y *Auditoría* | |
| PF-02 | Después del reparto (paso 5), *Auditar* un folio de otro calibrador (**folio D**) y guardar un documento *Correcto* | *Evaluación guardada.*; estatus *En revisión*. El folio D no se vuelve a usar | |

Casos de las guías, en este orden:
1. **Entrada:** G-01.
2. **Fechas e indicadores:** G-04 a G-08.
3. **Configuración:** G-09 a G-15 (G-15 se revisa al día siguiente).
4. **Generar** con el periodo anotado en la sección 0: G-16 a G-23. Anoten el `IdMuestra`: ________
5. **Repartir** entre los calibradores de desa (sin el usuario de QA): G-24 a G-28 y G-30 si hay datos.
6. **Muestreo diario:** G-32, G-34, G-35, G-37 y G-38.
7. **Reglas con datos especiales:** G-39 a G-46, solo los que tengan datos (guía G, sección 3).

---

## 2. Calibrador (perfil 31): auditar sus folios

**Antes:** cambien a perfil 31, cierren sesión y entren. Después pidan a desarrollo (perfil 29) que repita *Auto-asignar folios* de la muestra de la sección 1 eligiendo **al usuario de QA y otro calibrador** (como en G-27): los folios *Pendiente* se reparten otra vez entre los dos; el folio D conserva su calibrador (G-29).

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| PF-03 | Entrar a *Calibrador* | Solo ve la pestaña *Auditoría*; no aparece *Consulta general* | |
| PF-04 | En *Muestreo diario*, anotar el número de un folio que **no** sea suyo (de la tabla de la sección 1) y escribir en la barra de direcciones `.../auditoria/muestreo-diario/<IdMuestraFolio de ese folio>` | No abre el expediente: aviso *El folio no existe o no está asignado a ti.* | |

Casos de las guías, con **un folio propio**, que en adelante llamaremos **folio A**:
1. **Entrada y bandeja:** G-02, G-31 y G-33; R-04 como calibrador; P-02.
2. **Expediente y evaluación:** R-05 a R-15. Al final, todos los documentos del folio A quedan *Correcto* (R-13 regresa a *Correcto* el que se marcó).
3. **Geolocalización y domicilio real:** C-01 a C-04, D-01 a D-05 y M-01 a M-05.
4. **Responder, marcar y finalizar:** C-05 a C-11. Terminen respondiendo *No* (C-10) y finalicen (C-11).
5. **Después de finalizar:** C-12 y C-13.

El folio A queda **Finalizado, todo Correcto y geolocalización *No***: en el reporte debe salir *Aceptado* (sección 3).

---

## 3. Coordinador B (perfil 30): supervisar y reporte

**Antes:** cambien a perfil 30, cierren sesión y entren.

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| PF-05 | Entrar a *Calibrador* | Ve *Consulta general* y *Auditoría*; *Generación de muestreo* habilitada | |
| PF-06 | *Auditar* un folio asignado a otro calibrador (**folio B**), evaluar un documento *Incorrecto* con hallazgo y marca de riesgo, y **no** finalizar | Lo puede auditar aunque no sea suyo; *Evaluación guardada.* y estatus *En revisión* | |
| PF-07 | Abrir el folio A (finalizado) | Solo lectura y **sin** *Reabrir* (también en *Muestreo diario*, G-36) | |

Casos de las guías:
1. **Bandeja:** G-01 y G-32 con perfil 30.
2. **Reporte de auditorías:** P-01, P-03 y P-04; después P-05 a P-15. Para P-07: el folio A sale *Aceptado*, el folio B *Rechazado* y un folio sin revisar (**folio C**) `—`.

---

## 4. Coordinador A otra vez (perfil 29): reabrir y Consulta general

**Antes:** cambien a perfil 29, cierren sesión y entren.

Casos de las guías:
1. **Reabrir:** G-36 y C-14 con el folio A; después C-15 (finaliza otra vez).
2. **Marcas en Consulta general** con el folio B: P-16 a P-20. En P-19, si el folio ya está finalizado, primero *Reabrir* (C-14).

---

## 5. Administrador (perfil 1) y Enrolamiento de UEAP

**Antes:** cambien a perfil 1, cierren sesión y entren.

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| PF-08 | Entrar a *Calibrador* y a *Muestreo diario* | Ve *Consulta general* y *Auditoría*, *Generación de muestreo* habilitada, todos los folios asignados y *Reabrir* en el folio A (finalizado en la sección 4) | |

También P-01 con perfil 1. El folio de U-01 ya debe estar terminado y evaluado por la IA (`QA_Explicar_Folio.sql` lo dice).

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| U-03 | Generar una muestra con un periodo que termine **hoy**, origen UEAP, con cantidades chicas (*Editar*, guía G) para que entre el folio de U-01 | El folio sale en la tabla *Folios* | |
| U-04 | Abrir el expediente del folio de U-01 | La lista incluye *Enrolamiento* con su resultado IA y el contador *n de m* lo cuenta | |
| U-05 | Abrir un folio UEAP capturado **antes** de este cambio | No trae *Enrolamiento* y el contador tiene un documento menos. Es lo esperado (P-34), no un hallazgo | |

Al terminar, reinicien esta muestra (guía G, sección 4) para no gastar el día de hoy.

---

## 6. Perfil original (sin Auditoría) y regreso

**Antes:** regresen a su *PerfilOriginal*, cierren sesión y entren. Si el *PerfilOriginal* es 1, 29, 30 o 31, usen el 2 para estos casos y después regresen al original.

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| PF-09 | Entrar a *Calibrador* | Ve *Consulta general*; no ve la pestaña *Auditoría* (G-03) | |
| PF-10 | Entrar a *Reporte Detallado* | No aparece el botón *Reporte de auditorías* | |
| PF-11 | *Consulta general* con el folio B | Ve *Folio marcado* = Sí con su observación, igual que en P-16 | |

**Al final:** confirmar con `QA_Cambiar_Perfil.sql` (sin cambiar nada) que el usuario quedó en su *PerfilOriginal*.

---

## 7. Permisos: matriz completa (SPEC §5)

Cada celda se prueba en algún caso del guion:

| Acción | Administrador (1) | Coord. A (29) | Coord. B (30) | Calibrador (31) | Otros (2, 3) |
|---|---|---|---|---|---|
| Pestaña *Consulta general* | PF-08 | PF-01 | PF-05 | PF-03 (no) | PF-09 |
| Pestaña *Auditoría* | PF-08 | PF-01 | PF-05 | PF-03 | PF-09 (no) |
| Generación de muestreo | PF-08, U-03 | G-01 | PF-05 | G-02, G-31 (deshabilitada) | — |
| Muestreo diario | Todos (PF-08) | Todos (G-32) | Todos (G-32, sección 3) | Solo los suyos (G-33, PF-04) | — |
| Auditar expediente | U-04 | PF-02, C-15 | PF-06 | sección 2 | — |
| Reabrir | PF-08 | C-14 | PF-07 (no) | C-13 (no) | — |
| Reporte de auditorías | P-01 (sección 5) | G-37 | P-01 | P-02 (no) | PF-10 (no) |

---

## 8. Hallazgos y firma

**Para reportar un hallazgo:** captura (sin datos personales: el reporte trae NSS), perfil, folio, número de caso, qué esperaban y qué vieron. Si es de muestreo, agreguen el `IdMuestra` y la salida de `QA_Resumen_Muestra.sql` o `QA_Explicar_Folio.sql`. Desarrollo los atiende en la tarea 3.2 y QA vuelve a probar el caso.

| Hallazgo | Caso | Perfil | Folio | Estado (abierto / corregido / probado) |
|---|---|---|---|---|
| | | | | |

**Firma de QA:**

| Nombre | Fecha | Resultado (aprobado / aprobado con hallazgos menores / no aprobado) | Hallazgos abiertos |
|---|---|---|---|
| | | | |
