USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spi_MarcajeGeolocalizacion]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spi_MarcajeGeolocalizacion] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spi_MarcajeGeolocalizacion]
(
	@p_Nomina					INT			= NULL,
	@p_IdMuestraFolio			INT			= NULL,
	@p_MarcaRiesgo				BIT			= NULL,		-- 1 Sí, 0 No
	@p_IdObservacionMarcaje		TINYINT		= NULL,
	@p_IdDocumentoEvidencia		TINYINT		= NULL		-- fila seleccionada en la tabla
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Guarda la respuesta a ¿Quiere marcar al asesor como riesgo? en Geolocalización de documentos.
					  Una sola respuesta por folio: guardar otra vez reemplaza la anterior. Contrato: SPEC §10.C.
					  Sí exige la observación y el documento de evidencia; con No se ignoran.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. Sin RS2: el front vuelve a consultar el expediente.
	Esqueleto (C.1)	: permiso, catálogos y validaciones reales; NO ESCRIBE y su mensaje de éxito termina en [EJEMPLO].
					  En la C.4, en una transacción: la marca de geolocalización vigente pasa a Vigente = 0; con Sí inserta
					  la nueva en Calibrador.tbl_MarcajeFolio con IdDocumentoEvidencia; actualiza
					  tbl_MuestraFolio.RespuestaRiesgoGeo. No cambia el estatus del folio ni toca las marcas de la
					  revisión documental.

	Ejemplos
		EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = 123456, @p_IdMuestraFolio = 60, @p_MarcaRiesgo = 0;
		EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = 123456, @p_IdMuestraFolio = 60, @p_MarcaRiesgo = 1,
			@p_IdObservacionMarcaje = 4, @p_IdDocumentoEvidencia = 13;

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
		@NominaAsignado			INT;

	IF @p_IdObservacionMarcaje = 0		SET @p_IdObservacionMarcaje = NULL;
	IF @p_IdDocumentoEvidencia = 0		SET @p_IdDocumentoEvidencia = NULL;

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

		------------------------------------------------------------------------------------------------------------------
		-- 2. VALIDACIONES (en el orden del contrato)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1 AND @IdEstatusAuditoria = 3
			SELECT @Ejecucion = 0, @Mensaje = 'El folio ya está finalizado. Solo se puede consultar.';

		IF @Ejecucion = 1 AND @p_MarcaRiesgo IS NULL
			SELECT @Ejecucion = 0, @Mensaje = 'Indica si quieres marcar al asesor como riesgo.';

		IF @Ejecucion = 1 AND @p_MarcaRiesgo = 1
		BEGIN
			IF @p_IdObservacionMarcaje IS NULL
				SELECT @Ejecucion = 0, @Mensaje = 'Selecciona la observación del marcaje.';

			IF @Ejecucion = 1
				AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_CatObservacionMarcaje] WITH (NOLOCK) WHERE IdObservacionMarcaje = @p_IdObservacionMarcaje AND Activo = 1)
				SELECT @Ejecucion = 0, @Mensaje = 'La observación del marcaje no es válida.';

			IF @Ejecucion = 1 AND @p_IdDocumentoEvidencia IS NULL
				SELECT @Ejecucion = 0, @Mensaje = 'Selecciona el documento de evidencia.';

			-- Los mismos documentos de Sps_GeolocalizacionFolio
			IF @Ejecucion = 1 AND NOT EXISTS (
				SELECT 1
				FROM [Calibrador].[tbl_CatDocumentoExpediente] WITH (NOLOCK)
				WHERE IdDocumentoExpediente = @p_IdDocumentoEvidencia
					AND PlantillaVisor <> 'DATOS'
					AND NOT (@p_IdMuestraFolio % 2 = 0 AND IdDocumentoExpediente = 14)
			)
				SELECT @Ejecucion = 0, @Mensaje = 'El documento no pertenece al expediente del folio.';
		END

		------------------------------------------------------------------------------------------------------------------
		-- 3. GUARDAR (C.4: marca y respuesta del folio)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
			SET @Mensaje = CASE WHEN @p_MarcaRiesgo = 1 THEN 'Marcaje guardado.' ELSE 'Geolocalización confirmada.' END + ' [EJEMPLO]';
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spi_MarcajeGeolocalizacion] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;
END
GO
