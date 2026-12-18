USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido 26021, tarea C.4.1. Censo de las coordenadas por documento (SPEC §4.8). SOLO LECTURA (crea únicamente
	tablas temporales). SSMS: resultados en cuadrícula. La salida no trae nombres ni CURP.

	DESA: correr todo.  PRODUCCIÓN (opcional): solo salen A y B, con el último mes si @Desde es NULL.
	Ejecutar el script completo: el segundo lote usa la temporal #Texto del primero.

	A estructura · B texto de la bitácora · C cobertura por documento · D folios con huecos · E un folio a detalle

	Es el censo previo: toma la Constancia CURP de Geo 2. La regla vigente (SPEC §4.8) la toma de la bitácora 58;
	para validar los SPs usar C4_Pruebas.sql.
	----------------------------------------------------------------------------------------------------------------	*/
SET NOCOUNT ON;

DECLARE @Desde DATETIME = '20260101';		-- NULL = todo el histórico (en desa)

IF @Desde IS NULL AND OBJECT_ID('Calibrador.tbl_MuestraFolio') IS NULL
	SET @Desde = DATEADD(MONTH, -1, GETDATE());

IF OBJECT_ID('tempdb..#Texto') IS NOT NULL DROP TABLE #Texto;

----------------------------------------------------------------------------------------------------------------------
-- A. ESTRUCTURA DE LAS DOS FUENTES
----------------------------------------------------------------------------------------------------------------------
SELECT 'A1' AS Bloque, OBJECT_SCHEMA_NAME(object_id) + '.' + OBJECT_NAME(object_id) AS Tabla, name AS Columna,
	TYPE_NAME(user_type_id) AS Tipo, max_length AS Largo, is_nullable AS AceptaNulos
FROM sys.columns
WHERE object_id IN (OBJECT_ID('Geo.tbl_TramiteGeolocalizacion'), OBJECT_ID('dbo.tbl_Bitacora_GeolocalizacionFirmas'))
ORDER BY Tabla, column_id;

SELECT 'A2' AS Bloque, p.idGeolocalizacionProceso AS Proceso, p.GeolocalizacionProceso AS Descripcion,
	COUNT(g.idTramiteGeolocalizacion) AS Registros, COUNT(DISTINCT g.RegistroTraspasoId) AS Folios,
	SUM(CASE WHEN g.Latitud NOT BETWEEN 14 AND 33 OR g.Longitud NOT BETWEEN -118.5 AND -86 THEN 1 ELSE 0 END) AS CeroOFueraDeMexico,
	MAX(g.FechaCreacion) AS UltimoRegistro
FROM Geo.tbl_GeolocalizacionProceso p WITH (NOLOCK)
LEFT JOIN Geo.tbl_TramiteGeolocalizacion g WITH (NOLOCK)
	ON g.idGeolocalizacionProceso = p.idGeolocalizacionProceso AND (@Desde IS NULL OR g.FechaCreacion >= @Desde)
GROUP BY p.idGeolocalizacionProceso, p.GeolocalizacionProceso
ORDER BY p.idGeolocalizacionProceso;

SELECT 'A3' AS Bloque, RTRIM(ClaveDocumento) AS ClaveDocumento,
	CASE WHEN RTRIM(ClaveDocumento) IN ('31', 'INTVD', 'INTAP', '01', '68', '34', '14', '96') THEN 'Sí' ELSE 'No' END AS UsaSpec48,
	COUNT(*) AS Registros, COUNT(DISTINCT RegistroTraspasoId) AS Folios, MAX(Fecha) AS UltimoRegistro
FROM dbo.tbl_Bitacora_GeolocalizacionFirmas WITH (NOLOCK)
WHERE @Desde IS NULL OR Fecha >= @Desde
GROUP BY RTRIM(ClaveDocumento)
ORDER BY Registros DESC;

----------------------------------------------------------------------------------------------------------------------
-- B. TEXTO "latitud,longitud" DE LA BITÁCORA (la BD no admite TRY_CONVERT: se revisa antes de convertir)
----------------------------------------------------------------------------------------------------------------------
SELECT b.GeolocalizacionFirmasId AS Id, b.RegistroTraspasoId, RTRIM(b.ClaveDocumento) AS Clave, b.Fecha,
	b.Geolocalizacion AS Texto, n.Latitud, n.Longitud,
	CASE
		WHEN t.Texto = '' THEN '1 Vacío'
		WHEN s.Comas <> 1 THEN '2 Sin coma o con varias'
		WHEN n.Latitud IS NULL OR n.Longitud IS NULL THEN '3 No numérico'
		WHEN n.Latitud = 0 AND n.Longitud = 0 THEN '4 0,0'
		WHEN n.Latitud BETWEEN -118.5 AND -86 AND n.Longitud BETWEEN 14 AND 33 THEN '5 Invertidas'
		WHEN ABS(n.Latitud) > 90 OR ABS(n.Longitud) > 180 THEN '6 Fuera de rango'
		WHEN n.Latitud NOT BETWEEN 14 AND 33 OR n.Longitud NOT BETWEEN -118.5 AND -86 THEN '7 Fuera de México'
		ELSE '0 OK'
	END AS Caso
INTO #Texto
FROM dbo.tbl_Bitacora_GeolocalizacionFirmas b WITH (NOLOCK)
CROSS APPLY (SELECT LTRIM(RTRIM(ISNULL(b.Geolocalizacion, ''))) AS Texto) t
CROSS APPLY (SELECT CHARINDEX(',', t.Texto) AS Coma,
				LEN(t.Texto + 'x') - LEN(REPLACE(t.Texto, ',', '') + 'x') AS Comas) s
CROSS APPLY (SELECT
				CASE WHEN s.Comas = 1 THEN RTRIM(LEFT(t.Texto, s.Coma - 1)) END AS Lat,
				CASE WHEN s.Comas = 1 THEN LTRIM(SUBSTRING(t.Texto, s.Coma + 1, 100)) END AS Lon) p
CROSS APPLY (SELECT
				CASE WHEN p.Lat LIKE '%[0-9]%' AND p.Lat NOT LIKE '%[^0-9.-]%' AND p.Lat NOT LIKE '%.%.%' AND p.Lat NOT LIKE '_%-%'
					THEN CONVERT(FLOAT, p.Lat) END AS Latitud,
				CASE WHEN p.Lon LIKE '%[0-9]%' AND p.Lon NOT LIKE '%[^0-9.-]%' AND p.Lon NOT LIKE '%.%.%' AND p.Lon NOT LIKE '_%-%'
					THEN CONVERT(FLOAT, p.Lon) END AS Longitud) n
WHERE @Desde IS NULL OR b.Fecha >= @Desde;

SELECT 'B1' AS Bloque, Clave, Caso, COUNT(*) AS Registros
FROM #Texto
GROUP BY Clave, Caso
ORDER BY Clave, Caso;

-- Hasta 5 ejemplos de cada caso con problema
SELECT 'B2' AS Bloque, Caso, Clave, RegistroTraspasoId, '[' + LEFT(Texto, 60) + ']' AS Texto, Fecha
FROM (
	SELECT *, ROW_NUMBER() OVER (PARTITION BY Caso ORDER BY Id DESC) AS n
	FROM #Texto
	WHERE Caso <> '0 OK'
) x
WHERE n <= 5
ORDER BY Caso, Id DESC;
GO

----------------------------------------------------------------------------------------------------------------------
-- C, D y E: folios ya muestreados (solo donde existe Auditoría)
----------------------------------------------------------------------------------------------------------------------
SET NOCOUNT ON;

IF OBJECT_ID('Calibrador.tbl_MuestraFolio') IS NULL OR OBJECT_ID('Calibrador.Fn_DocumentosFolio') IS NULL
BEGIN
	PRINT 'Sin objetos de Auditoría: C, D y E no aplican en esta base.';
	RETURN;
END

DECLARE @FolioSolicitud VARCHAR(11) = NULL;		-- E: NULL toma el folio con más documentos con coordenada

IF OBJECT_ID('tempdb..#Doc') IS NOT NULL DROP TABLE #Doc;

-- C0. Con 0 folios, C, D y E salen vacíos: generar antes una muestra en el portal
SELECT 'C0' AS Bloque, COUNT(*) AS FoliosEnMuestra FROM Calibrador.tbl_MuestraFolio WITH (NOLOCK);

-- Un renglón por folio y documento de la tabla de geolocalización, con las dos fuentes y la elegida según §4.8
SELECT m.IdMuestraFolio, m.RegistroTraspasoId, m.FolioSolicitud,
	CASE m.IdOrigenTramite WHEN 2 THEN 'UEAP' ELSE 'APK' END AS Origen,
	d.IdDocumentoExpediente, d.NombreCorto, d.Orden,
	pr.Proceso, g.FechaCreacion AS GeoFecha, g.Latitud AS GeoLatitud, g.Longitud AS GeoLongitud,
	b.Clave AS BitClave, b.Fecha AS BitFecha, b.Texto AS BitTexto, b.Caso AS BitCaso,
	CASE WHEN u.UsaBitacora = 1 THEN 'Bitácora ' + b.Clave
		WHEN g.FechaCreacion IS NOT NULL THEN 'Geo ' + CONVERT(VARCHAR(2), pr.Proceso)
		ELSE 'Ninguna' END AS Fuente,
	CASE WHEN u.UsaBitacora = 1 THEN b.Fecha ELSE g.FechaCreacion END AS Fecha,
	-- Sin coordenada útil (ilegible, 0,0, invertida o fuera de rango) queda NULL
	CONVERT(DECIMAL(9,6), CASE WHEN u.UsaBitacora = 0 THEN g.Latitud WHEN b.Caso IN ('0 OK', '7 Fuera de México') THEN b.Latitud END) AS Latitud,
	CONVERT(DECIMAL(9,6), CASE WHEN u.UsaBitacora = 0 THEN g.Longitud WHEN b.Caso IN ('0 OK', '7 Fuera de México') THEN b.Longitud END) AS Longitud
INTO #Doc
FROM Calibrador.tbl_MuestraFolio m WITH (NOLOCK)
CROSS APPLY Calibrador.Fn_DocumentosFolio(m.RegistroTraspasoId) d
CROSS APPLY (SELECT CASE d.IdDocumentoExpediente
				WHEN 1 THEN 2 WHEN 4 THEN 3 WHEN 5 THEN 3 WHEN 7 THEN 5 WHEN 9 THEN 6 END AS Proceso) pr
OUTER APPLY (
	SELECT TOP 1 x.FechaCreacion, x.Latitud, x.Longitud
	FROM Geo.tbl_TramiteGeolocalizacion x WITH (NOLOCK)
	WHERE x.RegistroTraspasoId = m.RegistroTraspasoId AND x.idGeolocalizacionProceso = pr.Proceso
	ORDER BY x.FechaCreacion DESC, x.idTramiteGeolocalizacion DESC
) g
OUTER APPLY (
	SELECT TOP 1 x.Clave, x.Fecha, x.Texto, x.Caso, x.Latitud, x.Longitud
	FROM #Texto x
	WHERE x.RegistroTraspasoId = m.RegistroTraspasoId AND ',' + d.ClaveDocumento + ',' LIKE '%,' + x.Clave + ',%'
	ORDER BY x.Fecha DESC, x.Id DESC
) b
-- Constancia CURP, INE y comprobante van por Geo; la fotografía y el resto, por bitácora
CROSS APPLY (SELECT CASE WHEN d.IdDocumentoExpediente IN (1, 4, 5, 7) OR b.Clave IS NULL THEN 0 ELSE 1 END AS UsaBitacora) u
WHERE d.EnLista = 1 AND d.PlantillaVisor <> 'DATOS';

SELECT 'C' AS Bloque, Origen, IdDocumentoExpediente AS IdDoc, NombreCorto, COUNT(*) AS Folios,
	SUM(CASE WHEN GeoFecha IS NOT NULL AND BitClave IS NULL THEN 1 ELSE 0 END) AS SoloGeo,
	SUM(CASE WHEN GeoFecha IS NULL AND BitClave IS NOT NULL THEN 1 ELSE 0 END) AS SoloBitacora,
	SUM(CASE WHEN GeoFecha IS NOT NULL AND BitClave IS NOT NULL THEN 1 ELSE 0 END) AS Ambas,
	SUM(CASE WHEN GeoFecha IS NULL AND BitClave IS NULL THEN 1 ELSE 0 END) AS Ninguna,
	SUM(CASE WHEN Latitud IS NULL THEN 1 ELSE 0 END) AS SinCoordenadaSegun48,
	SUM(CASE WHEN Fuente LIKE 'Bitácora%' AND Latitud IS NULL THEN 1 ELSE 0 END) AS UltimaBitacoraInservible
FROM #Doc
GROUP BY Origen, IdDocumentoExpediente, NombreCorto, Orden
ORDER BY Origen, Orden;

-- D. Por folio: documentos con coordenada y si existe la Constancia CURP en Geo (domicilio dummy, D-C1)
IF OBJECT_ID('tempdb..#Folio') IS NOT NULL DROP TABLE #Folio;

SELECT d.IdMuestraFolio, d.FolioSolicitud, d.Origen, COUNT(*) AS Documentos, COUNT(d.Latitud) AS ConCoordenada,
	c.TieneCurp
INTO #Folio
FROM #Doc d
CROSS APPLY (SELECT CASE WHEN EXISTS (
				SELECT 1 FROM Geo.tbl_TramiteGeolocalizacion g WITH (NOLOCK)
				WHERE g.RegistroTraspasoId = d.RegistroTraspasoId AND g.idGeolocalizacionProceso = 2) THEN 1 ELSE 0 END AS TieneCurp) c
GROUP BY d.IdMuestraFolio, d.FolioSolicitud, d.Origen, c.TieneCurp;

SELECT 'D1' AS Bloque, Origen, COUNT(*) AS Folios,
	SUM(CASE WHEN ConCoordenada = 0 THEN 1 ELSE 0 END) AS SinNingunaCoordenada,
	SUM(CASE WHEN TieneCurp = 0 THEN 1 ELSE 0 END) AS SinConstanciaCurp
FROM #Folio
GROUP BY Origen;

SELECT 'D2' AS Bloque, *
FROM #Folio
WHERE ConCoordenada = 0 OR TieneCurp = 0
ORDER BY IdMuestraFolio;

-- E. Un folio a detalle: la fuente elegida, las dos fuentes y los metros contra la Constancia CURP
DECLARE @IdMuestraFolio INT, @Domicilio GEOGRAPHY;

SELECT TOP 1 @IdMuestraFolio = IdMuestraFolio
FROM #Doc
WHERE @FolioSolicitud IS NULL OR FolioSolicitud = @FolioSolicitud
GROUP BY IdMuestraFolio
ORDER BY COUNT(Latitud) DESC, IdMuestraFolio;

SELECT TOP 1 @Domicilio = CASE WHEN ABS(g.Latitud) <= 90 THEN geography::Point(g.Latitud, g.Longitud, 4326) END
FROM Calibrador.tbl_MuestraFolio m WITH (NOLOCK)
INNER JOIN Geo.tbl_TramiteGeolocalizacion g WITH (NOLOCK)
	ON g.RegistroTraspasoId = m.RegistroTraspasoId AND g.idGeolocalizacionProceso = 2
WHERE m.IdMuestraFolio = @IdMuestraFolio
ORDER BY g.FechaCreacion DESC, g.idTramiteGeolocalizacion DESC;

SELECT 'E' AS Bloque, IdMuestraFolio, FolioSolicitud, RegistroTraspasoId, IdDocumentoExpediente AS IdDoc, NombreCorto,
	Fuente, Fecha, Latitud, Longitud,
	CASE WHEN @Domicilio IS NOT NULL AND ABS(Latitud) <= 90
		THEN CONVERT(INT, @Domicilio.STDistance(geography::Point(Latitud, Longitud, 4326))) END AS MetrosACurp,
	GeoFecha, GeoLatitud, GeoLongitud, BitClave, BitFecha, BitTexto, BitCaso
FROM #Doc
WHERE IdMuestraFolio = @IdMuestraFolio
ORDER BY Orden;

DROP TABLE #Texto, #Doc, #Folio;
GO
