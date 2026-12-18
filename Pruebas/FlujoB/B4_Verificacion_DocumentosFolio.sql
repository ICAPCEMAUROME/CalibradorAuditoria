USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido 26021, tarea B.4.1. Verifica con folios reales la regla de SPEC §4.3: qué documentos trae un folio y si
	cada uno queda Aceptado o Rechazado, con su diagnóstico. SOLO LECTURA (crea únicamente tablas temporales).
	Correr en DESA. SSMS: resultados en cuadrícula.

	@FolioSolicitud = NULL elige solo hasta 2 folios de cada caso (rechazo en la pantalla 4, en la 7 y en una de un
	solo documento), primero los que ya están en una muestra. Con un folio, explica solo ese.
	Los diagnósticos traen nombre y CURP del trabajador: tápalos antes de compartir la salida.
	----------------------------------------------------------------------------------------------------------------	*/
SET NOCOUNT ON;

DECLARE @FolioSolicitud VARCHAR(11) = '2260002161';

IF OBJECT_ID('tempdb..#Ultimo') IS NOT NULL DROP TABLE #Ultimo;
IF OBJECT_ID('tempdb..#Folios') IS NOT NULL DROP TABLE #Folios;

-- Último registro por pantalla de cada folio (SPEC §4.2)
SELECT RegistroTraspasoId, IdPantalla, IdValidacionIA, ISNULL(IdEstadoResultadoIA, 0) AS IdEstadoResultadoIA, Diagnostico
INTO #Ultimo
FROM (
	SELECT v.RegistroTraspasoId, v.IdPantalla, v.IdValidacionIA, v.IdEstadoResultadoIA, v.Diagnostico,
		ROW_NUMBER() OVER (PARTITION BY v.RegistroTraspasoId, v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS n
	FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
) x
WHERE n = 1;

----------------------------------------------------------------------------------------------------------------------
-- A. DATOS DE LA BASE QUE FALTA CONFIRMAR
----------------------------------------------------------------------------------------------------------------------
-- A1. Claves con las que la IA guarda cada imagen (se espera 58 en la 4; 081 y 082 en la 7)
SELECT 'A1' AS Bloque, v.IdPantalla, r.DocumentoAnalizado, COUNT(*) AS Renglones
FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
INNER JOIN ValidacionIA.tbl_ValidacionIAResultado r WITH (NOLOCK) ON r.IdValidacionIA = v.IdValidacionIA
WHERE v.IdPantalla IN (4, 7)
GROUP BY v.IdPantalla, r.DocumentoAnalizado
ORDER BY v.IdPantalla, Renglones DESC;

-- A2. Cómo se guardan género y estado, y cómo se llaman las columnas de sucursal y domicilio
SELECT 'A2 tbl_Genero' AS Bloque, * FROM dbo.tbl_Genero;
SELECT TOP 10 'A2 EntidadFederativa' AS Bloque, EntidadFederativa, COUNT(*) AS Renglones
FROM ValidacionIA.tbl_Domicilio WITH (NOLOCK)
GROUP BY EntidadFederativa ORDER BY Renglones DESC;
SELECT TOP 3 'A2 tbl_Catalogo_Sucursales' AS Bloque, * FROM dbo.tbl_Catalogo_Sucursales WHERE CveZona IS NOT NULL;
SELECT 'A2 columnas' AS Bloque, OBJECT_SCHEMA_NAME(object_id) + '.' + OBJECT_NAME(object_id) AS Tabla, name AS Columna, TYPE_NAME(user_type_id) AS Tipo
FROM sys.columns
WHERE object_id IN (OBJECT_ID('ValidacionIA.tbl_Domicilio'), OBJECT_ID('dbo.tbl_Solicitud_RegistroTraspaso_Domicilio'))
ORDER BY Tabla, column_id;

----------------------------------------------------------------------------------------------------------------------
-- B. CENSO DE RECHAZOS EN LAS PANTALLAS 4 Y 7 (valida D2 sobre todo desa, no solo sobre los ejemplos)
----------------------------------------------------------------------------------------------------------------------
SELECT 'B' AS Bloque, u.IdPantalla, u.IdEstadoResultadoIA AS Estado, c.Detalle, c.AlgunaImagenNoValida, COUNT(*) AS Folios
FROM #Ultimo u
CROSS APPLY (
	SELECT
		CASE
			WHEN u.Diagnostico LIKE 'Los datos contienen inconsistencias. Detalle: _%' THEN 'Con detalle'
			WHEN u.Diagnostico LIKE 'Los datos contienen inconsistencias. Detalle:%' THEN 'Detalle vacío'
			ELSE 'Otro texto'
		END AS Detalle,
		CASE WHEN EXISTS (SELECT 1 FROM ValidacionIA.tbl_ValidacionIAResultado r WITH (NOLOCK)
						WHERE r.IdValidacionIA = u.IdValidacionIA AND r.Valido = 0) THEN 'Sí' ELSE 'No' END AS AlgunaImagenNoValida
) c
WHERE u.IdPantalla IN (4, 7) AND u.IdEstadoResultadoIA IN (4, 5)
GROUP BY u.IdPantalla, u.IdEstadoResultadoIA, c.Detalle, c.AlgunaImagenNoValida
ORDER BY u.IdPantalla, Folios DESC;

----------------------------------------------------------------------------------------------------------------------
-- C. FOLIOS A EXPLICAR
----------------------------------------------------------------------------------------------------------------------
SELECT RegistroTraspasoId, FolioSolicitud, IdMuestraFolio, Caso
INTO #Folios
FROM (
	SELECT c.RegistroTraspasoId, s.FolioSolicitud, m.IdMuestraFolio, c.Caso,
		ROW_NUMBER() OVER (PARTITION BY c.Caso ORDER BY CASE WHEN m.IdMuestraFolio IS NULL THEN 1 ELSE 0 END, c.RegistroTraspasoId DESC) AS n
	FROM (
		SELECT DISTINCT RegistroTraspasoId,
			CASE IdPantalla WHEN 4 THEN 'Pantalla 4' WHEN 7 THEN 'Pantalla 7' ELSE 'Un solo documento' END AS Caso
		FROM #Ultimo
		WHERE IdEstadoResultadoIA IN (4, 5) AND IdPantalla IN (4, 7, 16, 17, 18, 19)
	) c
	INNER JOIN dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK) ON s.RegistroTraspasoId = c.RegistroTraspasoId
	LEFT JOIN Calibrador.tbl_MuestraFolio m WITH (NOLOCK) ON m.RegistroTraspasoId = c.RegistroTraspasoId
	WHERE @FolioSolicitud IS NULL
) x
WHERE n <= 2
UNION ALL
SELECT s.RegistroTraspasoId, s.FolioSolicitud, m.IdMuestraFolio, 'Pedido'
FROM dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
LEFT JOIN Calibrador.tbl_MuestraFolio m WITH (NOLOCK) ON m.RegistroTraspasoId = s.RegistroTraspasoId
WHERE s.FolioSolicitud = @FolioSolicitud;

SELECT 'C' AS Bloque, * FROM #Folios ORDER BY Caso, FolioSolicitud;

----------------------------------------------------------------------------------------------------------------------
-- D. DOCUMENTOS DE ESOS FOLIOS, CON LA REGLA DE SPEC §4.3 (base de Calibrador.Fn_DocumentosFolio)
----------------------------------------------------------------------------------------------------------------------
;WITH Documentos AS (
	SELECT f.FolioSolicitud, f.IdMuestraFolio, c.IdDocumentoExpediente, c.NombreCorto, c.PlantillaVisor, c.Orden,
		u.IdPantalla, u.IdEstadoResultadoIA, u.Diagnostico AS DiagnosticoPantalla,
		r.Valido AS ValidoImagen, r.Diagnostico AS DiagnosticoImagen,
		CASE
			WHEN u.IdEstadoResultadoIA = 2 THEN 0
			WHEN u.IdPantalla NOT IN (4, 7) THEN 1
			WHEN c.PlantillaVisor = 'DATOS' THEN CASE WHEN u.Diagnostico LIKE 'Los datos contienen inconsistencias. Detalle: _%'
				OR u.Diagnostico LIKE 'Aviso: Inconsistencia en CURP capturado%' THEN 1 ELSE 0 END
			WHEN r.Valido = 0 THEN 1
			ELSE 0
		END AS RechazoPropio
	FROM (SELECT DISTINCT RegistroTraspasoId, FolioSolicitud, IdMuestraFolio FROM #Folios) f
	INNER JOIN #Ultimo u ON u.RegistroTraspasoId = f.RegistroTraspasoId
	INNER JOIN Calibrador.tbl_CatDocumentoExpediente c ON c.IdPantalla = u.IdPantalla
	OUTER APPLY (
		SELECT TOP 1 ri.Valido, ri.Diagnostico
		FROM ValidacionIA.tbl_ValidacionIAResultado ri WITH (NOLOCK)
		WHERE ri.IdValidacionIA = u.IdValidacionIA
			AND c.PlantillaVisor <> 'DATOS'
			AND u.IdPantalla IN (4, 7)
			AND RTRIM(ri.DocumentoAnalizado) = c.ClaveDocumento + ISNULL(CONVERT(VARCHAR(3), c.Consecutivo), '')
		ORDER BY ri.IdValidacionIAResultado DESC
	) r
),
ConRespaldo AS (
	-- Pantalla rechazada sin ninguna parte rechazada: el rechazo va en sus imágenes
	SELECT d.*,
		MAX(d.RechazoPropio) OVER (PARTITION BY d.FolioSolicitud, d.IdPantalla) AS AlgunaParte
	FROM Documentos d
)
SELECT 'D' AS Bloque, FolioSolicitud, IdMuestraFolio, IdDocumentoExpediente AS IdDoc, NombreCorto,
	CASE WHEN x.Rechazado = 1 THEN 'Rechazado' ELSE 'Aceptado' END AS ResultadoIA,
	CASE
		WHEN x.Rechazado = 0 THEN 'Sin observaciones'
		WHEN IdPantalla NOT IN (4, 7) OR PlantillaVisor = 'DATOS' THEN ISNULL(NULLIF(DiagnosticoPantalla, ''), 'Sin diagnóstico de la IA')
		WHEN RechazoPropio = 1 THEN ISNULL(NULLIF(DiagnosticoImagen, ''), 'Sin diagnóstico de la IA')
		-- respaldo: el diagnóstico de la pantalla, salvo que sea el de "Detalle:" sin texto
		WHEN DiagnosticoPantalla LIKE 'Los datos contienen inconsistencias. Detalle:%'
			AND DiagnosticoPantalla NOT LIKE 'Los datos contienen inconsistencias. Detalle: _%' THEN ISNULL(NULLIF(DiagnosticoImagen, ''), 'Sin diagnóstico de la IA')
		ELSE ISNULL(NULLIF(DiagnosticoPantalla, ''), 'Sin diagnóstico de la IA')
	END AS DiagnosticoIA,
	-- De dónde salió
	IdPantalla, IdEstadoResultadoIA AS EstadoPantalla, DiagnosticoPantalla, ValidoImagen, DiagnosticoImagen
FROM ConRespaldo
CROSS APPLY (
	SELECT CASE
		WHEN RechazoPropio = 1 THEN 1
		WHEN IdEstadoResultadoIA <> 2 AND AlgunaParte = 0 AND PlantillaVisor <> 'DATOS' THEN 1
		ELSE 0
	END AS Rechazado
) x
ORDER BY FolioSolicitud, Orden;

DROP TABLE #Ultimo, #Folios;
