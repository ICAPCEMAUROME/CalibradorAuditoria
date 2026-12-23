# Plan C.7: domicilio real del AP con Google Geocoding (cierra la P-10)

**Objetivo:** que la pestaña *Geolocalización* compare cada captura contra el domicilio real del AP y no contra la Constancia CURP. Cubre HU-07 (CA-01 y CA-02). Reglas y pseudocódigo: SPEC §4.9.

**Estado (2026-12-21):** plan con VoBo, incluido el aviso de la C.7.5. **C.7.2 ✅ ejecutada y probada en desa (2026-12-22).** **C.7.1, C.7.3 y C.7.5 ✅ probadas en desa con la clave (2026-12-22).** C.7.4: tolerancia de 30 m (2026-12-23). **C.7.6 ✅ (2026-12-23): guía de QA al día y P-10 cerrada. C.7 cerrada.**

**Decisión del dev (2026-12-22):** las claves de Geocoding quedan **sin restricción de aplicación**. El dev no tiene acceso a los servidores para sacar la IP de salida, y Google no acepta restricción por sitio web en una clave de servidor. Riesgo aceptado, con dos protecciones: la clave solo sirve para Geocoding y el tope diario la limita. Si después se obtiene la IP (Infraestructura), se agrega sin cambiar código. La C.7.1 va en curso con el dev.

## Ya resuelto
- **Fuente:** `EPC.Synonym_DatosEspecialista` con `CLA_EMPRESA = 3`, último registro por `FECHA_ING`. Cubre los 801 AP del último mes.
- **Datos personales:** el dev confirmó que la aprobación de la P-39 cubre enviar el domicilio escrito del AP a Google. Nunca se manda la nómina ni el nombre.
- **Red:** el servidor del API sí llega a `maps.googleapis.com` (dev, 2026-12-21).
- **Costo:** una consulta por AP cada 30 días. El máximo teórico, 80 folios al día, son unas 2,500 al mes; Google da 10,000 gratis y después cobra 5 USD por millar. Falta confirmar cuánto de ese cupo usan ya las apps de producción.

## Tareas

### C.7.1 Servicio y clave en Google Cloud (la haces tú)
**Logra:** una clave que solo sirve para convertir direcciones y solo desde el servidor del API. **Para qué:** si alguien la obtiene, no puede usarla desde otro equipo ni en otra API de Google.

1. **Proyecto.** En `console.cloud.google.com`, elegir el proyecto del mapa del Calibrador (el de la C.6). No usar el proyecto que ya tiene Geocoding en producción: el tope del paso 6 frenaría a esas apps.
2. **Facturación.** En *Facturación*, revisar que el proyecto esté ligado a la cuenta de la empresa. Sin eso Google responde `REQUEST_DENIED`.
3. **Habilitar el servicio.** *APIs y servicios › Biblioteca*, buscar **Geocoding API** y dar clic en *Habilitar*.
4. **Crear la clave.** *APIs y servicios › Credenciales › Crear credenciales › Clave de API*. Una por ambiente: `calibrador-geocoding-desa` y `calibrador-geocoding-prod`. No reutilizar las del mapa: esas están limitadas por sitio web y no funcionan desde un servidor.
5. **Restringir cada clave.**
   - *Restricciones de aplicación › Direcciones IP*: la **IP pública** con la que el servidor del API sale a internet, no la interna. Pedirla a Infraestructura.
   - *Restricciones de API › Restringir clave*: marcar solo **Geocoding API**.
6. **Tope de uso.** En *Geocoding API › Cuotas*, bajar las solicitudes por día a 300. Al pasarse, Google rechaza la llamada, no cobra y la pestaña sigue abriendo.
7. **Alerta de gasto.** *Facturación › Presupuestos y alertas*: agregar el proyecto al presupuesto del mapa o crear uno. Avisa, no detiene el cobro.
8. **Probar desde el servidor del API** con una dirección pública, no la de un empleado:
   ```powershell
   $clave = 'PEGAR_CLAVE'
   $dir   = [uri]::EscapeDataString('Av. Paseo de la Reforma 222, Juárez, Ciudad de México')
   $r = Invoke-RestMethod "https://maps.googleapis.com/maps/api/geocode/json?address=$dir&components=country:MX%7Cpostal_code:06600&key=$clave"
   $r.status; $r.error_message; $r.results[0].geometry
   ```
9. **Guardar la clave en el servidor** (decisión del dev, 2026-12-22): en el `appsettings.json` del sitio del API. En desa la deja el dev al publicar y luego la vacía antes del commit. En producción la coloca Infraestructura, con la instrucción en el paso del API del Formato de Liberación; el paquete no lleva `appsettings*.json`. En git siempre va vacía. Una publicación posterior que copie `appsettings.json` borra la clave: revisar la bitácora después de cada publicación del API. El código también la lee de la variable de entorno `Google__GeocodingApiKey`, si algún día se prefiere esa vía.
10. **Publicar las claves para el equipo.** Página de Confluence [Calibrador: claves de Google Maps y Geocoding](https://invercap.atlassian.net/wiki/spaces/AFIDEV/pages/1415217153), creada el 2026-12-22 con los valores en blanco; la llena el dev, con las claves del mapa y las de Geocoding por ambiente. Es solo la referencia del equipo: los valores se siguen poniendo en `libs/environments` al compilar y en la variable del servidor. En estos documentos y en git va la liga, nunca los valores.

**Se prueba:** el paso 8 responde `OK` desde el servidor, y `REQUEST_DENIED` desde un equipo que salga por otra IP.

### C.7.2 Base de datos
**Logra:** guardar el domicilio por AP, su vigencia y la bitácora. **Para qué:** no pagar llamadas repetidas y saber qué pasó en cada consulta.

| Script | Contenido |
|---|---|
| 33 (nuevo) | Tablas `tbl_DomicilioAP` y `tbl_BitacoraDomicilioAP` |
| 34 (nuevo) | `Sps_DireccionAP` (interno): arma la dirección con los datos de RH |
| 35 (nuevo) | `Spp_PrepararDomicilioAP`: decide si hay que llamar a Google, anota los casos sin llamada y borra lo vencido |
| 36 (nuevo) | `Spi_DomicilioAP`: guarda la respuesta de Google y la anota en la bitácora |
| 31 (cambia) | `Fn_DomicilioAP` lee la tabla en lugar de la Constancia CURP. **Se ejecuta después del 33** |
| 21 (cambia) | `DomicilioAproximado` al final del RS2 |

Cada uno con su rollback y su fila en MANIFIESTO. **Orden en desa:** 33, 31, 34, 35, 36, 21. Desde ese momento, y hasta que la C.7.3 esté publicada, la pestaña dice *Sin domicilio registrado* en todos los folios: la tabla empieza vacía y quien la llena es el API.

**Se prueba:** `Pruebas/FlujoC/C7_Pruebas.sql`, con respuestas de Google simuladas: resultados de la bitácora, cambio de dirección, fila vencida, nómina que no existe en RH y las direcciones reales de hasta 20 APs. Deja los datos como estaban. No simula la caída del servidor de RH.

### C.7.3 API
**Logra:** que al abrir la pestaña se pida a Google solo el domicilio que falta. **Para qué:** el navegador nunca ve la dirección ni la clave.
- `ObtenerGeolocalizacion` llama al 35, a Google si hace falta, al 36 y después al SP 21. El endpoint no cambia.
- Tiempo límite de 5 segundos. Sin clave, sin red o con error de Google, la pestaña abre igual.
- Ni la clave, ni la URL, ni la dirección se escriben en el log.
- Una prueba de la clasificación (`UBICADO`, `CALLE`, `COLONIA`, `SIN_RESULTADO`, `ERROR`) con respuestas de ejemplo. El API no tiene proyecto de pruebas: se corrió aparte, fuera del repo, con 12 respuestas de ejemplo y la falta de clave (2026-12-22).
- Escrito en `GeocodificacionGoogle.cs` y `ExpedienteAuditoriaRepositorio.cs`.

**Se prueba:** abrir un folio dos veces. La primera deja `UBICADO` o `CALLE` en la bitácora; la segunda, `GUARDADO`. Sin la clave configurada queda `ERROR` y la pestaña abre.

### C.7.4 Precisión con domicilios reales
**✅ 2026-12-23: 30 m** (SPEC §4.9; script 29), probada en desa por el dev. **Logra:** saber si 200 m es una tolerancia razonable. **Para qué:** no marcar a un AP por un punto mal ubicado ni dejar pasar una coincidencia real.
- Abrir unos 20 folios de AP distintos y contar por `Resultado` en la bitácora.
- Comparar en Google Maps el punto obtenido contra el domicilio de RH.
- Ajustar `AUD_GEO_TOLERANCIA_METROS` si hace falta; es un dato, no código.

**Se prueba:** tabla de resultados revisada contigo, con la tolerancia definitiva.

### C.7.5 Aviso de domicilio aproximado (VoBo 2026-12-21)
**Logra:** que el calibrador vea *Ubicación aproximada (calle)* cuando Google no ubicó el número. **Para qué:** no tratar igual un punto exacto que el centro de una avenida. El SP 21 ya entrega `DomicilioAproximado` (C.7.2); faltan el modelo del API, el del front y la tarjeta del domicilio.

**Se prueba:** un folio con `CALLE` muestra el aviso y uno con `UBICADO` no.

### C.7.6 Cierre
**Logra:** dejar la P-10 cerrada y lista para liberar. Recorrido en el portal; guía `Docs/Flujo_Geolocalizacion/`, SPEC, PREGUNTAS y MANIFIESTO al día, y la clave de producción anotada como paso previo de la liberación.

**Se prueba:** recorrido completo en desa con un domicilio que coincide, uno que no y una nómina sin registro.

## Orden
C.7.1 y C.7.2 pueden ir en paralelo. Después C.7.3, C.7.5, C.7.4 y C.7.6.

## Riesgos
- **Calle larga:** el centro puede quedar a más de 200 m de la casa. Da falsos en los dos sentidos; por eso la C.7.5.
- **CP equivocado en RH:** el filtro por CP deja ese domicilio en `COLONIA` o `SIN_RESULTADO`. La C.7.4 dirá qué tan seguido pasa.
- **Domicilio desactualizado en RH:** se compara contra lo que RH tenga hoy, no contra el de la fecha de captura.
