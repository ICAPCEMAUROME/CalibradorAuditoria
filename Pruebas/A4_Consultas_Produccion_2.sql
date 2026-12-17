USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, tarea A.4.1. Una semana ya madura: días hasta la firma y resultado IA por día.
	NO SE LIBERA. SOLO LECTURA (producción). Sin datos personales.	*/

SET NOCOUNT ON;

DECLARE @Desde DATETIME = '20261109', @Hasta DATETIME = '20261116';	-- creación: lunes 9 a domingo 15 de noviembre

DECLARE @Base TABLE (RegistroTraspasoId INT PRIMARY KEY, FechaCreacion DATETIME, FechaFirma DATETIME, Resultado VARCHAR(20));

INSERT INTO @Base (RegistroTraspasoId, FechaCreacion)
SELECT s.RegistroTraspasoId, s.FechaCreacion
FROM dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
WHERE s.FechaCreacion >= @Desde AND s.FechaCreacion < @Hasta
	AND s.EstatusId >= 23 AND s.EstatusId < 90;

UPDATE b
SET FechaFirma = f.Fecha
FROM @Base b
CROSS APPLY (
	SELECT MAX(g.Fecha) AS Fecha
	FROM dbo.tbl_Bitacora_GeolocalizacionFirmas g WITH (NOLOCK)
	WHERE g.RegistroTraspasoId = b.RegistroTraspasoId AND g.ClaveDocumento = '01'
) f
OPTION (RECOMPILE);

UPDATE b
SET Resultado = r.Resultado
FROM @Base b
INNER JOIN (
	SELECT	RegistroTraspasoId,
			CASE WHEN MAX(CASE WHEN IdEstadoResultadoIA IN (1, 3) THEN 1 ELSE 0 END) = 1 THEN 'Fuera'
				 WHEN MAX(CASE WHEN IdEstadoResultadoIA IN (4, 5) THEN 1 ELSE 0 END) = 1 THEN 'Rechazado'
				 ELSE 'Aceptado' END AS Resultado
	FROM (
		SELECT	v.RegistroTraspasoId, v.IdEstadoResultadoIA,
				ROW_NUMBER() OVER (PARTITION BY v.RegistroTraspasoId, v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS Orden
		FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
		INNER JOIN @Base x ON x.RegistroTraspasoId = v.RegistroTraspasoId
	) u
	WHERE u.Orden = 1
	GROUP BY RegistroTraspasoId
) r ON r.RegistroTraspasoId = b.RegistroTraspasoId
OPTION (RECOMPILE);

/* 1. Días entre creación y firma */
SELECT	DATEDIFF(DAY, FechaCreacion, FechaFirma) AS Dias, COUNT(*) AS Folios
FROM @Base
GROUP BY DATEDIFF(DAY, FechaCreacion, FechaFirma)
ORDER BY Dias;

/* 2. Resultado IA por día de firma (NULL = sin firma) */
SELECT	CONVERT(DATE, FechaFirma) AS DiaFirma,
		COUNT(*) AS Folios,
		SUM(CASE WHEN Resultado = 'Aceptado' THEN 1 ELSE 0 END) AS Aceptados,
		SUM(CASE WHEN Resultado = 'Rechazado' THEN 1 ELSE 0 END) AS Rechazados,
		SUM(CASE WHEN Resultado = 'Fuera' THEN 1 ELSE 0 END) AS Fuera,
		SUM(CASE WHEN Resultado IS NULL THEN 1 ELSE 0 END) AS SinValidacionIA
FROM @Base
GROUP BY CONVERT(DATE, FechaFirma)
ORDER BY DiaFirma;
GO
