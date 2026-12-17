USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, A.4.1. Indicadores contra un conteo manual. SOLO DESA. NO SE LIBERA.
	Requiere los scripts 26 y 09. Los indicadores ya no cuentan los folios excluidos (AP con riesgo, PROCESAR, ya muestreados). La parte 3 inserta una muestra dentro de una transacción y la revierte.
	Cambiar @Nomina (un usuario con perfil 1, 29 o 30) y el periodo de una semana con datos.	*/

SET NOCOUNT ON;

DECLARE @Nomina INT = 8469, @Desde DATE = '20260903', @Hasta DATE = '20260903';
DECLARE @D VARCHAR(8) = CONVERT(VARCHAR(8), @Desde, 112), @H VARCHAR(8) = CONVERT(VARCHAR(8), @Hasta, 112);

/* 1. Conteo manual (escrito aparte de la función). Debe coincidir con RS2 de la parte 2 */
IF OBJECT_ID('tempdb..#Folios') IS NOT NULL DROP TABLE #Folios;

SELECT s.RegistroTraspasoId, s.EstatusId
INTO #Folios
FROM dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
WHERE s.FechaCreacion >= DATEADD(DAY, -30, CONVERT(DATETIME, @Desde))
	AND (s.EstatusId BETWEEN 23 AND 89 OR s.EstatusId = 91)
	AND ISNULL(s.IdOrigenTramite, 1) IN (1, 2)
	-- exclusiones: AP con riesgo vigente, rechazo PROCESAR 026/027/494, folio ya en una muestra
	AND NOT EXISTS (SELECT 1 FROM dbo.tbl_Investigacion_PromotorRiesgo r WITH (NOLOCK) WHERE r.Nomina = s.UsuarioCreacion AND r.FechaVigencia >= CONVERT(DATE, GETDATE()))
	AND NOT EXISTS (SELECT 1 FROM dbo.tbl_PROCESAR_RespuestaOP10 p WITH (NOLOCK) WHERE p.RegistroTraspasoId = s.RegistroTraspasoId AND p.ResultadoOperacion = '02' AND LTRIM(RTRIM(p.IdMotivos)) IN ('026', '027', '494'))
	AND NOT EXISTS (SELECT 1 FROM dbo.tbl_Procesar_RespuestaCertificadoTraspasos p WITH (NOLOCK) WHERE p.RegistroTraspasoId = s.RegistroTraspasoId AND p.codigoRespuesta = '02' AND LTRIM(RTRIM(p.Motivo)) IN ('026', '027', '494'))
	AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_MuestraFolio] mf WHERE mf.RegistroTraspasoId = s.RegistroTraspasoId)
	AND CONVERT(DATE, ISNULL((SELECT MAX(g.Fecha) FROM dbo.tbl_Bitacora_GeolocalizacionFirmas g WITH (NOLOCK)
								WHERE g.RegistroTraspasoId = s.RegistroTraspasoId AND g.ClaveDocumento = '01'),
							s.FechaCreacion)) BETWEEN @Desde AND @Hasta;

;WITH Ultimo AS (
	SELECT v.RegistroTraspasoId, v.IdEstadoResultadoIA AS Estado
	FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
	INNER JOIN #Folios f ON f.RegistroTraspasoId = v.RegistroTraspasoId
	WHERE NOT EXISTS (SELECT 1 FROM ValidacionIA.tbl_ValidacionIA n WITH (NOLOCK)
						WHERE n.RegistroTraspasoId = v.RegistroTraspasoId AND n.IdPantalla = v.IdPantalla
							AND n.IdValidacionIA > v.IdValidacionIA)
), Folio AS (
	SELECT	f.RegistroTraspasoId, f.EstatusId,
			SUM(CASE WHEN u.Estado IN (2, 4, 5) THEN 0 ELSE 1 END) AS Fuera,
			SUM(CASE WHEN u.Estado IN (4, 5) THEN 1 ELSE 0 END) AS Rechazados,
			SUM(CASE WHEN u.Estado = 5 THEN 1 ELSE 0 END) AS Definitivos
	FROM #Folios f
	INNER JOIN Ultimo u ON u.RegistroTraspasoId = f.RegistroTraspasoId
	GROUP BY f.RegistroTraspasoId, f.EstatusId
)
SELECT	COUNT(*) AS Validados,
		SUM(CASE WHEN Rechazados = 0 THEN 1 ELSE 0 END) AS Aceptados,
		SUM(CASE WHEN Rechazados > 0 THEN 1 ELSE 0 END) AS Rechazados,
		SUM(CASE WHEN EstatusId = 91 THEN 1 ELSE 0 END) AS DeEllosCancelados
FROM Folio
WHERE Fuera = 0 AND (EstatusId <> 91 OR Definitivos > 0);

/* 2. SP. Ver el tiempo en la pestaña Mensajes */


SET STATISTICS TIME ON;
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @D, @p_FechaHasta = @H;
SET STATISTICS TIME OFF;

-- Un solo origen: APK + UEAP debe sumar el total de arriba
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @D, @p_FechaHasta = @H, @p_IncluyeUEAP = 0;
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @D, @p_FechaHasta = @H, @p_IncluyeAPK = 0;

/* 3. Días usados: esperado PeriodoDisponible 0, PuedeGenerar 0, aviso y RS3 con los dos primeros días del periodo */
BEGIN TRANSACTION;

INSERT INTO [Calibrador].[tbl_Muestra]
	(IdConfiguracionMuestra, PeriodoDesde, PeriodoHasta, IncluyeAPK, IncluyeUEAP,
	 AceptadosSolicitados, RechazadosSolicitados, NominaGenera, FechaGeneracion)
VALUES (NULL, @Desde, DATEADD(DAY, 1, @Desde), 1, 1, 40, 40, @Nomina, GETDATE());

EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @D, @p_FechaHasta = @H;

ROLLBACK TRANSACTION;

/* 4. Sin fechas: cifras NULL y solo el calendario */
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina;
GO
