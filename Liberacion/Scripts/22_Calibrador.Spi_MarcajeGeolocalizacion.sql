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
					  Una sola respuesta por folio: guardar otra vez reemplaza la anterior y la marca anterior queda
					  con Vigente = 0 como historial. No cambia el estatus del folio, no escribe en la bitácora ni toca
					  las marcas de la revisión documental. Contrato: SPEC §10.C.
					  Sí exige la observación y el documento de evidencia; con No se ignoran.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. Sin RS2: el front vuelve a consultar el expediente.

	Ejemplos
		EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = 123456, @p_IdMuestraFolio = 111, @p_MarcaRiesgo = 0;
		EXEC [Calibrador].[Spi_MarcajeGeolocalizacion] @p_Nomina = 123456, @p_IdMuestraFolio = 111, @p_MarcaRiesgo = 1,
			@p_IdObservacionMarcaje = 4, @p_IdDocumentoEvidencia = 1;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea C.1).
	0002	Mauro Mendez			2026-12-18		Guarda la marca y la respuesta (tarea C.4.4).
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
		@IdEstatusAuditoria		TINYINT,
		@NominaAsignado			INT;

	IF @p_IdObservacionMarcaje = 0		SET @p_IdObservacionMarcaje = NULL;
	IF @p_IdDocumentoEvidencia = 0		SET @p_IdDocumentoEvidencia = NULL;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeAuditar = PuedeAuditar
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeAuditar = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite auditar folios.';

		IF @Ejecucion = 1
			SELECT @RegistroTraspasoId = RegistroTraspasoId, @NominaAsignado = NominaAsignado, @IdEstatusAuditoria = IdEstatusAuditoria
			FROM [Calibrador].[tbl_MuestraFolio]
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

		IF @Ejecucion = 1 AND (@RegistroTraspasoId IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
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
				FROM [Calibrador].[Fn_DocumentosFolio](@RegistroTraspasoId)
				WHERE IdDocumentoExpediente = @p_IdDocumentoEvidencia
					AND EnLista = 1
					AND PlantillaVisor <> 'DATOS'
			)
				SELECT @Ejecucion = 0, @Mensaje = 'El documento no pertenece al expediente del folio.';
		END

		------------------------------------------------------------------------------------------------------------------
		-- 3. GUARDAR
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			BEGIN TRANSACTION;

			-- El bloqueo del folio pone en fila dos guardados a la vez; el estatus se vuelve a leer ya bloqueado
			SELECT @IdEstatusAuditoria = IdEstatusAuditoria
			FROM [Calibrador].[tbl_MuestraFolio] WITH (UPDLOCK, HOLDLOCK)
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

			IF @IdEstatusAuditoria = 3
				SELECT @Ejecucion = 0, @Mensaje = 'El folio ya está finalizado. Solo se puede consultar.';

			IF @Ejecucion = 1
			BEGIN
				UPDATE [Calibrador].[tbl_MarcajeFolio]
				SET Vigente = 0
				WHERE IdMuestraFolio = @p_IdMuestraFolio
					AND IdEvaluacionDocumento IS NULL
					AND Vigente = 1;

				IF @p_MarcaRiesgo = 1
					INSERT INTO [Calibrador].[tbl_MarcajeFolio] (IdMuestraFolio, IdDocumentoEvidencia, IdObservacionMarcaje, NominaRegistra)
					VALUES (@p_IdMuestraFolio, @p_IdDocumentoEvidencia, @p_IdObservacionMarcaje, @p_Nomina);

				UPDATE [Calibrador].[tbl_MuestraFolio]
				SET RespuestaRiesgoGeo = @p_MarcaRiesgo
				WHERE IdMuestraFolio = @p_IdMuestraFolio;

				SET @Mensaje = CASE WHEN @p_MarcaRiesgo = 1 THEN 'Marcaje guardado.' ELSE 'Geolocalización confirmada.' END;
			END

			COMMIT TRANSACTION;
		END
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0
			ROLLBACK TRANSACTION;

		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spi_MarcajeGeolocalizacion] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;
END
GO
