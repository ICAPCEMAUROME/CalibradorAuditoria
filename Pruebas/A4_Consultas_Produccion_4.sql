USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, tarea A.4.1. Folios cancelados (EstatusId >= 90) cuyo último resultado de IA quedó rechazado.
	NO SE LIBERA. SOLO LECTURA (producción). Sin datos personales. Misma semana que las consultas 2 y 3.	*/

SET NOCOUNT ON;

SELECT	b.EstatusId,
		x.IdEstadoResultadoIA AS Estado,
		x.IdPantalla,
		COUNT(*) AS Folios
FROM dbo.tbl_Solicitud_RegistroTraspaso b WITH (NOLOCK)
INNER JOIN (
	SELECT	v.RegistroTraspasoId, v.IdPantalla, v.IdEstadoResultadoIA,
			ROW_NUMBER() OVER (PARTITION BY v.RegistroTraspasoId, v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS Orden
	FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
) x ON x.RegistroTraspasoId = b.RegistroTraspasoId AND x.Orden = 1
WHERE b.FechaCreacion >= '20261109' AND b.FechaCreacion < '20261116'
	AND b.EstatusId >= 90
	AND x.IdEstadoResultadoIA IN (4, 5)
GROUP BY b.EstatusId, x.IdEstadoResultadoIA, x.IdPantalla
ORDER BY b.EstatusId, x.IdPantalla
OPTION (RECOMPILE);
GO
