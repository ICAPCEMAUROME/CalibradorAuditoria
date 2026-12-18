USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador › Auditoría, tarea C.4.3. Probar las coordenadas (scripts 29, 30, 31 y 21).
				  NO se libera. SOLO DESA.
	Seguro		: el bloque 2 inserta coordenadas de prueba dentro de una transacción que SIEMPRE termina en ROLLBACK.
	Antes		: ejecutar 29, 30, 31 y 21, con al menos un folio en la muestra.
	Cómo		: pon tu nómina en @Nomina (perfil 29 o 1) y corre todo.
	Espera		: 1. el folio con sus datos reales: la Constancia CURP, si tiene coordenada, a 0 m y 'Coincide con
					 domicilio'; sin domicilio, todos 'Sin domicilio registrado'.
				  2A. los 9 renglones en 'OK'.
				  2B. Constancia CURP 25.7853, -100.3010 a 0 m 'Coincide'; si el folio lista INE, a unos 525 m y
					 'Sin coincidencia'. RS2 con ToleranciaMetros 200.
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

	-- 2B
	EXEC Calibrador.Sps_GeolocalizacionFolio @p_Nomina = @Nomina, @p_IdMuestraFolio = @IdMuestraFolio;

	ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;
END CATCH
GO
