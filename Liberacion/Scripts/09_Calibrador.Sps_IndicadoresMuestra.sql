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
	Esqueleto (A.1)	: validaciones y permisos reales; cifras y días usados de ejemplo:
					  - días usados: hace 5, 4 y 3 días (el periodo de la muestra de ejemplo);
					  - solo hoy = 0 folios; un solo día = 35 aceptados y 37 rechazados; varios días = 85 y 45;
					  - con un solo origen: APK 3/4 de las cifras, UEAP el resto.
					  En la A.4 salen del universo real (SPEC §4.1 y §4.2) y de Calibrador.tbl_Muestra.

	Ejemplos
		EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = 123456;
		EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = 123456, @p_FechaDesde = '20261201', @p_FechaHasta = '20261205';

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
		-- 2. INDICADORES (ejemplo; A.4: universo real y días de Calibrador.tbl_Muestra)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			SELECT @PuedeGenerarMuestreo = PuedeGenerarMuestreo
			FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

			INSERT INTO @DiasUsados (Fecha)
			VALUES (DATEADD(DAY, -5, @Hoy)), (DATEADD(DAY, -4, @Hoy)), (DATEADD(DAY, -3, @Hoy));

			IF @Desde IS NOT NULL
			BEGIN
				SELECT
					@FoliosAceptados	= CASE WHEN @Desde = @Hoy THEN 0 WHEN @Desde = @Hasta THEN 35 ELSE 85 END,
					@FoliosRechazados	= CASE WHEN @Desde = @Hoy THEN 0 WHEN @Desde = @Hasta THEN 37 ELSE 45 END;

				IF ISNULL(@p_IncluyeUEAP, 0) = 0
					SELECT @FoliosAceptados = @FoliosAceptados * 3 / 4, @FoliosRechazados = @FoliosRechazados * 3 / 4;
				ELSE IF ISNULL(@p_IncluyeAPK, 0) = 0
					SELECT @FoliosAceptados = @FoliosAceptados - @FoliosAceptados * 3 / 4, @FoliosRechazados = @FoliosRechazados - @FoliosRechazados * 3 / 4;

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
