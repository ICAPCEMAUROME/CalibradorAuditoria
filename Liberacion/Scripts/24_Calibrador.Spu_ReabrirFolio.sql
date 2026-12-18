USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spu_ReabrirFolio]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spu_ReabrirFolio] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spu_ReabrirFolio]
(
	@p_Nomina			INT		= NULL,
	@p_IdMuestraFolio	INT		= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Botón Reabrir de Generación de muestreo y Muestreo diario: regresa un folio Finalizado a Pendiente
					  y escribe REABRIR en la bitácora. Conserva evaluaciones, marcas, respuesta de riesgo y
					  calibrador asignado. Contrato: SPEC §10.C.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. Sin RS2: el front vuelve a consultar Sps_MuestreoDiario.

	Ejemplos
		EXEC [Calibrador].[Spu_ReabrirFolio] @p_Nomina = 123456, @p_IdMuestraFolio = 111;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea C.1).
	0002	Mauro Mendez			2026-12-18		Reabre el folio (tarea C.4.4).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@VerTodosLosFolios		BIT				= 0,
		@PuedeReabrir			BIT				= 0,
		@RegistroTraspasoId		INT,
		@IdEstatusAuditoria		TINYINT,
		@NominaAsignado			INT;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeReabrir = PuedeReabrir
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeReabrir = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite reabrir folios.';

		IF @Ejecucion = 1
			SELECT @RegistroTraspasoId = RegistroTraspasoId, @NominaAsignado = NominaAsignado
			FROM [Calibrador].[tbl_MuestraFolio]
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

		IF @Ejecucion = 1 AND (@RegistroTraspasoId IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. VALIDAR Y REABRIR, con el folio bloqueado
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			BEGIN TRANSACTION;

			SELECT @IdEstatusAuditoria = IdEstatusAuditoria
			FROM [Calibrador].[tbl_MuestraFolio] WITH (UPDLOCK, HOLDLOCK)
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

			IF @IdEstatusAuditoria <> 3
				SELECT @Ejecucion = 0, @Mensaje = 'Solo se pueden reabrir folios finalizados.';

			IF @Ejecucion = 1
			BEGIN
				UPDATE [Calibrador].[tbl_MuestraFolio]
				SET IdEstatusAuditoria = 1
				WHERE IdMuestraFolio = @p_IdMuestraFolio;

				INSERT INTO [Calibrador].[tbl_BitacoraEstatusFolio] (IdMuestraFolio, Accion, IdEstatusAnterior, IdEstatusNuevo, Nomina)
				VALUES (@p_IdMuestraFolio, 'REABRIR', 3, 1, @p_Nomina);

				SET @Mensaje = 'Folio reabierto.';
			END

			COMMIT TRANSACTION;
		END
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0
			ROLLBACK TRANSACTION;

		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spu_ReabrirFolio] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;
END
GO
