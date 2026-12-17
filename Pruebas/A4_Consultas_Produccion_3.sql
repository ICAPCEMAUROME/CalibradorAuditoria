USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, tarea A.4.1. Folios que tuvieron algún rechazo de la IA (4 o 5), aunque después se corrigiera.
	NO SE LIBERA. SOLO LECTURA (producción). Sin datos personales. Misma semana que la consulta 2.	*/

SET NOCOUNT ON;

DECLARE @Base TABLE (RegistroTraspasoId INT PRIMARY KEY);

INSERT INTO @Base (RegistroTraspasoId)
SELECT RegistroTraspasoId
FROM dbo.tbl_Solicitud_RegistroTraspaso WITH (NOLOCK)
WHERE FechaCreacion >= '20261109' AND FechaCreacion < '20261116'
	AND EstatusId >= 23 AND EstatusId < 90;

/* Un renglón por folio y pantalla: último estado y si alguna vez fue rechazada */
DECLARE @Doc TABLE (RegistroTraspasoId INT, IdPantalla INT, Ultimo INT, TuvoRechazo BIT, PRIMARY KEY (RegistroTraspasoId, IdPantalla));

INSERT INTO @Doc
SELECT	RegistroTraspasoId, IdPantalla,
		MAX(CASE WHEN Orden = 1 THEN IdEstadoResultadoIA END),
		MAX(CASE WHEN IdEstadoResultadoIA IN (4, 5) THEN 1 ELSE 0 END)
FROM (
	SELECT	v.RegistroTraspasoId, v.IdPantalla, v.IdEstadoResultadoIA,
			ROW_NUMBER() OVER (PARTITION BY v.RegistroTraspasoId, v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS Orden
	FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
	INNER JOIN @Base b ON b.RegistroTraspasoId = v.RegistroTraspasoId
) x
GROUP BY RegistroTraspasoId, IdPantalla
OPTION (RECOMPILE);

/* Folios que hoy salen del universo (último estado 1 o 3) no cuentan */
DELETE FROM @Doc
WHERE RegistroTraspasoId IN (SELECT RegistroTraspasoId FROM @Doc WHERE Ultimo IN (1, 3));

/* 1. Total */
SELECT	COUNT(DISTINCT RegistroTraspasoId) AS FoliosUniverso,
		COUNT(DISTINCT CASE WHEN Ultimo IN (4, 5) THEN RegistroTraspasoId END) AS RechazadosHoy,
		COUNT(DISTINCT CASE WHEN TuvoRechazo = 1 THEN RegistroTraspasoId END) AS ConAlgunRechazo
FROM @Doc;

/* 2. Por pantalla */
SELECT IdPantalla, COUNT(*) AS FoliosConAlgunRechazo
FROM @Doc
WHERE TuvoRechazo = 1
GROUP BY IdPantalla
ORDER BY IdPantalla;
GO
