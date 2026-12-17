USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, Generación de muestreo. RESUMEN DE UNA MUESTRA. SOLO LECTURA. NO SE LIBERA. Sirve en desa.
	Para qué sirve : comparar lo que ves en pantalla con lo que quedó guardado: cantidades por día, zona, tipo de rechazo,
					 responsable y bitácora. Es la evidencia de las pruebas de Generación de muestreo.
	Uso            : pon el IdMuestra (lo ves en el reinicio de muestras o en la tabla Folios). NULL = la última muestra.	*/

SET NOCOUNT ON;

DECLARE @IdMuestra INT = NULL;

IF @IdMuestra IS NULL SELECT @IdMuestra = MAX(IdMuestra) FROM [Calibrador].[tbl_Muestra];

-- 1. La muestra: lo pedido contra lo que salió
SELECT	'1. Muestra' AS Revision, m.IdMuestra,
		CONVERT(VARCHAR(10), m.PeriodoDesde, 103) AS Desde, CONVERT(VARCHAR(10), m.PeriodoHasta, 103) AS Hasta,
		DATEDIFF(DAY, m.PeriodoDesde, m.PeriodoHasta) + 1 AS Dias,
		CASE WHEN m.IncluyeAPK = 1 THEN 'APK ' ELSE '' END + CASE WHEN m.IncluyeUEAP = 1 THEN 'UEAP' ELSE '' END AS Origenes,
		m.AceptadosSolicitados, SUM(CASE WHEN f.ResultadoIA = 1 THEN 1 ELSE 0 END) AS AceptadosLogrados,
		m.RechazadosSolicitados, SUM(CASE WHEN f.ResultadoIA = 2 THEN 1 ELSE 0 END) AS RechazadosLogrados,
		m.NominaGenera, CONVERT(VARCHAR(16), m.FechaGeneracion, 120) AS Generada
FROM [Calibrador].[tbl_Muestra] m
LEFT JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestra = m.IdMuestra
WHERE m.IdMuestra = @IdMuestra
GROUP BY m.IdMuestra, m.PeriodoDesde, m.PeriodoHasta, m.IncluyeAPK, m.IncluyeUEAP, m.AceptadosSolicitados, m.RechazadosSolicitados, m.NominaGenera, m.FechaGeneracion;

-- 2. Por día (cuenta todos los días del rango, también los que quedaron en cero)
;WITH D AS (
	SELECT PeriodoDesde AS Dia, PeriodoHasta FROM [Calibrador].[tbl_Muestra] WHERE IdMuestra = @IdMuestra
	UNION ALL SELECT DATEADD(DAY, 1, Dia), PeriodoHasta FROM D WHERE Dia < PeriodoHasta
)
SELECT	'2. Por día' AS Revision, CONVERT(VARCHAR(10), d.Dia, 103) AS Dia, DATENAME(WEEKDAY, d.Dia) AS DiaSemana,
		SUM(CASE WHEN f.ResultadoIA = 1 THEN 1 ELSE 0 END) AS Aceptados,
		SUM(CASE WHEN f.ResultadoIA = 2 THEN 1 ELSE 0 END) AS Rechazados,
		COUNT(f.IdMuestraFolio) AS Total
FROM D d
LEFT JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestra = @IdMuestra AND CONVERT(DATE, f.FechaFirmaSolicitud) = d.Dia
GROUP BY d.Dia
ORDER BY d.Dia
OPTION (MAXRECURSION 0);

-- 3. Aceptados por zona (Sin zona = UEAP o sucursal sin zona Norte o Sur)
SELECT '3. Aceptados por zona' AS Revision, ISNULL(f.CveZona, 'Sin zona') AS Zona, COUNT(*) AS Folios
FROM [Calibrador].[tbl_MuestraFolio] f WHERE f.IdMuestra = @IdMuestra AND f.ResultadoIA = 1
GROUP BY f.CveZona ORDER BY f.CveZona;

-- 4. Rechazados por tipo de documento (IdPantallaRechazo NULL = entró para completar, no para cubrir un tipo)
SELECT '4. Rechazados por tipo' AS Revision, f.IdPantallaRechazo, COUNT(*) AS Folios
FROM [Calibrador].[tbl_MuestraFolio] f WHERE f.IdMuestra = @IdMuestra AND f.ResultadoIA = 2
GROUP BY f.IdPantallaRechazo ORDER BY f.IdPantallaRechazo;

-- 5. Por responsable
SELECT '5. Por responsable' AS Revision, f.NominaAsignado, COUNT(*) AS Folios
FROM [Calibrador].[tbl_MuestraFolio] f WHERE f.IdMuestra = @IdMuestra
GROUP BY f.NominaAsignado ORDER BY f.NominaAsignado;

-- 6. Estatus y bitácora
SELECT '6. Estatus' AS Revision, e.EstatusAuditoria AS Estatus, COUNT(*) AS Folios
FROM [Calibrador].[tbl_MuestraFolio] f INNER JOIN [Calibrador].[tbl_CatEstatusAuditoria] e ON e.IdEstatusAuditoria = f.IdEstatusAuditoria
WHERE f.IdMuestra = @IdMuestra GROUP BY e.EstatusAuditoria;

SELECT '7. Bitácora' AS Revision, b.Accion, COUNT(*) AS Renglones
FROM [Calibrador].[tbl_BitacoraEstatusFolio] b INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = b.IdMuestraFolio
WHERE f.IdMuestra = @IdMuestra GROUP BY b.Accion;
GO
