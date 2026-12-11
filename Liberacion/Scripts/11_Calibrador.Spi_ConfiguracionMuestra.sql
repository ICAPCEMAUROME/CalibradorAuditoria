USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spi_ConfiguracionMuestra]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spi_ConfiguracionMuestra] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spi_ConfiguracionMuestra]
(
	@p_Nomina						INT				= NULL,
	@p_FechaDesde					VARCHAR(10)		= NULL,		-- 'yyyymmdd'. Periodo de la pantalla; se guarda como periodo auditado
	@p_FechaHasta					VARCHAR(10)		= NULL,		-- 'yyyymmdd'
	@p_IncluyeAPK					BIT				= NULL,
	@p_IncluyeUEAP					BIT				= NULL,
	@p_FoliosAceptados				INT				= NULL,
	@p_FoliosRechazados				INT				= NULL,
	@p_IdConfiguracionReutilizar	INT				= NULL		-- Con valor: orígenes y cantidades salen de esa configuración
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Guarda una configuración de la muestra desde el modal Editar, o reutiliza una del historial.
					  Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 IdConfiguracionMuestra (solo con éxito).
	Esqueleto (A.1)	: permiso y validaciones reales; NO ESCRIBE y su mensaje de éxito termina en [EJEMPLO].
					  Las configuraciones que se pueden reutilizar son las 12 del historial de ejemplo, y lo disponible
					  sigue la misma regla de ejemplo que Sps_IndicadoresMuestra. En la A.4 inserta en
					  Calibrador.tbl_ConfiguracionMuestra (al reutilizar, con IdConfiguracionOrigen); nunca edita ni
					  borra registros anteriores.

	Ejemplos
		EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = 123456, @p_FechaDesde = '20261201', @p_FechaHasta = '20261205',
			@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 40, @p_FoliosRechazados = 40;
		EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = 123456, @p_FechaDesde = '20261201', @p_FechaHasta = '20261205',
			@p_IdConfiguracionReutilizar = 11;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion					BIT				= 1,
		@Mensaje					VARCHAR(500)	= 'OK',
		@Hoy						DATE			= GETDATE(),
		@Desde						DATE,
		@Hasta						DATE,
		@IncluyeAPK					BIT				= ISNULL(@p_IncluyeAPK, 0),
		@IncluyeUEAP				BIT				= ISNULL(@p_IncluyeUEAP, 0),
		@FoliosAceptados			INT				= ISNULL(@p_FoliosAceptados, 0),
		@FoliosRechazados			INT				= ISNULL(@p_FoliosRechazados, 0),
		@AceptadosDisponibles		INT,
		@RechazadosDisponibles		INT,
		@IdConfiguracionMuestra		INT;

	-- Configuraciones que se pueden reutilizar (ejemplo: las del historial de ejemplo)
	DECLARE @Configuraciones TABLE (
		IdConfiguracionMuestra	INT PRIMARY KEY,
		IncluyeAPK				BIT,
		IncluyeUEAP				BIT,
		FoliosAceptados			INT,
		FoliosRechazados		INT
	);

	IF @p_FechaDesde = ''	SET @p_FechaDesde = NULL;
	IF @p_FechaHasta = ''	SET @p_FechaHasta = NULL;

	BEGIN TRY
		INSERT INTO @Configuraciones (IdConfiguracionMuestra, IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados)
		VALUES	(12, 1, 1, 40, 40), (11, 1, 1, 50, 30), (10, 1, 0, 45, 35), (9, 1, 1, 40, 40),
				(8, 0, 1, 30, 30), (7, 1, 0, 45, 35), (6, 1, 1, 40, 40), (5, 1, 1, 60, 20),
				(4, 1, 1, 40, 40), (3, 1, 0, 50, 50), (2, 1, 1, 40, 40), (1, 1, 1, 30, 50);

		------------------------------------------------------------------------------------------------------------------
		-- 1. VALIDACIONES (en el orden del contrato)
		------------------------------------------------------------------------------------------------------------------
		IF NOT EXISTS (SELECT 1 FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina) WHERE PuedeGenerarMuestreo = 1)
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite configurar la muestra.';

		IF @Ejecucion = 1 AND @p_FechaDesde IS NULL AND @p_FechaHasta IS NULL
			SELECT @Ejecucion = 0, @Mensaje = 'Selecciona el periodo antes de configurar la muestra.';

		IF @Ejecucion = 1 AND (@p_FechaDesde IS NULL OR @p_FechaHasta IS NULL)
			SELECT @Ejecucion = 0, @Mensaje = 'Selecciona la fecha desde y la fecha hasta.';

		IF @Ejecucion = 1
			AND (LEN(@p_FechaDesde) <> 8 OR @p_FechaDesde LIKE '%[^0-9]%' OR ISDATE(@p_FechaDesde) = 0
				OR LEN(@p_FechaHasta) <> 8 OR @p_FechaHasta LIKE '%[^0-9]%' OR ISDATE(@p_FechaHasta) = 0)
			SELECT @Ejecucion = 0, @Mensaje = 'La fecha no es válida.';

		IF @Ejecucion = 1
			SELECT @Desde = CONVERT(DATE, @p_FechaDesde, 112), @Hasta = CONVERT(DATE, @p_FechaHasta, 112);

		IF @Ejecucion = 1 AND @Desde > @Hasta
			SELECT @Ejecucion = 0, @Mensaje = 'La fecha desde no puede ser mayor que la fecha hasta.';

		IF @Ejecucion = 1 AND @Hasta > @Hoy
			SELECT @Ejecucion = 0, @Mensaje = 'No se pueden consultar fechas futuras.';

		IF @Ejecucion = 1 AND @p_IdConfiguracionReutilizar IS NOT NULL
		BEGIN
			IF NOT EXISTS (SELECT 1 FROM @Configuraciones WHERE IdConfiguracionMuestra = @p_IdConfiguracionReutilizar)
				SELECT @Ejecucion = 0, @Mensaje = 'La configuración que quieres reutilizar no existe.';
			ELSE
				SELECT
					@IncluyeAPK			= IncluyeAPK,
					@IncluyeUEAP		= IncluyeUEAP,
					@FoliosAceptados	= FoliosAceptados,
					@FoliosRechazados	= FoliosRechazados
				FROM @Configuraciones
				WHERE IdConfiguracionMuestra = @p_IdConfiguracionReutilizar;
		END

		IF @Ejecucion = 1 AND @IncluyeAPK = 0 AND @IncluyeUEAP = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Selecciona al menos un origen.';

		IF @Ejecucion = 1 AND (@FoliosAceptados < 0 OR @FoliosRechazados < 0 OR @FoliosAceptados + @FoliosRechazados = 0)
			SELECT @Ejecucion = 0, @Mensaje = 'Captura al menos un folio aceptado o rechazado.';

		-- Disponibles del periodo (ejemplo, misma regla que Sps_IndicadoresMuestra; A.4: universo real)
		IF @Ejecucion = 1
		BEGIN
			SELECT
				@AceptadosDisponibles	= CASE WHEN @Desde = @Hoy THEN 0 WHEN @Desde = @Hasta THEN 35 ELSE 85 END,
				@RechazadosDisponibles	= CASE WHEN @Desde = @Hoy THEN 0 WHEN @Desde = @Hasta THEN 37 ELSE 45 END;

			IF @IncluyeUEAP = 0
				SELECT @AceptadosDisponibles = @AceptadosDisponibles * 3 / 4, @RechazadosDisponibles = @RechazadosDisponibles * 3 / 4;
			ELSE IF @IncluyeAPK = 0
				SELECT	@AceptadosDisponibles = @AceptadosDisponibles - @AceptadosDisponibles * 3 / 4,
						@RechazadosDisponibles = @RechazadosDisponibles - @RechazadosDisponibles * 3 / 4;

			IF @FoliosAceptados > @AceptadosDisponibles
				SELECT @Ejecucion = 0, @Mensaje = 'Hay ' + CONVERT(VARCHAR(10), @AceptadosDisponibles) + ' folios aceptados disponibles; no puedes pedir '
					+ CONVERT(VARCHAR(10), @FoliosAceptados) + '.';
			ELSE IF @FoliosRechazados > @RechazadosDisponibles
				SELECT @Ejecucion = 0, @Mensaje = 'Hay ' + CONVERT(VARCHAR(10), @RechazadosDisponibles) + ' folios rechazados disponibles; no puedes pedir '
					+ CONVERT(VARCHAR(10), @FoliosRechazados) + '.';
		END

		------------------------------------------------------------------------------------------------------------------
		-- 2. GUARDAR (A.4: INSERT en Calibrador.tbl_ConfiguracionMuestra y SCOPE_IDENTITY())
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
			SET @Mensaje = CASE WHEN @p_IdConfiguracionReutilizar IS NULL THEN 'Configuración guardada.' ELSE 'Se reutilizó la configuración.' END
				+ ' [EJEMPLO]';
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spi_ConfiguracionMuestra] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @IdConfiguracionMuestra AS IdConfiguracionMuestra
	WHERE @Ejecucion = 1;
END
GO
