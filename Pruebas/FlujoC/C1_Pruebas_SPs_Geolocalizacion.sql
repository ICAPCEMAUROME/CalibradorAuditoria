USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador › Auditoría — tarea C.1
	Obsoleta	: desde la C.4 los SPs usan datos reales y los folios 51 a 80 no existen. Usar C4_Pruebas.sql.
	Objetivo	: Probar en desa los scripts 21 a 24 y los ajustes al 17 y al 20 (esqueleto con datos de ejemplo).
				  NO se libera.
	Seguro		: solo lectura. Los SPs de escritura validan y no escriben.
	Antes		: ejecutar los scripts 17, 20, 21, 22, 23 y 24.
	Cómo		: 1. Pon tu nómina en @Nomina (tu usuario con perfil 29; 1 también sirve).
				  2. Corre un bloque a la vez (selecciónalo junto con la DECLARE y F5) y compara con "Espera".
				  3. Bloques 6 y 7: cambia tu usuario al perfil 30 y luego al 31; después regrésalo.
	Folios		: 51-59 falta un documento; 60-61 completo sin responder; 62-63 No; 64-65 Sí; 66-80 Finalizado.
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;

DECLARE @Nomina INT = 8469;		-- <- tu nómina

------------------------------------------------------------------------------------------------------------------
-- 1. Sps_GeolocalizacionFolio
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 61;
	-- Espera: domicilio 20.5543, -100.8019 y lo demás NULL; 11 documentos, sin los tres de datos;
	--         Constancia CURP 11:53; solo Enrolamiento 'Coincide con domicilio' (Coincide 1)
EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 62;
	-- Espera: RespuestaRiesgoGeo 0, sin marcaje; 10 documentos (sin Enrolamiento); Aviso Privacidad sin fecha ni
	--         coordenadas y 'Sin coincidencia'; coincide Excepción de Video
EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 65;
	-- Espera: RespuestaRiesgoGeo 1, observación 4, evidencia 14, 'Geolocalización-Residencia AP (Evidencia: Enrolamiento)'
EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 53;
	-- Espera: RS2 con todo NULL; los 11 documentos 'Sin domicilio registrado' y Coincide 0
EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = -1, @p_IdMuestraFolio = 61;			-- Espera: Tu perfil no permite auditar folios.
EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 999;		-- Espera: El folio no existe o no está asignado a ti. RS2 y RS3 vacíos

------------------------------------------------------------------------------------------------------------------
-- 2. Ajustes al 17 (Sps_ExpedienteAuditoria) y al 20 (Spi_EvaluacionDocumento)
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 53;	-- Espera: 13 de 14, PuedeFinalizar 0
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 61;	-- Espera: 14 de 14, PuedeFinalizar 0 (sin responder); 4 hallazgos
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 62;	-- Espera: 13 de 13, PuedeFinalizar 1; 4 hallazgos
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 65;
	-- Espera: 14 de 14, PuedeFinalizar 1, 'Marcado: Suplantación - Documentos alterados - Geolocalización-Residencia AP';
	--         5 hallazgos: el último es Enrolamiento, sin tipo y con 'Riesgo: Geolocalización-Residencia AP'
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 68;	-- Espera: Finalizado, 13 de 13, PuedeEvaluar 0, PuedeFinalizar 0, 5 hallazgos
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 1;
	-- Espera: guardada · siguiente NULL (ya no hay pendientes)

------------------------------------------------------------------------------------------------------------------
-- 3. Spi_MarcajeGeolocalizacion
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60, @p_MarcaRiesgo = 0;
	-- Espera: Geolocalización confirmada. [EJEMPLO]
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60, @p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = 4, @p_IdDocumentoEvidencia = 13;
	-- Espera: Marcaje guardado. [EJEMPLO]
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60;
	-- Espera: Indica si quieres marcar al asesor como riesgo.
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60, @p_MarcaRiesgo = 1, @p_IdDocumentoEvidencia = 13;
	-- Espera: Selecciona la observación del marcaje.
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60, @p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = 9, @p_IdDocumentoEvidencia = 13;
	-- Espera: La observación del marcaje no es válida.
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60, @p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = 4;
	-- Espera: Selecciona el documento de evidencia.
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60, @p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = 4, @p_IdDocumentoEvidencia = 14;
	-- Espera: El documento no pertenece al expediente del folio. (la IA no analizó Enrolamiento)
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60, @p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = 4, @p_IdDocumentoEvidencia = 2;
	-- Espera: El documento no pertenece al expediente del folio. (CURP Datos no se captura)
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 68, @p_MarcaRiesgo = 0;
	-- Espera: El folio ya está finalizado. Solo se puede consultar.

------------------------------------------------------------------------------------------------------------------
-- 4. Spu_FinalizarAuditoria
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Spu_FinalizarAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33;	-- Espera: Documentos pendientes de evaluar: 14.
EXEC [Calibrador].[Spu_FinalizarAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54;	-- Espera: Documentos pendientes de evaluar: 1.
EXEC [Calibrador].[Spu_FinalizarAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 60;	-- Espera: Responde si quieres marcar al asesor como riesgo en Geolocalización de documentos.
EXEC [Calibrador].[Spu_FinalizarAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 62;	-- Espera: Auditoría finalizada. [EJEMPLO]
EXEC [Calibrador].[Spu_FinalizarAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 64;	-- Espera: Auditoría finalizada. [EJEMPLO]
EXEC [Calibrador].[Spu_FinalizarAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 68;	-- Espera: El folio ya está finalizado. Solo se puede consultar.

------------------------------------------------------------------------------------------------------------------
-- 5. Spu_ReabrirFolio (perfil 1 o 29)
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Spu_ReabrirFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 68;	-- Espera: Folio reabierto. [EJEMPLO]
EXEC [Calibrador].[Spu_ReabrirFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54;	-- Espera: Solo se pueden reabrir folios finalizados.
EXEC [Calibrador].[Spu_ReabrirFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 999;	-- Espera: El folio no existe o no está asignado a ti.

------------------------------------------------------------------------------------------------------------------
-- 6. Con tu usuario en perfil 30 (Coordinador B)
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Spu_ReabrirFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 68;	-- Espera: Tu perfil no permite reabrir folios.

------------------------------------------------------------------------------------------------------------------
-- 7. Con tu usuario en perfil 31 (Calibrador): solo tus folios (múltiplos de 4, del 32 al 80)
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 64;						-- Espera: OK, respuesta 1 y evidencia 13
EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 65;						-- Espera: El folio no existe o no está asignado a ti.
EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = @Nomina, @p_IdMuestraFolio = 65, @p_MarcaRiesgo = 0;	-- Espera: El folio no existe o no está asignado a ti.
EXEC [Calibrador].[Spu_FinalizarAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 65;							-- Espera: El folio no existe o no está asignado a ti.
EXEC [Calibrador].[Spu_ReabrirFolio] @p_Nomina = @Nomina, @p_IdMuestraFolio = 68;								-- Espera: Tu perfil no permite reabrir folios.
GO
