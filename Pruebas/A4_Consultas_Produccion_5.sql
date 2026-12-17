USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, tarea A.4.1. Folios cancelados por la IA (DEC-A19): cuántos son, si tienen firma y
	si traen documentos en estado 1 o 3. NO SE LIBERA. SOLO LECTURA (producción). Sin datos personales.	*/

SET NOCOUNT ON;

SELECT	CONVERT(DATE, r.FechaCreacion) AS DiaCreacion,
		COUNT(*) AS Cancelados,
		SUM(CASE WHEN f.Fecha IS NULL THEN 1 ELSE 0 END) AS SinFirma,
		SUM(r.Tiene1) AS ConEstado1,
		SUM(r.Tiene3) AS ConEstado3
FROM (
	SELECT	s.RegistroTraspasoId, s.FechaCreacion,
			MAX(CASE WHEN x.IdEstadoResultadoIA = 1 THEN 1 ELSE 0 END) AS Tiene1,
			MAX(CASE WHEN x.IdEstadoResultadoIA = 3 THEN 1 ELSE 0 END) AS Tiene3
	FROM dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
	INNER JOIN (
		SELECT	v.RegistroTraspasoId, v.IdEstadoResultadoIA,
				ROW_NUMBER() OVER (PARTITION BY v.RegistroTraspasoId, v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS Orden
		FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
	) x ON x.RegistroTraspasoId = s.RegistroTraspasoId AND x.Orden = 1
	WHERE s.FechaCreacion >= '20261109' AND s.FechaCreacion < '20261116' AND s.EstatusId = 91
	GROUP BY s.RegistroTraspasoId, s.FechaCreacion
	HAVING MAX(CASE WHEN x.IdEstadoResultadoIA = 5 THEN 1 ELSE 0 END) = 1
) r
OUTER APPLY (
	SELECT MAX(g.Fecha) AS Fecha
	FROM dbo.tbl_Bitacora_GeolocalizacionFirmas g WITH (NOLOCK)
	WHERE g.RegistroTraspasoId = r.RegistroTraspasoId AND g.ClaveDocumento = '01'
) f
GROUP BY CONVERT(DATE, r.FechaCreacion)
ORDER BY DiaCreacion
OPTION (RECOMPILE);
GO
