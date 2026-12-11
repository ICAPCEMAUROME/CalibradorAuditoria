USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_MuestreoDiario]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_MuestreoDiario] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_MuestreoDiario]
(
	@p_Nomina				INT				= NULL,
	@p_Vista				TINYINT			= 1,				-- 1 = tabla Folios de Generación de muestreo | 2 = bandeja de Muestreo diario
	@p_IdMuestra			INT				= NULL,				-- Vista 1. NULL = la última
	@p_Folio				VARCHAR(11)		= NULL,
	@p_FechaDesde			VARCHAR(10)		= NULL,				-- 'yyyymmdd', sobre la fecha firma
	@p_FechaHasta			VARCHAR(10)		= NULL,				-- 'yyyymmdd'
	@p_NominaAP				INT				= NULL,
	@p_IdEstatusAuditoria	TINYINT			= NULL,				-- 1 Pendiente | 2 En revisión | 3 Finalizado | NULL/0 = todos
	@p_OrdenarPor			VARCHAR(30)		= 'FechaSolicitud',	-- FechaSolicitud, Folio, NominaAP, ResultadoIA, Origen, Estatus, Asignacion
	@p_Descendente			BIT				= 1,
	@p_Pagina				INT				= 1,
	@p_TamanioPagina		INT				= 10
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Folios de la muestra. Vista 1: tabla Folios de Generación de muestreo (todos los de la muestra).
					  Vista 2: bandeja de Muestreo diario (los asignados de todas las muestras). Con perfil Calibrador,
					  en las dos vistas solo los asignados a su nómina. Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 TotalRegistros, IdMuestra y banderas. RS3 la página.
	Esqueleto (A.1)	: permisos, validaciones, filtros, orden y paginado reales sobre 80 folios de ejemplo de la
					  muestra 1 (folios EJ000000001 a EJ000000080, fecha firma hace 5, 4 y 3 días):
					  1-30 Pendiente sin asignar; 31-50 Pendiente asignado; 51-65 En revisión; 66-80 Finalizado.
					  Impares Aceptado, pares Rechazado; múltiplos de 4 UEAP, el resto APK. Los asignados se turnan
					  entre la nómina que consulta y las ficticias 999991 a 999993.
					  En la A.4 lee Calibrador.tbl_MuestraFolio (la foto) y dbo.tbl_Usuarios para los nombres.

	Ejemplos
		EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = 123456, @p_Vista = 1;
		EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = 123456, @p_Vista = 2, @p_IdEstatusAuditoria = 2, @p_OrdenarPor = 'Folio', @p_Descendente = 0;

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
		@HoyDT					DATETIME		= DATEADD(DAY, DATEDIFF(DAY, 0, GETDATE()), 0),
		@Desde					DATE,
		@Hasta					DATE,
		@IdMuestra				INT,
		@TotalRegistros			INT				= 0,
		@PuedeAutoAsignar		BIT				= 0,
		@PuedeVerReporte		BIT				= 0,
		@VerAuditoria			BIT				= 0,
		@VerTodosLosFolios		BIT				= 0,
		@PuedeGenerarMuestreo	BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@PuedeReabrir			BIT				= 0,
		@VerReporteAuditorias	BIT				= 0,
		@NombreUsuario			VARCHAR(150);

	-- Folios de las muestras (ejemplo; A.4: Calibrador.tbl_MuestraFolio)
	DECLARE @Folios TABLE (
		IdMuestraFolio			INT PRIMARY KEY,
		IdMuestra				INT,
		FechaFirma				DATETIME,
		FolioSolicitud			VARCHAR(11),
		NominaAP				INT,
		ResultadoIA				TINYINT,
		IdOrigenTramite			TINYINT,
		IdEstatusAuditoria		TINYINT,
		NominaAsignado			INT
	);

	-- Nombres de los responsables (ejemplo; A.4: dbo.tbl_Usuarios)
	DECLARE @Personas TABLE (Nomina INT PRIMARY KEY, Nombre VARCHAR(150));

	DECLARE @Filtrados TABLE (
		IdMuestraFolio			INT PRIMARY KEY,
		FechaFirma				DATETIME,
		FolioSolicitud			VARCHAR(11),
		NominaAP				INT,
		ResultadoIA				VARCHAR(10),
		Origen					VARCHAR(5),
		IdEstatusAuditoria		TINYINT,
		Estatus					VARCHAR(30),
		Asignacion				VARCHAR(150),
		Llave					VARCHAR(160)
	);

	------------------------------------------------------------------------------------------------------------------
	-- NORMALIZACIÓN DE PARÁMETROS
	------------------------------------------------------------------------------------------------------------------
	SET @p_Folio = LTRIM(RTRIM(@p_Folio));
	IF @p_Folio = ''						SET @p_Folio = NULL;
	IF @p_FechaDesde = ''					SET @p_FechaDesde = NULL;
	IF @p_FechaHasta = ''					SET @p_FechaHasta = NULL;
	IF @p_NominaAP = 0						SET @p_NominaAP = NULL;
	IF @p_IdEstatusAuditoria = 0			SET @p_IdEstatusAuditoria = NULL;
	IF ISNULL(@p_Vista, 0) NOT IN (1, 2)	SET @p_Vista = 1;
	IF ISNULL(@p_OrdenarPor, '') NOT IN ('FechaSolicitud', 'Folio', 'NominaAP', 'ResultadoIA', 'Origen', 'Estatus', 'Asignacion')
		SET @p_OrdenarPor = 'FechaSolicitud';
	IF @p_Descendente IS NULL				SET @p_Descendente = 1;
	IF ISNULL(@p_Pagina, 0) < 1				SET @p_Pagina = 1;
	IF ISNULL(@p_TamanioPagina, 0) < 1		SET @p_TamanioPagina = 10;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISOS Y VALIDACIONES
		------------------------------------------------------------------------------------------------------------------
		SELECT
			@VerAuditoria			= VerAuditoria,
			@VerTodosLosFolios		= VerTodosLosFolios,
			@PuedeGenerarMuestreo	= PuedeGenerarMuestreo,
			@PuedeAuditar			= PuedeAuditar,
			@PuedeReabrir			= PuedeReabrir,
			@VerReporteAuditorias	= VerReporteAuditorias
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @VerAuditoria = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no tiene acceso a Auditoría.';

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

		------------------------------------------------------------------------------------------------------------------
		-- 2. FOLIOS DE EJEMPLO (A.4: Calibrador.tbl_MuestraFolio y nombres de dbo.tbl_Usuarios)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			SELECT TOP 1 @NombreUsuario = LTRIM(RTRIM(ISNULL(u.Nombre, '') + ' ' + ISNULL(u.ApellidoPaterno, '') + ' ' + ISNULL(u.ApellidoMaterno, '')))
			FROM dbo.tbl_Usuarios u WITH (NOLOCK)
			WHERE u.Nomina = @p_Nomina
				AND u.Activo = 1
			ORDER BY u.UsuarioId DESC;

			INSERT INTO @Personas (Nomina, Nombre)
			VALUES	(@p_Nomina, ISNULL(@NombreUsuario, 'Usuario ' + CONVERT(VARCHAR(10), @p_Nomina))),
					(999991, 'Ana Ejemplo Uno'),
					(999992, 'Luis Ejemplo Dos'),
					(999993, 'Sara Ejemplo Tres');

			;WITH Digitos AS (
				SELECT d FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) v (d)
			), Numeros AS (
				SELECT a.d * 10 + b.d + 1 AS n FROM Digitos a CROSS JOIN Digitos b
			)
			INSERT INTO @Folios (IdMuestraFolio, IdMuestra, FechaFirma, FolioSolicitud, NominaAP, ResultadoIA, IdOrigenTramite, IdEstatusAuditoria, NominaAsignado)
			SELECT
				n,
				1,
				DATEADD(MINUTE, 480 + n * 7, DATEADD(DAY, -(3 + n % 3), @HoyDT)),
				'EJ' + RIGHT('000000000' + CONVERT(VARCHAR(9), n), 9),
				990100 + n % 7,
				CASE WHEN n % 2 = 1 THEN 1 ELSE 2 END,
				CASE WHEN n % 4 = 0 THEN 2 ELSE 1 END,
				CASE WHEN n <= 50 THEN 1 WHEN n <= 65 THEN 2 ELSE 3 END,
				CASE WHEN n <= 30 THEN NULL
					WHEN n % 4 = 0 THEN @p_Nomina
					ELSE 999990 + n % 4
				END
			FROM Numeros
			WHERE n <= 80;

			-- Vista 1: la muestra pedida o la última (ejemplo: solo existe la 1)
			IF @p_Vista = 1
				SELECT @IdMuestra = MAX(IdMuestra)
				FROM @Folios
				WHERE IdMuestra = ISNULL(@p_IdMuestra, IdMuestra);

			--------------------------------------------------------------------------------------------------------------
			-- 3. FILTROS, TEXTOS Y LLAVE DE ORDEN
			--------------------------------------------------------------------------------------------------------------
			INSERT INTO @Filtrados (IdMuestraFolio, FechaFirma, FolioSolicitud, NominaAP, ResultadoIA, Origen, IdEstatusAuditoria, Estatus, Asignacion)
			SELECT
				f.IdMuestraFolio,
				f.FechaFirma,
				f.FolioSolicitud,
				f.NominaAP,
				CASE f.ResultadoIA WHEN 1 THEN 'Aceptado' ELSE 'Rechazado' END,
				CASE f.IdOrigenTramite WHEN 2 THEN 'UEAP' ELSE 'APK' END,
				f.IdEstatusAuditoria,
				e.EstatusAuditoria,
				CASE WHEN f.NominaAsignado IS NULL THEN 'Sin asignar' ELSE ISNULL(p.Nombre, 'Nómina ' + CONVERT(VARCHAR(10), f.NominaAsignado)) END
			FROM @Folios f
			INNER JOIN [Calibrador].[tbl_CatEstatusAuditoria] e WITH (NOLOCK)
				ON e.IdEstatusAuditoria = f.IdEstatusAuditoria
			LEFT JOIN @Personas p
				ON p.Nomina = f.NominaAsignado
			WHERE ((@p_Vista = 1 AND f.IdMuestra = @IdMuestra) OR (@p_Vista = 2 AND f.NominaAsignado IS NOT NULL))
				AND (@VerTodosLosFolios = 1 OR f.NominaAsignado = @p_Nomina)
				AND (@p_Folio IS NULL OR f.FolioSolicitud = @p_Folio)
				AND (@Desde IS NULL OR f.FechaFirma >= @Desde)
				AND (@Hasta IS NULL OR f.FechaFirma < DATEADD(DAY, 1, @Hasta))
				AND (@p_NominaAP IS NULL OR f.NominaAP = @p_NominaAP)
				AND (@p_IdEstatusAuditoria IS NULL OR f.IdEstatusAuditoria = @p_IdEstatusAuditoria);

			UPDATE @Filtrados
			SET Llave = CASE @p_OrdenarPor
							WHEN 'Folio'		THEN FolioSolicitud
							WHEN 'NominaAP'		THEN RIGHT('0000000000' + CONVERT(VARCHAR(10), NominaAP), 10)
							WHEN 'ResultadoIA'	THEN ResultadoIA
							WHEN 'Origen'		THEN Origen
							WHEN 'Estatus'		THEN CONVERT(VARCHAR(3), IdEstatusAuditoria)	-- orden del flujo, no alfabético
							WHEN 'Asignacion'	THEN Asignacion
							ELSE CONVERT(VARCHAR(19), FechaFirma, 120)
						END;

			SELECT @TotalRegistros = COUNT(*) FROM @Filtrados;

			IF @p_Vista = 1 AND @IdMuestra IS NOT NULL
				SELECT
					@PuedeAutoAsignar	= CASE WHEN @PuedeGenerarMuestreo = 1
												AND EXISTS (SELECT 1 FROM @Folios WHERE IdMuestra = @IdMuestra AND IdEstatusAuditoria = 1)
											THEN 1 ELSE 0 END,
					@PuedeVerReporte	= @VerReporteAuditorias;
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_MuestreoDiario] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	------------------------------------------------------------------------------------------------------------------
	-- 4. SALIDA. Con error, RS2 y RS3 vacíos.
	------------------------------------------------------------------------------------------------------------------
	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT
		@TotalRegistros		AS TotalRegistros,
		@IdMuestra			AS IdMuestra,
		@PuedeAutoAsignar	AS PuedeAutoAsignar,
		@PuedeVerReporte	AS PuedeVerReporte
	WHERE @Ejecucion = 1;

	SELECT
		IdMuestraFolio																			AS IdMuestraFolio,
		CONVERT(VARCHAR(10), FechaFirma, 103)													AS FechaSolicitud,
		FolioSolicitud																			AS FolioSolicitud,
		NominaAP																				AS NominaAP,
		ResultadoIA																				AS ResultadoIA,
		Origen																					AS Origen,
		IdEstatusAuditoria																		AS IdEstatusAuditoria,
		Estatus																					AS Estatus,
		Asignacion																				AS Asignacion,
		@PuedeAuditar																			AS PuedeAuditar,
		CONVERT(BIT, CASE WHEN IdEstatusAuditoria = 3 AND @PuedeReabrir = 1 THEN 1 ELSE 0 END)	AS PuedeReabrir
	FROM @Filtrados
	WHERE @Ejecucion = 1
	ORDER BY
		CASE WHEN @p_Descendente = 1 THEN Llave END DESC,
		CASE WHEN @p_Descendente = 0 THEN Llave END ASC,
		IdMuestraFolio DESC
	OFFSET (@p_Pagina - 1) * @p_TamanioPagina ROWS
	FETCH NEXT @p_TamanioPagina ROWS ONLY;
END
GO
