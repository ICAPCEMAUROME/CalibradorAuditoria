-- Rollback del script 32: restaura Calibrador.Sps_ReporteDetallado como estaba en producción al 2026-12-21.
USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_ReporteDetallado]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_ReporteDetallado] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_ReporteDetallado]
(
	@p_Modo				TINYINT		= 1,		-- 1 = Grid (paginado, 24 columnas) | 2 = Excel (todo el universo, 48 columnas)
	@p_Nomina			INT			= NULL,		-- Contrato con el API; no filtra datos (DEC-03, DEC-04)
	@p_Folio			VARCHAR(10)	= NULL,
	@p_CURP				VARCHAR(18)	= NULL,		-- CURP del trabajador
	@p_TipoSolicitud	INT			= NULL,		-- 1 = Registro | 2 = Traspaso | NULL/0 = Todas
	@p_FechaDesde		VARCHAR(10)	= NULL,		-- Formato 'yyyymmdd' (igual que el legacy)
	@p_FechaHasta		VARCHAR(10)	= NULL,		-- Formato 'yyyymmdd' (igual que el legacy)
	@p_FolioMarcado		BIT			= NULL,		-- NULL = todos; 1 = solo marcados; 0 = solo no marcados (DEC-28)
	@p_Pagina			INT			= 1,		-- Solo modo 1
	@p_TamanioPagina	INT			= 10		-- Solo modo 1
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Reporte Detallado de Calibrador > Consulta general.
					  @p_Modo = 1: grid paginado (24 columnas). @p_Modo = 2: exportación a Excel (48 columnas).

	Ejemplos
		EXEC [Calibrador].[Sps_ReporteDetallado] @p_Modo = 1, @p_FechaDesde = '20260101', @p_FechaHasta = '20260131';
		EXEC [Calibrador].[Sps_ReporteDetallado] @p_Modo = 2, @p_FechaDesde = '20260101', @p_FechaHasta = '20260131';
		EXEC [Calibrador].[Sps_ReporteDetallado] @p_Modo = 1, @p_Folio = '0000000000';

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-10-30		Creación a partir de dbo.Sps_Reporte_DetalladoOperaciones.
	0002	Mauro Mendez			2026-11-05		Validación de domicilio y documental desde ValidacionIA.tbl_ValidacionIA (DEC-31 a DEC-37); columna Folio duplicidad en Excel con búsqueda por domicilio (DEC-38, script 07).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Mensaje			VARCHAR(500)	= 'OK',
		@Ejecucion			INT				= 1,
		@TotalRegistros		INT				= 0,
		@Rama				TINYINT			= 0,
		@FechaDesdeDT		DATETIME,
		@FechaHastaDT		DATETIME;

	DECLARE
		@EstatusMinimo		INT = 40,
		@EtapaRequerida		INT = 29;

	------------------------------------------------------------------------------------------------------------------
	-- NORMALIZACIÓN DE PARÁMETROS
	-- Vacío = no capturado 
	-- TipoSolicitud 0 = "Todos".
	------------------------------------------------------------------------------------------------------------------
	IF @p_Folio = ''			SET @p_Folio = NULL;
	IF @p_CURP = ''				SET @p_CURP = NULL;
	IF @p_TipoSolicitud = 0		SET @p_TipoSolicitud = NULL;
	IF @p_FechaDesde = ''		SET @p_FechaDesde = NULL;
	IF @p_FechaHasta = ''		SET @p_FechaHasta = NULL;
	IF ISNULL(@p_Modo, 0) NOT IN (1, 2)		SET @p_Modo = 1;
	IF ISNULL(@p_Pagina, 0) < 1				SET @p_Pagina = 1;
	IF ISNULL(@p_TamanioPagina, 0) < 1		SET @p_TamanioPagina = 10;

	IF OBJECT_ID('tempdb..#tmp_RegistroTraspaso') IS NOT NULL	DROP TABLE #tmp_RegistroTraspaso;
	IF OBJECT_ID('tempdb..#FoliosPorFecha') IS NOT NULL			DROP TABLE #FoliosPorFecha;
	IF OBJECT_ID('tempdb..#FoliosCandidatos') IS NOT NULL		DROP TABLE #FoliosCandidatos;
	IF OBJECT_ID('tempdb..#FoliosValidos') IS NOT NULL			DROP TABLE #FoliosValidos;
	IF OBJECT_ID('tempdb..#Pagina') IS NOT NULL					DROP TABLE #Pagina;
	IF OBJECT_ID('tempdb..#tmp_Validaciones') IS NOT NULL		DROP TABLE #tmp_Validaciones;
	IF OBJECT_ID('tempdb..#SucursalPromotor') IS NOT NULL		DROP TABLE #SucursalPromotor;
	IF OBJECT_ID('tempdb..#Promotor') IS NOT NULL				DROP TABLE #Promotor;
	IF OBJECT_ID('tempdb..#tmp_ValidacionIA') IS NOT NULL		DROP TABLE #tmp_ValidacionIA;
	IF OBJECT_ID('tempdb..#ValIAFolio') IS NOT NULL			DROP TABLE #ValIAFolio;
	IF OBJECT_ID('tempdb..#DomDup') IS NOT NULL				DROP TABLE #DomDup;
	IF OBJECT_ID('tempdb..#Reporte') IS NOT NULL				DROP TABLE #Reporte;

	------------------------------------------------------------------------------------------------------------------
	-- TABLAS TEMPORALES
	------------------------------------------------------------------------------------------------------------------

	-- Universo de folios. Mismas columnas y tipos que @tmp_RegistroTraspaso del legacy 
	-- FechaCreacionOrden es nueva: la fecha real, para ordenar y paginar.
	CREATE TABLE #tmp_RegistroTraspaso (
		RegistroTraspasoId		INT PRIMARY KEY,
		FolioSolicitud			VARCHAR(10),
		MedioAutenticacion		INT,
		TipoTramiteId			INT,
		TipoTrabajadorId		INT,
		CURPPromotor			VARCHAR(18),
		SucursalPromotor		VARCHAR(10),
		PrevalidacionId			INT,
		NSS						CHAR(11),
		FolioEdoCta				VARCHAR(20),
		CURPTrabajador			VARCHAR(18),
		UsuarioCreacion			INT,
		ClaveAgentePromotor		CHAR(10),
		FechaFirmaSolicitud		VARCHAR(10),
		FechaCreacion			VARCHAR(20),
		FolioTraspaso			VARCHAR(20),
		ExcepcionVideo			BIT,
		EstatusId				INT,
		EsUnTercero				BIT,
		EsBeneficiario			BIT,
		FechaCreacionOrden		DATETIME
	);

	-- Folios cuya fecha de ingreso a validación cae en el rango (equivale a #tmp_validacionesMin del legacy)
	CREATE TABLE #FoliosPorFecha (RegistroTraspasoId INT PRIMARY KEY);

	-- Folios que cumplen la rama de búsqueda
	CREATE TABLE #FoliosCandidatos (RegistroTraspasoId INT PRIMARY KEY);

	-- Folios que sobreviven a los INNER JOIN del legacy (son los que realmente se reportan)
	CREATE TABLE #FoliosValidos (
		RegistroTraspasoId		INT PRIMARY KEY,
		FechaCreacionOrden		DATETIME
	);

	-- Folios a calcular: la página (modo 1) o todo el universo (modo 2), con su posición
	CREATE TABLE #Pagina (
		RegistroTraspasoId		INT PRIMARY KEY,
		Orden					INT
	);

	-- Mismas estructuras del legacy
	CREATE TABLE #tmp_Validaciones (
		RegistroTraspasoId		INT,
		Observaciones			VARCHAR(500),
		FechaRegistro			DATETIME,
		TipoValSolicitudId		INT,
		EstatusValidacionId		INT,
		FechaInicial			DATETIME,
		FechaFinal				DATETIME,
		RecuperacionId			INT,
		EsSospechoso			BIT
	);

	CREATE TABLE #SucursalPromotor (
		coduni_n1				VARCHAR(50),
		nombre_uni_n1			VARCHAR(50),
		nombre_uni_n2			VARCHAR(50)
	);

	CREATE TABLE #Promotor (
		unico					VARCHAR(50),
		nombres					VARCHAR(50),
		paterno					VARCHAR(50),
		materno					VARCHAR(50)
	);

	-- ValidacionIA.tbl_ValidacionIA de los folios a calcular. Ultima = 1 es la última validación de cada pantalla.
	CREATE TABLE #tmp_ValidacionIA (
		RegistroTraspasoId      INT,
		IdPantalla              INT,
		IdValidacionIA          INT,
		Fecha                   DATETIME,
		Estado                  INT,
		Ultima                  INT
	);

	-- Resultado de domicilio y documental por folio
	CREATE TABLE #ValIAFolio (
		RegistroTraspasoId      INT PRIMARY KEY,
		PantallaRefDom          INT,
		FechaPrimDom            DATETIME,
		FechaUltDom             DATETIME,
		EstatusDom              VARCHAR(100),
		CausaDom                VARCHAR(500),
		NumRechDom              INT,
		FechaPrimDoc            DATETIME,
		FechaUltDoc             DATETIME,
		EstatusDoc              VARCHAR(100),
		CausaDoc                VARCHAR(500),
		NumRechDoc              INT,
		HayRechazo              TINYINT,
		HayCalibrador           TINYINT,
		HayPendiente            TINYINT,
		HayAceptada             TINYINT
	);

	CREATE CLUSTERED INDEX idx_tmp_ValidacionIA ON #tmp_ValidacionIA (RegistroTraspasoId, IdPantalla, Ultima);

	-- Domicilios para buscar el folio duplicado. EsBase = 1: domicilio del folio marcado; EsBase = 0: candidatos.
	-- Los textos se guardan normalizados y con collation sin mayúsculas ni acentos (CI_AI).
	CREATE TABLE #DomDup (
		RegistroTraspasoId      INT,
		EsBase                  BIT,
		CodigoPostal            VARCHAR(20),
		Colonia                 VARCHAR(500) COLLATE Latin1_General_CI_AI,
		Calle                   VARCHAR(500) COLLATE Latin1_General_CI_AI,
		NumeroExterior          VARCHAR(500) COLLATE Latin1_General_CI_AI,
		NumeroInterior          VARCHAR(500) COLLATE Latin1_General_CI_AI
	);

	CREATE CLUSTERED INDEX idx_DomDup ON #DomDup (EsBase, CodigoPostal);
	CREATE CLUSTERED INDEX idx_tmp_Validaciones ON #tmp_Validaciones (RegistroTraspasoId);
	CREATE CLUSTERED INDEX idx_SucursalPromotor ON #SucursalPromotor (coduni_n1);
	CREATE CLUSTERED INDEX idx_Promotor ON #Promotor (unico);

	-- Resultado. Columnas del legacy con sus mismos tipos + columnas nuevas de la HU.
	CREATE TABLE #Reporte (
		Orden						INT,
		RegistroTraspasoId			INT,
		Zona						VARCHAR(100),
		Sucursal					VARCHAR(100),
		Folio						VARCHAR(10),
		Fecha						VARCHAR(20),
		NSS							VARCHAR(11),
		CURP						VARCHAR(18),
		TipoSolicitud				VARCHAR(40),
		TipoAutenticacion			VARCHAR(30),
		VigenciaConstancia			VARCHAR(10),
		ClaveAP						VARCHAR(10),
		NombreAP					VARCHAR(200),
		CURPAP						VARCHAR(18),
		NominaAP					VARCHAR(10),
		Saldo						VARCHAR(100),
		Telefono1					VARCHAR(10),
		Telefono2					VARCHAR(10),
		FechaFirmaSolTrasp			VARCHAR(10),
		DiasFirmaSolicitud			INT,
		FechaPrimerValDom			VARCHAR(20),
		FechaValDom					VARCHAR(100),
		EstatusValDom				VARCHAR(100),
		CausaRechazoDom				VARCHAR(500),
		NumRechazoDom				VARCHAR(100),
		FechaPrimerValDoc			VARCHAR(20),
		FechaValDoc					VARCHAR(100),
		EstatusValDoc				VARCHAR(100),
		CausaValDoc					VARCHAR(500),
		NumRechazoDoc				VARCHAR(100),
		FechaCertificado			VARCHAR(20),
		EstatusEnvioCertificacion	VARCHAR(20),	
		Fecha04						VARCHAR(20),
		Estatus04					VARCHAR(100),
		Causa04						VARCHAR(500),
		FolioMarcado				VARCHAR(10),	
		ObservacionesMarcaje		VARCHAR(500),	
		EstatusImagenes				VARCHAR(100),
		EstatusEnrolamiento			VARCHAR(100),
		CausaEnrolamiento			VARCHAR(100),
		DomDuplicado				VARCHAR(100),
		FolioDuplicidad				VARCHAR(1000),
		TelDuplicado				VARCHAR(100),
		CorreoDuplicado				VARCHAR(10),	
		APRiesgo					VARCHAR(100),
		ExcepcionVideo				VARCHAR(100),
		CausaExcepcion				VARCHAR(500),	
		Estatus						VARCHAR(100),
		DocumentoCalibrado			VARCHAR(1000),	
		CorreoElectronico			VARCHAR(200)	
	);

	BEGIN TRY

		--------------------------------------------------------------------------------------------------------------
		-- 2. RAMA DE BÚSQUEDA 
		--      1 = Folio          -> solo ese folio; se ignora todo lo demás, incluidas las fechas.
		--      2 = CURP           -> ese CURP + rango de fechas.
		--      3 = Tipo solicitud -> ese tipo + rango de fechas.
		--      4 = Solo fechas    -> requiere ambas fechas.
		--    Si no aplica ninguna, el universo queda vacío (el front ya obliga a capturar folio o rango de fechas).
		--------------------------------------------------------------------------------------------------------------
		IF @p_Folio IS NOT NULL
			SET @Rama = 1;
		ELSE IF @p_CURP IS NOT NULL
			SET @Rama = 2;
		ELSE IF @p_TipoSolicitud IS NOT NULL
			SET @Rama = 3;
		ELSE IF @p_FechaDesde IS NOT NULL AND @p_FechaHasta IS NOT NULL
			SET @Rama = 4;

		--------------------------------------------------------------------------------------------------------------
		-- 2.1 FOLIOS POR RANGO DE FECHAS (ramas 2, 3 y 4)
		--     Fecha de ingreso a validación = primera FechaRegistro sin contar la telefónica (TipoValSolicitudId 4).
		--     Sin recorrer todo el histórico: MIN(FechaRegistro) cae en el rango si hay una validación dentro del rango
		--     y ninguna antes de él. Sin fechas completas no hay folios (igual que el legacy).
		--------------------------------------------------------------------------------------------------------------
		IF @Rama IN (2, 3, 4) AND @p_FechaDesde IS NOT NULL AND @p_FechaHasta IS NOT NULL
		BEGIN
			SET @FechaDesdeDT = CONVERT(DATETIME, @p_FechaDesde);
			SET @FechaHastaDT = DATEADD(DAY, 1, CONVERT(DATETIME, @p_FechaHasta));

			INSERT INTO #FoliosPorFecha (RegistroTraspasoId)
			SELECT DISTINCT v.RegistroTraspasoId
			FROM tbl_Solicitud_RegistroTraspaso_Validaciones v WITH (NOLOCK)
			WHERE
				v.TipoValSolicitudId <> 4
				AND v.FechaRegistro BETWEEN @FechaDesdeDT AND @FechaHastaDT
				AND NOT EXISTS (
					SELECT 1
					FROM tbl_Solicitud_RegistroTraspaso_Validaciones v2 WITH (NOLOCK)
					WHERE
						v2.RegistroTraspasoId = v.RegistroTraspasoId
						AND v2.TipoValSolicitudId <> 4
						AND v2.FechaRegistro < @FechaDesdeDT
				);
		END

		--------------------------------------------------------------------------------------------------------------
		-- 2.2 FOLIOS CANDIDATOS SEGÚN LA RAMA (mismas condiciones del legacy)
		--------------------------------------------------------------------------------------------------------------
		IF @Rama = 1
			INSERT INTO #FoliosCandidatos (RegistroTraspasoId)
			SELECT DISTINCT RegistroTraspasoId
			FROM tbl_Solicitud_RegistroTraspaso WITH (NOLOCK)
			WHERE FolioSolicitud = @p_Folio;

		ELSE IF @Rama = 2
			INSERT INTO #FoliosCandidatos (RegistroTraspasoId)
			SELECT DISTINCT s.RegistroTraspasoId
			FROM tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
			INNER JOIN #FoliosPorFecha f
				ON f.RegistroTraspasoId = s.RegistroTraspasoId
			WHERE s.CURPTrabajador = @p_CURP;

		ELSE IF @Rama = 3
			INSERT INTO #FoliosCandidatos (RegistroTraspasoId)
			SELECT DISTINCT s.RegistroTraspasoId
			FROM tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
			INNER JOIN #FoliosPorFecha f
				ON f.RegistroTraspasoId = s.RegistroTraspasoId
			WHERE s.TipoTramiteId = @p_TipoSolicitud;

		ELSE IF @Rama = 4
			INSERT INTO #FoliosCandidatos (RegistroTraspasoId)
			SELECT RegistroTraspasoId
			FROM #FoliosPorFecha;

		--------------------------------------------------------------------------------------------------------------
		-- 2.3 UNIVERSO: datos base de los folios candidatos
		--------------------------------------------------------------------------------------------------------------
		INSERT INTO #tmp_RegistroTraspaso
		SELECT
			s.RegistroTraspasoId,
			s.FolioSolicitud,
			s.MedioAutenticacion,
			s.TipoTramiteId,
			s.TipoTrabajadorId,
			s.CURPPromotor,
			s.SucursalPromotor,
			s.PrevalidacionId,
			s.NSS,
			s.FolioEdoCta,
			s.CURPTrabajador,
			s.UsuarioCreacion,
			s.ClaveAgentePromotor,
			s.FechaFirmaSolicitud,
			CONVERT(CHAR, s.FechaCreacion, 103),
			s.FolioTraspaso,
			s.ExcepcionVideo,
			s.EstatusId,
			s.EsUnTercero,
			s.EsBeneficiario,
			s.FechaCreacion
		FROM tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
		INNER JOIN #FoliosCandidatos c
			ON c.RegistroTraspasoId = s.RegistroTraspasoId;

		--------------------------------------------------------------------------------------------------------------
		-- 3. REGLAS se descartan folios con estatus < 40 o que nunca pasaron por la etapa 29 (todas las ramas).
		--------------------------------------------------------------------------------------------------------------
		DELETE t
		FROM #tmp_RegistroTraspaso t
		WHERE ISNULL(t.EstatusId, 0) < @EstatusMinimo
		   OR NOT EXISTS (
				SELECT 1
				FROM tbl_Solicitud_RegistroTraspaso_Etapa e WITH (NOLOCK)
				WHERE e.RegistroTraspasoId = t.RegistroTraspasoId
				  AND e.EtapaId = @EtapaRequerida
		   );

		--------------------------------------------------------------------------------------------------------------
		-- 3.1 FOLIO MARCADO (DEC-28): se aplica antes de paginar, para que total y páginas coincidan.
		IF @p_FolioMarcado IS NOT NULL
			DELETE t
			FROM #tmp_RegistroTraspaso t
			WHERE CASE
					WHEN EXISTS (SELECT 1
								 FROM tbl_Solicitud_RegistroTraspaso_Validaciones v WITH (NOLOCK)
								 WHERE v.RegistroTraspasoId = t.RegistroTraspasoId
								   AND v.EsSospechoso = 1
								   AND v.TipoValSolicitudId IN (2, 3)) THEN 1
					ELSE 0
				END <> @p_FolioMarcado;
		--------------------------------------------------------------------------------------------------------------

		IF EXISTS (SELECT 1 FROM #tmp_RegistroTraspaso)
		BEGIN

			----------------------------------------------------------------------------------------------------------
			-- 4. CATÁLOGOS DE SAFRETCA (igual que el legacy)
			--    #SucursalPromotor -> Zona y Sucursal del folio (por SucursalPromotor).
			--    #Promotor         -> nombre del AP (por CURPPromotor). También descarta folios: el legacy hace
			--                         INNER JOIN contra esta tabla.
			--    Solo se cargan si hay universo
			----------------------------------------------------------------------------------------------------------
			INSERT INTO #SucursalPromotor
			SELECT *
			FROM OPENQUERY(SAFRETCA, 'SELECT coduni_n1, nombre_uni_n1, nombre_uni_n2 FROM com_nivel1 n1 INNER JOIN com_nivel2 n2 ON n2.coduni_n2 = n1.uni_superior_n1');

			INSERT INTO #Promotor
			SELECT *
			FROM OPENQUERY(SAFRETCA, 'SELECT unico, nombres, paterno, materno FROM pro_mae_promotor') pp;

			----------------------------------------------------------------------------------------------------------
			-- 5. FOLIOS QUE SÍ SE REPORTAN, CONTEO Y ORDEN
			--    El legacy arma sus filas con INNER JOIN a estas tablas; un folio sin registro en alguna de ellas
			--    desaparece del reporte. Aquí se aplica el mismo descarte con EXISTS (solo llaves, barato) para que
			--    TotalRegistros y la paginación correspondan exactamente a lo que se va a mostrar.
			----------------------------------------------------------------------------------------------------------
			INSERT INTO #FoliosValidos (RegistroTraspasoId, FechaCreacionOrden)
			SELECT
				s.RegistroTraspasoId,
				s.FechaCreacionOrden
			FROM #tmp_RegistroTraspaso s
			WHERE
				EXISTS (SELECT 1 FROM tbl_Solicitud_RegistroTraspaso_Operaciones o
						WHERE o.RegistroTraspasoId = s.RegistroTraspasoId)
				AND EXISTS (SELECT 1 FROM tbl_Catalogo_TipoTramite tt WITH (NOLOCK)
						WHERE tt.TipoTramiteId = s.TipoTramiteId)
				AND EXISTS (SELECT 1 FROM tbl_Solicitud_RegistroTraspaso_DatosComplementarios dc WITH (NOLOCK)
						WHERE dc.RegistroTraspasoId = s.RegistroTraspasoId)
				AND EXISTS (SELECT 1 FROM #Promotor pp
						WHERE pp.unico = s.CURPPromotor)
				AND EXISTS (SELECT 1 FROM tbl_Solicitud_RegistroTraspaso_DatosContacto dc1 WITH (NOLOCK)
						WHERE dc1.RegistroTraspasoId = s.RegistroTraspasoId AND dc1.TipoTelefonoId = 2)
				AND EXISTS (SELECT 1 FROM tbl_Solicitud_RegistroTraspaso_DatosContacto dc2 WITH (NOLOCK)
						WHERE dc2.RegistroTraspasoId = s.RegistroTraspasoId AND dc2.TipoTelefonoId = 1)
				AND EXISTS (SELECT 1 FROM tbl_Catalogo_EstatusSolicitud es
						WHERE es.EstatusId = s.EstatusId);

			SELECT @TotalRegistros = COUNT(*) FROM #FoliosValidos;

			----------------------------------------------------------------------------------------------------------
			-- 6. RECORTE
			--    Orden de la HU: fecha de creación del folio, más reciente primero (desempate por Id para que la
			--    paginación sea estable). Modo 1 = solo la página pedida; modo 2 = todo el universo.
			----------------------------------------------------------------------------------------------------------
			IF @p_Modo = 1
				INSERT INTO #Pagina (RegistroTraspasoId, Orden)
				SELECT
					RegistroTraspasoId,
					ROW_NUMBER() OVER (ORDER BY FechaCreacionOrden DESC, RegistroTraspasoId DESC)
				FROM #FoliosValidos
				ORDER BY FechaCreacionOrden DESC, RegistroTraspasoId DESC
				OFFSET (@p_Pagina - 1) * @p_TamanioPagina ROWS
				FETCH NEXT @p_TamanioPagina ROWS ONLY;
			ELSE
				INSERT INTO #Pagina (RegistroTraspasoId, Orden)
				SELECT
					RegistroTraspasoId,
					ROW_NUMBER() OVER (ORDER BY FechaCreacionOrden DESC, RegistroTraspasoId DESC)
				FROM #FoliosValidos;

			----------------------------------------------------------------------------------------------------------
			-- 7. CÁLCULO DE COLUMNAS — solo para los folios de #Pagina
			--
			-- 7.1 Validaciones de esos folios (el legacy las carga para todo el universo). Solo se usan para el marcaje.
			--     TipoValSolicitudId: 1 = domicilio, 2 y 3 = documental, 4 = telefónica.
			----------------------------------------------------------------------------------------------------------
			INSERT INTO #tmp_Validaciones
			SELECT
				v.RegistroTraspasoId,
				RTRIM(LTRIM(v.Observaciones)),
				v.FechaRegistro,
				v.TipoValSolicitudId,
				v.EstatusValidacionId,
				v.FechaInicial,
				v.FechaFinal,
				v.RecuperacionId,
				v.EsSospechoso
			FROM tbl_Solicitud_RegistroTraspaso_Validaciones v WITH (NOLOCK)
			INNER JOIN #Pagina pg
				ON pg.RegistroTraspasoId = v.RegistroTraspasoId;

			----------------------------------------------------------------------------------------------------------
			-- 7.2 Fila del reporte: expresiones del legacy, salvo las marcadas NUEVO o AJUSTE.
			----------------------------------------------------------------------------------------------------------
			INSERT INTO #Reporte (
				Orden, RegistroTraspasoId, Zona, Sucursal, Folio, Fecha, NSS, CURP, TipoSolicitud, TipoAutenticacion,
				VigenciaConstancia, ClaveAP, NombreAP, CURPAP, NominaAP, Saldo, Telefono1, Telefono2,
				DiasFirmaSolicitud,
				FolioMarcado, ObservacionesMarcaje, EstatusImagenes, EstatusEnrolamiento, CausaEnrolamiento,
				DomDuplicado, TelDuplicado, CorreoDuplicado, APRiesgo, ExcepcionVideo, CausaExcepcion, Estatus,
				CorreoElectronico
			)
			SELECT
				pg.Orden,
				s.RegistroTraspasoId,

				-- Zona / Sucursal: estructura comercial de SAFRETCA. Sin sucursal = trámite de FAP ('UEAP') (0022).
				ISNULL(z.nombre_uni_n2, ''),
				ISNULL(z.nombre_uni_n1, 'UEAP'),

				s.FolioSolicitud,

				-- Fecha de creación del folio (dd/mm/yyyy; misma expresión del legacy)
				REPLACE(RTRIM(CONVERT(CHAR, (s.FechaCreacion), 120)), '-', '/'),

				s.NSS,
				s.CURPTrabajador,

				-- Tipo de solicitud: Registro por Tercero / por Beneficiario tienen prioridad sobre el catálogo (0020, 0021)
				CASE
					WHEN s.EsUnTercero = 1 THEN 'Registro por Tercero'
					WHEN s.EsBeneficiario = 1 THEN 'Registro por Beneficiario'
					ELSE tt.Descripcion
				END,

				ma.Descripcion,

				-- Vigencia de la constancia (Excel: "VigenciaFolioSar"): la respuesta más reciente de PROCESAR
				(SELECT TOP 1 VigenciaConstancia
				 FROM tbl_Procesar_RespuestaConstanciaRegTrasp WITH (NOLOCK)
				 WHERE RegistroTraspasoId = s.RegistroTraspasoId
				 ORDER BY FechaRegistro DESC),

				-- Datos del AP: clave PROCESAR, nombre (SAFRETCA), CURP y nómina = usuario que creó el trámite
				s.ClaveAgentePromotor,
				RTRIM(pp.nombres) + ' ' + RTRIM(pp.paterno) + ' ' + RTRIM(pp.materno),
				s.CURPPromotor,
				s.UsuarioCreacion,

				dc.SaldoTraspasar,
				dc1.Numero,		-- Telefono1 = TipoTelefonoId 2
				dc2.Numero,		-- Telefono2 = TipoTelefonoId 1

				-- Días desde la firma de la solicitud (con la fecha de firma capturada en la solicitud)
				DATEDIFF(DAY, s.FechaFirmaSolicitud, GETDATE()),

				-- Validación de domicilio y documental: se calculan en 7.2b (ValidacionIA.tbl_ValidacionIA)

				--------------------------------------------------------------------------------------------------
				-- MARCAJE (DEC-28, DEC-29): validaciones documentales 2 y 3 con EsSospechoso = 1
				--------------------------------------------------------------------------------------------------
				CASE
					WHEN EXISTS (SELECT 1 FROM #tmp_Validaciones
								 WHERE RegistroTraspasoId = s.RegistroTraspasoId
								   AND EsSospechoso = 1
								   AND TipoValSolicitudId IN (2, 3)) THEN 'Sí'
					ELSE 'No'
				END,
				-- Observación de la validación marcada más reciente (DEC-29)
				(SELECT TOP 1 Observaciones
				 FROM #tmp_Validaciones
				 WHERE RegistroTraspasoId = s.RegistroTraspasoId
				   AND EsSospechoso = 1
				   AND TipoValSolicitudId IN (2, 3)
				 ORDER BY FechaRegistro DESC),

				-- Imágenes al expediente: 1 = enviado ('500'), 0 = rechazado
				CASE
					WHEN o.EnvioImagenes = 1 THEN '500'
					WHEN o.EnvioImagenes = 0 THEN 'RECHAZADO'
					WHEN o.EnvioImagenes IS NULL THEN ''
				END,
				-- Enrolamiento: estatus del catálogo y diagnóstico del enrolamiento más reciente
				ee.Descripcion,
				(SELECT TOP 1 Diagnostico1
				 FROM tbl_Solicitud_Enrolamiento WITH (NOLOCK)
				 WHERE RegistroTraspasoId = s.RegistroTraspasoId
				 ORDER BY FechaCreacion DESC),

				-- Alarmas: el domicilio / teléfono / correo del folio ya se usó en otro folio
				CASE WHEN EXISTS (SELECT 1 FROM tbl_Alarma_DomicilioDuplicado
								  WHERE RegistroTraspasoId = s.RegistroTraspasoId) THEN 'SI' ELSE 'NO' END,
				CASE WHEN EXISTS (SELECT 1 FROM tbl_Alarma_TelefonoDuplicado
								  WHERE RegistroTraspasoId = s.RegistroTraspasoId) THEN 'SI' ELSE 'NO' END,
				CASE WHEN EXISTS (SELECT 1 FROM tbl_Alarma_CorreoDuplicado
								  WHERE RegistroTraspasoId = s.RegistroTraspasoId) THEN 'SI' ELSE 'NO' END,
				-- AP en riesgo con vigencia activa. Se compara con el AP que creó el trámite, no con el que consulta (DEC-04).
				CASE WHEN EXISTS (SELECT 1 FROM tbl_Investigacion_PromotorRiesgo
								  WHERE Nomina = s.UsuarioCreacion
									AND CONVERT(DATE, FechaVigencia) >= CONVERT(DATE, GETDATE())) THEN 'SI' ELSE 'NO' END,
				CASE
					WHEN s.ExcepcionVideo = 1 THEN 'Sí'
					ELSE 'No'
				END,
				CASE
					WHEN s.ExcepcionVideo = 1 THEN
						(SELECT TOP 1 m.MotivoExcepcionVideo
						 FROM tbl_Solicitud_RegistroTraspaso r WITH (NOLOCK)
						 INNER JOIN tbl_Catalogo_MotivosExcepcionVideo m WITH (NOLOCK)
							ON m.IdMotivoExcepcionVideo = r.IdMotivoExcepcionVideo
						 WHERE r.RegistroTraspasoId = s.RegistroTraspasoId)
				END,
				es.Descripcion,
				dc.CorreoElectronico
			FROM #tmp_RegistroTraspaso s
			INNER JOIN #Pagina pg
				ON pg.RegistroTraspasoId = s.RegistroTraspasoId
			INNER JOIN tbl_Solicitud_RegistroTraspaso_Operaciones o
				ON o.RegistroTraspasoId = s.RegistroTraspasoId
			INNER JOIN tbl_Catalogo_TipoTramite tt WITH (NOLOCK)
				ON tt.TipoTramiteId = s.TipoTramiteId
			LEFT JOIN tbl_Catalogo_MedioAutenticacion ma WITH (NOLOCK)
				ON ma.MedioAutenticacion = s.MedioAutenticacion
			LEFT JOIN #SucursalPromotor z
				ON z.coduni_n1 = s.SucursalPromotor
			INNER JOIN tbl_Solicitud_RegistroTraspaso_DatosComplementarios dc WITH (NOLOCK)
				ON dc.RegistroTraspasoId = s.RegistroTraspasoId
			INNER JOIN #Promotor pp
				ON pp.unico = s.CURPPromotor
			INNER JOIN tbl_Solicitud_RegistroTraspaso_DatosContacto dc1 WITH (NOLOCK)
				ON dc1.RegistroTraspasoId = s.RegistroTraspasoId
				AND dc1.TipoTelefonoId = 2
			INNER JOIN tbl_Solicitud_RegistroTraspaso_DatosContacto dc2 WITH (NOLOCK)
				ON dc2.RegistroTraspasoId = s.RegistroTraspasoId
				AND dc2.TipoTelefonoId = 1
			LEFT JOIN tbl_Solicitud_Enrolamiento se WITH (NOLOCK)
				ON se.RegistroTraspasoId = s.RegistroTraspasoId
			LEFT JOIN tbl_Catalogo_EstatusEnrolamiento ee WITH (NOLOCK)
				ON ee.EstatusEnrolamientoId = se.EstatusEnrolamientoId
			INNER JOIN tbl_Catalogo_EstatusSolicitud es
				ON es.EstatusId = s.EstatusId;

			----------------------------------------------------------------------------------------------------------
			-- 7.2b VALIDACIÓN DE DOMICILIO Y DOCUMENTAL (DEC-31 a DEC-37) — origen: ValidacionIA.tbl_ValidacionIA
			--
			--   Cada fila de tbl_ValidacionIA es un intento de validación de una pantalla del folio:
			--     16 comprobante de domicilio · 17 datos de domicilio · 4, 6, 7, 18, 19, 23, 24, 25, 28 documentos y firmas.
			--   Fecha del intento = FechaFin; si es nula, FechaCreacion.
			--   Estado del intento (IdEstadoResultadoIA): 1 PENDIENTE · 2 ACEPTADO · 3 CALIBRADOR · 4 y 5 RECHAZADO.
			--   Una pantalla puede tener varios intentos (ej. 4, 4, 4 y luego 2). Su estatus es el del ÚLTIMO intento
			--   (Ultima = 1); cada rechazo (4 o 5) cuenta en "# Rechazos", aunque después se haya aceptado.
			--
			--   DOMICILIO (pantallas 16 y 17): si el folio tiene pantalla 17, manda la 17; si no, la 16.
			--     Fecha 1ª = el primer intento de 16 o 17 · Fecha última = último intento de la pantalla que manda.
			--     Estatus = estado del último intento de la pantalla que manda.
			--     Causa (solo si está RECHAZADO) = 'Datos de domicilio' si manda la 17; 'Imagen ComDom' si manda la 16.
			--     # Rechazos = intentos con estado 4 o 5 en 16 y 17.
			--   DOCUMENTAL (todas las pantallas del folio, incluidas la 16 y la 17):
			--     Fecha 1ª / última = primer / último intento de cualquier pantalla.
			--     Estatus = según el último intento de cada pantalla, el primero que aplique:
			--               RECHAZADO > CALIBRADOR > PENDIENTE > ACEPTADO (ACEPTADO solo si todas están en 2).
			--     Causa = categoría del catálogo de causas de la última pantalla rechazada, solo una (DEC-40):
			--               17 Datos · 6,23,24,25,28 Firmas · 18,19 Fotografía/Video · 4 Imagen CURP · 16 Imagen ComDom · 7 Imagen ID.
			--     # Rechazos = intentos con estado 4 o 5 en cualquier pantalla.
			--   Sin intentos en tbl_ValidacionIA: fechas y estatus vacíos, # Rechazos = 0.
			----------------------------------------------------------------------------------------------------------
			INSERT INTO #tmp_ValidacionIA (RegistroTraspasoId, IdPantalla, IdValidacionIA, Fecha, Estado, Ultima)
			SELECT
				v.RegistroTraspasoId,
				v.IdPantalla,
				v.IdValidacionIA,
				ISNULL(v.FechaFin, v.FechaCreacion),
				v.IdEstadoResultadoIA,
				ROW_NUMBER() OVER (
					PARTITION BY v.RegistroTraspasoId, v.IdPantalla
					ORDER BY ISNULL(v.FechaFin, v.FechaCreacion) DESC, v.IdValidacionIA DESC)
			FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
			INNER JOIN #Pagina pg
				ON pg.RegistroTraspasoId = v.RegistroTraspasoId;

			-- Agregados por folio
			INSERT INTO #ValIAFolio (
				RegistroTraspasoId, PantallaRefDom, FechaPrimDom, NumRechDom,
				FechaPrimDoc, FechaUltDoc, NumRechDoc, HayRechazo, HayCalibrador, HayPendiente, HayAceptada
			)
			SELECT
				RegistroTraspasoId,
				CASE
					WHEN MAX(CASE WHEN IdPantalla = 17 THEN 1 ELSE 0 END) = 1 THEN 17
					WHEN MAX(CASE WHEN IdPantalla = 16 THEN 1 ELSE 0 END) = 1 THEN 16
				END,
				MIN(CASE WHEN IdPantalla IN (16, 17) THEN Fecha END),
				SUM(CASE WHEN IdPantalla IN (16, 17) AND Estado IN (4, 5) THEN 1 ELSE 0 END),
				MIN(Fecha),
				MAX(Fecha),
				SUM(CASE WHEN Estado IN (4, 5) THEN 1 ELSE 0 END),
				MAX(CASE WHEN Ultima = 1 AND Estado IN (4, 5) THEN 1 ELSE 0 END),
				MAX(CASE WHEN Ultima = 1 AND Estado = 3 THEN 1 ELSE 0 END),
				MAX(CASE WHEN Ultima = 1 AND Estado = 1 THEN 1 ELSE 0 END),
				MAX(CASE WHEN Ultima = 1 AND Estado = 2 THEN 1 ELSE 0 END)
			FROM #tmp_ValidacionIA
			GROUP BY RegistroTraspasoId;

			-- Domicilio: fecha y estado de la última validación de la pantalla que manda (17; si no hay, 16)
			UPDATE f
			SET
				FechaUltDom = u.Fecha,
				EstatusDom =
					CASE u.Estado
						WHEN 1 THEN 'PENDIENTE'
						WHEN 2 THEN 'ACEPTADO'
						WHEN 3 THEN 'CALIBRADOR'
						WHEN 4 THEN 'RECHAZADO'
						WHEN 5 THEN 'RECHAZADO'
					END,
				CausaDom =
					CASE
						WHEN u.Estado IN (4, 5) AND f.PantallaRefDom = 17 THEN 'Datos de domicilio'
						WHEN u.Estado IN (4, 5) THEN 'Imagen ComDom'
						ELSE ''
					END
			FROM #ValIAFolio f
			INNER JOIN #tmp_ValidacionIA u
				ON u.RegistroTraspasoId = f.RegistroTraspasoId
				AND u.IdPantalla = f.PantallaRefDom
				AND u.Ultima = 1;

			-- Documental: estatus por precedencia (RECHAZADO > CALIBRADOR > PENDIENTE > ACEPTADO)
			UPDATE #ValIAFolio
			SET EstatusDoc =
				CASE
					WHEN HayRechazo = 1 THEN 'RECHAZADO'
					WHEN HayCalibrador = 1 THEN 'CALIBRADOR'
					WHEN HayPendiente = 1 THEN 'PENDIENTE'
					WHEN HayAceptada = 1 THEN 'ACEPTADO'
				END;

			-- Documental: causa = categoría del catálogo de la última pantalla rechazada
			UPDATE f
			SET CausaDoc =
				CASE x.IdPantalla
					WHEN 17 THEN 'Datos'
					WHEN 6 THEN 'Firmas'
					WHEN 23 THEN 'Firmas'
					WHEN 24 THEN 'Firmas'
					WHEN 25 THEN 'Firmas'
					WHEN 28 THEN 'Firmas'
					WHEN 18 THEN 'Fotografía/Video'
					WHEN 19 THEN 'Fotografía/Video'
					WHEN 4 THEN 'Imagen CURP'
					WHEN 16 THEN 'Imagen ComDom'
					WHEN 7 THEN 'Imagen ID'
				END
			FROM #ValIAFolio f
			CROSS APPLY (
				SELECT TOP 1 u.IdPantalla
				FROM #tmp_ValidacionIA u
				WHERE u.RegistroTraspasoId = f.RegistroTraspasoId
					AND u.Ultima = 1
					AND u.Estado IN (4, 5)
				ORDER BY u.Fecha DESC, u.IdValidacionIA DESC
			) x
			WHERE f.EstatusDoc = 'RECHAZADO';

			UPDATE r
			SET
				FechaPrimerValDom = CONVERT(CHAR(10), f.FechaPrimDom, 103),
				FechaValDom = CONVERT(CHAR(10), f.FechaUltDom, 103),
				EstatusValDom = f.EstatusDom,
				CausaRechazoDom = ISNULL(f.CausaDom, ''),
				NumRechazoDom = ISNULL(f.NumRechDom, 0),
				FechaPrimerValDoc = CONVERT(CHAR(10), f.FechaPrimDoc, 103),
				FechaValDoc = CONVERT(CHAR(10), f.FechaUltDoc, 103),
				EstatusValDoc = f.EstatusDoc,
				CausaValDoc = ISNULL(f.CausaDoc, ''),
				NumRechazoDoc = ISNULL(f.NumRechDoc, 0)
			FROM #Reporte r
			LEFT JOIN #ValIAFolio f
				ON f.RegistroTraspasoId = r.RegistroTraspasoId;

			----------------------------------------------------------------------------------------------------------
			-- 7.2c FOLIO DUPLICIDAD (solo modo Excel; DEC-38) — origen: dbo.tbl_Solicitud_RegistroTraspaso_Domicilio
			--
			--   Qué muestra: el folio (o folios) de OTROS trámites que tienen el mismo domicilio que el folio marcado con
			--   DomDuplicado = 'SI'. Solo se calcula para esos folios; el resto queda vacío.
			--   Domicilio comparado: el particular (TipoDomicilioId = 1).
			--   "Mismo domicilio": igual CodigoPostal, Colonia, Calle, NumeroExterior y NumeroInterior. Los textos se
			--   comparan sin distinguir mayúsculas ni acentos, sin espacios al inicio/fin ni repetidos y con NULL = vacío.
			--   Un domicilio sin calle no se compara (evita falsos duplicados). Del otro folio no se filtra estatus ni
			--   antigüedad. Si hay varios, se muestran todos separados por coma, ordenados por RegistroTraspasoId.
			--   Rendimiento: el código postal se busca por igualdad usando el índice del script 07 (una sola vez por
			--   código postal distinto); la normalización de textos solo se hace sobre esos candidatos.
			----------------------------------------------------------------------------------------------------------
			IF @p_Modo = 2 AND EXISTS (SELECT 1 FROM #Reporte WHERE DomDuplicado = 'SI')
			BEGIN
				-- Domicilio de los folios marcados
				INSERT INTO #DomDup (RegistroTraspasoId, EsBase, CodigoPostal, Colonia, Calle, NumeroExterior, NumeroInterior)
				SELECT d.RegistroTraspasoId, 1, d.CodigoPostal, d.Colonia, d.Calle, d.NumeroExterior, d.NumeroInterior
				FROM #Reporte r
				INNER JOIN dbo.tbl_Solicitud_RegistroTraspaso_Domicilio d WITH (NOLOCK)
					ON d.RegistroTraspasoId = r.RegistroTraspasoId
					AND d.TipoDomicilioId = 1
				WHERE r.DomDuplicado = 'SI'
					AND ISNULL(LTRIM(RTRIM(d.CodigoPostal)), '') <> '';

				-- Candidatos: domicilios particulares de esos mismos códigos postales (incluye al propio folio; se descarta al comparar)
				INSERT INTO #DomDup (RegistroTraspasoId, EsBase, CodigoPostal, Colonia, Calle, NumeroExterior, NumeroInterior)
				SELECT d.RegistroTraspasoId, 0, d.CodigoPostal, d.Colonia, d.Calle, d.NumeroExterior, d.NumeroInterior
				FROM (SELECT DISTINCT CodigoPostal FROM #DomDup WHERE EsBase = 1) cp
				INNER JOIN dbo.tbl_Solicitud_RegistroTraspaso_Domicilio d WITH (NOLOCK)
					ON d.TipoDomicilioId = 1
					AND d.CodigoPostal = cp.CodigoPostal;

				-- Normalización de textos: sin espacios al inicio/fin ni repetidos; NULL = vacío
				UPDATE #DomDup
				SET
					Colonia = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(ISNULL(Colonia, ''), ' ', '<>'), '><', ''), '<>', ' '))),
					Calle = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(ISNULL(Calle, ''), ' ', '<>'), '><', ''), '<>', ' '))),
					NumeroExterior = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(ISNULL(NumeroExterior, ''), ' ', '<>'), '><', ''), '<>', ' '))),
					NumeroInterior = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(ISNULL(NumeroInterior, ''), ' ', '<>'), '><', ''), '<>', ' ')));

				-- Folios con el mismo domicilio, concatenados (tope de 1000 caracteres)
				UPDATE r
				SET FolioDuplicidad = LEFT(STUFF((
						SELECT ', ' + s.FolioSolicitud
						FROM #DomDup b
						INNER JOIN #DomDup c
							ON c.EsBase = 0
							AND c.CodigoPostal = b.CodigoPostal
							AND c.RegistroTraspasoId <> b.RegistroTraspasoId
							AND c.Colonia = b.Colonia
							AND c.Calle = b.Calle
							AND c.NumeroExterior = b.NumeroExterior
							AND c.NumeroInterior = b.NumeroInterior
						INNER JOIN dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
							ON s.RegistroTraspasoId = c.RegistroTraspasoId
						WHERE b.EsBase = 1
							AND b.RegistroTraspasoId = r.RegistroTraspasoId
							AND b.Calle <> ''
						ORDER BY c.RegistroTraspasoId
						FOR XML PATH(''), TYPE
					).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 1000)
				FROM #Reporte r
				WHERE r.DomDuplicado = 'SI';
			END

			----------------------------------------------------------------------------------------------------------
			-- 7.3 Fecha de firma y certificación (mismo UPDATE del legacy). Fn_ObtieneDatoConsumoProceSAR(folio, servicio, dato):
			--     dato 1 = fecha, 2 = estatus, 3 = causa. Certificado: servicio 11 (Registro) o 9 (Traspaso).
			--     Respuesta ('04'): 12 (Registro tipo 1), 13 (Registro tipo > 1), 10 (Traspaso).
			----------------------------------------------------------------------------------------------------------
			UPDATE r
			SET
				FechaFirmaSolTrasp = CONVERT(CHAR, (
					SELECT TOP 1 Fecha
					FROM [dbo].[tbl_Bitacora_GeolocalizacionFirmas] WITH (NOLOCK)
					WHERE RegistroTraspasoId = r.RegistroTraspasoId
						AND ClaveDocumento = '01'
					ORDER BY GeolocalizacionFirmasId DESC
				), 103),
				FechaCertificado =
					CASE
						WHEN s.TipoTramiteId = 1
							THEN dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 11, 1)
						ELSE dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 9, 1)
					END,
				Fecha04 =
					CASE
						WHEN s.TipoTramiteId = 1 AND s.TipoTrabajadorId = 1
							THEN dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 12, 1)
						WHEN s.TipoTramiteId = 1 AND s.TipoTrabajadorId > 1
							THEN dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 13, 1)
						ELSE dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 10, 1)
					END,
				Estatus04 =
					CASE
						WHEN s.TipoTramiteId = 1 AND s.TipoTrabajadorId = 1
							THEN dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 12, 2)
						WHEN s.TipoTramiteId = 1 AND s.TipoTrabajadorId > 1
							THEN dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 13, 2)
						ELSE dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 10, 2)
					END,
				Causa04 =
					CASE
						WHEN s.TipoTramiteId = 1 AND s.TipoTrabajadorId = 1
							THEN dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 12, 3)
						WHEN s.TipoTramiteId = 1 AND s.TipoTrabajadorId > 1
							THEN dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 13, 3)
						ELSE dbo.Fn_ObtieneDatoConsumoProceSAR(s.RegistroTraspasoId, 10, 3)
					END
			FROM #Reporte r
			INNER JOIN tbl_Solicitud_RegistroTraspaso s
				ON s.RegistroTraspasoId = r.RegistroTraspasoId;

			----------------------------------------------------------------------------------------------------------
			-- 7.4 Columnas nuevas calculadas sobre lo anterior
			----------------------------------------------------------------------------------------------------------

			-- Estatus de envío a certificación (DEC-06): Enviado si hay fecha de envío; si no, Pendiente
			UPDATE #Reporte
			SET EstatusEnvioCertificacion =
				CASE
					WHEN LTRIM(RTRIM(ISNULL(FechaCertificado, ''))) = '' THEN 'Pendiente'
					ELSE 'Enviado'
				END;

			-- Documento calibrado (DEC-17, DEC-24): documentos de la validación IA con IdEstadoResultadoIA = 3, separados por coma.
			-- Ej.: "INE, Comprobante Domicilio". Se lee de #tmp_ValidacionIA (ya cargada en 7.2b con los mismos folios).
			UPDATE r
			SET DocumentoCalibrado = STUFF((
					SELECT ', ' + p.DescripcionPantalla
					FROM #tmp_ValidacionIA v
					INNER JOIN Cap.tbl_Pantallas p WITH (NOLOCK)
						ON p.IdPantalla = v.IdPantalla
					WHERE v.RegistroTraspasoId = r.RegistroTraspasoId
						AND v.Estado = 3
					GROUP BY p.IdPantalla, p.DescripcionPantalla
					ORDER BY p.IdPantalla
					FOR XML PATH(''), TYPE
				).value('.', 'VARCHAR(MAX)'), 1, 2, '')
			FROM #Reporte r;

		END

	END TRY
	BEGIN CATCH
		SET @Mensaje = '[Calibrador].[Sps_ReporteDetallado] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR, ERROR_LINE());
		SET @Ejecucion = 0;
		SET @TotalRegistros = 0;
		TRUNCATE TABLE #Reporte;
	END CATCH

	------------------------------------------------------------------------------------------------------------------
	-- 8. SALIDA
	--    Result set 1: estatus de ejecución. Result set 2: total de folios del universo. Result set 3: filas.
	--    Los ISNULL de columnas existentes son los mismos que aplica el legacy en su SELECT final.
	------------------------------------------------------------------------------------------------------------------
	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @TotalRegistros AS TotalRegistros;

	IF @p_Modo = 1
	BEGIN
		-- GRID: 24 columnas en el orden de la HU + RegistroTraspasoId (interno, no se muestra)
		SELECT
			Zona									AS Zona,						-- 1
			Sucursal								AS Sucursal,					-- 2
			Folio									AS Folio,						-- 3
			Fecha									AS FechaCreacionFolio,			-- 4
			TipoSolicitud							AS TipoSolicitud,				-- 5
			NominaAP								AS NominaAP,					-- 6
			NombreAP								AS NombreAP,					-- 7
			ISNULL(FechaValDom, '')					AS FechaUltimaValDom,			-- 8
			ISNULL(EstatusValDom, '')				AS EstatusValDom,				-- 9
			CausaRechazoDom							AS CausaRechazoDom,				-- 10
			NumRechazoDom							AS NumRechazoDom,				-- 11
			ISNULL(FechaValDoc, '')					AS FechaUltimaValDoc,			-- 12
			ISNULL(EstatusValDoc, '')				AS EstatusValDoc,				-- 13
			CausaValDoc								AS CausaRechazoDoc,				-- 14
			NumRechazoDoc							AS NumRechazoDoc,				-- 15
			EstatusEnvioCertificacion				AS EstatusEnvioCertificacion,	-- 16
			Estatus04								AS EstatusCertificacion,		-- 17
			Causa04									AS CausaCertificacion,			-- 18
			FolioMarcado							AS FolioMarcado,				-- 19
			ObservacionesMarcaje					AS ObservacionesMarcaje,		-- 20
			APRiesgo								AS APRiesgo,					-- 21
			Estatus									AS EstatusFolio,				-- 22
			ExcepcionVideo							AS ExcepcionVideo,				-- 23
			ISNULL(DocumentoCalibrado, '')			AS DocumentoCalibrado,			-- 24
			RegistroTraspasoId						AS RegistroTraspasoId
		FROM #Reporte
		ORDER BY Orden;
	END
	ELSE
	BEGIN
		-- EXCEL: 48 columnas en el orden de la HU
		SELECT
			Zona									AS Zona,						-- 1
			Sucursal								AS Sucursal,					-- 2
			Folio									AS Folio,						-- 3
			Fecha									AS FechaCreacionFolio,			-- 4
			NSS										AS NSS,							-- 5
			CURP									AS CURP,						-- 6
			TipoSolicitud							AS TipoSolicitud,				-- 7
			ISNULL(TipoAutenticacion, '')			AS TipoAutenticacion,			-- 8
			VigenciaConstancia						AS VigenciaFolioSar,			-- 9
			ClaveAP									AS ClaveAP,						-- 10
			NombreAP								AS NombreAP,					-- 11
			CURPAP									AS CURPAP,						-- 12
			NominaAP								AS NominaAP,					-- 13
			ISNULL(Saldo, 0)						AS Saldo,						-- 14
			Telefono1								AS Telefono1,					-- 15
			Telefono2								AS Telefono2,					-- 16
			ISNULL(FechaFirmaSolTrasp, '')			AS FechaFirmaSolTrasp,			-- 17
			ISNULL(DiasFirmaSolicitud, 0)			AS DiasFirmaSolicitud,			-- 18
			ISNULL(FechaPrimerValDom, '')			AS FechaPrimerValDom,			-- 19
			ISNULL(FechaValDom, '')					AS FechaUltimaValDom,			-- 20
			ISNULL(EstatusValDom, '')				AS EstatusValDom,				-- 21
			CausaRechazoDom							AS CausaRechazoDom,				-- 22
			NumRechazoDom							AS NumRechazoDom,				-- 23
			ISNULL(FechaPrimerValDoc, '')			AS FechaPrimerValDoc,			-- 24
			ISNULL(FechaValDoc, '')					AS FechaUltimaValDoc,			-- 25
			ISNULL(EstatusValDoc, '')				AS EstatusValDoc,				-- 26
			CausaValDoc								AS CausaValDoc,					-- 27
			NumRechazoDoc							AS NumRechazoDoc,				-- 28
			FechaCertificado						AS FechaEnvioCertificacion,		-- 29
			EstatusEnvioCertificacion				AS EstatusEnvioCertificacion,	-- 30
			ISNULL(Fecha04, '')						AS FechaRespuestaCertificacion,	-- 31
			Estatus04								AS EstatusCertificacion,		-- 32
			Causa04									AS CausaCertificacion,			-- 33
			FolioMarcado							AS FolioMarcado,				-- 34
			ObservacionesMarcaje					AS ObservacionesMarcaje,		-- 35
			EstatusImagenes							AS EstatusImagenes,				-- 36
			EstatusEnrolamiento						AS EstatusEnrolamiento,			-- 37
			CausaEnrolamiento						AS CausaEnrolamiento,			-- 38
			DomDuplicado							AS DomDuplicado,				-- 39
			ISNULL(FolioDuplicidad, '')			AS FolioDuplicidad,				-- 40
			TelDuplicado							AS TelDuplicado,				-- 41
			CorreoDuplicado							AS CorreoDuplicado,				-- 42
			APRiesgo								AS APRiesgo,					-- 43
			ExcepcionVideo							AS ExcepcionVideo,				-- 44
			CausaExcepcion							AS CausaExcepcion,				-- 45
			Estatus									AS EstatusFolio,				-- 46
			ISNULL(DocumentoCalibrado, '')			AS DocumentoCalibrado,			-- 47
			CorreoElectronico						AS CorreoElectronico			-- 48
		FROM #Reporte
		ORDER BY Orden;
	END

END
GO
