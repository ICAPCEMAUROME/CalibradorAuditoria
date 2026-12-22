USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_GeolocalizacionFolio]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_GeolocalizacionFolio] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_GeolocalizacionFolio]
(
	@p_Nomina			INT		= NULL,
	@p_IdMuestraFolio	INT		= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Pestaña Geolocalización de documentos: dónde y cuándo se capturó cada documento contra el domicilio
					  del AP, y la respuesta de riesgo guardada. Contrato: SPEC §10.C. Reglas: SPEC §4.8.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 domicilio del AP, respuesta de riesgo y tolerancia (una fila).
					  RS3 documentos analizados por la IA con su captura, sin los de plantilla DATOS.
	Domicilio del AP: el que guardó Spi_DomicilioAP. El API lo pide a Google antes de llamar a este SP (SPEC §4.9).

	Ejemplos
		EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = 123456, @p_IdMuestraFolio = 111;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea C.1).
	0002	Mauro Mendez			2026-12-18		Datos reales; agrega ToleranciaMetros y DistanciaMetros (tarea C.4.3).
	0003	Mauro Mendez			2026-12-21		Agrega DomicilioAproximado al final del RS2 (tarea C.7.5).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@VerTodosLosFolios		BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@RegistroTraspasoId		INT,
		@NominaAsignado			INT,
		@ToleranciaMetros		INT,
		@LatitudDomicilio		DECIMAL(9,6),
		@LongitudDomicilio		DECIMAL(9,6),
		@DomicilioAproximado	BIT				= 0,	-- 1 = Google solo ubicó la calle
		@Domicilio				GEOGRAPHY,
		@RespuestaRiesgoGeo		BIT,				-- NULL = sin responder
		@IdObservacionMarcaje	TINYINT,
		@IdDocumentoEvidencia	TINYINT,
		@Marcaje				VARCHAR(250);

	DECLARE @Documentos TABLE (
		IdDocumentoExpediente	TINYINT PRIMARY KEY,
		Documento				VARCHAR(60),
		Orden					TINYINT,
		FechaCaptura			DATETIME,
		Latitud					DECIMAL(9,6),
		Longitud				DECIMAL(9,6),
		DistanciaMetros			INT
	);

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeAuditar = PuedeAuditar
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeAuditar = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite auditar folios.';

		IF @Ejecucion = 1
			SELECT
				@RegistroTraspasoId	= RegistroTraspasoId,
				@NominaAsignado		= NominaAsignado,
				@RespuestaRiesgoGeo	= RespuestaRiesgoGeo
			FROM [Calibrador].[tbl_MuestraFolio] WITH (NOLOCK)
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

		IF @Ejecucion = 1 AND (@RegistroTraspasoId IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		IF @Ejecucion = 1
		BEGIN
			--------------------------------------------------------------------------------------------------------------
			-- 2. DOMICILIO DEL AP Y TOLERANCIA
			--------------------------------------------------------------------------------------------------------------
			SELECT @ToleranciaMetros = CASE WHEN Valor <> '' AND Valor NOT LIKE '%[^0-9]%' THEN CONVERT(INT, Valor) END
			FROM dbo.tbl_Catalogo_Parametros WITH (NOLOCK)
			WHERE Clave = 'AUD_GEO_TOLERANCIA_METROS';

			SET @ToleranciaMetros = ISNULL(@ToleranciaMetros, 200);

			SELECT @LatitudDomicilio = Latitud, @LongitudDomicilio = Longitud, @DomicilioAproximado = Aproximado
			FROM [Calibrador].[Fn_DomicilioAP](@RegistroTraspasoId);

			IF @LatitudDomicilio IS NOT NULL
				SET @Domicilio = geography::Point(@LatitudDomicilio, @LongitudDomicilio, 4326);

			--------------------------------------------------------------------------------------------------------------
			-- 3. DOCUMENTOS, SU CAPTURA Y LA DISTANCIA AL DOMICILIO
			--------------------------------------------------------------------------------------------------------------
			INSERT INTO @Documentos (IdDocumentoExpediente, Documento, Orden, FechaCaptura, Latitud, Longitud, DistanciaMetros)
			SELECT
				d.IdDocumentoExpediente,
				d.Documento,
				d.Orden,
				x.FechaCaptura,
				x.Latitud,
				x.Longitud,
				CASE WHEN @Domicilio IS NOT NULL AND x.Latitud IS NOT NULL
					THEN CONVERT(INT, ROUND(@Domicilio.STDistance(geography::Point(x.Latitud, x.Longitud, 4326)), 0)) END
			FROM [Calibrador].[Fn_DocumentosFolio](@RegistroTraspasoId) d
			INNER JOIN [Calibrador].[Fn_CoordenadasFolio](@RegistroTraspasoId) x
				ON x.IdDocumentoExpediente = d.IdDocumentoExpediente
			WHERE d.EnLista = 1;

			--------------------------------------------------------------------------------------------------------------
			-- 4. MARCA VIGENTE DE GEOLOCALIZACIÓN
			--------------------------------------------------------------------------------------------------------------
			SELECT @IdObservacionMarcaje = IdObservacionMarcaje, @IdDocumentoEvidencia = IdDocumentoEvidencia
			FROM [Calibrador].[tbl_MarcajeFolio] WITH (NOLOCK)
			WHERE IdMuestraFolio = @p_IdMuestraFolio
				AND IdEvaluacionDocumento IS NULL
				AND Vigente = 1;

			SELECT @Marcaje = o.ObservacionMarcaje + ' (Evidencia: ' + c.Documento + ')'
			FROM [Calibrador].[tbl_CatObservacionMarcaje] o WITH (NOLOCK)
			INNER JOIN [Calibrador].[tbl_CatDocumentoExpediente] c WITH (NOLOCK)
				ON c.IdDocumentoExpediente = @IdDocumentoEvidencia
			WHERE o.IdObservacionMarcaje = @IdObservacionMarcaje;
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_GeolocalizacionFolio] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	------------------------------------------------------------------------------------------------------------------
	-- 5. SALIDA. Con error, los demás result sets van vacíos.
	------------------------------------------------------------------------------------------------------------------
	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	-- RS2 Domicilio del AP, respuesta de riesgo y tolerancia. El texto lleva 4 decimales, como el mockup; el mapa usa los 6
	SELECT
		CONVERT(VARCHAR(12), CONVERT(DECIMAL(9,4), @LatitudDomicilio))
			+ ', ' + CONVERT(VARCHAR(12), CONVERT(DECIMAL(9,4), @LongitudDomicilio))	AS CoordenadasDomicilio,
		@LatitudDomicilio																AS LatitudDomicilio,
		@LongitudDomicilio																AS LongitudDomicilio,
		@RespuestaRiesgoGeo																AS RespuestaRiesgoGeo,
		@IdObservacionMarcaje															AS IdObservacionMarcaje,
		@IdDocumentoEvidencia															AS IdDocumentoEvidencia,
		@Marcaje																		AS Marcaje,
		@ToleranciaMetros																AS ToleranciaMetros,
		@DomicilioAproximado															AS DomicilioAproximado
	WHERE @Ejecucion = 1;

	-- RS3 Documentos
	SELECT
		d.IdDocumentoExpediente															AS IdDocumentoExpediente,
		d.Documento																		AS Documento,
		CONVERT(CHAR(10), d.FechaCaptura, 103)											AS Fecha,
		CONVERT(CHAR(5), d.FechaCaptura, 108)											AS Hora,
		CONVERT(VARCHAR(12), CONVERT(DECIMAL(9,4), d.Latitud))
			+ ', ' + CONVERT(VARCHAR(12), CONVERT(DECIMAL(9,4), d.Longitud))			AS Coordenadas,
		d.Latitud																		AS Latitud,
		d.Longitud																		AS Longitud,
		CONVERT(BIT, CASE WHEN d.DistanciaMetros <= @ToleranciaMetros THEN 1 ELSE 0 END)	AS Coincide,
		CASE
			WHEN @Domicilio IS NULL THEN 'Sin domicilio registrado'
			WHEN d.DistanciaMetros <= @ToleranciaMetros THEN 'Coincide con domicilio'
			ELSE 'Sin coincidencia'
		END																				AS Coincidencia,
		d.DistanciaMetros																AS DistanciaMetros
	FROM @Documentos d
	WHERE @Ejecucion = 1
	ORDER BY d.Orden;
END
GO
