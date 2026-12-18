USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido 26021, tarea B.4.4. Prueba Spi_EvaluacionDocumento (20). Correr en DESA después de ejecutar 28 y 20, con
	una muestra generada. Todo va en una transacción que al final SE DESHACE: no deja datos.

	@IdMuestraFolio = NULL toma el primer folio sin finalizar y sin evaluaciones. Las nóminas se toman solas.
	----------------------------------------------------------------------------------------------------------------	*/
SET NOCOUNT ON;

DECLARE @IdMuestraFolio INT = NULL;
DECLARE @Coordinador INT, @Ajeno INT, @Doc TINYINT, @NoLista TINYINT, @Hallazgo SMALLINT, @Observacion TINYINT;

IF @IdMuestraFolio IS NULL
	SELECT TOP 1 @IdMuestraFolio = m.IdMuestraFolio FROM Calibrador.tbl_MuestraFolio m
	WHERE m.IdEstatusAuditoria <> 3
		AND NOT EXISTS (SELECT 1 FROM Calibrador.tbl_EvaluacionDocumento e WHERE e.IdMuestraFolio = m.IdMuestraFolio)
	ORDER BY m.IdMuestraFolio;

SELECT TOP 1 @Coordinador = Nomina FROM dbo.tbl_Usuarios WHERE PerfilUsuarioId IN (29, 30, 1) AND Activo = 1 ORDER BY PerfilUsuarioId DESC;
SELECT TOP 1 @Ajeno = u.Nomina FROM dbo.tbl_Usuarios u
WHERE u.PerfilUsuarioId = 31 AND u.Activo = 1
	AND NOT EXISTS (SELECT 1 FROM Calibrador.tbl_MuestraFolio m WHERE m.IdMuestraFolio = @IdMuestraFolio AND m.NominaAsignado = u.Nomina);

SELECT TOP 1 @Doc = d.IdDocumentoExpediente
FROM Calibrador.tbl_MuestraFolio m
CROSS APPLY Calibrador.Fn_DocumentosFolio(m.RegistroTraspasoId) d
WHERE m.IdMuestraFolio = @IdMuestraFolio AND d.EnLista = 1
ORDER BY d.Orden;

SELECT TOP 1 @NoLista = c.IdDocumentoExpediente FROM Calibrador.tbl_CatDocumentoExpediente c
WHERE NOT EXISTS (
	SELECT 1 FROM Calibrador.tbl_MuestraFolio m
	CROSS APPLY Calibrador.Fn_DocumentosFolio(m.RegistroTraspasoId) d
	WHERE m.IdMuestraFolio = @IdMuestraFolio AND d.EnLista = 1 AND d.IdDocumentoExpediente = c.IdDocumentoExpediente
)
ORDER BY c.Orden DESC;

SELECT TOP 1 @Hallazgo = IdTipoHallazgo FROM Calibrador.tbl_CatTipoHallazgo WHERE Activo = 1 ORDER BY Orden;
SELECT TOP 1 @Observacion = IdObservacionMarcaje FROM Calibrador.tbl_CatObservacionMarcaje WHERE Activo = 1 ORDER BY Orden;

SELECT '0' AS Bloque, @IdMuestraFolio AS IdMuestraFolio, IdEstatusAuditoria AS EstatusInicial, @Coordinador AS Coordinador,
	@Ajeno AS CalibradorAjeno, @Doc AS Documento, @NoLista AS DocFueraDeLista
FROM Calibrador.tbl_MuestraFolio WHERE IdMuestraFolio = @IdMuestraFolio;

BEGIN TRANSACTION;

-- A. Incorrecto sin hallazgo ni marca: Selecciona un tipo de hallazgo o marca al asesor como riesgo.
EXEC Calibrador.Spi_EvaluacionDocumento @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio,
	@p_IdDocumentoExpediente = @Doc, @p_ResultadoRevision = 0;
-- B. Marca sin observación: Selecciona la observación del marcaje.
EXEC Calibrador.Spi_EvaluacionDocumento @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio,
	@p_IdDocumentoExpediente = @Doc, @p_ResultadoRevision = 0, @p_MarcaRiesgo = 1;
-- C. Calibrador ajeno: El folio no existe o no está asignado a ti.
EXEC Calibrador.Spi_EvaluacionDocumento @p_Nomina = @Ajeno, @p_IdMuestraFolio = @IdMuestraFolio,
	@p_IdDocumentoExpediente = @Doc, @p_ResultadoRevision = 1;
-- D. Documento fuera de la lista: El documento no pertenece al expediente del folio.
EXEC Calibrador.Spi_EvaluacionDocumento @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio,
	@p_IdDocumentoExpediente = @NoLista, @p_ResultadoRevision = 1;

-- E. Incorrecto con hallazgo y marca: Evaluación guardada.
EXEC Calibrador.Spi_EvaluacionDocumento @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio,
	@p_IdDocumentoExpediente = @Doc, @p_ResultadoRevision = 0, @p_IdTipoHallazgo = @Hallazgo,
	@p_ComentarioHallazgo = 'Prueba B.4.4', @p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = @Observacion;
-- F. Se corrige a Correcto aunque mande hallazgo y marca: se ignoran
EXEC Calibrador.Spi_EvaluacionDocumento @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio,
	@p_IdDocumentoExpediente = @Doc, @p_ResultadoRevision = 1, @p_IdTipoHallazgo = @Hallazgo, @p_MarcaRiesgo = 1;

-- G. Esperado: 2 evaluaciones (la primera Vigente 0 con su marca Vigente 0; la segunda Vigente 1, sin hallazgo ni marca)
SELECT 'G' AS Bloque, e.IdEvaluacionDocumento, e.ResultadoRevision, e.IdTipoHallazgo, e.ComentarioHallazgo, e.MarcaRiesgo,
	e.Vigente, k.IdObservacionMarcaje, k.Vigente AS MarcaVigente
FROM Calibrador.tbl_EvaluacionDocumento e
LEFT JOIN Calibrador.tbl_MarcajeFolio k ON k.IdEvaluacionDocumento = e.IdEvaluacionDocumento
WHERE e.IdMuestraFolio = @IdMuestraFolio
ORDER BY e.IdEvaluacionDocumento;

-- H. Esperado: estatus 2 (En revisión) y un solo renglón EVALUAR si el folio empezó Pendiente
SELECT 'H' AS Bloque, m.IdEstatusAuditoria, b.Accion, b.IdEstatusAnterior, b.IdEstatusNuevo, b.Nomina
FROM Calibrador.tbl_MuestraFolio m
LEFT JOIN Calibrador.tbl_BitacoraEstatusFolio b ON b.IdMuestraFolio = m.IdMuestraFolio AND b.Accion = 'EVALUAR'
WHERE m.IdMuestraFolio = @IdMuestraFolio;

-- I. Finalizado: El folio ya está finalizado. Solo se puede consultar.
UPDATE Calibrador.tbl_MuestraFolio SET IdEstatusAuditoria = 3 WHERE IdMuestraFolio = @IdMuestraFolio;
EXEC Calibrador.Spi_EvaluacionDocumento @p_Nomina = @Coordinador, @p_IdMuestraFolio = @IdMuestraFolio,
	@p_IdDocumentoExpediente = @Doc, @p_ResultadoRevision = 1;

IF @@TRANCOUNT > 0
	ROLLBACK TRANSACTION;
