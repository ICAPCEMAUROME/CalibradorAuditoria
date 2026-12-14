USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_HistorialConfiguraciones]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_HistorialConfiguraciones] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_HistorialConfiguraciones]
(
	@p_Nomina			INT		= NULL,
	@p_Pagina			INT		= 1,
	@p_TamanioPagina	INT		= 10
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Modal Historial de configuraciones, de la más reciente a la más antigua; incluye las
					  reutilizadas (P-09). Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 TotalRegistros. RS3 la página.
	Esqueleto (A.1)	: permiso, estatus, textos y paginado reales sobre 12 configuraciones de ejemplo, una por día
					  desde hoy hacia atrás; la 12 (hoy) queda En curso y la 10 reutiliza la 7.
					  En la A.4 lee Calibrador.tbl_ConfiguracionMuestra con el nombre de quien configuró.

	Ejemplos
		EXEC [Calibrador].[Sps_HistorialConfiguraciones] @p_Nomina = 123456, @p_Pagina = 1, @p_TamanioPagina = 10;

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
		@Hoy					DATETIME		= DATEADD(DAY, DATEDIFF(DAY, 0, GETDATE()), 0),
		@PuedeGenerarMuestreo	BIT				= 0,
		@IdVigente				INT,
		@TotalRegistros			INT				= 0;

	DECLARE @Historial TABLE (
		IdConfiguracionMuestra	INT PRIMARY KEY,
		IdConfiguracionOrigen	INT,
		IncluyeAPK				BIT,
		IncluyeUEAP				BIT,
		FoliosAceptados			INT,
		FoliosRechazados		INT,
		PeriodoDesde			DATE,
		PeriodoHasta			DATE,
		FechaRegistro			DATETIME,
		Usuario					VARCHAR(150)
	);

	IF ISNULL(@p_Pagina, 0) < 1				SET @p_Pagina = 1;
	IF ISNULL(@p_TamanioPagina, 0) < 1		SET @p_TamanioPagina = 10;

	BEGIN TRY
		SELECT @PuedeGenerarMuestreo = PuedeGenerarMuestreo
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		-- Ejemplo: una configuración por día a las 09:15; periodo auditado = los 3 días previos (A.4: tabla real)
		INSERT INTO @Historial (IdConfiguracionMuestra, IdConfiguracionOrigen, IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados,
								PeriodoDesde, PeriodoHasta, FechaRegistro, Usuario)
		SELECT
			v.Id, v.IdOrigen, v.APK, v.UEAP, v.Aceptados, v.Rechazados,
			DATEADD(DAY, -v.Dias - 3, @Hoy), DATEADD(DAY, -v.Dias - 1, @Hoy),
			DATEADD(MINUTE, 555, DATEADD(DAY, -v.Dias, @Hoy)), v.Usuario
		FROM (VALUES
			(12,  0, NULL, 1, 1, 40, 40, 'Sara Ejemplo Tres'),
			(11,  1, NULL, 1, 1, 50, 30, 'Mario Ejemplo Cuatro'),
			(10,  2, 7,    1, 0, 45, 35, 'Sara Ejemplo Tres'),
			(9,   3, NULL, 1, 1, 40, 40, 'Mario Ejemplo Cuatro'),
			(8,   4, NULL, 0, 1, 30, 30, 'Sara Ejemplo Tres'),
			(7,   5, NULL, 1, 0, 45, 35, 'Mario Ejemplo Cuatro'),
			(6,   6, NULL, 1, 1, 40, 40, 'Sara Ejemplo Tres'),
			(5,   7, NULL, 1, 1, 60, 20, 'Mario Ejemplo Cuatro'),
			(4,   8, NULL, 1, 1, 40, 40, 'Sara Ejemplo Tres'),
			(3,   9, NULL, 1, 0, 50, 50, 'Mario Ejemplo Cuatro'),
			(2,  10, NULL, 1, 1, 40, 40, 'Sara Ejemplo Tres'),
			(1,  11, NULL, 1, 1, 30, 50, 'Mario Ejemplo Cuatro')
		) v (Id, Dias, IdOrigen, APK, UEAP, Aceptados, Rechazados, Usuario);

		-- En curso = la última, solo si se registró hoy (SPEC §9.3)
		SELECT @IdVigente = MAX(IdConfiguracionMuestra) FROM @Historial;
		IF NOT EXISTS (SELECT 1 FROM @Historial WHERE IdConfiguracionMuestra = @IdVigente AND FechaRegistro >= @Hoy)
			SET @IdVigente = NULL;

		SELECT @TotalRegistros = COUNT(*) FROM @Historial;
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_HistorialConfiguraciones] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @TotalRegistros AS TotalRegistros
	WHERE @Ejecucion = 1;

	SELECT
		h.IdConfiguracionMuestra																			AS IdConfiguracionMuestra,
		CONVERT(VARCHAR(16), CONVERT(VARCHAR(10), h.FechaRegistro, 103) + ' ' + CONVERT(VARCHAR(5), h.FechaRegistro, 108))	AS FechaConfiguracion,
		CONVERT(VARCHAR(23), CONVERT(VARCHAR(10), h.PeriodoDesde, 103) + ' - ' + CONVERT(VARCHAR(10), h.PeriodoHasta, 103))	AS PeriodoAuditado,
		CONVERT(VARCHAR(20), CASE
			WHEN h.IncluyeAPK = 1 AND h.IncluyeUEAP = 1 THEN 'APK, UEAP'
			WHEN h.IncluyeAPK = 1 THEN 'APK'
			ELSE 'UEAP'
		END)																								AS Origen,
		CONVERT(VARCHAR(50), CONVERT(VARCHAR(10), h.FoliosAceptados + h.FoliosRechazados) + ' folios ('
			+ CONVERT(VARCHAR(10), h.FoliosAceptados) + '/' + CONVERT(VARCHAR(10), h.FoliosRechazados) + ')')	AS Muestra,
		h.Usuario																							AS Usuario,
		CONVERT(VARCHAR(20), CASE WHEN h.IdConfiguracionMuestra = @IdVigente THEN 'En curso' ELSE 'Histórico' END)		AS Estatus,
		CONVERT(BIT, CASE WHEN ISNULL(@IdVigente, 0) <> h.IdConfiguracionMuestra AND @PuedeGenerarMuestreo = 1 THEN 1 ELSE 0 END)	AS PuedeReutilizar
	FROM @Historial h
	WHERE @Ejecucion = 1
	ORDER BY h.FechaRegistro DESC, h.IdConfiguracionMuestra DESC
	OFFSET (@p_Pagina - 1) * @p_TamanioPagina ROWS
	FETCH NEXT @p_TamanioPagina ROWS ONLY;
END
GO
