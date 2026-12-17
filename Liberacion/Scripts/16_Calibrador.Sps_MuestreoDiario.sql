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
	Lógica			: lee Calibrador.tbl_MuestraFolio (la foto de cada folio, sin consultar las tablas de dbo) con su estatus;
					  solo usa dbo.tbl_Usuarios para el nombre del responsable. Vista 1: la muestra pedida o, si no se
					  pide, la última. Vista 2: todos los folios asignados. Con VerTodosLosFolios = 0 (Calibrador), solo
					  los asignados a su nómina. Orden sin SQL dinámico, con lista cerrada de columnas.

	Ejemplos
		EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = 123456, @p_Vista = 1;
		EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = 123456, @p_Vista = 2, @p_IdEstatusAuditoria = 2, @p_OrdenarPor = 'Folio', @p_Descendente = 0;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	0002	Mauro Mendez			2026-12-17		Lectura real de los folios de la muestra (tarea A.4.5).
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
		@IdMuestra				INT,
		@TotalRegistros			INT				= 0,
		@PuedeAutoAsignar		BIT				= 0,
		@PuedeVerReporte		BIT				= 0,
		@VerAuditoria			BIT				= 0,
		@VerTodosLosFolios		BIT				= 0,
		@PuedeGenerarMuestreo	BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@PuedeReabrir			BIT				= 0,
		@VerReporteAuditorias	BIT				= 0;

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
		-- 2. MUESTRA, FILTROS, TEXTOS Y LLAVE DE ORDEN
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			-- Vista 1: la muestra pedida o, si no se pide, la última
			IF @p_Vista = 1
				SELECT @IdMuestra = IdMuestra
				FROM [Calibrador].[tbl_Muestra]
				WHERE IdMuestra = ISNULL(@p_IdMuestra, (SELECT MAX(IdMuestra) FROM [Calibrador].[tbl_Muestra]));

			INSERT INTO @Filtrados (IdMuestraFolio, FechaFirma, FolioSolicitud, NominaAP, ResultadoIA, Origen, IdEstatusAuditoria, Estatus, Asignacion)
			SELECT
				f.IdMuestraFolio,
				f.FechaFirmaSolicitud,
				f.FolioSolicitud,
				f.NominaAP,
				CASE f.ResultadoIA WHEN 1 THEN 'Aceptado' ELSE 'Rechazado' END,
				CASE f.IdOrigenTramite WHEN 2 THEN 'UEAP' ELSE 'APK' END,
				f.IdEstatusAuditoria,
				e.EstatusAuditoria,
				CASE WHEN f.NominaAsignado IS NULL THEN 'Sin asignar'
					ELSE ISNULL(NULLIF(u.Nombre, ''), 'Nómina ' + CONVERT(VARCHAR(10), f.NominaAsignado)) END
			FROM [Calibrador].[tbl_MuestraFolio] f
			INNER JOIN [Calibrador].[tbl_CatEstatusAuditoria] e WITH (NOLOCK)
				ON e.IdEstatusAuditoria = f.IdEstatusAuditoria
			OUTER APPLY (
				SELECT TOP 1 ISNULL(RTRIM(x.Nombre), '') + ISNULL(' ' + NULLIF(RTRIM(x.ApellidoPaterno), ''), '') + ISNULL(' ' + NULLIF(RTRIM(x.ApellidoMaterno), ''), '') AS Nombre
				FROM dbo.tbl_Usuarios x WITH (NOLOCK)
				WHERE x.Nomina = f.NominaAsignado
				ORDER BY x.Activo DESC, x.UsuarioId DESC
			) u
			WHERE ((@p_Vista = 1 AND f.IdMuestra = @IdMuestra) OR (@p_Vista = 2 AND f.NominaAsignado IS NOT NULL))
				AND (@VerTodosLosFolios = 1 OR f.NominaAsignado = @p_Nomina)
				AND (@p_Folio IS NULL OR f.FolioSolicitud = @p_Folio)
				AND (@Desde IS NULL OR f.FechaFirmaSolicitud >= @Desde)
				AND (@Hasta IS NULL OR f.FechaFirmaSolicitud < DATEADD(DAY, 1, @Hasta))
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
												AND EXISTS (SELECT 1 FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @IdMuestra AND IdEstatusAuditoria = 1)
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
