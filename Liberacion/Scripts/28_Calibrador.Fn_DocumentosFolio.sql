USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Fn_DocumentosFolio]', 'IF') IS NULL
	EXEC('CREATE FUNCTION [Calibrador].[Fn_DocumentosFolio]() RETURNS TABLE AS RETURN (SELECT 1 AS Pendiente)');
GO

ALTER FUNCTION [Calibrador].[Fn_DocumentosFolio]
(
	@p_RegistroTraspasoId	INT
)
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Documentos del expediente de un folio con el resultado IA de cada uno (SPEC §4.3). Único lugar de la
					  regla: la usan los SPs del expediente (17 a 20).
	Resultado		: Un renglón por documento visible. EnLista = 1: su pantalla IA tiene registro; lleva ResultadoIA
					  ('Aceptado' o 'Rechazado') y DiagnosticoIA. EnLista = 0: solo es apoyo del visor de un documento de
					  la lista (INE, fotografía); sin resultado.
	Ejemplo			: SELECT * FROM [Calibrador].[Fn_DocumentosFolio](10000457) ORDER BY Orden;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-18		Creación (tarea B.4.2).
	0002	Mauro Mendez			2026-12-18		El aviso de CURP capturada rechaza el documento de datos, no las imágenes.
	----------------------------------------------------------------------------------------------------------------	*/
RETURNS TABLE
AS
RETURN
(
	WITH Ultimo AS (
		-- El último registro de cada pantalla (SPEC §4.2)
		SELECT v.IdPantalla, v.IdValidacionIA, ISNULL(v.IdEstadoResultadoIA, 0) AS Estado,
			CONVERT(VARCHAR(1000), v.Diagnostico) AS Diagnostico,
			ROW_NUMBER() OVER (PARTITION BY v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS n
		FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
		WHERE v.RegistroTraspasoId = @p_RegistroTraspasoId
	),
	Partes AS (
		SELECT c.IdDocumentoExpediente, c.IdPantalla, c.PlantillaVisor, c.DocumentosApoyo, u.Estado,
			u.Diagnostico									AS DiagnosticoPantalla,
			CONVERT(VARCHAR(1000), r.Diagnostico)			AS DiagnosticoImagen,
			-- Rechazo que le toca al documento por sí mismo
			CASE
				WHEN u.Estado = 2 THEN 0
				WHEN u.IdPantalla NOT IN (4, 7) THEN 1
				WHEN c.PlantillaVisor = 'DATOS' THEN
					CASE WHEN u.Diagnostico LIKE 'Los datos contienen inconsistencias. Detalle: _%'
						OR u.Diagnostico LIKE 'Aviso: Inconsistencia en CURP capturado%' THEN 1 ELSE 0 END
				WHEN r.Valido = 0 THEN 1
				ELSE 0
			END												AS RechazoPropio
		FROM Ultimo u
		INNER JOIN [Calibrador].[tbl_CatDocumentoExpediente] c WITH (NOLOCK)
			ON c.IdPantalla = u.IdPantalla
		OUTER APPLY (
			-- Las imágenes de las pantallas 4 y 7 tienen su propio renglón: 58, 081, 082
			SELECT TOP 1 ri.Valido, ri.Diagnostico
			FROM ValidacionIA.tbl_ValidacionIAResultado ri WITH (NOLOCK)
			WHERE ri.IdValidacionIA = u.IdValidacionIA
				AND u.IdPantalla IN (4, 7)
				AND c.PlantillaVisor <> 'DATOS'
				AND RTRIM(ri.DocumentoAnalizado) = c.ClaveDocumento + ISNULL(CONVERT(VARCHAR(3), c.Consecutivo), '')
			ORDER BY ri.IdValidacionIAResultado DESC
		) r
		WHERE u.n = 1
	),
	Pantallas AS (
		SELECT p.*, MAX(p.RechazoPropio) OVER (PARTITION BY p.IdPantalla) AS AlgunaParte
		FROM Partes p
	),
	Lista AS (
		SELECT p.IdDocumentoExpediente, p.DocumentosApoyo,
			CONVERT(VARCHAR(10), CASE x.Rechazado WHEN 1 THEN 'Rechazado' ELSE 'Aceptado' END)	AS ResultadoIA,
			CONVERT(VARCHAR(1000), CASE
				WHEN x.Rechazado = 0 THEN 'Sin observaciones'
				-- Imagen rechazada por sí misma, o por respaldo cuando el texto de la pantalla es "Detalle:" sin nada
				WHEN p.IdPantalla IN (4, 7) AND p.PlantillaVisor <> 'DATOS'
					AND (p.RechazoPropio = 1
						OR (p.DiagnosticoPantalla LIKE 'Los datos contienen inconsistencias. Detalle:%'
							AND p.DiagnosticoPantalla NOT LIKE 'Los datos contienen inconsistencias. Detalle: _%'))
					THEN ISNULL(NULLIF(p.DiagnosticoImagen, ''), 'Sin diagnóstico de la IA')
				ELSE ISNULL(NULLIF(p.DiagnosticoPantalla, ''), 'Sin diagnóstico de la IA')
			END)																				AS DiagnosticoIA
		FROM Pantallas p
		CROSS APPLY (
			-- Respaldo: pantalla no aceptada sin ninguna parte rechazada => el rechazo va en sus imágenes
			SELECT CASE
				WHEN p.RechazoPropio = 1 THEN 1
				WHEN p.Estado <> 2 AND p.AlgunaParte = 0 AND p.PlantillaVisor <> 'DATOS' THEN 1
				ELSE 0
			END AS Rechazado
		) x
	)
	SELECT
		c.IdDocumentoExpediente,
		CONVERT(BIT, CASE WHEN l.IdDocumentoExpediente IS NULL THEN 0 ELSE 1 END)	AS EnLista,
		c.NombreCorto,
		c.Documento,
		c.PlantillaVisor,
		c.DocumentosApoyo,
		c.Orden,
		c.ClaveDocumento,
		c.Consecutivo,
		l.ResultadoIA,
		l.DiagnosticoIA
	FROM [Calibrador].[tbl_CatDocumentoExpediente] c WITH (NOLOCK)
	LEFT JOIN Lista l
		ON l.IdDocumentoExpediente = c.IdDocumentoExpediente
	WHERE l.IdDocumentoExpediente IS NOT NULL
		OR EXISTS (
			SELECT 1 FROM Lista a
			WHERE ',' + a.DocumentosApoyo + ',' LIKE '%,' + CONVERT(VARCHAR(3), c.IdDocumentoExpediente) + ',%'
		)
);
GO
