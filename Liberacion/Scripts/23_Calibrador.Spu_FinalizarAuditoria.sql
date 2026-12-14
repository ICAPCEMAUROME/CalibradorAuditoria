USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spu_FinalizarAuditoria]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spu_FinalizarAuditoria] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spu_FinalizarAuditoria]
(
	@p_Nomina			INT		= NULL,
	@p_IdMuestraFolio	INT		= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Botón Finalizar auditoría: cierra el folio con todos los documentos evaluados y la respuesta de
					  riesgo de geolocalización. Contrato: SPEC §10.C.
					  Acepta un folio Pendiente: el reabierto conserva sus evaluaciones y su respuesta.
	Resultado		: RS1 EjecucionCorrecta, Mensaje.
	Esqueleto (C.1)	: permiso y validaciones reales sobre los folios de ejemplo de Sps_ExpedienteAuditoria y
					  Sps_GeolocalizacionFolio; NO ESCRIBE y su mensaje de éxito termina en [EJEMPLO].
					  En la C.4, en una transacción: vuelve a validar con el folio bloqueado, pasa a Finalizado y
					  escribe FINALIZAR en la bitácora.

	Ejemplos
		EXEC [Calibrador].[Spu_FinalizarAuditoria] @p_Nomina = 123456, @p_IdMuestraFolio = 64;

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
		@DocumentosPendientes	INT;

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

		IF @Ejecucion = 1
		BEGIN
			-- Ejemplo: 1-50 nada evaluado, 51-59 falta el último, 60-65 completo (C.4: tbl_EvaluacionDocumento)
			SELECT @DocumentosPendientes = CASE WHEN @p_IdMuestraFolio <= 50 THEN COUNT(*) WHEN @p_IdMuestraFolio < 60 THEN 1 ELSE 0 END
			FROM [Calibrador].[tbl_CatDocumentoExpediente] WITH (NOLOCK)
			WHERE NOT (@p_IdMuestraFolio % 2 = 0 AND IdDocumentoExpediente = 14);

			IF @DocumentosPendientes > 0
				SELECT @Ejecucion = 0, @Mensaje = 'Documentos pendientes de evaluar: ' + CONVERT(VARCHAR(10), @DocumentosPendientes) + '.';
		END

		-- Ejemplo: responden del 62 en adelante (C.4: tbl_MuestraFolio.RespuestaRiesgoGeo)
		IF @Ejecucion = 1 AND @p_IdMuestraFolio < 62
			SELECT @Ejecucion = 0, @Mensaje = 'Responde si quieres marcar al asesor como riesgo en Geolocalización de documentos.';

		------------------------------------------------------------------------------------------------------------------
		-- 3. FINALIZAR (C.4: estatus del folio y bitácora)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
			SET @Mensaje = 'Auditoría finalizada. [EJEMPLO]';
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spu_FinalizarAuditoria] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;
END
GO
