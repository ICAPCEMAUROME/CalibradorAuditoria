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
	Objetivo		: Botón Reabrir de Generación de muestreo y Muestreo diario: regresa un folio Finalizado a Pendiente.
					  Conserva evaluaciones, marcas, respuesta de riesgo y calibrador asignado (P-17, P-27).
					  Contrato: SPEC §10.C.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. Sin RS2: el front vuelve a consultar Sps_MuestreoDiario.
	Esqueleto (C.1)	: permiso y validaciones reales sobre los folios de ejemplo de Sps_MuestreoDiario; NO ESCRIBE y su
					  mensaje de éxito termina en [EJEMPLO].
					  En la C.4, en una transacción: pasa a Pendiente y escribe REABRIR en la bitácora.

	Ejemplos
		EXEC [Calibrador].[Spu_ReabrirFolio] @p_Nomina = 123456, @p_IdMuestraFolio = 68;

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
		@PuedeReabrir			BIT				= 0,
		@IdEstatusAuditoria		TINYINT,
		@NominaAsignado			INT;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO (ejemplo: misma regla que la bandeja; C.4: Calibrador.tbl_MuestraFolio)
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeReabrir = PuedeReabrir
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeReabrir = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite reabrir folios.';

		IF @Ejecucion = 1 AND @p_IdMuestraFolio BETWEEN 1 AND 80
			SELECT
				@IdEstatusAuditoria	= CASE WHEN @p_IdMuestraFolio <= 50 THEN 1 WHEN @p_IdMuestraFolio <= 65 THEN 2 ELSE 3 END,
				@NominaAsignado		= CASE WHEN @p_IdMuestraFolio <= 30 THEN NULL
										WHEN @p_IdMuestraFolio % 4 = 0 THEN @p_Nomina
										ELSE 999990 + @p_IdMuestraFolio % 4 END;

		IF @Ejecucion = 1 AND (@IdEstatusAuditoria IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. VALIDACIÓN Y REABRIR (C.4: estatus del folio y bitácora)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1 AND @IdEstatusAuditoria <> 3
			SELECT @Ejecucion = 0, @Mensaje = 'Solo se pueden reabrir folios finalizados.';

		IF @Ejecucion = 1
			SET @Mensaje = 'Folio reabierto. [EJEMPLO]';
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spu_ReabrirFolio] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;
END
GO
