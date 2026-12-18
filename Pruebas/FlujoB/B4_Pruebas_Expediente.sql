USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido 26021, tarea B.4.2. Prueba Fn_DocumentosFolio (28), Sps_ExpedienteAuditoria (17) y Sps_ArchivoExpediente
	(18) con folios reales. SOLO LECTURA. Correr en DESA, después de ejecutar 28, 17 y 18, con una muestra generada.

	@IdMuestraFolio = NULL toma el primer folio de la muestra con documentos rechazados. Las nóminas se toman solas.
	El expediente trae nombres: tápalos antes de compartir la salida.
	----------------------------------------------------------------------------------------------------------------	*/
SET NOCOUNT ON;

DECLARE @IdMuestraFolio INT = null;

IF OBJECT_ID('tempdb..#D') IS NOT NULL DROP TABLE #D;

SELECT m.IdMuestraFolio, m.ResultadoIA AS ResultadoFolio, m.NominaAsignado, d.*
INTO #D
FROM Calibrador.tbl_MuestraFolio m
OUTER APPLY Calibrador.Fn_DocumentosFolio(m.RegistroTraspasoId) d;

----------------------------------------------------------------------------------------------------------------------
-- 1. CONSISTENCIA: los tres conteos deben dar 0
----------------------------------------------------------------------------------------------------------------------
SELECT '1' AS Bloque,
	COUNT(*)																AS FoliosEnMuestra,
	SUM(CASE WHEN Listados = 0 THEN 1 ELSE 0 END)							AS SinDocumentos,
	SUM(CASE WHEN ResultadoFolio = 2 AND Rechazados = 0 THEN 1 ELSE 0 END)	AS RechazadosSinDocumentoRechazado,
	SUM(CASE WHEN ResultadoFolio = 1 AND Rechazados > 0 THEN 1 ELSE 0 END)	AS AceptadosConDocumentoRechazado
FROM (
	SELECT IdMuestraFolio, ResultadoFolio,
		SUM(CASE WHEN EnLista = 1 THEN 1 ELSE 0 END)				AS Listados,
		SUM(CASE WHEN ResultadoIA = 'Rechazado' THEN 1 ELSE 0 END)	AS Rechazados
	FROM #D
	GROUP BY IdMuestraFolio, ResultadoFolio
) x;

----------------------------------------------------------------------------------------------------------------------
-- 2. QUÉ DIAGNÓSTICO VE EL CALIBRADOR EN LOS RECHAZADOS (sin datos personales). Ninguno debería sonar a aceptado
----------------------------------------------------------------------------------------------------------------------
SELECT '2' AS Bloque, d.NombreCorto, c.Texto, COUNT(*) AS Documentos
FROM #D d
CROSS APPLY (
	SELECT CASE
		WHEN CHARINDEX('Detalle:', d.DiagnosticoIA) > 0 THEN LEFT(d.DiagnosticoIA, CHARINDEX('Detalle:', d.DiagnosticoIA) + 7)
		WHEN CHARINDEX('(', d.DiagnosticoIA) > 0 THEN LEFT(d.DiagnosticoIA, CHARINDEX('(', d.DiagnosticoIA) - 1)
		ELSE LEFT(d.DiagnosticoIA, 120)
	END AS Texto
) c
WHERE d.ResultadoIA = 'Rechazado'
GROUP BY d.NombreCorto, c.Texto
ORDER BY d.NombreCorto, Documentos DESC;

----------------------------------------------------------------------------------------------------------------------
-- 3. EXPEDIENTE Y ARCHIVO DE UN FOLIO
----------------------------------------------------------------------------------------------------------------------
IF @IdMuestraFolio IS NULL
	SELECT TOP 1 @IdMuestraFolio = IdMuestraFolio FROM #D WHERE ResultadoIA = 'Rechazado' ORDER BY IdMuestraFolio;

DECLARE @Coordinador INT, @Ajeno INT, @Listado TINYINT, @Apoyo TINYINT, @NoVisible TINYINT;

SELECT TOP 1 @Coordinador = Nomina FROM dbo.tbl_Usuarios WHERE PerfilUsuarioId IN (29, 30, 1) AND Activo = 1 ORDER BY PerfilUsuarioId DESC;
SELECT TOP 1 @Ajeno = u.Nomina FROM dbo.tbl_Usuarios u
WHERE u.PerfilUsuarioId = 31 AND u.Activo = 1
	AND NOT EXISTS (SELECT 1 FROM #D d WHERE d.IdMuestraFolio = @IdMuestraFolio AND d.NominaAsignado = u.Nomina);

SELECT TOP 1 @Listado = IdDocumentoExpediente FROM #D WHERE IdMuestraFolio = @IdMuestraFolio AND EnLista = 1 ORDER BY Orden;
SELECT TOP 1 @Apoyo = IdDocumentoExpediente FROM #D WHERE IdMuestraFolio = @IdMuestraFolio AND EnLista = 0 ORDER BY Orden;
SELECT TOP 1 @NoVisible = c.IdDocumentoExpediente FROM Calibrador.tbl_CatDocumentoExpediente c
WHERE NOT EXISTS (SELECT 1 FROM #D d WHERE d.IdMuestraFolio = @IdMuestraFolio AND d.IdDocumentoExpediente = c.IdDocumentoExpediente)
ORDER BY c.Orden DESC;

SELECT '3' AS Bloque, @IdMuestraFolio AS IdMuestraFolio, @Coordinador AS Coordinador, @Ajeno AS CalibradorAjeno,
	@Listado AS DocListado, @Apoyo AS DocApoyo, @NoVisible AS DocNoVisible;

-- 3a. Expediente completo (7 resultados): encabezado real, documentos y archivos del visor
EXEC Calibrador.Sps_ExpedienteAuditoria @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio;

-- 3b. Debe responder: El folio no existe o no está asignado a ti.
EXEC Calibrador.Sps_ArchivoExpediente @p_Nomina = @Ajeno, @p_IdMuestraFolio = @IdMuestraFolio, @p_IdDocumentoExpediente = @Listado;

-- 3c. Debe responder OK con el RegistroTraspasoId del folio
EXEC Calibrador.Sps_ArchivoExpediente @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio, @p_IdDocumentoExpediente = @Listado;

-- 3d. Apoyo que no está en la lista (NULL en el bloque 3 = este folio no tiene; entonces responde "no pertenece")
EXEC Calibrador.Sps_ArchivoExpediente @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio, @p_IdDocumentoExpediente = @Apoyo;

-- 3e. Debe responder: El documento no pertenece al expediente del folio.
EXEC Calibrador.Sps_ArchivoExpediente @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio, @p_IdDocumentoExpediente = @NoVisible;

-- 3f. Datos capturados (B.4.3): CURP Datos, INE Anv - Datos y domicilio. Si el folio no lo tiene: "no pertenece"
EXEC Calibrador.Sps_DatosCapturadosDocumento @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio, @p_IdDocumentoExpediente = 2;
EXEC Calibrador.Sps_DatosCapturadosDocumento @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio, @p_IdDocumentoExpediente = 6;
EXEC Calibrador.Sps_DatosCapturadosDocumento @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio, @p_IdDocumentoExpediente = 8;

-- 3g. Contra qué comparar el 3f
SELECT '3g' AS Bloque, s.CURPTrabajador, p.Nombre, p.ApellidoPaterno, p.ApellidoMaterno, p.FechaNacimiento
FROM Calibrador.tbl_MuestraFolio m
INNER JOIN dbo.tbl_Solicitud_RegistroTraspaso s ON s.RegistroTraspasoId = m.RegistroTraspasoId
LEFT JOIN dbo.tbl_Solicitud_RegistroTraspaso_DatosParticulares p ON p.RegistroTraspasoId = m.RegistroTraspasoId
WHERE m.IdMuestraFolio = @IdMuestraFolio;

DROP TABLE #D;
