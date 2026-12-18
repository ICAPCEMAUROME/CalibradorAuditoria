USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Fn_CoordenadasFolio]', 'IF') IS NULL
	EXEC('CREATE FUNCTION [Calibrador].[Fn_CoordenadasFolio]() RETURNS TABLE AS RETURN (SELECT 1 AS Pendiente)');
GO

ALTER FUNCTION [Calibrador].[Fn_CoordenadasFolio]
(
	@p_RegistroTraspasoId	INT
)
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Dónde y cuándo se capturó cada documento de un folio (SPEC §4.8). Único lugar de la regla.
	Resultado		: Un renglón por documento del catálogo, sin los de plantilla DATOS, lo haya analizado la IA o no.
					  Sin captura o con coordenada inservible, FechaCaptura, Latitud y Longitud son NULL.
	Ejemplo			: SELECT * FROM [Calibrador].[Fn_CoordenadasFolio](10000457);

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-18		Creación (tarea C.4.3).
	----------------------------------------------------------------------------------------------------------------	*/
RETURNS TABLE
AS
RETURN
(
	SELECT
		c.IdDocumentoExpediente,
		CASE WHEN bv.Sirve = 1 THEN b.Fecha WHEN gv.Sirve = 1 THEN g.FechaCreacion END							AS FechaCaptura,
		CONVERT(DECIMAL(9,6), CASE WHEN bv.Sirve = 1 THEN n.Latitud WHEN gv.Sirve = 1 THEN g.Latitud END)		AS Latitud,
		CONVERT(DECIMAL(9,6), CASE WHEN bv.Sirve = 1 THEN n.Longitud WHEN gv.Sirve = 1 THEN g.Longitud END)		AS Longitud
	FROM [Calibrador].[tbl_CatDocumentoExpediente] c WITH (NOLOCK)
	OUTER APPLY (
		-- Último registro de bitácora; INE y comprobante solo tienen fuente Geo
		SELECT TOP 1 x.Fecha, x.Geolocalizacion
		FROM dbo.tbl_Bitacora_GeolocalizacionFirmas x WITH (NOLOCK)
		WHERE x.RegistroTraspasoId = @p_RegistroTraspasoId
			AND c.IdDocumentoExpediente NOT IN (4, 5, 7)
			AND ',' + c.ClaveDocumento + ',' LIKE '%,' + RTRIM(x.ClaveDocumento) + ',%'
		ORDER BY x.Fecha DESC, x.GeolocalizacionFirmasId DESC
	) b
	-- Texto "latitud,longitud". Sin coma, el '-' de la longitud hace de separador: "32.4734-116.8392"
	CROSS APPLY (SELECT LTRIM(RTRIM(b.Geolocalizacion)) AS Texto) t
	CROSS APPLY (SELECT CASE WHEN CHARINDEX(',', t.Texto) = 0 AND CHARINDEX('-', t.Texto, 2) > 0
					THEN STUFF(t.Texto, CHARINDEX('-', t.Texto, 2), 0, ',') ELSE t.Texto END AS Texto) s
	CROSS APPLY (SELECT CASE WHEN LEN(s.Texto + 'x') - LEN(REPLACE(s.Texto, ',', '') + 'x') = 1
					THEN CHARINDEX(',', s.Texto) END AS Coma) k
	CROSS APPLY (SELECT
					CASE WHEN k.Coma > 0 THEN RTRIM(LEFT(s.Texto, k.Coma - 1)) END AS Lat,
					CASE WHEN k.Coma > 0 THEN LTRIM(SUBSTRING(s.Texto, k.Coma + 1, 100)) END AS Lon) p
	-- Sin TRY_CONVERT (nivel de compatibilidad): se revisa el texto antes de convertir
	CROSS APPLY (SELECT
					CASE WHEN p.Lat LIKE '%[0-9]%' AND p.Lat NOT LIKE '%[^0-9.-]%' AND p.Lat NOT LIKE '%.%.%' AND p.Lat NOT LIKE '_%-%'
						THEN CONVERT(FLOAT, p.Lat) END AS Latitud,
					CASE WHEN p.Lon LIKE '%[0-9]%' AND p.Lon NOT LIKE '%[^0-9.-]%' AND p.Lon NOT LIKE '%.%.%' AND p.Lon NOT LIKE '_%-%'
						THEN CONVERT(FLOAT, p.Lon) END AS Longitud) n
	OUTER APPLY (
		SELECT TOP 1 x.FechaCreacion, x.Latitud, x.Longitud
		FROM Geo.tbl_TramiteGeolocalizacion x WITH (NOLOCK)
		WHERE x.RegistroTraspasoId = @p_RegistroTraspasoId
			AND x.idGeolocalizacionProceso = CASE c.IdDocumentoExpediente
				WHEN 1 THEN 2 WHEN 4 THEN 3 WHEN 5 THEN 3 WHEN 7 THEN 5 WHEN 9 THEN 6 END
		ORDER BY x.FechaCreacion DESC, x.idTramiteGeolocalizacion DESC
	) g
	-- Sirve: dentro de rango y distinta de 0,0. Si la de bitácora no sirve, queda el respaldo Geo
	CROSS APPLY (SELECT CASE WHEN ABS(n.Latitud) <= 90 AND ABS(n.Longitud) <= 180
					AND NOT (n.Latitud = 0 AND n.Longitud = 0) THEN 1 ELSE 0 END AS Sirve) bv
	CROSS APPLY (SELECT CASE WHEN ABS(g.Latitud) <= 90 AND ABS(g.Longitud) <= 180
					AND NOT (g.Latitud = 0 AND g.Longitud = 0) THEN 1 ELSE 0 END AS Sirve) gv
	WHERE c.PlantillaVisor <> 'DATOS'
);
GO
