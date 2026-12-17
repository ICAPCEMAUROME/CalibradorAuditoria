USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, tarea A.4.1. Consultas previas a los indicadores. NO SE LIBERA.
	SOLO LECTURA (producción): solo variables de tabla y NOLOCK. Sin datos personales.
	Correr fuera de horario pico. Devuelve 5 resultados; se pueden pegar todos en el chat.	*/

SET NOCOUNT ON;

DECLARE @UltimosFolios INT = 5000;	-- folios concluidos más recientes (EstatusId 23 a 89)

/* 1. Índices de las tablas que leerá el universo */
SELECT	s.name + '.' + t.name AS Tabla, i.name AS Indice, i.type_desc AS Tipo,
		STUFF((SELECT ', ' + c.name + CASE WHEN ic.is_included_column = 1 THEN ' (incl)' ELSE '' END
				FROM sys.index_columns ic
				INNER JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
				WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id
				ORDER BY ic.is_included_column, ic.key_ordinal
				FOR XML PATH('')), 1, 2, '') AS Columnas,
		(SELECT SUM(p.rows) FROM sys.partitions p WHERE p.object_id = t.object_id AND p.index_id = i.index_id) AS Filas
FROM sys.indexes i
INNER JOIN sys.tables t ON t.object_id = i.object_id
INNER JOIN sys.schemas s ON s.schema_id = t.schema_id
WHERE i.object_id IN (OBJECT_ID('dbo.tbl_Solicitud_RegistroTraspaso'), OBJECT_ID('ValidacionIA.tbl_ValidacionIA'),
					  OBJECT_ID('dbo.tbl_Bitacora_GeolocalizacionFirmas'))
ORDER BY Tabla, i.index_id;

/* Muestra de folios y su fecha firma por clave */
DECLARE @Base TABLE (
	RegistroTraspasoId	INT PRIMARY KEY,
	TipoTramiteId		INT,
	Origen				VARCHAR(5),
	FechaCreacion		DATETIME,
	Firma01				DATETIME,
	Firma68				DATETIME
);

INSERT INTO @Base (RegistroTraspasoId, TipoTramiteId, Origen, FechaCreacion)
SELECT TOP (@UltimosFolios) s.RegistroTraspasoId, s.TipoTramiteId,
		CASE WHEN s.IdOrigenTramite = 2 THEN 'UEAP' WHEN s.IdOrigenTramite = 1 OR s.IdOrigenTramite IS NULL THEN 'APK' ELSE 'Otro' END,
		s.FechaCreacion
FROM dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
WHERE s.EstatusId >= 23 AND s.EstatusId < 90
ORDER BY s.RegistroTraspasoId DESC;

UPDATE b
SET Firma01 = f.Firma01, Firma68 = f.Firma68
FROM @Base b
INNER JOIN (
	SELECT	g.RegistroTraspasoId,
			MAX(CASE WHEN g.ClaveDocumento = '01' THEN g.Fecha END) AS Firma01,
			MAX(CASE WHEN g.ClaveDocumento = '68' THEN g.Fecha END) AS Firma68
	FROM dbo.tbl_Bitacora_GeolocalizacionFirmas g WITH (NOLOCK)
	INNER JOIN @Base x ON x.RegistroTraspasoId = g.RegistroTraspasoId
	WHERE g.ClaveDocumento IN ('01', '68')
	GROUP BY g.RegistroTraspasoId
) f ON f.RegistroTraspasoId = b.RegistroTraspasoId
OPTION (RECOMPILE);

/* 2. ¿Con qué clave se registra la firma de la solicitud? */
SELECT	TipoTramiteId, Origen, COUNT(*) AS Folios,
		SUM(CASE WHEN Firma01 IS NOT NULL AND Firma68 IS NULL THEN 1 ELSE 0 END) AS Solo01,
		SUM(CASE WHEN Firma01 IS NULL AND Firma68 IS NOT NULL THEN 1 ELSE 0 END) AS Solo68,
		SUM(CASE WHEN Firma01 IS NOT NULL AND Firma68 IS NOT NULL THEN 1 ELSE 0 END) AS Ambas,
		SUM(CASE WHEN Firma01 IS NULL AND Firma68 IS NULL THEN 1 ELSE 0 END) AS Ninguna,
		MIN(FechaCreacion) AS CreadosDesde, MAX(FechaCreacion) AS CreadosHasta
FROM @Base
GROUP BY TipoTramiteId, Origen
ORDER BY TipoTramiteId, Origen;

/* 3. Días entre la creación del folio y la firma (define el prefiltro por FechaCreacion) */
SELECT	d.Rango, COUNT(*) AS Folios, MIN(d.Dias) AS MinDias, MAX(d.Dias) AS MaxDias
FROM (
	SELECT	Dias,
			CASE WHEN Dias < 0 THEN '1. Firma antes de crear' WHEN Dias = 0 THEN '2. Mismo día'
				 WHEN Dias <= 3 THEN '3. 1 a 3' WHEN Dias <= 15 THEN '4. 4 a 15'
				 WHEN Dias <= 60 THEN '5. 16 a 60' ELSE '6. Más de 60' END AS Rango
	FROM (SELECT DATEDIFF(DAY, FechaCreacion, ISNULL(Firma01, Firma68)) AS Dias
		  FROM @Base WHERE ISNULL(Firma01, Firma68) IS NOT NULL) x
) d
GROUP BY d.Rango
ORDER BY d.Rango;

/* Último registro de IA por folio y pantalla */
DECLARE @Doc TABLE (RegistroTraspasoId INT, IdPantalla INT, Estado INT NULL, PRIMARY KEY (RegistroTraspasoId, IdPantalla));

INSERT INTO @Doc (RegistroTraspasoId, IdPantalla, Estado)
SELECT RegistroTraspasoId, IdPantalla, IdEstadoResultadoIA
FROM (
	SELECT	v.RegistroTraspasoId, v.IdPantalla, v.IdEstadoResultadoIA,
			ROW_NUMBER() OVER (PARTITION BY v.RegistroTraspasoId, v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS Orden
	FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
	INNER JOIN @Base b ON b.RegistroTraspasoId = v.RegistroTraspasoId
) x
WHERE x.Orden = 1
OPTION (RECOMPILE);

/* 4. Estados por pantalla (casos sin regla: NULL o fuera de 1 a 5) */
SELECT IdPantalla, Estado, COUNT(*) AS Folios
FROM @Doc
GROUP BY IdPantalla, Estado
ORDER BY IdPantalla, Estado;

/* 5. Folios cuyo resultado cambia si se ignoran las pantallas que no son documento (29 y otras) */
SELECT	ResultadoTodas, ResultadoSoloDocumentos, COUNT(*) AS Folios
FROM (
	SELECT	RegistroTraspasoId,
			CASE WHEN MAX(CASE WHEN Estado IN (1, 3) THEN 1 ELSE 0 END) = 1 THEN 'Fuera'
				 WHEN MAX(CASE WHEN Estado IN (4, 5) THEN 1 ELSE 0 END) = 1 THEN 'Rechazado'
				 WHEN MIN(CASE WHEN Estado = 2 THEN 1 ELSE 0 END) = 1 THEN 'Aceptado'
				 ELSE 'Sin regla' END AS ResultadoTodas,
			CASE WHEN MAX(CASE WHEN EsDoc = 1 AND Estado IN (1, 3) THEN 1 ELSE 0 END) = 1 THEN 'Fuera'
				 WHEN MAX(CASE WHEN EsDoc = 1 AND Estado IN (4, 5) THEN 1 ELSE 0 END) = 1 THEN 'Rechazado'
				 WHEN MAX(EsDoc) = 0 THEN 'Sin documentos'
				 WHEN MIN(CASE WHEN EsDoc = 0 OR Estado = 2 THEN 1 ELSE 0 END) = 1 THEN 'Aceptado'
				 ELSE 'Sin regla' END AS ResultadoSoloDocumentos
	FROM (SELECT *, CASE WHEN IdPantalla IN (4, 6, 7, 16, 17, 18, 19, 23, 24, 25, 28) THEN 1 ELSE 0 END AS EsDoc FROM @Doc) d
	GROUP BY RegistroTraspasoId
) r
WHERE ResultadoTodas <> ResultadoSoloDocumentos
GROUP BY ResultadoTodas, ResultadoSoloDocumentos;
GO
