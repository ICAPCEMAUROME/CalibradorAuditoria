# Auditoría › Generación de muestreo: guía de pruebas (QA)

Pedido 26021. Esta guía sirve para probar, con datos reales de desa, la pantalla **Generación de muestreo** y la bandeja **Muestreo diario**: configurar la muestra, generarla, repartirla entre calibradores y consultarla.

- **Qué incluye:** indicadores, configuración (Editar, Historial, Reutilizar), Generar, tabla Folios, Auto-asignar folios y Muestreo diario por perfil.
- **Qué no incluye:** la revisión documental del expediente, la geolocalización, el reporte de auditorías y el diseño visual (tienen su propia guía).
- **Las reglas de negocio** (cómo se eligen los folios, qué se excluye, cómo se reparten por día y por zona) están en `Algoritmo_Muestreo.md`, en esta misma carpeta. Si un resultado no cuadra, se revisa ahí primero.
- **Para el recorrido completo por perfil** se usa `Docs/QA_Guion_PuntaAPunta.md`, la guía oficial de QA; esta guía tiene el detalle de los casos G.
- **Los datos son reales.** No hay folios de ejemplo (`EJ000000001`…): cada muestra que se genera se guarda y gasta sus días y sus folios. Ver **Reiniciar tus pruebas**.

---

## 1. Antes de empezar

### 1.1 Cambiar de perfil
Ejecuten `Pruebas/QA/QA_Cambiar_Perfil.sql` en desa (capturen su nómina y el perfil, **anoten el *PerfilOriginal***, cierren sesión y vuelvan a entrar). Para regresar, ejecútenlo con el *PerfilOriginal*.

| Perfil | Qué debe ver en esta pantalla |
|---|---|
| **29** Coordinador A | Pestaña *Auditoría*; *Generación de muestreo* habilitada; puede configurar, generar y asignar; ve todos los folios; puede *Reabrir* y ver el reporte |
| **30** Coordinador B | Igual que el 29, pero sin *Reabrir* |
| **31** Calibrador | Solo la pestaña *Auditoría*; *Generación de muestreo* deshabilitada; en *Muestreo diario* ve solo los folios que le asignaron |
| **1** Administrador | Igual que el 29 |
| Cualquier otro (por ejemplo 2 o 3) | No ve la pestaña *Auditoría* |

Para el reparto necesitan **al menos tres usuarios activos con perfil 31** en desa. Los folios solo se asignan a calibradores.

### 1.2 Scripts de apoyo (carpeta `Pruebas/QA`)
Todos son para desa. Los de consulta no modifican nada.

| Script | Para qué |
|---|---|
| `QA_Buscar_Periodo.sql` | Lista por día cuántos aceptados y rechazados hay (y de qué zona). Sirve para escoger el periodo de una prueba |
| `QA_Resumen_Muestra.sql` | Dado un `IdMuestra`, muestra lo guardado por día, zona, tipo de rechazo, responsable, estatus y bitácora. Es la evidencia para comparar con la pantalla |
| `QA_Explicar_Folio.sql` | ¿Por qué entró o no entró este folio? Un renglón por paso del algoritmo |
| `QA_Reiniciar_Muestras.sql` | Borra las muestras que **ustedes** generaron para volver a probar los mismos días y folios |
| `QA_Cambiar_Perfil.sql` | Cambia de perfil |

### 1.3 Periodos de prueba
Cada muestra generada **gasta los días del periodo** hasta que se reinicie. Para no pisarse, **repartan los periodos entre quienes prueben** y anótenlo aquí:

| Periodo | Qué tiene (consulta del 17/12/2026) | Quién lo usa |
|---|---|---|
| 24/08/2026 al 31/08/2026 | 8 días con 64 rechazados, sin aceptados. Sirve para ver reparto por día, un rechazado por tipo y asignación | |
| 11/11/2026 al 18/11/2026 | 1 aceptado (Norte) disponible. Los otros 2 folios del 11/11 son de un AP con marca de riesgo y no cuentan. Sirve para el camino de aceptados, la exclusión por riesgo y la muestra incompleta | |
| 27/08/2026 (un día) | 19 rechazados. Un día con varios tipos de documento | |
| Hoy | Los folios que ustedes creen (ver sección 3) | |

Los dos primeros periodos se **traslapan** (27/08 está dentro del 24 al 31): usen uno y reinicien antes de usar el otro. Los datos de desa cambian: vuelvan a correr `QA_Buscar_Periodo.sql` antes de escoger.

> **Desa casi no tiene aceptados.** Lo que depende de ellos (balance Norte y Sur, Sin zona, reparto de aceptados por día, 80 folios) está marcado **Datos** y se prueba con los folios que ustedes creen (sección 3).

---

## 2. Casos de prueba

Anoten en la última columna ✅ o ❌ (y, si falla, hagan el reporte de la sección 5). *Datos* indica que el caso necesita folios especiales (sección 3).

### 2.1 Entrada y permisos

| # | Perfil | Pasos | Resultado esperado | ✔ |
|---|---|---|---|---|
| G-01 | 29, 30 y 1 | Entrar a *Calibrador › Auditoría* | Ven *Generación de muestreo* habilitada y *Muestreo diario* | |
| G-02 | 31 | Entrar a *Calibrador* | Solo ve la pestaña *Auditoría*; *Generación de muestreo* deshabilitada; entra directo a *Muestreo diario* | |
| G-03 | Otro (2 o 3) | Entrar a *Calibrador* | No ve la pestaña *Auditoría* | |

### 2.2 Fechas e indicadores (perfil 29)

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| G-04 | Abrir *Generación de muestreo* sin elegir fechas | Tarjeta con *Última ejecución: Configuración predeterminada* y *Muestra configurada 80 folios (40 Aceptados · 40 Rechazados)*; indicadores sin cifras; el botón *Generar* no está disponible | |
| G-05 | Abrir el calendario | Los días futuros no se pueden elegir. Los días de otra muestra ya generada aparecen deshabilitados | |
| G-06 | Elegir un periodo con folios (de la sección 1.3) | Los indicadores *Folios validados / aceptados / rechazados* coinciden con `QA_Buscar_Periodo.sql` para esos días (aceptados + rechazados = validados). Ya **no cuentan** los folios excluidos (AP con marca de riesgo, rechazo de PROCESAR o folio de otra muestra), así que lo que ves es lo que la generación puede elegir | |
| G-07 | Elegir un periodo sin folios | Indicadores en 0 y *Generar* no disponible | |
| G-08 | Elegir un periodo que incluye un día ya muestreado | Aviso *El periodo incluye días que ya se muestrearon: dd/mm/yyyy.* y *Generar* no disponible | |

### 2.3 Configuración (perfil 29)

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| G-09 | *Editar*, dejar 0 aceptados y 0 rechazados, *Actualizar muestra* | Mensaje *Captura al menos un folio aceptado o rechazado.* No se guarda | |
| G-10 | *Editar*, pedir más rechazados de los disponibles en el periodo | Mensaje del estilo *Hay 15 folios rechazados disponibles; no puedes pedir 40.* | |
| G-11 | *Editar*, quitar los dos orígenes | Mensaje *Selecciona al menos un origen.* | |
| G-12 | *Editar*, cambiar cantidades válidas y *Actualizar muestra* | *Configuración guardada.* La tarjeta pasa a *Última ejecución: dd/mm/yyyy hh:mm hrs por <su nombre>* y *Muestra configurada* con las nuevas cantidades | |
| G-13 | *Historial* | La configuración de G-12 aparece primero como *En curso*; las anteriores como *Histórico*. El contador del botón cuenta solo las configuraciones propias (no las reutilizadas ni la predeterminada) | |
| G-14 | En *Historial*, *Reutilizar* una configuración *Histórico* | *Se reutilizó la configuración.* Aparece un registro nuevo *En curso* con las mismas cantidades | |
| G-15 | Entrar al día siguiente (o con una configuración de ayer) | La configuración vigente vuelve a ser la predeterminada: dura un día | |

### 2.4 Generar la muestra (perfil 29)

Antes de cada caso anoten el periodo. Después de generar, ejecuten `QA_Resumen_Muestra.sql` con el `IdMuestra` y comparen.

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| G-16 | Periodo de un día con rechazados (27/08/2026). *Generar Muestra* → confirmar | Aparece la confirmación antes de generar. Como no hay aceptados, mensaje *Muestra generada con 19 de 80 folios: en el periodo solo había 0 aceptados y 19 rechazados disponibles.* La tabla *Folios* lista esos 19 folios, todos *Pendiente* y *Sin asignar*. El Resumen coincide en cantidad por día, y los días quedan deshabilitados en el calendario | |
| G-17 | Repetir G-16 con el mismo periodo | No deja generar: *El periodo incluye días que ya se muestrearon: 27/08/2026.* | |
| G-18 | Periodo de varios días (24/08 al 31/08) | Salen los 40 rechazados y el mensaje dice *…solo había 0 aceptados disponibles.* El Resumen *por día* muestra los rechazados repartidos entre los 8 días (cerca de 5 por día); un día con pocos folios se completa con otros días. Ningún folio se repite | |
| G-19 | Resumen *Rechazados por tipo* de G-18 | Cada tipo de documento con rechazos aparece **una vez** con su `IdPantallaRechazo`; los demás folios (`NULL`) son de relleno | |
| G-20 | *Editar* a 4 aceptados y 4 rechazados, y generar un periodo de 2 días con rechazados | Salen 4 rechazados repartidos entre los 2 días. Los aceptados salen en 0 y el mensaje lo dice | |
| G-21 | Después de G-18, generar un rango que traslape **un solo día** con esa muestra (por ejemplo 31/08 al 02/09) | Aviso *El periodo incluye días que ya se muestrearon: 31/08/2026.* No se genera nada | |
| G-22 | Periodo de aceptados (11/11 al 18/11) | Los indicadores muestran 1 aceptado y 0 rechazados (los 2 folios del 11/11 son de un AP con marca de riesgo y no se cuentan). Sale ese aceptado (zona Norte) y el mensaje nombra lo que no alcanzó. En el Resumen *Aceptados por zona* aparece en la zona de su sucursal. Con `QA_Explicar_Folio.sql` los folios del 11/11 dicen *2a. AP con riesgo: Excluye* | |
| G-23 | Dos personas generan a la vez (dos navegadores, mismo periodo) | Una genera; la otra recibe *Otro usuario está generando una muestra. Intenta de nuevo en unos segundos.* o el aviso de días ya muestreados. Nunca quedan dos muestras con el mismo folio | |

### 2.5 Reparto con *Auto-asignar folios* (perfil 29 o 30)

| # | Pasos | Resultado esperado | ✔ |
|---|---|---|---|
| G-24 | Con una muestra generada, *Auto-asignar folios* | El modal dice cuántos folios hay por asignar y lista **solo calibradores** (perfil 31) activos, todos disponibles | |
| G-25 | Elegir 3 calibradores y *Repartir automáticamente* | *Se repartieron N folios entre 3 calibradores.* En la tabla *Folios* la columna *Asignación* trae sus nombres. Con `QA_Resumen_Muestra.sql` (*Por responsable*) la diferencia entre el que más y el que menos folios tiene es **0 o 1** | |
| G-26 | *Repartir automáticamente* sin elegir a nadie | *Selecciona al menos un calibrador.* | |
| G-27 | Repartir otra vez la misma muestra, ahora a un solo calibrador | Vuelve a repartir todos los *Pendiente* a ese calibrador (*…entre 1 calibrador.*) | |
| G-28 | Repartir una muestra sin folios *Pendiente* | *La muestra no tiene folios pendientes por asignar.* | |
| G-29 | Repartir una muestra con folios *En revisión* (cuando ya se audite) | Los *En revisión* y *Finalizado* conservan su responsable | |
| G-30 | **Datos** Muestra de 80 folios repartida entre 3 calibradores | 27, 27 y 26 folios | |
| G-31 | Perfil 31 | El botón *Auto-asignar folios* está deshabilitado | |

### 2.6 Muestreo diario

| # | Perfil | Pasos | Resultado esperado | ✔ |
|---|---|---|---|---|
| G-32 | 29 | Entrar a *Muestreo diario* | Ve los folios **asignados** de todas las muestras; los *Sin asignar* no aparecen aquí (sí en *Generación de muestreo*) | |
| G-33 | 31 | Entrar a *Muestreo diario* | Solo ve los folios asignados a su nómina, de la muestra actual y de las pasadas | |
| G-34 | 29 | Filtrar por folio, por fechas, por nómina del AP y por estatus, y *Limpiar* | Cada filtro reduce la tabla como se espera; *Limpiar* regresa a la lista completa | |
| G-35 | 29 | Ordenar por cada columna y cambiar el tamaño de página | El orden cambia; las páginas no repiten folios; el total de registros no cambia | |
| G-36 | 29 y 1 | Con un folio *Finalizado* | Ve *Reabrir*. Con el 30 no aparece | |
| G-37 | 29, 30 y 1 | En *Generación de muestreo*, con una muestra generada | Ven *Ver Reporte de Auditorías* | |
| G-38 | Cualquier perfil | Elegir un folio de la lista y ejecutar `QA_Explicar_Folio.sql` con ese folio | Cada paso (universo, riesgo del AP, PROCESAR, ya muestreado, selección) responde con claridad por qué está ahí | |

### 2.7 Reglas de negocio con datos especiales (**Datos**)

Preparen los folios como indica la sección 3 y generen con un periodo que termine **hoy**.

| # | Qué probar | Resultado esperado | ✔ |
|---|---|---|---|
| G-39 | Balance Norte y Sur | Con aceptados de las dos zonas, la muestra trae la mitad de cada una (el sobrante va a la zona con más folios ese día) | |
| G-40 | Folios sin zona | UEAP o sucursal sin zona: entran en proporción a los que había; en pantalla el encabezado del expediente omite lo que falta | |
| G-41 | Cupos por día con pocos folios | **Editar** a 7 aceptados y 0 rechazados, periodo de 3 días con al menos 3 aceptados por día: aceptados **3, 2 y 2** (el día de más es el primero). Con 8 aceptados y 3 días sería 3, 3 y 2 | |
| G-42 | AP con marca de riesgo vigente | Sus folios **no cuentan en los indicadores** y no salen en la muestra. Si la vigencia ya pasó, sí | |
| G-43 | Rechazo de PROCESAR con clave 026, 027 o 494 | Ese folio no cuenta en los indicadores ni sale en la muestra | |
| G-44 | Folio cancelado por la IA | Sale como **Rechazado**; si el expediente quedó incompleto, la revisión muestra los documentos capturados hasta ese punto | |
| G-45 | Folio concluido con un documento rechazado sin corregir | Sale como **Rechazado** | |
| G-46 | Un folio con un rechazo ya recapturado y aceptado | Sale como **Aceptado** | |

---

## 3. Si necesitas datos

QA puede crear folios en desa. Los que se creen **nacen con fecha de hoy**: se prueban con un periodo que termine hoy (hasta hoy se permite). Un folio solo cuenta si **terminó** (estatus de folio terminado) y la IA **ya evaluó todos sus documentos**; si algún documento está sin resultado o en calibrador, el folio no entra.

| Caso | Folio que hay que crear |
|---|---|
| G-39 Balance Norte y Sur | Folios aceptados por la IA de APs de una sucursal con zona **Norte** y de otra con zona **Sur** |
| G-40 Sin zona | Folio **UEAP**, o de una sucursal sin zona o con zona REMOTA |
| G-19 Un rechazado por tipo | Folios rechazados por la IA en documentos **distintos** (uno por cada tipo que se quiera cubrir) |
| G-44 Cancelado por la IA | Un folio cuyo documento la IA rechace de forma definitiva, con el expediente incompleto |
| G-45 / G-46 | Un folio concluido con un documento rechazado sin corregir, y otro con un rechazo recapturado y aceptado |
| G-42 Riesgo | Una marca vigente del AP en `tbl_Investigacion_PromotorRiesgo`. **Pídanla a desarrollo** |
| G-43 PROCESAR | Una respuesta de rechazo con clave 026, 027 o 494 para el folio. **Pídanla a desarrollo** |
| G-30 Ochenta folios | Al menos 80 folios del mismo periodo. Si no es práctico, G-41 verifica la misma regla con pocos folios |

Consejos:
- **Usen cantidades chicas.** Con *Editar* se pueden pedir pocos folios. Con 3 folios aceptados por día en 3 días ya se comprueba el reparto por día (G-41), y es mucho más fácil que crear 40. Los rechazados no sirven para esa prueba porque el paso de "uno por tipo de documento" puede mover folios entre días.
- **Varíen los datos.** Un AP, una sucursal y una zona distintos por caso evitan dudas al leer el Resumen.
- **Anoten los folios que crearon** y para qué caso: sirven para `QA_Explicar_Folio.sql`.
- **Un folio ya muestreado no vuelve a entrar** a otra muestra. Si necesitan repetir, reinicien (sección 4).

---

## 4. Reiniciar tus pruebas

Para volver a usar los **mismos días y los mismos folios** hay que borrar la muestra que generaron. Desa se comparte: **solo borren muestras propias.**

1. Ejecuten `Pruebas/QA/QA_Reiniciar_Muestras.sql` tal cual. Solo lista las muestras recientes (no borra).
2. Busquen sus muestras (columna `NominaGenera` con su nómina). Pongan sus `IdMuestra` en `@IdMuestras` (por ejemplo `'12,13'`) y su nómina en `@Nomina`, y ejecuten otra vez: sigue sin borrar y avisa si algo lo impide.
3. Si todo está bien, pongan `@Confirmar = 1` y ejecuten. Borra los folios, la bitácora y la muestra, y los días quedan libres.
4. Para volver a la configuración predeterminada, pongan además `@BorrarConfiguracionesDeHoy = 1` (borra solo las configuraciones de hoy de su nómina que ninguna muestra usa).

Notas:
- Una muestra con folios *En revisión* o *Finalizados* no se borra salvo que pongan `@BorrarConAvance = 1`.
- Si el script dice que la muestra es de otra nómina, **no la toquen**: pregunten a quien la generó.
- `@Todo = 1` es un rollback total: borra las muestras **de todos**, con su avance, y las configuraciones. Úsenlo solo con acuerdo del equipo.
- El script muestra el servidor y la base donde está parado. **Confirmen que es desa** antes de poner `@Confirmar = 1`.

---

## 5. Cómo reportar

Para cada hallazgo envíen:
- captura de pantalla;
- perfil usado y su nómina;
- periodo y folio (si aplica);
- el `IdMuestra` y el resultado de `QA_Resumen_Muestra.sql` (o de `QA_Explicar_Folio.sql` si se trata de un folio);
- qué esperaban ver y qué vieron, citando el número del caso (por ejemplo G-25).
