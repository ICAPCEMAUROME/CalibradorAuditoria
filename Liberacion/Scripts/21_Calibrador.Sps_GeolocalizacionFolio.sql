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
					  del AP, y la respuesta de riesgo guardada. Contrato: SPEC §10.C.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 domicilio del AP y respuesta de riesgo (una fila).
					  RS3 documentos del expediente con su captura, sin los de plantilla DATOS.
	Esqueleto (C.1)	: permiso y catálogos reales; coordenadas, domicilio y respuesta son de ejemplo y cuadran con
					  Sps_ExpedienteAuditoria:
					  1-61 sin responder; 62 y 63 No; 64 y 65 Sí; 66-80 nones No, pares Sí.
					  El último documento del folio coincide con el domicilio y es la evidencia de las marcas.
					  Pares: Aviso Privacidad sin coordenadas. Folio 53: AP sin domicilio.
					  En la C.4: coordenadas de SPEC §4.8; domicilio del AP y tolerancia, PENDIENTE (P-10).

	Ejemplos
		EXEC [Calibrador].[Sps_GeolocalizacionFolio] @p_Nomina = 123456, @p_IdMuestraFolio = 64;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea C.1).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@VerTodosLosFolios		BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@IdEstatusAuditoria		TINYINT,
		@NominaAsignado			INT,
		@InicioCaptura			DATETIME,
		@UltimoDocumento		TINYINT,
		@LatitudDomicilio		DECIMAL(9,6),
		@LongitudDomicilio		DECIMAL(9,6),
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
		Longitud				DECIMAL(9,6)
	);

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO (ejemplo: misma regla que la bandeja; C.4: Calibrador.tbl_MuestraFolio)
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeAuditar = PuedeAuditar
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeAuditar = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite auditar folios.';

		IF @Ejecucion = 1 AND @p_IdMuestraFolio BETWEEN 1 AND 80
			SELECT
				@IdEstatusAuditoria	= CASE WHEN @p_IdMuestraFolio <= 50 THEN 1 WHEN @p_IdMuestraFolio <= 65 THEN 2 ELSE 3 END,
				@NominaAsignado		= CASE WHEN @p_IdMuestraFolio <= 30 THEN NULL
										WHEN @p_IdMuestraFolio % 4 = 0 THEN @p_Nomina
										ELSE 999990 + @p_IdMuestraFolio % 4 END;

		IF @Ejecucion = 1 AND (@IdEstatusAuditoria IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		IF @Ejecucion = 1
		BEGIN
			--------------------------------------------------------------------------------------------------------------
			-- 2. DOMICILIO DEL AP (ejemplo; el real es PENDIENTE P-10)
			--------------------------------------------------------------------------------------------------------------
			IF @p_IdMuestraFolio <> 53
				SELECT @LatitudDomicilio = 20.5543, @LongitudDomicilio = -100.8019;

			--------------------------------------------------------------------------------------------------------------
			-- 3. DOCUMENTOS Y SU CAPTURA (C.4: los del expediente con las fuentes de SPEC §4.8)
			--------------------------------------------------------------------------------------------------------------
			-- Mismo día de la firma del folio en Sps_MuestreoDiario, desde las 11:53
			SET @InicioCaptura = DATEADD(MINUTE, 713, DATEADD(DAY, -(3 + @p_IdMuestraFolio % 3), CONVERT(DATETIME, CONVERT(DATE, GETDATE()))));

			INSERT INTO @Documentos (IdDocumentoExpediente, Documento, Orden, FechaCaptura, Latitud, Longitud)
			SELECT
				IdDocumentoExpediente,
				Documento,
				Orden,
				DATEADD(MINUTE, (Orden - 1) * 2, @InicioCaptura),
				20.5241,
				-100.8117
			FROM [Calibrador].[tbl_CatDocumentoExpediente] WITH (NOLOCK)
			WHERE PlantillaVisor <> 'DATOS'
				AND NOT (@p_IdMuestraFolio % 2 = 0 AND IdDocumentoExpediente = 14);

			SELECT @UltimoDocumento = MAX(IdDocumentoExpediente) FROM @Documentos;

			UPDATE @Documentos
			SET Latitud = 20.5543, Longitud = -100.8019
			WHERE IdDocumentoExpediente = @UltimoDocumento;

			IF @p_IdMuestraFolio % 2 = 0
				UPDATE @Documentos
				SET FechaCaptura = NULL, Latitud = NULL, Longitud = NULL
				WHERE IdDocumentoExpediente = 3;

			--------------------------------------------------------------------------------------------------------------
			-- 4. RESPUESTA DE RIESGO (C.4: tbl_MuestraFolio.RespuestaRiesgoGeo y la marca vigente de tbl_MarcajeFolio)
			--------------------------------------------------------------------------------------------------------------
			SET @RespuestaRiesgoGeo = CASE
				WHEN @p_IdMuestraFolio IN (64, 65) OR (@p_IdMuestraFolio >= 66 AND @p_IdMuestraFolio % 2 = 0) THEN 1
				WHEN @p_IdMuestraFolio >= 62 THEN 0 END;

			IF @RespuestaRiesgoGeo = 1
				SELECT @IdObservacionMarcaje = 4, @IdDocumentoEvidencia = @UltimoDocumento;

			SELECT @Marcaje = o.ObservacionMarcaje + ' (Evidencia: ' + d.Documento + ')'
			FROM [Calibrador].[tbl_CatObservacionMarcaje] o WITH (NOLOCK)
			INNER JOIN @Documentos d
				ON d.IdDocumentoExpediente = @IdDocumentoEvidencia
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

	-- RS2 Domicilio del AP y respuesta de riesgo. El texto lleva 4 decimales, como el mockup; el mapa usa los 6
	SELECT
		CONVERT(VARCHAR(12), CONVERT(DECIMAL(9,4), @LatitudDomicilio))
			+ ', ' + CONVERT(VARCHAR(12), CONVERT(DECIMAL(9,4), @LongitudDomicilio))	AS CoordenadasDomicilio,
		@LatitudDomicilio																AS LatitudDomicilio,
		@LongitudDomicilio																AS LongitudDomicilio,
		@RespuestaRiesgoGeo																AS RespuestaRiesgoGeo,
		@IdObservacionMarcaje															AS IdObservacionMarcaje,
		@IdDocumentoEvidencia															AS IdDocumentoEvidencia,
		@Marcaje																		AS Marcaje
	WHERE @Ejecucion = 1;

	-- RS3 Documentos. Ejemplo: coincide si es el mismo punto; C.4: con la tolerancia de P-10
	SELECT
		d.IdDocumentoExpediente															AS IdDocumentoExpediente,
		d.Documento																		AS Documento,
		CONVERT(CHAR(10), d.FechaCaptura, 103)											AS Fecha,
		CONVERT(CHAR(5), d.FechaCaptura, 108)											AS Hora,
		CONVERT(VARCHAR(12), CONVERT(DECIMAL(9,4), d.Latitud))
			+ ', ' + CONVERT(VARCHAR(12), CONVERT(DECIMAL(9,4), d.Longitud))			AS Coordenadas,
		d.Latitud																		AS Latitud,
		d.Longitud																		AS Longitud,
		CONVERT(BIT, CASE WHEN d.Latitud = @LatitudDomicilio AND d.Longitud = @LongitudDomicilio THEN 1 ELSE 0 END)	AS Coincide,
		CASE
			WHEN @LatitudDomicilio IS NULL OR @LongitudDomicilio IS NULL THEN 'Sin domicilio registrado'
			WHEN d.Latitud = @LatitudDomicilio AND d.Longitud = @LongitudDomicilio THEN 'Coincide con domicilio'
			ELSE 'Sin coincidencia'
		END																				AS Coincidencia
	FROM @Documentos d
	WHERE @Ejecucion = 1
	ORDER BY d.Orden;
END
GO
