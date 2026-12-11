USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spp_GenerarMuestra]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spp_GenerarMuestra] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spp_GenerarMuestra]
(
	@p_Nomina		INT				= NULL,
	@p_FechaDesde	VARCHAR(10)		= NULL,		-- 'yyyymmdd', obligatoria
	@p_FechaHasta	VARCHAR(10)		= NULL		-- 'yyyymmdd', obligatoria
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Botón Generar: genera la muestra del periodo con la configuración vigente. Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje (con lo solicitado y lo logrado). RS2 IdMuestra (solo con éxito).
	Esqueleto (A.1)	: permiso y validaciones de entrada reales; NO ESCRIBE y su mensaje de éxito termina en [EJEMPLO].
					  Con datos de ejemplo: configuración vigente 40 / 40; días ya muestreados hace 5, 4 y 3 días;
					  solo hoy = sin folios; un solo día = 35 aceptados y 37 rechazados (muestra incompleta);
					  varios días = 85 y 45 (muestra completa).
					  En la A.4: SPEC §6 con la configuración vigente, bloqueo con sp_getapplock (mensaje de otra
					  generación en curso), inserta muestra, folios y bitácora GENERAR; sin muestra parcial si falla.

	Ejemplos
		EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = 123456, @p_FechaDesde = '20261201', @p_FechaHasta = '20261203';

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@Hoy					DATE			= GETDATE(),
		@Desde					DATE,
		@Hasta					DATE,
		@DiasEnPeriodo			VARCHAR(400),
		@AceptadosSolicitados	INT,
		@RechazadosSolicitados	INT,
		@AceptadosDisponibles	INT,
		@RechazadosDisponibles	INT,
		@AceptadosLogrados		INT,
		@RechazadosLogrados		INT,
		@IdMuestra				INT;

	DECLARE @DiasUsados TABLE (Fecha DATE PRIMARY KEY);

	IF @p_FechaDesde = ''	SET @p_FechaDesde = NULL;
	IF @p_FechaHasta = ''	SET @p_FechaHasta = NULL;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. VALIDACIONES (en el orden del contrato)
		------------------------------------------------------------------------------------------------------------------
		IF NOT EXISTS (SELECT 1 FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina) WHERE PuedeGenerarMuestreo = 1)
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite generar la muestra.';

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

		-- Días ya muestreados (ejemplo; A.4: días entre PeriodoDesde y PeriodoHasta de Calibrador.tbl_Muestra)
		IF @Ejecucion = 1
		BEGIN
			INSERT INTO @DiasUsados (Fecha)
			VALUES (DATEADD(DAY, -5, @Hoy)), (DATEADD(DAY, -4, @Hoy)), (DATEADD(DAY, -3, @Hoy));

			SET @DiasEnPeriodo = STUFF((
				SELECT ', ' + CONVERT(VARCHAR(10), d.Fecha, 103)
				FROM @DiasUsados d
				WHERE d.Fecha BETWEEN @Desde AND @Hasta
				ORDER BY d.Fecha
				FOR XML PATH('')
			), 1, 2, '');

			IF @DiasEnPeriodo IS NOT NULL
				SELECT @Ejecucion = 0, @Mensaje = 'El periodo incluye días que ya se muestrearon: ' + @DiasEnPeriodo + '.';
		END

		-- A.4: sp_getapplock; si no se obtiene → 'Otro usuario está generando una muestra. Intenta de nuevo en unos segundos.'

		-- Configuración vigente y disponibles (ejemplo; A.4: Sps_ConfiguracionVigente y universo real con exclusiones)
		IF @Ejecucion = 1
		BEGIN
			SELECT
				@AceptadosSolicitados	= 40,
				@RechazadosSolicitados	= 40,
				@AceptadosDisponibles	= CASE WHEN @Desde = @Hoy THEN 0 WHEN @Desde = @Hasta THEN 35 ELSE 85 END,
				@RechazadosDisponibles	= CASE WHEN @Desde = @Hoy THEN 0 WHEN @Desde = @Hasta THEN 37 ELSE 45 END;

			IF @AceptadosDisponibles + @RechazadosDisponibles = 0
				SELECT @Ejecucion = 0, @Mensaje = 'No hay folios disponibles en el periodo para generar la muestra.';
		END

		------------------------------------------------------------------------------------------------------------------
		-- 2. GENERAR (A.4: algoritmo SPEC §6 e inserción en una transacción)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			SELECT
				@AceptadosLogrados	= CASE WHEN @AceptadosDisponibles < @AceptadosSolicitados THEN @AceptadosDisponibles ELSE @AceptadosSolicitados END,
				@RechazadosLogrados	= CASE WHEN @RechazadosDisponibles < @RechazadosSolicitados THEN @RechazadosDisponibles ELSE @RechazadosSolicitados END;

			IF @AceptadosLogrados + @RechazadosLogrados = @AceptadosSolicitados + @RechazadosSolicitados
				SET @Mensaje = 'Muestra generada con ' + CONVERT(VARCHAR(10), @AceptadosLogrados + @RechazadosLogrados) + ' folios ('
					+ CONVERT(VARCHAR(10), @AceptadosLogrados) + ' aceptados y ' + CONVERT(VARCHAR(10), @RechazadosLogrados) + ' rechazados).';
			ELSE
				SET @Mensaje = 'Muestra generada con ' + CONVERT(VARCHAR(10), @AceptadosLogrados + @RechazadosLogrados) + ' de '
					+ CONVERT(VARCHAR(10), @AceptadosSolicitados + @RechazadosSolicitados) + ' folios: en el periodo solo había '
					+ CONVERT(VARCHAR(10), @AceptadosDisponibles) + ' aceptados y ' + CONVERT(VARCHAR(10), @RechazadosDisponibles) + ' rechazados disponibles.';

			SET @Mensaje = @Mensaje + ' [EJEMPLO]';
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spp_GenerarMuestra] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @IdMuestra AS IdMuestra
	WHERE @Ejecucion = 1;
END
GO
