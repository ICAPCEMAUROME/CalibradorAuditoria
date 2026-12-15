USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_ReporteAuditorias]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_ReporteAuditorias] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_ReporteAuditorias]
(
	@p_Nomina				INT				= NULL,
	@p_Modo					TINYINT			= 1,				-- 1 = tabla (una página) | 2 = Excel (todo lo filtrado)
	@p_FechaDesde			VARCHAR(10)		= NULL,				-- 'yyyymmdd', sobre la fecha firma
	@p_FechaHasta			VARCHAR(10)		= NULL,				-- 'yyyymmdd'
	@p_Observaciones		VARCHAR(10)		= NULL,				-- 'Aceptado' | 'Rechazado' | NULL = todos
	@p_IdEstatusAuditoria	TINYINT			= NULL,				-- 1 Pendiente | 2 En revisión | 3 Finalizado | NULL/0 = todos
	@p_OrdenarPor			VARCHAR(30)		= 'PeriodoMuestra',	-- PeriodoMuestra, Folio, FechaSolicitud, Zona, Sucursal, NSS, Observaciones, Estatus
	@p_Descendente			BIT				= 1,
	@p_Pagina				INT				= 1,
	@p_TamanioPagina		INT				= 10
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Reporte de auditorías (HU-08): los folios de todas las muestras con su periodo, zona, sucursal,
					  NSS, observaciones y estatus. Modo 1 devuelve una página; modo 2, todo lo filtrado para el Excel.
					  Por defecto, la muestra más reciente primero. Contrato: SPEC §10.D.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 TotalRegistros. RS3 los folios.
	Esqueleto (D.1)	: permisos, validaciones, filtros, orden y paginado reales sobre los 80 folios de ejemplo de la
					  muestra 1, los mismos de Sps_MuestreoDiario (EJ000000001 a EJ000000080, fecha firma hace 5, 4 y
					  3 días): 1-50 Pendiente sin observaciones; 51-65 En revisión Rechazado; 66-80 Finalizado, nones
					  Aceptado y pares Rechazado. Múltiplos de 4 UEAP sin zona ni sucursal; del resto, nones Norte y
					  pares Sur. NSS ficticio.
					  En la D.4 lee Calibrador.tbl_MuestraFolio, las evaluaciones, las marcas y los catálogos de zona
					  y sucursal (§4.4); Observaciones según §4.5.

	Ejemplos
		EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = 123456;
		EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = 123456, @p_Observaciones = 'Aceptado', @p_IdEstatusAuditoria = 3;
		EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = 123456, @p_Modo = 2, @p_OrdenarPor = 'Folio', @p_Descendente = 0;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea D.1).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@Hoy					DATE			= GETDATE(),
		@HoyDT					DATETIME		= DATEADD(DAY, DATEDIFF(DAY, 0, GETDATE()), 0),
		@Desde					DATE,
		@Hasta					DATE,
		@TotalRegistros			INT				= 0,
		@VerReporteAuditorias	BIT				= 0;

	-- Muestras (ejemplo; D.4: Calibrador.tbl_Muestra)
	DECLARE @Muestras TABLE (
		IdMuestra				INT PRIMARY KEY,
		PeriodoDesde			DATE,
		PeriodoHasta			DATE
	);

	-- Folios de las muestras (ejemplo; D.4: Calibrador.tbl_MuestraFolio, evaluaciones, marcas y catálogos)
	DECLARE @Folios TABLE (
		IdMuestraFolio			INT PRIMARY KEY,
		IdMuestra				INT,
		FechaFirma				DATETIME,
		FolioSolicitud			VARCHAR(11),
		Zona					VARCHAR(10),
		Sucursal				VARCHAR(100),
		NSS						VARCHAR(11),
		Observaciones			VARCHAR(10),
		IdEstatusAuditoria		TINYINT
	);

	DECLARE @Filtrados TABLE (
		IdMuestraFolio			INT PRIMARY KEY,
		IdMuestra				INT,
		PeriodoMuestra			VARCHAR(23),
		FechaFirma				DATETIME,
		FolioSolicitud			VARCHAR(11),
		Zona					VARCHAR(10),
		Sucursal				VARCHAR(100),
		NSS						VARCHAR(11),
		Observaciones			VARCHAR(10),
		IdEstatusAuditoria		TINYINT,
		Estatus					VARCHAR(30),
		Llave					VARCHAR(120)
	);

	------------------------------------------------------------------------------------------------------------------
	-- NORMALIZACIÓN DE PARÁMETROS
	------------------------------------------------------------------------------------------------------------------
	SET @p_Observaciones = LTRIM(RTRIM(@p_Observaciones));
	IF @p_Observaciones = ''				SET @p_Observaciones = NULL;
	IF @p_FechaDesde = ''					SET @p_FechaDesde = NULL;
	IF @p_FechaHasta = ''					SET @p_FechaHasta = NULL;
	IF @p_IdEstatusAuditoria = 0			SET @p_IdEstatusAuditoria = NULL;
	IF ISNULL(@p_Modo, 0) NOT IN (1, 2)		SET @p_Modo = 1;
	IF ISNULL(@p_OrdenarPor, '') NOT IN ('PeriodoMuestra', 'Folio', 'FechaSolicitud', 'Zona', 'Sucursal', 'NSS', 'Observaciones', 'Estatus')
		SET @p_OrdenarPor = 'PeriodoMuestra';
	IF @p_Descendente IS NULL				SET @p_Descendente = 1;
	IF ISNULL(@p_Pagina, 0) < 1				SET @p_Pagina = 1;
	IF ISNULL(@p_TamanioPagina, 0) < 1		SET @p_TamanioPagina = 10;
	-- Excel: todo lo filtrado en una sola "página"
	IF @p_Modo = 2							SELECT @p_Pagina = 1, @p_TamanioPagina = 2147483647;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISOS Y VALIDACIONES
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerReporteAuditorias = VerReporteAuditorias
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @VerReporteAuditorias = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no tiene acceso al Reporte de auditorías.';

		IF @Ejecucion = 1 AND ((@p_FechaDesde IS NULL AND @p_FechaHasta IS NOT NULL) OR (@p_FechaDesde IS NOT NULL AND @p_FechaHasta IS NULL))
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

		IF @Ejecucion = 1 AND @p_Observaciones IS NOT NULL AND @p_Observaciones NOT IN ('Aceptado', 'Rechazado')
			SELECT @Ejecucion = 0, @Mensaje = 'La observación no es válida.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. FOLIOS DE EJEMPLO (D.4: tablas de Calibrador y catálogos de zona y sucursal)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			INSERT INTO @Muestras (IdMuestra, PeriodoDesde, PeriodoHasta)
			VALUES (1, DATEADD(DAY, -5, @Hoy), DATEADD(DAY, -3, @Hoy));

			;WITH Digitos AS (
				SELECT d FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) v (d)
			), Numeros AS (
				SELECT a.d * 10 + b.d + 1 AS n FROM Digitos a CROSS JOIN Digitos b
			)
			INSERT INTO @Folios (IdMuestraFolio, IdMuestra, FechaFirma, FolioSolicitud, Zona, Sucursal, NSS, Observaciones, IdEstatusAuditoria)
			SELECT
				n,
				1,
				DATEADD(MINUTE, 480 + n * 7, DATEADD(DAY, -(3 + n % 3), @HoyDT)),
				'EJ' + RIGHT('000000000' + CONVERT(VARCHAR(9), n), 9),
				CASE WHEN n % 4 = 0 THEN NULL WHEN n % 2 = 1 THEN 'Norte' ELSE 'Sur' END,
				CASE WHEN n % 4 = 0 THEN NULL WHEN n % 2 = 1 THEN 'MONTERREY 7' ELSE 'QUERETARO 3' END,
				'99' + RIGHT('000000000' + CONVERT(VARCHAR(9), n), 9),
				CASE WHEN n <= 50 THEN NULL
					WHEN n <= 65 THEN 'Rechazado'
					WHEN n % 2 = 1 THEN 'Aceptado'
					ELSE 'Rechazado'
				END,
				CASE WHEN n <= 50 THEN 1 WHEN n <= 65 THEN 2 ELSE 3 END
			FROM Numeros
			WHERE n <= 80;

			--------------------------------------------------------------------------------------------------------------
			-- 3. FILTROS, TEXTOS Y LLAVE DE ORDEN
			--------------------------------------------------------------------------------------------------------------
			INSERT INTO @Filtrados (IdMuestraFolio, IdMuestra, PeriodoMuestra, FechaFirma, FolioSolicitud, Zona, Sucursal, NSS, Observaciones, IdEstatusAuditoria, Estatus)
			SELECT
				f.IdMuestraFolio,
				f.IdMuestra,
				CONVERT(VARCHAR(10), m.PeriodoDesde, 103) + ' - ' + CONVERT(VARCHAR(10), m.PeriodoHasta, 103),
				f.FechaFirma,
				f.FolioSolicitud,
				f.Zona,
				f.Sucursal,
				f.NSS,
				f.Observaciones,
				f.IdEstatusAuditoria,
				e.EstatusAuditoria
			FROM @Folios f
			INNER JOIN @Muestras m
				ON m.IdMuestra = f.IdMuestra
			INNER JOIN [Calibrador].[tbl_CatEstatusAuditoria] e WITH (NOLOCK)
				ON e.IdEstatusAuditoria = f.IdEstatusAuditoria
			WHERE (@Desde IS NULL OR f.FechaFirma >= @Desde)
				AND (@Hasta IS NULL OR f.FechaFirma < DATEADD(DAY, 1, @Hasta))
				AND (@p_Observaciones IS NULL OR f.Observaciones = @p_Observaciones)
				AND (@p_IdEstatusAuditoria IS NULL OR f.IdEstatusAuditoria = @p_IdEstatusAuditoria);

			-- Periodo de muestra ordena por su fecha inicial; vacíos (sin zona, sin observaciones) van juntos
			UPDATE f
			SET Llave = CASE @p_OrdenarPor
							WHEN 'Folio'			THEN f.FolioSolicitud
							WHEN 'FechaSolicitud'	THEN CONVERT(VARCHAR(19), f.FechaFirma, 120)
							WHEN 'Zona'				THEN ISNULL(f.Zona, '')
							WHEN 'Sucursal'			THEN ISNULL(f.Sucursal, '')
							WHEN 'NSS'				THEN f.NSS
							WHEN 'Observaciones'	THEN ISNULL(f.Observaciones, '')
							WHEN 'Estatus'			THEN CONVERT(VARCHAR(3), f.IdEstatusAuditoria)	-- orden del flujo, no alfabético
							ELSE CONVERT(VARCHAR(10), m.PeriodoDesde, 120)
						END
			FROM @Filtrados f
			INNER JOIN @Muestras m
				ON m.IdMuestra = f.IdMuestra;

			SELECT @TotalRegistros = COUNT(*) FROM @Filtrados;
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_ReporteAuditorias] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	------------------------------------------------------------------------------------------------------------------
	-- 4. SALIDA. Con error, RS2 y RS3 vacíos.
	------------------------------------------------------------------------------------------------------------------
	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @TotalRegistros AS TotalRegistros
	WHERE @Ejecucion = 1;

	SELECT
		IdMuestraFolio							AS IdMuestraFolio,
		PeriodoMuestra							AS PeriodoMuestra,
		FolioSolicitud							AS FolioSolicitud,
		CONVERT(VARCHAR(10), FechaFirma, 103)	AS FechaSolicitud,
		Zona									AS Zona,
		Sucursal								AS Sucursal,
		NSS										AS NSS,
		Observaciones							AS Observaciones,
		IdEstatusAuditoria						AS IdEstatusAuditoria,
		Estatus									AS Estatus
	FROM @Filtrados
	WHERE @Ejecucion = 1
	ORDER BY
		CASE WHEN @p_Descendente = 1 THEN Llave END DESC,
		CASE WHEN @p_Descendente = 0 THEN Llave END ASC,
		IdMuestra DESC,
		IdMuestraFolio DESC
	OFFSET (@p_Pagina - 1) * @p_TamanioPagina ROWS
	FETCH NEXT @p_TamanioPagina ROWS ONLY;
END
GO
