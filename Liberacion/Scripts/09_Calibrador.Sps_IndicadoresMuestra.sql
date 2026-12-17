USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_IndicadoresMuestra]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_IndicadoresMuestra] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_IndicadoresMuestra]
(
	@p_Nomina		INT				= NULL,
	@p_FechaDesde	VARCHAR(10)		= NULL,		-- 'yyyymmdd'. Las dos NULL = solo datos del calendario
	@p_FechaHasta	VARCHAR(10)		= NULL,		-- 'yyyymmdd'
	@p_IncluyeAPK	BIT				= 1,
	@p_IncluyeUEAP	BIT				= 1
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Generación de muestreo: indicadores del periodo (folios validados, aceptados y rechazados por la
					  IA), si el periodo se puede muestrear y los días ya muestreados para el calendario.
					  Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 una fila con indicadores y banderas. RS3 días ya muestreados.
	Universo		: Calibrador.Fn_UniversoMuestra (SPEC §4.1 y §4.2). Días usados: Calibrador.tbl_Muestra.

	Ejemplos
		EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = 123456;
		EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = 123456, @p_FechaDesde = '20261201', @p_FechaHasta = '20261205';

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	0002	Mauro Mendez			2026-12-16		Cifras y días usados reales (tarea A.4.1).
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
		@PuedeGenerarMuestreo	BIT				= 0,
		@FoliosAceptados		INT,
		@FoliosRechazados		INT,
		@DiasEnPeriodo			VARCHAR(400);

	DECLARE @DiasUsados TABLE (Fecha DATE PRIMARY KEY);

	IF @p_FechaDesde = ''	SET @p_FechaDesde = NULL;
	IF @p_FechaHasta = ''	SET @p_FechaHasta = NULL;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. VALIDACIONES
		------------------------------------------------------------------------------------------------------------------
		IF (@p_FechaDesde IS NULL AND @p_FechaHasta IS NOT NULL) OR (@p_FechaDesde IS NOT NULL AND @p_FechaHasta IS NULL)
			SELECT @Ejecucion = 0, @Mensaje = 'Selecciona la fecha desde y la fecha hasta.';

		IF @Ejecucion = 1 AND @p_FechaDesde IS NOT NULL
			AND (LEN(@p_FechaDesde) <> 8 OR @p_FechaDesde LIKE '%[^0-9]%' OR ISDATE(@p_FechaDesde) = 0
				OR LEN(@p_FechaHasta) <> 8 OR @p_FechaHasta LIKE '%[^0-9]%' OR ISDATE(@p_FechaHasta) = 0)
			SELECT @Ejecucion = 0, @Mensaje = 'La fecha no es válida.';

		IF @Ejecucion = 1 AND @p_FechaDesde IS NOT NULL
			SELECT @Desde = CONVERT(DATE, @p_FechaDesde, 112), @Hasta = CONVERT(DATE, @p_FechaHasta, 112);

		IF @Ejecucion = 1 AND @Desde > @Hasta
			SELECT @Ejecucion = 0, @Mensaje = 'La fecha desde no puede ser mayor que la fecha hasta.';

		IF @Ejecucion = 1 AND @Hasta > @Hoy
			SELECT @Ejecucion = 0, @Mensaje = 'No se pueden consultar fechas futuras.';

		IF @Ejecucion = 1 AND ISNULL(@p_IncluyeAPK, 0) = 0 AND ISNULL(@p_IncluyeUEAP, 0) = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Selecciona al menos un origen.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. INDICADORES
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			SELECT @PuedeGenerarMuestreo = PuedeGenerarMuestreo
			FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

			-- Todos los días de cada muestra generada
			;WITH Dias AS (
				SELECT PeriodoDesde AS Fecha, PeriodoHasta FROM [Calibrador].[tbl_Muestra]
				UNION ALL
				SELECT DATEADD(DAY, 1, Fecha), PeriodoHasta FROM Dias WHERE Fecha < PeriodoHasta
			)
			INSERT INTO @DiasUsados (Fecha)
			SELECT DISTINCT Fecha FROM Dias
			OPTION (MAXRECURSION 0);

			IF @Desde IS NOT NULL
			BEGIN
				SELECT
					@FoliosAceptados	= ISNULL(SUM(CASE WHEN ResultadoIA = 1 THEN 1 ELSE 0 END), 0),
					@FoliosRechazados	= ISNULL(SUM(CASE WHEN ResultadoIA = 2 THEN 1 ELSE 0 END), 0)
				FROM [Calibrador].[Fn_UniversoMuestra](@Desde, @Hasta, @p_IncluyeAPK, @p_IncluyeUEAP, 1)
				OPTION (RECOMPILE);

				SET @DiasEnPeriodo = STUFF((
					SELECT ', ' + CONVERT(VARCHAR(10), d.Fecha, 103)
					FROM @DiasUsados d
					WHERE d.Fecha BETWEEN @Desde AND @Hasta
					ORDER BY d.Fecha
					FOR XML PATH('')
				), 1, 2, '');
			END
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_IndicadoresMuestra] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	------------------------------------------------------------------------------------------------------------------
	-- 3. SALIDA. Con error, RS2 y RS3 vacíos.
	------------------------------------------------------------------------------------------------------------------
	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT
		@FoliosAceptados + @FoliosRechazados												AS FoliosValidados,
		@FoliosAceptados																	AS FoliosAceptados,
		@FoliosRechazados																	AS FoliosRechazados,
		CONVERT(BIT, CASE WHEN @DiasEnPeriodo IS NULL THEN 1 ELSE 0 END)					AS PeriodoDisponible,
		CONVERT(VARCHAR(500), 'El periodo incluye días que ya se muestrearon: ' + @DiasEnPeriodo + '.')	AS MensajePeriodo,
		CONVERT(BIT, CASE WHEN @PuedeGenerarMuestreo = 1 AND @Desde IS NOT NULL AND @DiasEnPeriodo IS NULL
							AND @FoliosAceptados + @FoliosRechazados > 0 THEN 1 ELSE 0 END)	AS PuedeGenerar,
		CONVERT(VARCHAR(10), @Hoy, 112)														AS FechaMaxima
	WHERE @Ejecucion = 1;

	SELECT CONVERT(VARCHAR(10), Fecha, 112) AS Fecha
	FROM @DiasUsados
	WHERE @Ejecucion = 1
	ORDER BY Fecha;
END
GO
