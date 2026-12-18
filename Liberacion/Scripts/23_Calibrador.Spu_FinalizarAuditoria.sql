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
					  riesgo de geolocalización, y escribe FINALIZAR en la bitácora. Contrato: SPEC §10.C.
					  Acepta un folio Pendiente: el reabierto conserva sus evaluaciones y su respuesta.
	Resultado		: RS1 EjecucionCorrecta, Mensaje.

	Ejemplos
		EXEC [Calibrador].[Spu_FinalizarAuditoria] @p_Nomina = 123456, @p_IdMuestraFolio = 111;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea C.1).
	0002	Mauro Mendez			2026-12-18		Finaliza el folio (tarea C.4.4).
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
		@NominaAsignado			INT,
		@RespuestaRiesgoGeo		BIT,
		@DocumentosPendientes	INT;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeAuditar = PuedeAuditar
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeAuditar = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite auditar folios.';

		IF @Ejecucion = 1
			SELECT @RegistroTraspasoId = RegistroTraspasoId, @NominaAsignado = NominaAsignado
			FROM [Calibrador].[tbl_MuestraFolio]
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

		IF @Ejecucion = 1 AND (@RegistroTraspasoId IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. VALIDAR Y FINALIZAR, con el folio bloqueado
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			BEGIN TRANSACTION;

			SELECT @IdEstatusAuditoria = IdEstatusAuditoria, @RespuestaRiesgoGeo = RespuestaRiesgoGeo
			FROM [Calibrador].[tbl_MuestraFolio] WITH (UPDLOCK, HOLDLOCK)
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

			IF @IdEstatusAuditoria = 3
				SELECT @Ejecucion = 0, @Mensaje = 'El folio ya está finalizado. Solo se puede consultar.';

			IF @Ejecucion = 1
			BEGIN
				-- Los mismos documentos que cuenta Sps_ExpedienteAuditoria
				SELECT @DocumentosPendientes = COUNT(*)
				FROM [Calibrador].[Fn_DocumentosFolio](@RegistroTraspasoId) d
				WHERE d.EnLista = 1
					AND NOT EXISTS (
						SELECT 1 FROM [Calibrador].[tbl_EvaluacionDocumento] e
						WHERE e.IdMuestraFolio = @p_IdMuestraFolio
							AND e.IdDocumentoExpediente = d.IdDocumentoExpediente
							AND e.Vigente = 1
					);

				IF @DocumentosPendientes > 0
					SELECT @Ejecucion = 0, @Mensaje = 'Documentos pendientes de evaluar: ' + CONVERT(VARCHAR(10), @DocumentosPendientes) + '.';
			END

			IF @Ejecucion = 1 AND @RespuestaRiesgoGeo IS NULL
				SELECT @Ejecucion = 0, @Mensaje = 'Responde si quieres marcar al asesor como riesgo en Geolocalización de documentos.';

			IF @Ejecucion = 1
			BEGIN
				UPDATE [Calibrador].[tbl_MuestraFolio]
				SET IdEstatusAuditoria = 3
				WHERE IdMuestraFolio = @p_IdMuestraFolio;

				INSERT INTO [Calibrador].[tbl_BitacoraEstatusFolio] (IdMuestraFolio, Accion, IdEstatusAnterior, IdEstatusNuevo, Nomina)
				VALUES (@p_IdMuestraFolio, 'FINALIZAR', @IdEstatusAuditoria, 3, @p_Nomina);

				SET @Mensaje = 'Auditoría finalizada.';
			END

			COMMIT TRANSACTION;
		END
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0
			ROLLBACK TRANSACTION;

		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spu_FinalizarAuditoria] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;
END
GO
