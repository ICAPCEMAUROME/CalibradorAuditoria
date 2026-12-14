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
	Esqueleto (B.1)	: permiso, catálogos y validaciones reales; NO ESCRIBE y su mensaje de éxito termina en [EJEMPLO].
					  Los pendientes salen de los folios de ejemplo de Sps_ExpedienteAuditoria.
					  En la B.4, en una transacción: la evaluación vigente del documento y su marca pasan a Vigente = 0,
					  inserta en Calibrador.tbl_EvaluacionDocumento y, si aplica, en tbl_MarcajeFolio; con la primera
					  evaluación el folio pasa a En revisión; renglón EVALUAR en la bitácora.

	Ejemplos
		EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = 123456, @p_IdMuestraFolio = 32, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 1;
		EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = 123456, @p_IdMuestraFolio = 32, @p_IdDocumentoExpediente = 9, @p_ResultadoRevision = 0,
			@p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = 3;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea B.1).
	0002	Mauro Mendez			2026-12-14		Ejemplo: los folios pares salen sin Enrolamiento (documento que la IA no analizó).
	0003	Mauro Mendez			2026-12-14		Ejemplo: del 60 al 65 ya no hay documentos pendientes (tarea C.1).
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
		@OrdenActual			TINYINT,
		@SiguienteIdDocumento	TINYINT;

	DECLARE @Documentos TABLE (
		IdDocumentoExpediente	TINYINT PRIMARY KEY,
		Orden					TINYINT,
		Pendiente				BIT
	);

	IF @p_IdTipoHallazgo = 0			SET @p_IdTipoHallazgo = NULL;
	IF @p_IdObservacionMarcaje = 0		SET @p_IdObservacionMarcaje = NULL;
	SET @p_MarcaRiesgo = ISNULL(@p_MarcaRiesgo, 0);

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO (ejemplo: misma regla que la bandeja; B.4: Calibrador.tbl_MuestraFolio)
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
		IF @Ejecucion = 1
		BEGIN
			INSERT INTO @Documentos (IdDocumentoExpediente, Orden, Pendiente)
			SELECT IdDocumentoExpediente, Orden, CASE WHEN @IdEstatusAuditoria = 1 THEN 1 ELSE 0 END
			FROM [Calibrador].[tbl_CatDocumentoExpediente] WITH (NOLOCK)
			WHERE NOT (@p_IdMuestraFolio % 2 = 0 AND IdDocumentoExpediente = 14);

			-- Ejemplo: del 51 al 59 solo falta el último documento; del 60 al 65, ninguno
			IF @p_IdMuestraFolio BETWEEN 51 AND 59
				UPDATE @Documentos
				SET Pendiente = 1
				WHERE IdDocumentoExpediente = (SELECT MAX(IdDocumentoExpediente) FROM @Documentos);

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
		-- 3. GUARDAR (B.4: evaluación, marca, estatus del folio y bitácora) Y SIGUIENTE PENDIENTE
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			SELECT TOP 1 @SiguienteIdDocumento = IdDocumentoExpediente
			FROM @Documentos
			WHERE Pendiente = 1
				AND IdDocumentoExpediente <> @p_IdDocumentoExpediente
			ORDER BY CASE WHEN Orden > @OrdenActual THEN 0 ELSE 1 END, Orden;

			SET @Mensaje = 'Evaluación guardada. [EJEMPLO]';
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spi_EvaluacionDocumento] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @SiguienteIdDocumento AS SiguienteIdDocumento
	WHERE @Ejecucion = 1;
END
GO
