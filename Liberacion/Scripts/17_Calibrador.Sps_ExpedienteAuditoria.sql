USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_ExpedienteAuditoria]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_ExpedienteAuditoria] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_ExpedienteAuditoria]
(
	@p_Nomina			INT		= NULL,
	@p_IdMuestraFolio	INT		= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Pantalla Revisión documental: todo lo que se pinta al abrir un folio. Contrato: SPEC §10.B.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 encabezado. RS3 documentos con su evaluación vigente.
					  RS4 archivos del visor por documento. RS5 hallazgos del folio. RS6 tipos de hallazgo.
					  RS7 observaciones de marcaje.
	Reglas			: folio y evaluaciones de Calibrador.tbl_MuestraFolio, tbl_EvaluacionDocumento y tbl_MarcajeFolio;
					  documentos, resultado IA y apoyos de Calibrador.Fn_DocumentosFolio (SPEC §4.3).

	Ejemplos
		EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = 123456, @p_IdMuestraFolio = 103;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea B.1).
	0002	Mauro Mendez			2026-12-14		RS4: los documentos que usan el mismo archivo devuelven el mismo IdDocumentoArchivo, para que la
												pantalla lo baje una sola vez (tarea B.3.3).
	0003	Mauro Mendez			2026-12-14		Ejemplo: los folios pares salen sin Enrolamiento (documento que la IA no analizó).
	0004	Mauro Mendez			2026-12-14		PuedeFinalizar con su regla; la marca de geolocalización se suma a Marcado y a RS5. Ejemplo: del 60
												al 65, todo evaluado. Mismas columnas (tarea C.1).
	0005	Mauro Mendez			2026-12-18		Datos reales (tarea B.4.2). Mismas columnas. Los apoyos del visor se listan aunque la IA no los
												haya analizado.
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@VerTodosLosFolios		BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@RegistroTraspasoId		INT,
		@FolioSolicitud			VARCHAR(11),
		@NominaAP				INT,
		@CveSucursal			VARCHAR(10),
		@CveZona				VARCHAR(10),
		@IdEstatusAuditoria		TINYINT,
		@IdOrigenTramite		TINYINT,
		@NominaAsignado			INT,
		@DatosFolio				VARCHAR(300),
		@Marcado				VARCHAR(500),
		@RespuestaRiesgoGeo		BIT,				-- NULL = sin responder
		@IdObservacionGeo		TINYINT,
		@IdEvidenciaGeo			TINYINT;

	DECLARE @Documentos TABLE (
		IdDocumentoExpediente	TINYINT PRIMARY KEY,
		EnLista					BIT,				-- 0 = solo apoyo del visor
		NombreCorto				VARCHAR(30),
		Documento				VARCHAR(60),
		PlantillaVisor			VARCHAR(20),
		DocumentosApoyo			VARCHAR(10),
		Orden					TINYINT,
		ClaveDocumento			VARCHAR(30),
		Consecutivo				TINYINT,
		ResultadoIA				VARCHAR(10),
		DiagnosticoIA			VARCHAR(1000),
		ResultadoRevision		BIT,				-- NULL = sin evaluar
		IdTipoHallazgo			SMALLINT,
		ComentarioHallazgo		VARCHAR(500),
		MarcaRiesgo				BIT,
		IdObservacionMarcaje	TINYINT
	);

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeAuditar = PuedeAuditar
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeAuditar = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite auditar folios.';

		IF @Ejecucion = 1
			SELECT
				@RegistroTraspasoId	= RegistroTraspasoId,
				@FolioSolicitud		= FolioSolicitud,
				@NominaAP			= NominaAP,
				@IdOrigenTramite	= IdOrigenTramite,
				@CveSucursal		= CveSucursal,
				@CveZona			= CveZona,
				@IdEstatusAuditoria	= IdEstatusAuditoria,
				@NominaAsignado		= NominaAsignado,
				@RespuestaRiesgoGeo	= RespuestaRiesgoGeo
			FROM [Calibrador].[tbl_MuestraFolio] WITH (NOLOCK)
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

		IF @Ejecucion = 1 AND (@RegistroTraspasoId IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		IF @Ejecucion = 1
		BEGIN
			-- Sin zona o sin sucursal se omite el dato (DEC-A18)
			SET @DatosFolio = CASE @IdOrigenTramite WHEN 2 THEN 'Origen: UEAP' ELSE 'Origen: APK' END
				+ ' · AP: ' + ISNULL((
					SELECT TOP 1 ISNULL(RTRIM(x.Nombre), '') + ISNULL(' ' + NULLIF(RTRIM(x.ApellidoPaterno), ''), '') + ISNULL(' ' + NULLIF(RTRIM(x.ApellidoMaterno), ''), '')
					FROM dbo.tbl_Usuarios x WITH (NOLOCK)
					WHERE x.Nomina = @NominaAP
					ORDER BY x.UsuarioId DESC
				), 'Nómina ' + CONVERT(VARCHAR(10), @NominaAP))
				+ ISNULL(' · Zona: ' + (
					SELECT TOP 1 CASE RTRIM(z.Descripcion) WHEN 'NORTE' THEN 'Norte' WHEN 'SUR' THEN 'Sur' END
					FROM dbo.tbl_Catalogo_Zonas z WITH (NOLOCK)
					WHERE RTRIM(z.CveZona) = @CveZona AND RTRIM(z.Descripcion) IN ('NORTE', 'SUR')
				), '')
				+ ISNULL(' · Sucursal: ' + (
					SELECT TOP 1 NULLIF(RTRIM(s.Descripcion), '')
					FROM dbo.tbl_Catalogo_Sucursales s WITH (NOLOCK)
					WHERE RTRIM(s.CveSucursal) = @CveSucursal
				), '');

			--------------------------------------------------------------------------------------------------------------
			-- 2. DOCUMENTOS DEL FOLIO, RESULTADO IA Y APOYOS
			--------------------------------------------------------------------------------------------------------------
			INSERT INTO @Documentos (IdDocumentoExpediente, EnLista, NombreCorto, Documento, PlantillaVisor, DocumentosApoyo, Orden, ClaveDocumento, Consecutivo, ResultadoIA, DiagnosticoIA, MarcaRiesgo)
			SELECT IdDocumentoExpediente, EnLista, NombreCorto, Documento, PlantillaVisor, DocumentosApoyo, Orden, ClaveDocumento, Consecutivo, ResultadoIA, DiagnosticoIA, 0
			FROM [Calibrador].[Fn_DocumentosFolio](@RegistroTraspasoId);

			--------------------------------------------------------------------------------------------------------------
			-- 3. EVALUACIONES Y MARCAS VIGENTES
			--------------------------------------------------------------------------------------------------------------
			UPDATE d
			SET ResultadoRevision		= e.ResultadoRevision,
				IdTipoHallazgo			= e.IdTipoHallazgo,
				ComentarioHallazgo		= e.ComentarioHallazgo,
				MarcaRiesgo				= e.MarcaRiesgo,
				IdObservacionMarcaje	= m.IdObservacionMarcaje
			FROM @Documentos d
			INNER JOIN [Calibrador].[tbl_EvaluacionDocumento] e WITH (NOLOCK)
				ON e.IdMuestraFolio = @p_IdMuestraFolio
				AND e.IdDocumentoExpediente = d.IdDocumentoExpediente
				AND e.Vigente = 1
			LEFT JOIN [Calibrador].[tbl_MarcajeFolio] m WITH (NOLOCK)
				ON m.IdEvaluacionDocumento = e.IdEvaluacionDocumento
				AND m.Vigente = 1
			WHERE d.EnLista = 1;

			SELECT @IdObservacionGeo = IdObservacionMarcaje, @IdEvidenciaGeo = IdDocumentoEvidencia
			FROM [Calibrador].[tbl_MarcajeFolio] WITH (NOLOCK)
			WHERE IdMuestraFolio = @p_IdMuestraFolio
				AND IdEvaluacionDocumento IS NULL
				AND Vigente = 1;

			-- Una sola etiqueta con las observaciones sin repetir, en el orden en que aparecen; la de geolocalización al final
			SET @Marcado = 'Marcado: ' + STUFF((
				SELECT ' - ' + o.ObservacionMarcaje
				FROM (
					SELECT IdObservacionMarcaje, MIN(Orden) AS Primero
					FROM (
						SELECT IdObservacionMarcaje, Orden FROM @Documentos WHERE MarcaRiesgo = 1
						UNION ALL
						SELECT @IdObservacionGeo, 255 WHERE @IdObservacionGeo IS NOT NULL
					) x
					GROUP BY IdObservacionMarcaje
				) m
				INNER JOIN [Calibrador].[tbl_CatObservacionMarcaje] o WITH (NOLOCK)
					ON o.IdObservacionMarcaje = m.IdObservacionMarcaje
				ORDER BY m.Primero
				FOR XML PATH('')
			), 1, 3, '');
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_ExpedienteAuditoria] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	------------------------------------------------------------------------------------------------------------------
	-- 4. SALIDA. Con error, los demás result sets van vacíos.
	------------------------------------------------------------------------------------------------------------------
	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	-- RS2 Encabezado
	SELECT
		@p_IdMuestraFolio																		AS IdMuestraFolio,
		@FolioSolicitud																			AS FolioSolicitud,
		e.IdEstatusAuditoria																	AS IdEstatusAuditoria,
		e.EstatusAuditoria																		AS Estatus,
		@DatosFolio																				AS DatosFolio,
		@Marcado																				AS Marcado,
		(SELECT COUNT(*) FROM @Documentos WHERE ResultadoRevision IS NOT NULL)					AS DocumentosEvaluados,
		(SELECT COUNT(*) FROM @Documentos WHERE EnLista = 1)										AS DocumentosTotal,
		CONVERT(BIT, CASE WHEN e.IdEstatusAuditoria = 3 THEN 0 ELSE 1 END)						AS PuedeEvaluar,
		CONVERT(BIT, CASE
			WHEN e.IdEstatusAuditoria <> 3
				AND @RespuestaRiesgoGeo IS NOT NULL
				AND NOT EXISTS (SELECT 1 FROM @Documentos WHERE EnLista = 1 AND ResultadoRevision IS NULL)
			THEN 1 ELSE 0 END)																	AS PuedeFinalizar
	FROM [Calibrador].[tbl_CatEstatusAuditoria] e WITH (NOLOCK)
	WHERE @Ejecucion = 1
		AND e.IdEstatusAuditoria = @IdEstatusAuditoria;

	-- RS3 Documentos
	SELECT
		IdDocumentoExpediente,
		NombreCorto,
		Documento,
		PlantillaVisor,
		CONVERT(TINYINT, CASE WHEN ResultadoRevision IS NULL THEN 1 WHEN ResultadoRevision = 0 THEN 2 ELSE 3 END)		AS IdEstatusDocumento,
		CASE WHEN ResultadoRevision IS NULL THEN 'Pendiente' WHEN ResultadoRevision = 0 THEN 'Registrado' ELSE 'Evaluado' END	AS EstatusDocumento,
		ResultadoIA,
		DiagnosticoIA,
		ResultadoRevision,
		IdTipoHallazgo,
		ComentarioHallazgo,
		MarcaRiesgo,
		IdObservacionMarcaje
	FROM @Documentos
	WHERE @Ejecucion = 1
		AND EnLista = 1
	ORDER BY Orden;

	-- RS4 Archivos del visor: los apoyos y, al final, el documento
	SELECT
		d.IdDocumentoExpediente																	AS IdDocumentoExpediente,
		CONVERT(INT, ROW_NUMBER() OVER (PARTITION BY d.IdDocumentoExpediente
			ORDER BY CASE WHEN a.IdDocumentoExpediente = d.IdDocumentoExpediente THEN 1 ELSE 0 END, a.Orden))	AS Orden,
		a.IdDocumentoArchivo																	AS IdDocumentoArchivo,
		a.Documento																				AS Etiqueta,
		CONVERT(BIT, CASE WHEN a.IdDocumentoExpediente = d.IdDocumentoExpediente THEN 1 ELSE 0 END)	AS EsPrincipal
	FROM @Documentos d
	INNER JOIN (
		-- Mismo archivo = misma clave y consecutivo (CURP y CURP Datos, INE Anverso y sus datos, domicilio y sus datos)
		SELECT
			IdDocumentoExpediente,
			Documento,
			Orden,
			MIN(IdDocumentoExpediente) OVER (PARTITION BY ClaveDocumento, Consecutivo) AS IdDocumentoArchivo
		FROM @Documentos
	) a
		ON a.IdDocumentoExpediente = d.IdDocumentoExpediente
		OR ',' + d.DocumentosApoyo + ',' LIKE '%,' + CONVERT(VARCHAR(3), a.IdDocumentoExpediente) + ',%'
	WHERE @Ejecucion = 1
		AND d.EnLista = 1
	ORDER BY d.Orden, 2;

	-- RS5 Hallazgos de este folio y, al final, la marca de geolocalización con su documento de evidencia
	SELECT
		d.Documento								AS Documento,
		h.TipoHallazgo							AS TipoHallazgo,
		d.ComentarioHallazgo					AS ComentarioHallazgo,
		'Riesgo: ' + o.ObservacionMarcaje		AS Riesgo
	FROM (
		SELECT Orden, Documento, IdTipoHallazgo, ComentarioHallazgo, IdObservacionMarcaje
		FROM @Documentos
		WHERE ResultadoRevision = 0
		UNION ALL
		SELECT 255, Documento, NULL, NULL, @IdObservacionGeo
		FROM @Documentos
		WHERE IdDocumentoExpediente = @IdEvidenciaGeo
	) d
	LEFT JOIN [Calibrador].[tbl_CatTipoHallazgo] h WITH (NOLOCK)
		ON h.IdTipoHallazgo = d.IdTipoHallazgo
	LEFT JOIN [Calibrador].[tbl_CatObservacionMarcaje] o WITH (NOLOCK)
		ON o.IdObservacionMarcaje = d.IdObservacionMarcaje
	WHERE @Ejecucion = 1
	ORDER BY d.Orden;

	-- RS6 Tipos de hallazgo
	SELECT IdTipoHallazgo, TipoHallazgo
	FROM [Calibrador].[tbl_CatTipoHallazgo] WITH (NOLOCK)
	WHERE @Ejecucion = 1
		AND Activo = 1
	ORDER BY Orden;

	-- RS7 Observaciones de marcaje
	SELECT IdObservacionMarcaje, ObservacionMarcaje
	FROM [Calibrador].[tbl_CatObservacionMarcaje] WITH (NOLOCK)
	WHERE @Ejecucion = 1
		AND Activo = 1
	ORDER BY Orden;
END
GO
