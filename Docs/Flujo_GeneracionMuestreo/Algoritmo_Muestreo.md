# Cómo se genera la muestra de auditoría

Pedido 26021, Calibrador › Auditoría (HU-04). Este documento explica la lógica del botón **Generar** de la pantalla de muestreo.

- **Quién lo usa:** QA, Soluciones, desarrolladores y arquitectura. Sirve para contestar "¿por qué salió esto?" y para saber qué tocar si la regla cambia.
- **Dónde vive el código:** `Calibrador.Spp_GenerarMuestra` (script 13). Usa `Calibrador.Fn_UniversoMuestra` (script 26) y `Calibrador.Fn_ConfiguracionVigente` (script 27).
- **Fuente de la regla:** `Agent/SPEC.md` §6 (pseudocódigo) y este documento. Los pasos 1 a 6 llevan el mismo número en los tres lugares y en los comentarios del SP.
- **Regla de mantenimiento:** si cambia la regla, se cambian el SP, SPEC §6 y este documento en el mismo commit.

---

## 1. La idea en cinco líneas

1. El coordinador elige un **rango de fechas** (desde, hasta). Por defecto se pide una muestra de 40 aceptados y 40 rechazados, y se puede personalizar por un día.
2. El sistema toma todos los folios **firmados en esas fechas** que la IA ya resolvió, y quita los que no deben auditarse.
3. Reparte lo pedido **en partes iguales entre los días del rango**.
4. Para los **rechazados** procura incluir **un folio de cada tipo de documento** rechazado. Para los **aceptados** balancea **Norte y Sur**.
5. Guarda la muestra completa o no guarda nada. Si no hay folios suficientes, genera con los que haya y lo avisa.

---

## 2. Fin de semana, puente y "día anterior": no hay regla especial

El SP **no conoce** el calendario laboral. No sabe qué es un fin de semana, un puente ni un día festivo, y tampoco calcula "el día anterior". **El coordinador elige el rango** y el SP lo trata siempre igual:

| Lo que quiere el coordinador | Qué captura | Qué hace el SP |
|---|---|---|
| El día anterior | desde = hasta = ayer | 1 día: recibe todo lo pedido |
| Viernes, sábado y domingo | desde = viernes, hasta = domingo | 3 días: reparte entre los 3 |
| Un puente de 4 días | desde = primer día, hasta = último | 4 días: reparte entre los 4 |
| Un lunes a viernes | desde = lunes, hasta = viernes | 5 días |

Reglas del rango:

- Cuentan **todos los días del calendario**, tengan folios o no (un domingo con pocos folios sigue recibiendo su parte).
- No se pueden elegir fechas futuras. Hoy sí se puede.
- Un día **no se puede muestrear dos veces**: si el rango incluye un día que ya estuvo en otra muestra, el SP no genera y avisa cuáles días ya se muestrearon.
- Un folio nunca entra a dos muestras.
- `AUD_DISTRIBUCION_FIN_SEMANA` es un parámetro que existe en la base pero **no se usa**: la fórmula del paso 3 ya reproduce la tabla de la HU sin él.

---

## 3. Los pasos

### Paso 0. Validaciones y bloqueo
En este orden: perfil con permiso, fechas capturadas y válidas, desde no mayor que hasta, sin fechas futuras, bloqueo contra otra generación en curso, días ya muestreados y configuración vigente. El primer problema que se encuentre corta y devuelve su mensaje (sin guardar nada).

El bloqueo (`sp_getapplock`) evita que dos coordinadores generen a la vez. El segundo ve *Otro usuario está generando una muestra. Intenta de nuevo en unos segundos.*

**Configuración vigente** (`Fn_ConfiguracionVigente`): es la última configuración personalizada **registrada hoy**. Dura un día. Si no hay una de hoy, se usan los parámetros `AUD_MUESTRA_ACEPTADOS_DEFAULT` y `AUD_MUESTRA_RECHAZADOS_DEFAULT` con orígenes APK y UEAP.

### Paso 1. Universo
`Fn_UniversoMuestra` devuelve los folios que **pueden** auditarse. SPEC §4.1 y §4.2 tienen el detalle; en corto:

- **Fecha del folio** = última firma de la solicitud (clave `01`). Si no tiene firma, la fecha de creación.
- **Origen** incluido en la configuración (APK, UEAP o ambos).
- **Terminado:** folios concluidos (estatus 23 a 89), y también los **cancelados por la IA** (estatus 91) cuando la IA rechazó un documento de forma definitiva.
- **Resultado de la IA**, según el **último** resultado de cada documento (pantalla):
  - **Rechazado** si algún documento terminó en estado 4 o 5.
  - **Aceptado** si ninguno terminó rechazado y ninguno quedó pendiente o en calibrador.
  - Quedan fuera los folios con algún documento en estado 1 (sin resultado) o 3 (calibrador).
- Un rechazo que se recuperó o se recapturó y terminó aceptado cuenta como **aceptado** (solo cuenta el último registro de cada documento).

### Paso 2. Exclusiones
Se quitan del universo, siempre y sin excepciones:

| | Regla | De dónde sale |
|---|---|---|
| a | El AP del folio tiene una **marca de riesgo vigente hoy** | `dbo.tbl_Investigacion_PromotorRiesgo` (`FechaVigencia >= hoy`) |
| b | El folio tiene un **rechazo de PROCESAR** con una clave excluida (026, 027 y 494) | parámetro `AUD_PROCESAR_RECHAZOS_EXCLUIDOS`; tablas `tbl_PROCESAR_RespuestaOP10` y `tbl_Procesar_RespuestaCertificadoTraspasos` |
| c | El folio **ya estuvo en otra muestra** | `Calibrador.tbl_MuestraFolio` |

Lo que queda son los **candidatos**. Los números "disponibles" del mensaje final se cuentan aquí.

Los pasos 1 y 2 los resuelve una sola función, `Fn_UniversoMuestra`. Por eso los **indicadores** de la pantalla y los máximos del modal *Editar* ya descuentan los folios excluidos: lo que se ve es lo que la generación puede elegir.

### Paso 3. Cupos por día
Sea **d** el número de días del rango, **A** los aceptados pedidos y **R** los rechazados pedidos.

- **Aceptados:** cada día recibe `A div d`, y los primeros `A mod d` días reciben uno más.
- **Rechazados:** cada día recibe `R div d`, y los `R mod d` días que siguen **donde terminó el sobrante de los aceptados** reciben uno más, dando la vuelta al final del rango.

El rechazado extra empieza donde terminó el aceptado extra para que los totales de los días **no se separen más de 1**.

| Días | Pedidos A/R | Aceptados por día | Rechazados por día | Total por día |
|---|---|---|---|---|
| 1 | 40/40 | 40 | 40 | 80 |
| 3 (viernes a domingo) | 40/40 | 14, 13, 13 | 13, 14, 13 | 27, 27, 26 |
| 4 (puente) | 40/40 | 10, 10, 10, 10 | 10, 10, 10, 10 | 20 cada uno |
| 3 | 41/40 | 14, 14, 13 | 13, 13, 14 | 27 cada uno |
| 4 | 50/30 | 13, 13, 12, 12 | 7, 7, 8, 8 | 20 cada uno |

**Si un día no tiene folios suficientes**, no pierde su cupo: lo cubren los demás días (pasos 4b y 5c). Por eso la muestra puede salir con un día cargado y otro vacío.

### Paso 4. Rechazados
a) **Un rechazado por tipo de documento.** El "tipo" es la pantalla del documento que terminó rechazado (estado 4 o 5) entre los candidatos rechazados.

- Se ordenan los tipos **del que tiene menos folios al que tiene más** (lo raro se asegura primero).
- Por cada tipo aún sin cubrir se elige **al azar** un folio que lo tenga.
- Si ese folio trae varios tipos rechazados, **los cubre todos**. En `IdPantallaRechazo` se guarda el tipo por el que se eligió.
- Cada folio elegido descuenta 1 del cupo de su día (puede quedar negativo) y el paso se detiene al llegar a R.

b) **Completar hasta R.** Se toma el día con **más cupo de rechazados pendiente** (si empatan, el más antiguo) y se elige un folio al azar de ese día. Si ningún día con cupo positivo tiene candidatos, se toma el día con **más rechazados sin elegir**.

### Paso 5. Aceptados
a) **Por día, con balance de zona.** La zona sale de la sucursal del AP (Norte, Sur o **Sin zona**). Dentro del cupo del día:

- **Sin zona:** `z = redondeo(cupo × Z ÷ (N + S + Z))` (mitad hacia arriba). Es una parte proporcional a los folios sin zona que había ese día (DEC-A18: UEAP, sucursales sin zona o con zona REMOTA o inactiva).
- **Norte y Sur:** el resto se divide a la mitad. Si queda impar, el sobrante va a la zona con **más disponibles** ese día (empate: Norte).
- Dentro de cada grupo se elige **al azar**.

b) **Si en un día faltan folios,** se completa con aceptados **del mismo día**: primero de la otra zona (la que lleve menos elegidos) y al final de Sin zona.

c) **Si en total aún faltan,** se toma del día con **más aceptados sin elegir**, del grupo Norte o Sur que lleve menos elegidos en toda la muestra.

### Paso 6. Guardar
Todo en una sola transacción: la muestra (con lo **solicitado**), un renglón por folio (estatus Pendiente, sin asignar, con su foto: fecha, AP, sucursal, zona, resultado y tipo de rechazo) y un renglón `GENERAR` en la bitácora por folio. Si algo falla, no queda nada.

**Mensajes de salida:**

- Completa: *Muestra generada con 80 folios (40 aceptados y 40 rechazados).*
- Incompleta (solo se nombra lo que no alcanzó): *Muestra generada con 73 de 80 folios: en el periodo solo había 33 rechazados disponibles.* Si faltan ambos: *…solo había 35 aceptados y 37 rechazados disponibles.*
- Sin candidatos: *No hay folios disponibles en el periodo para generar la muestra.*

---

## 4. Ejemplos

### 4.1 Un día entre semana, 40/40, con 480 aceptados y 33 rechazados disponibles
Salen los 40 aceptados y los 33 rechazados. Mensaje: *Muestra generada con 73 de 80 folios: en el periodo solo había 33 rechazados disponibles.*

### 4.2 Zona
Un día con cupo de 14 aceptados y disponibles 200 Norte, 190 Sur y 20 Sin zona: `z = redondeo(14 × 20 ÷ 410) = redondeo(0,68) = 1`. Queda un resto de 13: Norte 7 y Sur 6 (el sobrante va a Norte, que tiene más). Con 40 aceptados en un día y 10 % de folios sin zona: 4 sin zona, 18 Norte y 18 Sur.

### 4.3 Un rechazado por tipo
Cupo de 13 rechazados en un día; hay rechazados de 6 tipos con 7, 1, 2, 3, 5 y 20 folios (pantallas 4, 7, 16, 17, 18 y 19). Se eligen primero los tipos más raros: 7, 16, 17, 18, 4 y 19, un folio de cada uno (si un folio trae dos tipos, cubre ambos y se pasa al siguiente). Esos folios cuentan dentro de los 13; los que faltan se eligen al azar. Con R = 4 y 6 tipos, solo se cubren los 4 más raros.

### 4.4 Falta una zona
Cupo de 14 aceptados, 3 Sur disponibles y 400 Norte: Sur aporta 3, Norte lo que le toca (7) y los 4 que faltan salen de la otra zona del mismo día.

### 4.5 Falta un día
Rango de 3 días con 30, 0 y 25 aceptados disponibles y cupos 14/13/13: el día 1 aporta 14 y el día 3 aporta 13. El día 2 no tiene folios, así que faltan 13. Se toman del día que tenga más aceptados sin elegir, pasando de uno a otro: 9 más del día 1 y 4 más del día 3. La muestra queda con 23, 0 y 17 aceptados (40 en total).

> **Pendiente de agregar:** una corrida real (folios, zona y tipos) cuando QA genere muestras con aceptados en desa.

---

## 5. Orden de prioridad cuando no alcanzan los folios (DEC-A14)

1. Las exclusiones nunca se rompen.
2. Un folio por tipo de documento rechazado.
3. La cuota de cada día.
4. El balance Norte/Sur con la otra zona del mismo día.
5. Otros días del rango.
6. Si en todo el rango no alcanza, la muestra sale con menos folios y se avisa.

---

## 6. Preguntas frecuentes

**¿Por qué dos muestras del mismo periodo dan folios distintos?** La selección dentro de cada grupo es al azar (`ORDER BY NEWID()`). Lo que no varía son las cantidades por día, por zona y por tipo.

**¿Por qué un día quedó con menos folios que su cupo?** Ese día no tenía candidatos suficientes. Los demás días cubrieron la diferencia (4b y 5c).

**¿Por qué no hay un rechazado de cierto tipo de documento?** O ningún folio candidato lo tenía rechazado (pasos 1 y 2 los dejaron fuera), o R se agotó antes de cubrirlo (se atienden primero los tipos más raros).

**¿Por qué un folio rechazado no tiene `IdPantallaRechazo`?** Entró para completar hasta R (paso 4b) y no para cubrir un tipo. El campo solo se llena en el paso 4a.

**¿Por qué un folio cancelado por la IA aparece como rechazado?** Un documento rechazado definitivamente cancela el folio (estatus 91). DEC-A19 los incluye como rechazados; si el expediente quedó incompleto, la revisión muestra los documentos capturados hasta ese momento.

**¿Por qué un folio con un rechazo que se corrigió salió como aceptado?** Solo cuenta el último resultado de cada documento.

**¿Por qué un folio con zona REMOTA o inactiva quedó como Sin zona?** Solo cuentan las zonas Norte y Sur de `tbl_Catalogo_Zonas`. El resto se trata como Sin zona (DEC-A18).

**¿Un AP con marca de riesgo se excluye para siempre?** No. La marca se evalúa **el día que se genera**: si su `FechaVigencia` ya pasó, sus folios vuelven a poder muestrearse.

**¿Puedo pedir más de 80 folios?** Sí, desde la configuración personalizada del día. Si no hay folios para tanto, se genera con lo disponible y el mensaje lo dice.

**¿El SP deduce festivos o "el día anterior"?** No (AJ-12). Lo decide el coordinador al elegir el rango.

---

## 7. Cómo saber por qué un folio entró o no

`Pruebas/QA/QA_Explicar_Folio.sql` es de solo lectura. Con el folio (y el periodo si todavía no está en una muestra) devuelve un renglón por paso: si entra al universo, si lo excluye el riesgo del AP o PROCESAR, si ya estaba en otra muestra y, si está en una, para qué tipo de documento se eligió.

`Pruebas/QA/QA_Buscar_Periodo.sql` lista por día cuántos aceptados y rechazados hay (y de qué zona), útil para escoger un periodo de prueba.

`Pruebas/QA/QA_Resumen_Muestra.sql` resume una muestra ya generada (por día, zona, tipo de rechazo, responsable y bitácora). Para repetir pruebas en desa, `Pruebas/QA/QA_Reiniciar_Muestras.sql` borra las muestras de prueba y libera sus días y folios. La guía de pruebas está en `QA_Guia_Pruebas_GeneracionMuestreo.md`, en esta misma carpeta.

---

## 8. Qué tocar si algo cambia

| Quiero cambiar… | Se cambia en… |
|---|---|
| Cantidad predeterminada (40/40) | Parámetros `AUD_MUESTRA_ACEPTADOS_DEFAULT` y `AUD_MUESTRA_RECHAZADOS_DEFAULT` |
| Claves de PROCESAR que excluyen | Parámetro `AUD_PROCESAR_RECHAZOS_EXCLUIDOS` (lista separada por comas) |
| Quién entra al universo y qué se excluye | `Fn_UniversoMuestra` (script 26), SPEC §4 |
| Cuánto dura la configuración personalizada | `Fn_ConfiguracionVigente` (script 27) |
| El reparto por día, tipo o zona | Pasos 3 a 5 de `Spp_GenerarMuestra` (script 13), SPEC §6 y este documento |
| Los mensajes | `Spp_GenerarMuestra` y SPEC §10.A |

Cuando se cambie cualquiera de las reglas de arriba, actualizar **el SP, SPEC §6 y este documento en el mismo commit** y registrar el cambio en `Liberacion/MANIFIESTO.md`.
