/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador › Auditoría — tarea D.4.3 (marcas de Auditoría en Consulta general). Solo desa.
	Necesita	: folios de una muestra con marcas vigentes (se ponen desde el portal: marcar al asesor en un documento
				  o en Geolocalización). Idealmente un folio con dos marcas de la misma observación y otra distinta.
	Uso			: solo lee. No se envuelve en transacción: el SP consulta SAFRETCA y pediría transacción distribuida.
	Antes		: ANTES de ejecutar el script 32, exportar a Excel en Consulta general un rango de fechas que incluya
				  folios marcados y guardarlo fuera del repo (trae datos personales). Después del script, exportar el
				  mismo rango: solo cambian Folio marcado y Observaciones marcaje, y solo en los folios del bloque 1.
	----------------------------------------------------------------------------------------------------------------	*/
USE [ICAP_Afiliacion]
GO

/* ================================ 1. Folios con marca vigente de Auditoría ================================ */
SELECT
	f.FolioSolicitud,
	c.ObservacionMarcaje,
	CASE WHEN k.IdEvaluacionDocumento IS NULL THEN 'Geolocalización' ELSE 'Documento' END	AS Origen,
	CONVERT(VARCHAR(10), f.FechaFirmaSolicitud, 103)										AS FechaFirma
FROM Calibrador.tbl_MarcajeFolio k
INNER JOIN Calibrador.tbl_MuestraFolio f
	ON f.IdMuestraFolio = k.IdMuestraFolio
INNER JOIN Calibrador.tbl_CatObservacionMarcaje c
	ON c.IdObservacionMarcaje = k.IdObservacionMarcaje
WHERE k.Vigente = 1
ORDER BY f.FolioSolicitud, c.Orden;
GO

/* ================================ 2. Un folio marcado ================================ */
-- Toma el folio con más marcas; se puede poner otro a mano. Si no sale ninguna fila, el folio no cumple las reglas
-- de Consulta general (estatus y etapa): usar otro del bloque 1.
DECLARE @Folio VARCHAR(10) = (
	SELECT TOP 1 f.FolioSolicitud
	FROM Calibrador.tbl_MarcajeFolio k
	INNER JOIN Calibrador.tbl_MuestraFolio f
		ON f.IdMuestraFolio = k.IdMuestraFolio
	WHERE k.Vigente = 1
	GROUP BY f.FolioSolicitud
	ORDER BY COUNT(*) DESC, f.FolioSolicitud
);

-- FolioMarcado = Sí; ObservacionesMarcaje = cada observación del bloque 1 una sola vez, separadas por ", "
EXEC Calibrador.Sps_ReporteDetallado @p_Modo = 1, @p_Folio = @Folio;
EXEC Calibrador.Sps_ReporteDetallado @p_Modo = 1, @p_Folio = @Folio, @p_FolioMarcado = 1;	-- la misma fila
EXEC Calibrador.Sps_ReporteDetallado @p_Modo = 1, @p_Folio = @Folio, @p_FolioMarcado = 0;	-- sin filas
EXEC Calibrador.Sps_ReporteDetallado @p_Modo = 2, @p_Folio = @Folio;							-- Excel: mismas dos columnas
GO

/* ================================ 3. Un folio de la muestra sin marcas ================================ */
DECLARE @Folio VARCHAR(10) = (
	SELECT TOP 1 f.FolioSolicitud
	FROM Calibrador.tbl_MuestraFolio f
	WHERE NOT EXISTS (SELECT 1 FROM Calibrador.tbl_MarcajeFolio k WHERE k.IdMuestraFolio = f.IdMuestraFolio AND k.Vigente = 1)
	ORDER BY f.IdMuestraFolio DESC
);

-- FolioMarcado = No y sin observaciones (salvo que ya estuviera marcado por la validación documental)
EXEC Calibrador.Sps_ReporteDetallado @p_Modo = 1, @p_Folio = @Folio;
GO
