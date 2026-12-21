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
	Observaciones	: Rechazado con un documento Incorrecto o una marca vigente; Aceptado con todos los documentos
					  Correctos, sin marcas y geolocalización en No; vacío en cualquier otro caso (§4.5).
					  Zona y sucursal como en el expediente (foto de la muestra y catálogos, §4.4).

	Ejemplos
		EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = 123456;
		EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = 123456, @p_Observaciones = 'Aceptado', @p_IdEstatusAuditoria = 3;
		EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = 123456, @p_Modo = 2, @p_OrdenarPor = 'Folio', @p_Descendente = 0;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea D.1).
	0002	Mauro Mendez			2026-12-18		Datos reales de la muestra, evaluaciones y marcas (tarea D.4).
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
		@TotalRegistros			INT				= 0,
		@VerReporteAuditorias	BIT				= 0;

	DECLARE @Filtrados TABLE (
		IdMuestraFolio			INT PRIMARY KEY,
		IdMuestra				INT,
		RegistroTraspasoId		INT,
		PeriodoDesde			DATE,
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
		-- 2. FOLIOS DE TODAS LAS MUESTRAS, con filtros de fecha firma y estatus
		--    Observaciones: con geolocalización en No queda como candidato a Aceptado; lo confirma el paso 3.
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			INSERT INTO @Filtrados (IdMuestraFolio, IdMuestra, RegistroTraspasoId, PeriodoDesde, PeriodoMuestra, FechaFirma,
				FolioSolicitud, Zona, Sucursal, NSS, Observaciones, IdEstatusAuditoria, Estatus)
			SELECT
				f.IdMuestraFolio,
				f.IdMuestra,
				f.RegistroTraspasoId,
				m.PeriodoDesde,
				CONVERT(VARCHAR(10), m.PeriodoDesde, 103) + ' - ' + CONVERT(VARCHAR(10), m.PeriodoHasta, 103),
				f.FechaFirmaSolicitud,
				f.FolioSolicitud,
				(SELECT TOP 1 CASE RTRIM(z.Descripcion) WHEN 'NORTE' THEN 'Norte' WHEN 'SUR' THEN 'Sur' END
					FROM dbo.tbl_Catalogo_Zonas z WITH (NOLOCK)
					WHERE RTRIM(z.CveZona) = RTRIM(f.CveZona) AND RTRIM(z.Descripcion) IN ('NORTE', 'SUR')),
				(SELECT TOP 1 NULLIF(RTRIM(c.Descripcion), '')
					FROM dbo.tbl_Catalogo_Sucursales c WITH (NOLOCK)
					WHERE RTRIM(c.CveSucursal) = RTRIM(f.CveSucursal)),
				NULLIF(RTRIM(s.NSS), ''),
				CASE
					WHEN EXISTS (SELECT 1 FROM [Calibrador].[tbl_EvaluacionDocumento] d
							WHERE d.IdMuestraFolio = f.IdMuestraFolio AND d.Vigente = 1 AND d.ResultadoRevision = 0)
						OR EXISTS (SELECT 1 FROM [Calibrador].[tbl_MarcajeFolio] k
							WHERE k.IdMuestraFolio = f.IdMuestraFolio AND k.Vigente = 1)
						THEN 'Rechazado'
					WHEN f.RespuestaRiesgoGeo = 0
						-- Finalizado garantiza que no quedó nada sin evaluar; si no, debe haber al menos una evaluación
						AND (f.IdEstatusAuditoria = 3
							OR EXISTS (SELECT 1 FROM [Calibrador].[tbl_EvaluacionDocumento] d
								WHERE d.IdMuestraFolio = f.IdMuestraFolio AND d.Vigente = 1))
						THEN 'Aceptado'
				END,
				f.IdEstatusAuditoria,
				e.EstatusAuditoria
			FROM [Calibrador].[tbl_MuestraFolio] f
			INNER JOIN [Calibrador].[tbl_Muestra] m
				ON m.IdMuestra = f.IdMuestra
			INNER JOIN [Calibrador].[tbl_CatEstatusAuditoria] e WITH (NOLOCK)
				ON e.IdEstatusAuditoria = f.IdEstatusAuditoria
			LEFT JOIN dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
				ON s.RegistroTraspasoId = f.RegistroTraspasoId
			WHERE (@Desde IS NULL OR f.FechaFirmaSolicitud >= @Desde)
				AND (@Hasta IS NULL OR f.FechaFirmaSolicitud < DATEADD(DAY, 1, @Hasta))
				AND (@p_IdEstatusAuditoria IS NULL OR f.IdEstatusAuditoria = @p_IdEstatusAuditoria);

			--------------------------------------------------------------------------------------------------------------
			-- 3. ACEPTADO exige todos los documentos evaluados. Solo se revisan los candidatos sin finalizar: leer los
			--    documentos del folio es lo costoso. Son los mismos que cuenta Spu_FinalizarAuditoria.
			--------------------------------------------------------------------------------------------------------------
			UPDATE f
			SET Observaciones = NULL
			FROM @Filtrados f
			WHERE f.Observaciones = 'Aceptado'
				AND f.IdEstatusAuditoria <> 3
				AND EXISTS (
					SELECT 1
					FROM [Calibrador].[Fn_DocumentosFolio](f.RegistroTraspasoId) d
					WHERE d.EnLista = 1
						AND NOT EXISTS (
							SELECT 1 FROM [Calibrador].[tbl_EvaluacionDocumento] v
							WHERE v.IdMuestraFolio = f.IdMuestraFolio
								AND v.IdDocumentoExpediente = d.IdDocumentoExpediente
								AND v.Vigente = 1
						)
				);

			IF @p_Observaciones IS NOT NULL
				DELETE FROM @Filtrados
				WHERE ISNULL(Observaciones, '') <> @p_Observaciones;

			-- Periodo de muestra ordena por su fecha inicial; vacíos (sin zona, sin observaciones) van juntos
			UPDATE @Filtrados
			SET Llave = CASE @p_OrdenarPor
							WHEN 'Folio'			THEN FolioSolicitud
							WHEN 'FechaSolicitud'	THEN CONVERT(VARCHAR(19), FechaFirma, 120)
							WHEN 'Zona'				THEN ISNULL(Zona, '')
							WHEN 'Sucursal'			THEN ISNULL(Sucursal, '')
							WHEN 'NSS'				THEN ISNULL(NSS, '')
							WHEN 'Observaciones'	THEN ISNULL(Observaciones, '')
							WHEN 'Estatus'			THEN CONVERT(VARCHAR(3), IdEstatusAuditoria)	-- orden del flujo, no alfabético
							ELSE CONVERT(VARCHAR(10), PeriodoDesde, 120)
						END;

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
