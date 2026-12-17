USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, A.4.4. Generar muestra. SOLO DESA. NO SE LIBERA.
	Requiere los scripts 26 y 09 a 13. Cada caso corre dentro de una transacción que se revierte: no deja muestras.
	Cambiar @Nomina (perfil 1, 29 o 30), @NominaCalibrador (perfil 31) y los periodos con datos reales de desa.
	  @Un_Dia   : un día entre semana con folios
	  @Varios   : un rango de 3 días seguidos con folios (ideal viernes a domingo; si no hay, 3 días cualquiera)
	El resultado de cada caso trae "Esperado". Como la selección es al azar, se compara lo que no puede variar.	*/

SET NOCOUNT ON;

DECLARE @Nomina INT = 8469, @NominaCalibrador INT = 22223;
DECLARE @Un_Dia_Desde VARCHAR(8) = '20260903', @Un_Dia_Hasta VARCHAR(8) = '20260903';
DECLARE @Varios_Desde VARCHAR(8) = '20260901', @Varios_Hasta VARCHAR(8) = '20260907';

/* ---------- Verificaciones que se usan después de cada generación ---------- */
/* 1. Un día, configuración predeterminada 40/40 */
BEGIN TRANSACTION;
UPDATE [Calibrador].[tbl_ConfiguracionMuestra] SET FechaRegistro = DATEADD(DAY, -1, FechaRegistro) WHERE FechaRegistro >= CONVERT(DATE, GETDATE());

EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Un_Dia_Desde, @p_FechaHasta = @Un_Dia_Hasta;
-- Esperado: EjecucionCorrecta 1 y 'Muestra generada con 80 folios (40 aceptados y 40 rechazados).' si el día tiene folios
-- suficientes; si no, 'Muestra generada con N de 80 folios: en el periodo solo había ... disponibles.'

DECLARE @M1 INT = (SELECT MAX(IdMuestra) FROM [Calibrador].[tbl_Muestra]);

-- Revisión: cantidades, sin repetidos, sin excluidos, bitácora y estatus
SELECT	'Revisión 1' AS Revision,
		COUNT(*) AS Folios,
		SUM(CASE WHEN ResultadoIA = 1 THEN 1 ELSE 0 END) AS Aceptados,
		SUM(CASE WHEN ResultadoIA = 2 THEN 1 ELSE 0 END) AS Rechazados,
		COUNT(*) - COUNT(DISTINCT RegistroTraspasoId) AS Repetidos,											-- esperado 0
		SUM(CASE WHEN IdEstatusAuditoria <> 1 OR NominaAsignado IS NOT NULL THEN 1 ELSE 0 END) AS NoPendientes,	-- esperado 0
		(SELECT COUNT(*) FROM [Calibrador].[tbl_BitacoraEstatusFolio] b INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = b.IdMuestraFolio
			WHERE f.IdMuestra = @M1 AND b.Accion = 'GENERAR') AS RenglonesBitacora,								-- esperado = Folios
		(SELECT COUNT(*) FROM [Calibrador].[tbl_MuestraFolio] f
			WHERE f.IdMuestra = @M1
			  AND EXISTS (SELECT 1 FROM dbo.tbl_Investigacion_PromotorRiesgo r WHERE r.Nomina = f.NominaAP AND r.FechaVigencia >= CONVERT(DATE, GETDATE()))) AS ConAPDeRiesgo	-- esperado 0
FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M1;

-- Zona de los aceptados (esperado: Norte y Sur parecidos; Sin zona proporcional a lo que había)
SELECT 'Zona de los aceptados' AS Revision, ISNULL(CveZona, 'Sin zona') AS Zona, COUNT(*) AS Folios
FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M1 AND ResultadoIA = 1 GROUP BY CveZona;

-- Un rechazado por tipo (esperado: cada tipo con rechazos aparece una vez en IdPantallaRechazo; los demás NULL)
SELECT 'Tipos de rechazo' AS Revision, IdPantallaRechazo, COUNT(*) AS Folios
FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M1 AND ResultadoIA = 2 GROUP BY IdPantallaRechazo ORDER BY IdPantallaRechazo;

/* 2. Los mismos días otra vez. Esperado: 'El periodo incluye días que ya se muestrearon: dd/mm/yyyy.' */
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Un_Dia_Desde, @p_FechaHasta = @Un_Dia_Hasta;

-- Y el indicador de ese día ya no deja generar (esperado PeriodoDisponible 0, PuedeGenerar 0)
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Un_Dia_Desde, @p_FechaHasta = @Un_Dia_Hasta;
ROLLBACK TRANSACTION;

/* 3. Varios días, 40/40. Esperado por día (3 días): aceptados 14/13/13 y rechazados 13/14/13 si hay folios de sobra */
BEGIN TRANSACTION;
UPDATE [Calibrador].[tbl_ConfiguracionMuestra] SET FechaRegistro = DATEADD(DAY, -1, FechaRegistro) WHERE FechaRegistro >= CONVERT(DATE, GETDATE());

EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Varios_Desde, @p_FechaHasta = @Varios_Hasta;

DECLARE @M3 INT = (SELECT MAX(IdMuestra) FROM [Calibrador].[tbl_Muestra]);
SELECT	CONVERT(VARCHAR(10), FechaFirmaSolicitud, 103) AS Dia,
		SUM(CASE WHEN ResultadoIA = 1 THEN 1 ELSE 0 END) AS Aceptados,
		SUM(CASE WHEN ResultadoIA = 2 THEN 1 ELSE 0 END) AS Rechazados
FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M3
GROUP BY CONVERT(VARCHAR(10), FechaFirmaSolicitud, 103), CONVERT(DATE, FechaFirmaSolicitud) ORDER BY CONVERT(DATE, FechaFirmaSolicitud);
ROLLBACK TRANSACTION;

/* 4. Pocos folios: se pide mucho más de lo que hay. Esperado: la muestra sale con lo que haya y el mensaje nombra solo lo que no alcanzó */
BEGIN TRANSACTION;
UPDATE [Calibrador].[tbl_ConfiguracionMuestra] SET FechaRegistro = DATEADD(DAY, -1, FechaRegistro) WHERE FechaRegistro >= CONVERT(DATE, GETDATE());
INSERT INTO [Calibrador].[tbl_ConfiguracionMuestra] (IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados, PeriodoDesde, PeriodoHasta, NominaRegistro)
VALUES (1, 1, 5000, 5000, CONVERT(DATE, @Un_Dia_Desde, 112), CONVERT(DATE, @Un_Dia_Hasta, 112), @Nomina);

EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Un_Dia_Desde, @p_FechaHasta = @Un_Dia_Hasta;
ROLLBACK TRANSACTION;

/* 5. Entradas inválidas. Esperado, en orden (EjecucionCorrecta 0 y este Mensaje): */
-- 'Tu perfil no permite generar la muestra.'
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @NominaCalibrador, @p_FechaDesde = @Un_Dia_Desde, @p_FechaHasta = @Un_Dia_Hasta;
-- 'Selecciona la fecha desde y la fecha hasta.'
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Un_Dia_Desde;
-- 'La fecha desde no puede ser mayor que la fecha hasta.'
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Un_Dia_Hasta, @p_FechaHasta = '20200101';
-- 'No se pueden consultar fechas futuras.'
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Un_Dia_Desde, @p_FechaHasta = '29991231';
-- 'No hay folios disponibles en el periodo para generar la muestra.' (un día sin folios, por ejemplo hoy o uno de hace años)
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = '20200101', @p_FechaHasta = '20200101';

SELECT 'Nada quedó guardado' AS Revision, (SELECT COUNT(*) FROM [Calibrador].[tbl_Muestra] WHERE PeriodoDesde IN ('2020-01-01')) AS MuestrasDe2020;	-- esperado 0
GO

/* 6. Dos generaciones a la vez (manual, dos ventanas de SSMS con una nómina de coordinador):
	  Ventana 1:  BEGIN TRANSACTION;  EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = <n>, @p_FechaDesde = '<d>', @p_FechaHasta = '<d>';   (NO cerrar la transacción)
	  Ventana 2:  EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = <n>, @p_FechaDesde = '<d>', @p_FechaHasta = '<d>';
	  Esperado en la ventana 2: 'Otro usuario está generando una muestra. Intenta de nuevo en unos segundos.'
	  Ventana 1:  ROLLBACK TRANSACTION;  (si ejecutó bien, la muestra se deshace)	*/
