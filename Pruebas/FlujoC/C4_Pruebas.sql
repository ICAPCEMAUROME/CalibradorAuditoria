USE [ICAP_Afiliacion]
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON	-- las tablas de evaluacion y marcaje tienen indices filtrados
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador › Auditoría, tareas C.4.3 y C.4.4. Probar las coordenadas (scripts 29, 30, 31 y 21)
				  y el marcaje, finalizar y reabrir (22, 23 y 24). NO se libera. SOLO DESA.
	Seguro		: los bloques 2 y 3 escriben dentro de transacciones que SIEMPRE terminan en ROLLBACK.
	Antes		: ejecutar 29, 30, 33, 31, 21, 22, 23 y 24, con al menos un folio en la muestra.
	Cómo		: pon tu nómina en @Nomina (perfil 29 o 1) y corre todo.
	Espera		: 1. el folio con sus datos reales; sin domicilio guardado del AP, todos 'Sin domicilio registrado'.
					 El domicilio del AP se prueba en C7_Pruebas.sql.
				  2A. los 9 renglones en 'OK'.
				  2B. Constancia CURP 25.7853, -100.3010 a 0 m 'Coincide'; si el folio lista INE, a unos 525 m y
					 'Sin coincidencia'. RS2 con ToleranciaMetros 200.
				  3A y 3B. todos los renglones en 'OK' (con tu nómina en perfil 29 o 1: el 3 también reabre).
	----------------------------------------------------------------------------------------------------------------	*/
SET NOCOUNT ON;

DECLARE @Nomina INT = 8469;				-- <- tu nómina
DECLARE @IdMuestraFolio INT = 111;		-- NULL = el último folio de la muestra

DECLARE @RegistroTraspasoId INT;

SELECT TOP 1 @IdMuestraFolio = IdMuestraFolio, @RegistroTraspasoId = RegistroTraspasoId
FROM Calibrador.tbl_MuestraFolio
WHERE @IdMuestraFolio IS NULL OR IdMuestraFolio = @IdMuestraFolio
ORDER BY IdMuestraFolio DESC;

IF @RegistroTraspasoId IS NULL
BEGIN
	PRINT 'No hay folios en la muestra: genera una en el portal.';
	RETURN;
END

----------------------------------------------------------------------------------------------------------------------
-- 1. DATOS REALES
----------------------------------------------------------------------------------------------------------------------
SELECT '1' AS Bloque, @IdMuestraFolio AS IdMuestraFolio, @RegistroTraspasoId AS RegistroTraspasoId;

EXEC Calibrador.Sps_GeolocalizacionFolio @p_Nomina = @Nomina, @p_IdMuestraFolio = @IdMuestraFolio;

----------------------------------------------------------------------------------------------------------------------
-- 2. CASOS DE LA REGLA (SPEC §4.8). Fecha de mañana para que sean los últimos registros
----------------------------------------------------------------------------------------------------------------------
DECLARE @Manana DATETIME = DATEADD(DAY, 1, GETDATE());

BEGIN TRY
	BEGIN TRANSACTION;

	INSERT INTO dbo.tbl_Bitacora_GeolocalizacionFirmas (RegistroTraspasoId, ClaveDocumento, Geolocalizacion, Fecha, Usuario)
	VALUES
		(@RegistroTraspasoId, '58',		'25.785258503624203-100.30098035424969',	@Manana, @Nomina),	-- sin coma
		(@RegistroTraspasoId, 'INTAP',	'sin permiso',								@Manana, @Nomina),	-- ilegible
		(@RegistroTraspasoId, '31',		'0,0',										@Manana, @Nomina),	-- cae a Geo 6
		(@RegistroTraspasoId, 'INTVD',	'25.786000,-100.300000',					@Manana, @Nomina),
		(@RegistroTraspasoId, '01',		'25.700000,-100.300000',					@Manana, @Nomina),
		(@RegistroTraspasoId, '68',		'25.786000,-100.300000',					DATEADD(MINUTE, 1, @Manana), @Nomina),	-- gana la más reciente
		(@RegistroTraspasoId, '34',		'25.786000, -100.300000',					@Manana, @Nomina),	-- con espacio
		(@RegistroTraspasoId, '14',		'-100.300000,25.785000',					@Manana, @Nomina),	-- invertidas
		(@RegistroTraspasoId, '96',		'25.1.2,-100.3',							@Manana, @Nomina);	-- no numérico

	INSERT INTO Geo.tbl_TramiteGeolocalizacion (idGeolocalizacionProceso, RegistroTraspasoId, Latitud, Longitud, FechaCreacion)
	VALUES
		(3, @RegistroTraspasoId, 25.790000, -100.301000, @Manana),
		(6, @RegistroTraspasoId, 25.790000, -100.301000, @Manana);

	SELECT '2A' AS Bloque, e.IdDoc, e.Caso, x.Latitud, x.Longitud,
		CASE WHEN ISNULL(x.Latitud, 0) = ISNULL(e.Latitud, 0) AND ISNULL(x.Longitud, 0) = ISNULL(e.Longitud, 0)
			THEN 'OK' ELSE 'FALLA' END AS Resultado
	FROM (VALUES
		(1,  'Bitácora 58 sin coma',		25.785259, -100.300980),
		(3,  'Texto ilegible sin respaldo',	NULL,      NULL),
		(4,  'INE por Geo 3',				25.790000, -100.301000),
		(9,  'Foto 0,0 cae a Geo 6',		25.790000, -100.301000),
		(10, 'Video',						25.786000, -100.300000),
		(11, 'Solicitud 01 y 68',			25.786000, -100.300000),
		(12, 'Espacio tras la coma',		25.786000, -100.300000),
		(13, 'Invertidas',					NULL,      NULL),
		(14, 'No numérico',					NULL,      NULL)
	) AS e(IdDoc, Caso, Latitud, Longitud)
	LEFT JOIN Calibrador.Fn_CoordenadasFolio(@RegistroTraspasoId) x
		ON x.IdDocumentoExpediente = e.IdDoc
	ORDER BY e.IdDoc;

	-- 2B. Domicilio del AP de prueba, en el mismo punto que la Constancia CURP
	DELETE d
	FROM Calibrador.tbl_DomicilioAP d
	INNER JOIN Calibrador.tbl_MuestraFolio f ON f.NominaAP = d.NominaAP
	WHERE f.IdMuestraFolio = @IdMuestraFolio;

	INSERT INTO Calibrador.tbl_DomicilioAP (NominaAP, Direccion, Latitud, Longitud, Resultado)
	SELECT NominaAP, 'PRUEBA', 25.785259, -100.300980, 'UBICADO'
	FROM Calibrador.tbl_MuestraFolio
	WHERE IdMuestraFolio = @IdMuestraFolio;

	EXEC Calibrador.Sps_GeolocalizacionFolio @p_Nomina = @Nomina, @p_IdMuestraFolio = @IdMuestraFolio;

	ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;
END CATCH

----------------------------------------------------------------------------------------------------------------------
-- 3. MARCAJE, FINALIZAR Y REABRIR (SPEC §10.C). Parte de un folio Pendiente sin evaluar ni responder
----------------------------------------------------------------------------------------------------------------------
DECLARE @R TABLE (Paso INT IDENTITY(1,1), Correcto BIT, Mensaje VARCHAR(500));
DECLARE @Estado TABLE (Dato VARCHAR(40), Esperado VARCHAR(100), Obtenido VARCHAR(100));
DECLARE @Listados INT, @Evidencia TINYINT, @UltimaMarca INT, @UltimaBitacora INT;

SELECT @Listados = COUNT(*),
	@Evidencia = MIN(CASE WHEN PlantillaVisor <> 'DATOS' THEN IdDocumentoExpediente END)
FROM Calibrador.Fn_DocumentosFolio(@RegistroTraspasoId)
WHERE EnLista = 1;

BEGIN TRY
	BEGIN TRANSACTION;

	UPDATE Calibrador.tbl_MuestraFolio SET IdEstatusAuditoria = 1, RespuestaRiesgoGeo = NULL WHERE IdMuestraFolio = @IdMuestraFolio;
	UPDATE Calibrador.tbl_MarcajeFolio SET Vigente = 0 WHERE IdMuestraFolio = @IdMuestraFolio;
	UPDATE Calibrador.tbl_EvaluacionDocumento SET Vigente = 0 WHERE IdMuestraFolio = @IdMuestraFolio;

	SELECT @UltimaMarca = ISNULL(MAX(IdMarcajeFolio), 0) FROM Calibrador.tbl_MarcajeFolio;
	SELECT @UltimaBitacora = ISNULL(MAX(IdBitacoraEstatusFolio), 0) FROM Calibrador.tbl_BitacoraEstatusFolio;

	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spu_FinalizarAuditoria @Nomina, @IdMuestraFolio;			-- 1
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_MarcajeGeolocalizacion @Nomina, @IdMuestraFolio;		-- 2
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_MarcajeGeolocalizacion @Nomina, @IdMuestraFolio, 1;		-- 3
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_MarcajeGeolocalizacion @Nomina, @IdMuestraFolio, 1, 4, 2;	-- 4: CURP Datos
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_MarcajeGeolocalizacion @Nomina, @IdMuestraFolio, 1, 4, @Evidencia;	-- 5
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_MarcajeGeolocalizacion @Nomina, @IdMuestraFolio, 1, 5, @Evidencia;	-- 6: reemplaza

	-- Todos los documentos evaluados Correcto
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, NominaEvalua)
	SELECT @IdMuestraFolio, IdDocumentoExpediente, 1, @Nomina
	FROM Calibrador.Fn_DocumentosFolio(@RegistroTraspasoId)
	WHERE EnLista = 1;

	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spu_FinalizarAuditoria @Nomina, @IdMuestraFolio;			-- 7
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spu_FinalizarAuditoria @Nomina, @IdMuestraFolio;			-- 8
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_MarcajeGeolocalizacion @Nomina, @IdMuestraFolio, 0;		-- 9
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spu_ReabrirFolio @Nomina, @IdMuestraFolio;					-- 10
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spu_ReabrirFolio @Nomina, @IdMuestraFolio;					-- 11
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_MarcajeGeolocalizacion @Nomina, @IdMuestraFolio, 0;		-- 12
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spu_FinalizarAuditoria @Nomina, @IdMuestraFolio;			-- 13: desde Pendiente

	INSERT INTO @Estado
	SELECT 'Estatus del folio', '3', CONVERT(VARCHAR(10), IdEstatusAuditoria)
	FROM Calibrador.tbl_MuestraFolio WHERE IdMuestraFolio = @IdMuestraFolio
	UNION ALL
	SELECT 'RespuestaRiesgoGeo', '0', CONVERT(VARCHAR(10), RespuestaRiesgoGeo)
	FROM Calibrador.tbl_MuestraFolio WHERE IdMuestraFolio = @IdMuestraFolio
	UNION ALL
	SELECT 'Marcas geo creadas / vigentes', '2 / 0',
		CONVERT(VARCHAR(10), COUNT(*)) + ' / ' + CONVERT(VARCHAR(10), ISNULL(SUM(CASE WHEN Vigente = 1 THEN 1 ELSE 0 END), 0))
	FROM Calibrador.tbl_MarcajeFolio
	WHERE IdMuestraFolio = @IdMuestraFolio AND IdMarcajeFolio > @UltimaMarca
	UNION ALL
	SELECT 'Bitácora', 'FINALIZAR REABRIR FINALIZAR', RTRIM((
		SELECT Accion + ' '
		FROM Calibrador.tbl_BitacoraEstatusFolio
		WHERE IdMuestraFolio = @IdMuestraFolio AND IdBitacoraEstatusFolio > @UltimaBitacora
		ORDER BY IdBitacoraEstatusFolio
		FOR XML PATH('')));

	ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;
END CATCH

SELECT '3A' AS Bloque, e.Paso, r.Mensaje, e.Mensaje AS Esperado,
	CASE WHEN r.Mensaje = e.Mensaje THEN 'OK' ELSE 'FALLA' END AS Resultado
FROM (VALUES
	(1,  'Documentos pendientes de evaluar: ' + CONVERT(VARCHAR(10), @Listados) + '.'),
	(2,  'Indica si quieres marcar al asesor como riesgo.'),
	(3,  'Selecciona la observación del marcaje.'),
	(4,  'El documento no pertenece al expediente del folio.'),
	(5,  'Marcaje guardado.'),
	(6,  'Marcaje guardado.'),
	(7,  'Auditoría finalizada.'),
	(8,  'El folio ya está finalizado. Solo se puede consultar.'),
	(9,  'El folio ya está finalizado. Solo se puede consultar.'),
	(10, 'Folio reabierto.'),
	(11, 'Solo se pueden reabrir folios finalizados.'),
	(12, 'Geolocalización confirmada.'),
	(13, 'Auditoría finalizada.')
) AS e(Paso, Mensaje)
LEFT JOIN @R r ON r.Paso = e.Paso
ORDER BY e.Paso;

SELECT '3B' AS Bloque, Dato, Obtenido, Esperado,
	CASE WHEN Obtenido = Esperado THEN 'OK' ELSE 'FALLA' END AS Resultado
FROM @Estado;
GO
