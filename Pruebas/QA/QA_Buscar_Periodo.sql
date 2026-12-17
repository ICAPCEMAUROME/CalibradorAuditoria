USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, A.4.4. Busca en desa los días con más folios para probar la muestra. SOLO LECTURA. NO SE LIBERA.
	Requiere el script 26. Cuenta los folios que la generación puede elegir (ya sin AP con riesgo, rechazos de PROCESAR ni folios de otra muestra): coincide con los indicadores de la pantalla. Devuelve por día: aceptados, rechazados y cuántos aceptados tienen Norte, Sur o Sin zona.	*/

SET NOCOUNT ON;

DECLARE @Desde DATE = '20260601', @Hasta DATE = CONVERT(DATE, GETDATE());

SELECT	CONVERT(DATE, u.FechaFirmaSolicitud) AS Dia,
		DATENAME(WEEKDAY, u.FechaFirmaSolicitud) AS DiaSemana,
		SUM(CASE WHEN u.ResultadoIA = 1 THEN 1 ELSE 0 END) AS Aceptados,
		SUM(CASE WHEN u.ResultadoIA = 2 THEN 1 ELSE 0 END) AS Rechazados,
		SUM(CASE WHEN u.ResultadoIA = 1 AND z.Descripcion = 'NORTE' THEN 1 ELSE 0 END) AS AceptadosNorte,
		SUM(CASE WHEN u.ResultadoIA = 1 AND z.Descripcion = 'SUR' THEN 1 ELSE 0 END) AS AceptadosSur,
		SUM(CASE WHEN u.ResultadoIA = 1 AND z.Descripcion IS NULL THEN 1 ELSE 0 END) AS AceptadosSinZona,
		CASE WHEN EXISTS (SELECT 1 FROM [Calibrador].[tbl_Muestra] m WHERE CONVERT(DATE, u.FechaFirmaSolicitud) BETWEEN m.PeriodoDesde AND m.PeriodoHasta)
			THEN 'Ya muestreado' ELSE '' END AS Estado
FROM [Calibrador].[Fn_UniversoMuestra](@Desde, @Hasta, 1, 1, 1) u
OUTER APPLY (SELECT TOP 1 RTRIM(cs.CveZona) AS CveZona FROM dbo.tbl_Catalogo_Sucursales cs WITH (NOLOCK)
			 WHERE RTRIM(cs.CveSucursal) = RTRIM(u.SucursalPromotor)) suc
LEFT JOIN dbo.tbl_Catalogo_Zonas z WITH (NOLOCK) ON RTRIM(z.CveZona) = suc.CveZona AND RTRIM(z.Descripcion) IN ('NORTE', 'SUR')
GROUP BY CONVERT(DATE, u.FechaFirmaSolicitud), DATENAME(WEEKDAY, u.FechaFirmaSolicitud)
ORDER BY CONVERT(DATE, u.FechaFirmaSolicitud) DESC
OPTION (RECOMPILE);
GO
