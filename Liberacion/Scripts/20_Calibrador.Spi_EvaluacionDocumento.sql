USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spi_EvaluacionDocumento]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spi_EvaluacionDocumento] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spi_EvaluacionDocumento]
(
	@p_Nomina					INT				= NULL,
	@p_IdMuestraFolio			INT				= NULL,
	@p_IdDocumentoExpediente	TINYINT			= NULL,
	@p_ResultadoRevision		BIT				= NULL,		-- 1 Correcto, 0 Incorrecto
	@p_IdTipoHallazgo			SMALLINT		= NULL,
	@p_ComentarioHallazgo		VARCHAR(500)	= NULL,
	@p_MarcaRiesgo				BIT				= 0,
	@p_IdObservacionMarcaje		TINYINT			= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Guarda la evaluación del calibrador sobre un documento del folio. Contrato: SPEC §10.B.
					  Incorrecto exige un tipo de hallazgo o la marca de riesgo (DEC-A04); la marca exige su observación.
					  Con Correcto se ignoran hallazgo, comentario y marca.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 SiguienteIdDocumento: el siguiente Pendiente de la lista y, si ya no
					  hay adelante, el primero; NULL si no queda ninguno (solo con éxito).
	Reglas			: folio de Calibrador.tbl_MuestraFolio; solo se evalúan documentos de la lista (Fn_DocumentosFolio). En
					  una transacción y con el folio bloqueado: la evaluación vigente del documento y su marca pasan a
					  Vigente = 0 (historial), se insertan las nuevas y un folio Pendiente, también el reabierto, pasa a
					  En revisión con su renglón EVALUAR en la bitácora (solo cuando cambia el estatus).

	Ejemplos
		EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = 123456, @p_IdMuestraFolio = 103, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 1;
		EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = 123456, @p_IdMuestraFolio = 103, @p_IdDocumentoExpediente = 2, @p_ResultadoRevision = 0,
			@p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = 3;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea B.1).
	0002	Mauro Mendez			2026-12-14		Ejemplo: los folios pares salen sin Enrolamiento (documento que la IA no analizó).
	0003	Mauro Mendez			2026-12-14		Ejemplo: del 60 al 65 ya no hay documentos pendientes (tarea C.1).
	0004	Mauro Mendez			2026-12-18		Guarda de verdad (tarea B.4.4). Mismas columnas.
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
		@IdEvaluacion			INT,
		@NominaAsignado			INT,
		@OrdenActual			TINYINT,
		@SiguienteIdDocumento	TINYINT;

	DECLARE @Documentos TABLE (
		IdDocumentoExpediente	TINYINT PRIMARY KEY,
		Orden					TINYINT
	);

	IF @p_IdTipoHallazgo = 0			SET @p_IdTipoHallazgo = NULL;
	IF @p_IdObservacionMarcaje = 0		SET @p_IdObservacionMarcaje = NULL;
	SET @p_MarcaRiesgo = ISNULL(@p_MarcaRiesgo, 0);
	SET @p_ComentarioHallazgo = NULLIF(LTRIM(RTRIM(@p_ComentarioHallazgo)), '');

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
		IF @Ejecucion = 1
		BEGIN
			INSERT INTO @Documentos (IdDocumentoExpediente, Orden)
			SELECT IdDocumentoExpediente, Orden
			FROM [Calibrador].[Fn_DocumentosFolio](@RegistroTraspasoId)
			WHERE EnLista = 1;

			SELECT @OrdenActual = Orden
			FROM @Documentos
			WHERE IdDocumentoExpediente = @p_IdDocumentoExpediente;

			IF @OrdenActual IS NULL
				SELECT @Ejecucion = 0, @Mensaje = 'El documento no pertenece al expediente del folio.';
		END

		IF @Ejecucion = 1 AND @IdEstatusAuditoria = 3
			SELECT @Ejecucion = 0, @Mensaje = 'El folio ya está finalizado. Solo se puede consultar.';

		IF @Ejecucion = 1 AND @p_ResultadoRevision IS NULL
			SELECT @Ejecucion = 0, @Mensaje = 'Selecciona el resultado de revisión.';

		IF @Ejecucion = 1 AND @p_ResultadoRevision = 0
		BEGIN
			IF @p_IdTipoHallazgo IS NULL AND @p_MarcaRiesgo = 0
				SELECT @Ejecucion = 0, @Mensaje = 'Selecciona un tipo de hallazgo o marca al asesor como riesgo.';

			IF @Ejecucion = 1 AND @p_IdTipoHallazgo IS NOT NULL
				AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_CatTipoHallazgo] WITH (NOLOCK) WHERE IdTipoHallazgo = @p_IdTipoHallazgo AND Activo = 1)
				SELECT @Ejecucion = 0, @Mensaje = 'El tipo de hallazgo no es válido.';

			IF @Ejecucion = 1 AND @p_MarcaRiesgo = 1 AND @p_IdObservacionMarcaje IS NULL
				SELECT @Ejecucion = 0, @Mensaje = 'Selecciona la observación del marcaje.';

			IF @Ejecucion = 1 AND @p_MarcaRiesgo = 1
				AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_CatObservacionMarcaje] WITH (NOLOCK) WHERE IdObservacionMarcaje = @p_IdObservacionMarcaje AND Activo = 1)
				SELECT @Ejecucion = 0, @Mensaje = 'La observación del marcaje no es válida.';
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
				UPDATE m
				SET Vigente = 0
				FROM [Calibrador].[tbl_MarcajeFolio] m
				INNER JOIN [Calibrador].[tbl_EvaluacionDocumento] e
					ON e.IdEvaluacionDocumento = m.IdEvaluacionDocumento
				WHERE e.IdMuestraFolio = @p_IdMuestraFolio
					AND e.IdDocumentoExpediente = @p_IdDocumentoExpediente
					AND e.Vigente = 1
					AND m.Vigente = 1;

				UPDATE [Calibrador].[tbl_EvaluacionDocumento]
				SET Vigente = 0
				WHERE IdMuestraFolio = @p_IdMuestraFolio
					AND IdDocumentoExpediente = @p_IdDocumentoExpediente
					AND Vigente = 1;

				-- Con Correcto no se guarda hallazgo, comentario ni marca
				INSERT INTO [Calibrador].[tbl_EvaluacionDocumento]
					(IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, IdTipoHallazgo, ComentarioHallazgo, MarcaRiesgo, NominaEvalua)
				VALUES (
					@p_IdMuestraFolio,
					@p_IdDocumentoExpediente,
					@p_ResultadoRevision,
					CASE WHEN @p_ResultadoRevision = 0 THEN @p_IdTipoHallazgo END,
					CASE WHEN @p_ResultadoRevision = 0 THEN @p_ComentarioHallazgo END,
					CASE WHEN @p_ResultadoRevision = 0 THEN @p_MarcaRiesgo ELSE 0 END,
					@p_Nomina
				);

				SET @IdEvaluacion = SCOPE_IDENTITY();

				IF @p_ResultadoRevision = 0 AND @p_MarcaRiesgo = 1
					INSERT INTO [Calibrador].[tbl_MarcajeFolio] (IdMuestraFolio, IdEvaluacionDocumento, IdObservacionMarcaje, NominaRegistra)
					VALUES (@p_IdMuestraFolio, @IdEvaluacion, @p_IdObservacionMarcaje, @p_Nomina);

				IF @IdEstatusAuditoria = 1
				BEGIN
					UPDATE [Calibrador].[tbl_MuestraFolio]
					SET IdEstatusAuditoria = 2
					WHERE IdMuestraFolio = @p_IdMuestraFolio;

					INSERT INTO [Calibrador].[tbl_BitacoraEstatusFolio] (IdMuestraFolio, Accion, IdEstatusAnterior, IdEstatusNuevo, Nomina)
					VALUES (@p_IdMuestraFolio, 'EVALUAR', 1, 2, @p_Nomina);
				END
			END

			COMMIT TRANSACTION;

			-- Siguiente documento sin evaluación: hacia adelante y, si no hay, desde el principio
			IF @Ejecucion = 1
			BEGIN
				SELECT TOP 1 @SiguienteIdDocumento = d.IdDocumentoExpediente
				FROM @Documentos d
				WHERE d.IdDocumentoExpediente <> @p_IdDocumentoExpediente
					AND NOT EXISTS (
						SELECT 1 FROM [Calibrador].[tbl_EvaluacionDocumento] e
						WHERE e.IdMuestraFolio = @p_IdMuestraFolio
							AND e.IdDocumentoExpediente = d.IdDocumentoExpediente
							AND e.Vigente = 1
					)
				ORDER BY CASE WHEN d.Orden > @OrdenActual THEN 0 ELSE 1 END, d.Orden;

				SET @Mensaje = 'Evaluación guardada.';
			END
		END
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0
			ROLLBACK TRANSACTION;

		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spi_EvaluacionDocumento] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @SiguienteIdDocumento AS SiguienteIdDocumento
	WHERE @Ejecucion = 1;
END
GO
