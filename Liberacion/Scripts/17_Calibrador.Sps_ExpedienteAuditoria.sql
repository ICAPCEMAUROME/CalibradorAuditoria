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
	Esqueleto (B.1)	: permiso y catálogos reales; el folio y sus evaluaciones son de ejemplo y cuadran con la bandeja de
					  Sps_MuestreoDiario (folios 1 a 80):
					  1-50 Pendiente, nada evaluado; 51-59 En revisión, falta el último documento; 60-65 En
					  revisión con todo evaluado; 66-80 Finalizado.
					  Respuesta de riesgo en geolocalización: la de Sps_GeolocalizacionFolio.
					  Pares: la IA rechazó CURP Datos e INE Anverso y no analizó el Enrolamiento, que por eso no se
					  lista (P-28). Múltiplos de 4: UEAP.
					  Hallazgos: en todos los En revisión y en los Finalizado pares.
					  En la B.4: Calibrador.tbl_MuestraFolio, tbl_EvaluacionDocumento, tbl_MarcajeFolio y el resultado
					  IA de cada documento (SPEC §4.3).

	Ejemplos
		EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = 123456, @p_IdMuestraFolio = 52;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea B.1).
	0002	Mauro Mendez			2026-12-14		RS4: los documentos que usan el mismo archivo devuelven el mismo IdDocumentoArchivo, para que la
												pantalla lo baje una sola vez (tarea B.3.3).
	0003	Mauro Mendez			2026-12-14		Ejemplo: los folios pares salen sin Enrolamiento (documento que la IA no analizó).
	0004	Mauro Mendez			2026-12-14		PuedeFinalizar con su regla; la marca de geolocalización se suma a Marcado y a RS5. Ejemplo: del 60
												al 65, todo evaluado. Mismas columnas (tarea C.1).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@VerTodosLosFolios		BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@IdEstatusAuditoria		TINYINT,
		@IdOrigenTramite		TINYINT,
		@NominaAsignado			INT,
		@DatosFolio				VARCHAR(300),
		@Marcado				VARCHAR(500),
		@UltimoDocumento		TINYINT,
		@RespuestaRiesgoGeo		BIT,				-- NULL = sin responder
		@IdObservacionGeo		TINYINT,
		@IdEvidenciaGeo			TINYINT;

	DECLARE @Documentos TABLE (
		IdDocumentoExpediente	TINYINT PRIMARY KEY,
		NombreCorto				VARCHAR(30),
		Documento				VARCHAR(60),
		PlantillaVisor			VARCHAR(20),
		DocumentosApoyo			VARCHAR(10),
		Orden					TINYINT,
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
		-- 1. PERMISO Y FOLIO (ejemplo: misma regla que la bandeja; B.4: Calibrador.tbl_MuestraFolio)
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeAuditar = PuedeAuditar
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeAuditar = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite auditar folios.';

		IF @Ejecucion = 1 AND @p_IdMuestraFolio BETWEEN 1 AND 80
			SELECT
				@IdEstatusAuditoria	= CASE WHEN @p_IdMuestraFolio <= 50 THEN 1 WHEN @p_IdMuestraFolio <= 65 THEN 2 ELSE 3 END,
				@IdOrigenTramite	= CASE WHEN @p_IdMuestraFolio % 4 = 0 THEN 2 ELSE 1 END,
				@NominaAsignado		= CASE WHEN @p_IdMuestraFolio <= 30 THEN NULL
										WHEN @p_IdMuestraFolio % 4 = 0 THEN @p_Nomina
										ELSE 999990 + @p_IdMuestraFolio % 4 END;

		IF @Ejecucion = 1 AND (@IdEstatusAuditoria IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		IF @Ejecucion = 1
		BEGIN
			-- Sin zona o sin sucursal se omite el dato (DEC-A18); el ejemplo UEAP no tiene ninguno
			SET @DatosFolio = CASE @IdOrigenTramite WHEN 2 THEN 'Origen: UEAP' ELSE 'Origen: APK' END
				+ ' · AP: Asesor Ejemplo ' + CONVERT(VARCHAR(10), 990100 + @p_IdMuestraFolio % 7)
				+ CASE @IdOrigenTramite WHEN 2 THEN '' ELSE ' · Zona: Norte · Sucursal: Monterrey 7' END;

			--------------------------------------------------------------------------------------------------------------
			-- 2. DOCUMENTOS DEL FOLIO Y RESULTADO IA (B.4: los de sus pantallas en ValidacionIA.tbl_ValidacionIA)
			--------------------------------------------------------------------------------------------------------------
			INSERT INTO @Documentos (IdDocumentoExpediente, NombreCorto, Documento, PlantillaVisor, DocumentosApoyo, Orden, ResultadoIA, DiagnosticoIA, MarcaRiesgo)
			SELECT
				c.IdDocumentoExpediente,
				c.NombreCorto,
				c.Documento,
				c.PlantillaVisor,
				c.DocumentosApoyo,
				c.Orden,
				CASE WHEN r.Diagnostico IS NULL THEN 'Aceptado' ELSE 'Rechazado' END,
				ISNULL(r.Diagnostico, 'Sin observaciones'),
				0
			FROM [Calibrador].[tbl_CatDocumentoExpediente] c WITH (NOLOCK)
			LEFT JOIN (VALUES
				(2, 'Los datos contienen inconsistencias. Detalle: Nombre (JUANA vs JUANA MARIA)'),
				(4, 'La imagen no es legible o presenta mala iluminación')
			) AS r (IdDocumentoExpediente, Diagnostico)
				ON r.IdDocumentoExpediente = c.IdDocumentoExpediente
				AND @p_IdMuestraFolio % 2 = 0
			WHERE NOT (@p_IdMuestraFolio % 2 = 0 AND c.IdDocumentoExpediente = 14);

			--------------------------------------------------------------------------------------------------------------
			-- 3. EVALUACIONES VIGENTES (B.4: Calibrador.tbl_EvaluacionDocumento y tbl_MarcajeFolio)
			--------------------------------------------------------------------------------------------------------------
			SELECT @UltimoDocumento = MAX(IdDocumentoExpediente) FROM @Documentos;

			IF @IdEstatusAuditoria IN (2, 3)
				UPDATE @Documentos
				SET ResultadoRevision = 1
				WHERE @p_IdMuestraFolio >= 60 OR IdDocumentoExpediente < @UltimoDocumento;

			-- Los casos de la sesión: solo hallazgo, solo marca, todo, y una marca distinta
			IF @IdEstatusAuditoria = 2 OR (@IdEstatusAuditoria = 3 AND @p_IdMuestraFolio % 2 = 0)
				UPDATE d
				SET ResultadoRevision		= 0,
					IdTipoHallazgo			= h.IdTipoHallazgo,
					ComentarioHallazgo		= h.Comentario,
					MarcaRiesgo				= CASE WHEN h.IdObservacionMarcaje IS NULL THEN 0 ELSE 1 END,
					IdObservacionMarcaje	= h.IdObservacionMarcaje
				FROM @Documentos d
				INNER JOIN (VALUES
					(2,  13,   NULL,						NULL),
					(9,  NULL, NULL,						3),
					(10, 16,   'No se parece a la INE',		3),
					(12, 10,   'La firma es diferente',		1)
				) AS h (IdDocumentoExpediente, IdTipoHallazgo, Comentario, IdObservacionMarcaje)
					ON h.IdDocumentoExpediente = d.IdDocumentoExpediente;

			-- Respuesta y marca de geolocalización: las mismas de Sps_GeolocalizacionFolio
			SET @RespuestaRiesgoGeo = CASE
				WHEN @p_IdMuestraFolio IN (64, 65) OR (@p_IdMuestraFolio >= 66 AND @p_IdMuestraFolio % 2 = 0) THEN 1
				WHEN @p_IdMuestraFolio >= 62 THEN 0 END;

			IF @RespuestaRiesgoGeo = 1
				SELECT @IdObservacionGeo = 4, @IdEvidenciaGeo = @UltimoDocumento;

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
		'EJ' + RIGHT('000000000' + CONVERT(VARCHAR(9), @p_IdMuestraFolio), 9)					AS FolioSolicitud,
		e.IdEstatusAuditoria																	AS IdEstatusAuditoria,
		e.EstatusAuditoria																		AS Estatus,
		@DatosFolio																				AS DatosFolio,
		@Marcado																				AS Marcado,
		(SELECT COUNT(*) FROM @Documentos WHERE ResultadoRevision IS NOT NULL)					AS DocumentosEvaluados,
		(SELECT COUNT(*) FROM @Documentos)														AS DocumentosTotal,
		CONVERT(BIT, CASE WHEN e.IdEstatusAuditoria = 3 THEN 0 ELSE 1 END)						AS PuedeEvaluar,
		CONVERT(BIT, CASE
			WHEN e.IdEstatusAuditoria <> 3
				AND @RespuestaRiesgoGeo IS NOT NULL
				AND NOT EXISTS (SELECT 1 FROM @Documentos WHERE ResultadoRevision IS NULL)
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
	ORDER BY Orden;

	-- RS4 Archivos del visor: los apoyos que tenga el folio y, al final, el documento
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
			x.IdDocumentoExpediente,
			x.Documento,
			x.Orden,
			MIN(x.IdDocumentoExpediente) OVER (PARTITION BY c.ClaveDocumento, c.Consecutivo) AS IdDocumentoArchivo
		FROM @Documentos x
		INNER JOIN [Calibrador].[tbl_CatDocumentoExpediente] c WITH (NOLOCK)
			ON c.IdDocumentoExpediente = x.IdDocumentoExpediente
	) a
		ON a.IdDocumentoExpediente = d.IdDocumentoExpediente
		OR ',' + d.DocumentosApoyo + ',' LIKE '%,' + CONVERT(VARCHAR(3), a.IdDocumentoExpediente) + ',%'
	WHERE @Ejecucion = 1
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
