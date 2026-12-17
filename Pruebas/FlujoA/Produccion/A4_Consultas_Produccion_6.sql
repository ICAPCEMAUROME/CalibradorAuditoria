USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, tarea A.4.3. Exclusiones de la muestra (SPEC §6, paso 2): marca de riesgo del AP y rechazos PROCESAR.
	NO SE LIBERA. SOLO LECTURA (producción). Sin datos personales: solo conteos. Misma semana que las consultas 2 a 5.	*/

SET NOCOUNT ON;

/* 1. Columnas de la tabla de marcas de riesgo */
SELECT c.name AS Columna, TYPE_NAME(c.user_type_id) AS Tipo, c.is_nullable AS Nulos
FROM sys.columns c
WHERE c.object_id = OBJECT_ID('dbo.tbl_Investigacion_PromotorRiesgo')
ORDER BY c.column_id;

/* 2. Cuántas marcas hay y cuántas vigentes hoy (FechaVigencia >= hoy) */
SELECT	COUNT(*) AS Marcas,
		COUNT(DISTINCT Nomina) AS Promotores,
		SUM(CASE WHEN FechaVigencia >= CONVERT(DATE, GETDATE()) THEN 1 ELSE 0 END) AS VigentesHoy,
		MIN(FechaVigencia) AS VigenciaMasAntigua,
		MAX(FechaVigencia) AS VigenciaMasReciente
FROM dbo.tbl_Investigacion_PromotorRiesgo WITH (NOLOCK);

/* 3. Folios concluidos de la semana y cuántos quedarían excluidos por cada regla */
DECLARE @Base TABLE (RegistroTraspasoId INT PRIMARY KEY, Nomina INT);

INSERT INTO @Base (RegistroTraspasoId, Nomina)
SELECT RegistroTraspasoId, UsuarioCreacion
FROM dbo.tbl_Solicitud_RegistroTraspaso WITH (NOLOCK)
WHERE FechaCreacion >= '20261109' AND FechaCreacion < '20261116' AND EstatusId >= 23 AND EstatusId < 90;

SELECT	(SELECT COUNT(*) FROM @Base) AS FoliosSemana,
		(SELECT COUNT(*) FROM @Base b WHERE EXISTS (SELECT 1 FROM dbo.tbl_Investigacion_PromotorRiesgo r WITH (NOLOCK)
													WHERE r.Nomina = b.Nomina AND r.FechaVigencia >= CONVERT(DATE, GETDATE()))) AS ConMarcaVigenteHoy,
		(SELECT COUNT(*) FROM @Base b WHERE EXISTS (SELECT 1 FROM dbo.tbl_Investigacion_PromotorRiesgo r WITH (NOLOCK)
													WHERE r.Nomina = b.Nomina AND r.FechaVigencia >= '20261109')) AS ConMarcaVigenteEnLaSemana,
		(SELECT COUNT(*) FROM @Base b WHERE EXISTS (SELECT 1 FROM dbo.tbl_PROCESAR_RespuestaOP10 p WITH (NOLOCK)
													WHERE p.RegistroTraspasoId = b.RegistroTraspasoId AND p.ResultadoOperacion = '02'
													  AND RTRIM(p.IdMotivos) IN ('026', '027', '494'))) AS RechazoProcesarRegistro,
		(SELECT COUNT(*) FROM @Base b WHERE EXISTS (SELECT 1 FROM dbo.tbl_Procesar_RespuestaCertificadoTraspasos p WITH (NOLOCK)
													WHERE p.RegistroTraspasoId = b.RegistroTraspasoId AND p.codigoRespuesta = '02'
													  AND RTRIM(p.Motivo) IN ('026', '027', '494'))) AS RechazoProcesarTraspaso;
GO
