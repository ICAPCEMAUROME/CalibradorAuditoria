/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador › Auditoría — tarea D.4 (lógica real del reporte). Solo desa; no se libera.
	Necesita	: una muestra generada (script 25 ya ejecutado).
	Uso			: ejecutar cada bloque por separado. El bloque 2 escribe dentro de una transacción y la deshace.
				  Ajustar @Nomina a un usuario con perfil 1, 29 o 30.
	----------------------------------------------------------------------------------------------------------------	*/
USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
SET ARITHABORT ON
GO

/* ================================ 1. Filtros y conteos (no escribe) ================================ */
DECLARE @Nomina INT = 8469;

-- Contra estos conteos: TotalRegistros del primer EXEC = suma de todo; el de estatus 3 = su renglón
SELECT IdEstatusAuditoria, COUNT(*) AS Folios
FROM Calibrador.tbl_MuestraFolio
GROUP BY IdEstatusAuditoria
ORDER BY IdEstatusAuditoria;

EXEC Calibrador.Sps_ReporteAuditorias @p_Nomina = @Nomina;											-- muestra más reciente primero
EXEC Calibrador.Sps_ReporteAuditorias @p_Nomina = @Nomina, @p_IdEstatusAuditoria = 3;				-- solo Finalizado
EXEC Calibrador.Sps_ReporteAuditorias @p_Nomina = @Nomina, @p_Observaciones = 'Rechazado';			-- solo Rechazado
EXEC Calibrador.Sps_ReporteAuditorias @p_Nomina = @Nomina, @p_Modo = 2, @p_OrdenarPor = 'NSS', @p_Descendente = 0;	-- todo
EXEC Calibrador.Sps_ReporteAuditorias @p_Nomina = @Nomina, @p_Observaciones = 'Otro';				-- La observación no es válida.
EXEC Calibrador.Sps_ReporteAuditorias @p_Nomina = 0;												-- Tu perfil no tiene acceso...
GO

/* ================================ 2. Observaciones, un caso por folio (se deshace) ================================ */
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @Nomina INT = 8469;

DECLARE @Caso TABLE (
	Caso				CHAR(1) PRIMARY KEY,
	IdMuestraFolio		INT,
	RegistroTraspasoId	INT,
	Descripcion			VARCHAR(80),
	Esperado			VARCHAR(10)
);

-- Seis folios con documentos, de los más recientes
;WITH Folios AS (
	SELECT TOP 6 f.IdMuestraFolio, f.RegistroTraspasoId, ROW_NUMBER() OVER (ORDER BY f.IdMuestraFolio DESC) AS n
	FROM Calibrador.tbl_MuestraFolio f
	WHERE EXISTS (SELECT 1 FROM Calibrador.Fn_DocumentosFolio(f.RegistroTraspasoId) d WHERE d.EnLista = 1)
	ORDER BY f.IdMuestraFolio DESC
)
INSERT INTO @Caso (Caso, IdMuestraFolio, RegistroTraspasoId, Descripcion, Esperado)
SELECT v.Caso, f.IdMuestraFolio, f.RegistroTraspasoId, v.Descripcion, v.Esperado
FROM Folios f
INNER JOIN (VALUES
	(1, 'A', 'Sin evaluaciones ni respuesta',					NULL),
	(2, 'B', 'Un documento Incorrecto',							'Rechazado'),
	(3, 'C', 'Todo Correcto y geo No, sin finalizar',			'Aceptado'),
	(4, 'D', 'Falta un documento, geo No',						NULL),
	(5, 'E', 'Todo Correcto con marca de geolocalización',		'Rechazado'),
	(6, 'F', 'Finalizado, todo Correcto y geo No',				'Aceptado')
) v (n, Caso, Descripcion, Esperado)
	ON v.n = f.n;

BEGIN TRANSACTION;

	UPDATE Calibrador.tbl_EvaluacionDocumento SET Vigente = 0 WHERE IdMuestraFolio IN (SELECT IdMuestraFolio FROM @Caso);
	UPDATE Calibrador.tbl_MarcajeFolio SET Vigente = 0 WHERE IdMuestraFolio IN (SELECT IdMuestraFolio FROM @Caso);

	UPDATE f
	SET RespuestaRiesgoGeo	= CASE c.Caso WHEN 'A' THEN NULL WHEN 'E' THEN 1 ELSE 0 END,
		IdEstatusAuditoria	= CASE c.Caso WHEN 'A' THEN 1 WHEN 'F' THEN 3 ELSE 2 END
	FROM Calibrador.tbl_MuestraFolio f
	INNER JOIN @Caso c
		ON c.IdMuestraFolio = f.IdMuestraFolio;

	-- Todos los documentos Correctos en C, D, E y F
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, NominaEvalua)
	SELECT c.IdMuestraFolio, d.IdDocumentoExpediente, 1, @Nomina
	FROM @Caso c
	CROSS APPLY Calibrador.Fn_DocumentosFolio(c.RegistroTraspasoId) d
	WHERE c.Caso IN ('C', 'D', 'E', 'F')
		AND d.EnLista = 1;

	-- D: se le quita una
	UPDATE TOP (1) Calibrador.tbl_EvaluacionDocumento
	SET Vigente = 0
	WHERE IdMuestraFolio = (SELECT IdMuestraFolio FROM @Caso WHERE Caso = 'D')
		AND Vigente = 1;

	-- B: un documento Incorrecto con hallazgo
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, IdTipoHallazgo, NominaEvalua)
	SELECT TOP 1 c.IdMuestraFolio, d.IdDocumentoExpediente, 0, (SELECT TOP 1 IdTipoHallazgo FROM Calibrador.tbl_CatTipoHallazgo), @Nomina
	FROM @Caso c
	CROSS APPLY Calibrador.Fn_DocumentosFolio(c.RegistroTraspasoId) d
	WHERE c.Caso = 'B'
		AND d.EnLista = 1;

	-- E: marca de geolocalización
	INSERT INTO Calibrador.tbl_MarcajeFolio (IdMuestraFolio, IdDocumentoEvidencia, IdObservacionMarcaje, NominaRegistra)
	SELECT TOP 1 c.IdMuestraFolio, d.IdDocumentoExpediente, (SELECT TOP 1 IdObservacionMarcaje FROM Calibrador.tbl_CatObservacionMarcaje), @Nomina
	FROM @Caso c
	CROSS APPLY Calibrador.Fn_DocumentosFolio(c.RegistroTraspasoId) d
	WHERE c.Caso = 'E'
		AND d.EnLista = 1;

	-- Lo esperado, para comparar por folio contra el reporte
	SELECT c.Caso, f.FolioSolicitud, c.Descripcion, ISNULL(c.Esperado, '(vacío)') AS ObservacionesEsperadas
	FROM @Caso c
	INNER JOIN Calibrador.tbl_MuestraFolio f
		ON f.IdMuestraFolio = c.IdMuestraFolio
	ORDER BY c.Caso;

	EXEC Calibrador.Sps_ReporteAuditorias @p_Nomina = @Nomina, @p_Modo = 2, @p_OrdenarPor = 'PeriodoMuestra';
	EXEC Calibrador.Sps_ReporteAuditorias @p_Nomina = @Nomina, @p_Modo = 2, @p_Observaciones = 'Aceptado';	-- están C y F; no A, B, D ni E

ROLLBACK TRANSACTION;

SELECT @@TRANCOUNT AS TransaccionesAbiertas;	-- 0
GO
