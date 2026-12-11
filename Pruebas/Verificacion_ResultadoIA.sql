USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Tarea 1.5. Verificar con folios reales la regla del resultado IA (SPEC §4.2) y la
							  zona Norte/Sur (SPEC §4.4) antes de construir la muestra encima (tarea A.4).
	NO SE LIBERA

	SOLO LECTURA, pensado para producción:
		- No crea ni modifica tablas: solo variables de tabla. Lee con NOLOCK para no bloquear la operación.
		- No depende de objetos del pedido 26021 (no existen en producción): la lista de documentos va escrita aquí
		  y es la misma del script 01.
		- No muestra datos personales: sin nombres, CURP, NSS, nóminas ni diagnósticos de la IA.
		- Los resultados no se guardan en el repo. Para reportar diferencias basta folio, pantalla y estado.
		- Correr fuera de horario pico. Empezar con @UltimosFolios chico.

	Cómo se usa:
		@Parte = 1	Buscar candidatos. Revisa los últimos @UltimosFolios folios (por Id, sin recorrer fechas):
					resumen, hasta 3 ejemplos por caso a verificar y conteo por zona (P-31).
		@Parte = 2	Explicar folios. Llene @Folios con los folios elegidos (uno por caso):
					un renglón por folio con su resultado y motivo, y otro por documento con su historial.

	Regla (SPEC §4.2): por documento (pantalla) cuenta su último registro en ValidacionIA.tbl_ValidacionIA
	(mayor IdValidacionIA). Estado 2 aceptado; 1 o 3 fuera; 4 o 5 rechazado. Folio: algún fuera → Fuera;
	si no, alguno rechazado → Rechazado; si no, todos aceptados → Aceptado. Se aplica a TODAS las pantallas.
	Lo que la regla no cubre (estado NULL u otro, folio sin registros) sale como "Sin regla" o
	"Sin validación IA" para revisarlo, no se inventa.

	Qué NO verifica: exclusiones del universo por AP con riesgo, rechazos PROCESAR y muestras anteriores (A.4).

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;

DECLARE @Parte			TINYINT	= 1;		-- 1 Buscar candidatos, 2 Explicar folios
DECLARE @UltimosFolios	INT		= 100;		-- solo @Parte = 1

DECLARE @Folios TABLE (FolioSolicitud VARCHAR(11) PRIMARY KEY);
-- @Parte = 2: quitar el comentario y poner los folios elegidos
-- INSERT INTO @Folios (FolioSolicitud) VALUES ('folio1'), ('folio2');

/* ================================ Documentos del expediente (igual que el script 01) ================================ */

DECLARE @Documentos TABLE (IdPantalla INT PRIMARY KEY, Documento VARCHAR(60));

INSERT INTO @Documentos (IdPantalla, Documento)
VALUES	(4, 'Constancia CURP'), (6, 'Aviso de privacidad'), (7, 'Identificación oficial (INE)'),
		(16, 'Comprobante de domicilio'), (17, 'Datos de domicilio'), (18, 'Fotografía'),
		(19, 'Video de voluntad'), (23, 'Solicitud'), (24, 'DRN'), (25, 'Formato excepción de video'),
		(28, 'Enrolamiento');

/* ================================ Folios a revisar ================================ */

DECLARE @Base TABLE (
	RegistroTraspasoId	INT PRIMARY KEY,
	FolioSolicitud		VARCHAR(11),
	EstatusId			INT,
	IdOrigenTramite		INT,
	SucursalPromotor	VARCHAR(10),
	FechaCreacion		DATETIME
);

IF @Parte = 1
BEGIN
	INSERT INTO @Base (RegistroTraspasoId, FolioSolicitud, EstatusId, IdOrigenTramite, SucursalPromotor, FechaCreacion)
	SELECT TOP (@UltimosFolios) s.RegistroTraspasoId, s.FolioSolicitud, s.EstatusId, s.IdOrigenTramite, s.SucursalPromotor, s.FechaCreacion
	FROM dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
	ORDER BY s.RegistroTraspasoId DESC;
END
ELSE
BEGIN
	IF NOT EXISTS (SELECT 1 FROM @Folios)
	BEGIN
		THROW 50000, 'Para @Parte = 2 llene @Folios con los folios elegidos.', 1;
	END

	INSERT INTO @Base (RegistroTraspasoId, FolioSolicitud, EstatusId, IdOrigenTramite, SucursalPromotor, FechaCreacion)
	SELECT s.RegistroTraspasoId, s.FolioSolicitud, s.EstatusId, s.IdOrigenTramite, s.SucursalPromotor, s.FechaCreacion
	FROM dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
	INNER JOIN @Folios f ON f.FolioSolicitud = s.FolioSolicitud;
END

/* ================================ Último estado de cada documento (pantalla) ================================ */

DECLARE @Doc TABLE (
	RegistroTraspasoId	INT,
	IdPantalla			INT,
	UltimoEstado		INT NULL,
	Registros			INT,
	Hubo3				INT,
	Hubo4				INT,
	EnCatalogo			INT,
	CuentaComo AS (CASE UltimoEstado WHEN 2 THEN 'Aceptado' WHEN 1 THEN 'Fuera' WHEN 3 THEN 'Fuera'
								WHEN 4 THEN 'Rechazado' WHEN 5 THEN 'Rechazado' ELSE 'Sin regla' END),
	PRIMARY KEY (RegistroTraspasoId, IdPantalla)
);

INSERT INTO @Doc (RegistroTraspasoId, IdPantalla, UltimoEstado, Registros, Hubo3, Hubo4, EnCatalogo)
SELECT	x.RegistroTraspasoId, x.IdPantalla,
		MAX(CASE WHEN x.Orden = 1 THEN x.IdEstadoResultadoIA END),
		COUNT(*),
		MAX(CASE WHEN x.IdEstadoResultadoIA = 3 THEN 1 ELSE 0 END),
		MAX(CASE WHEN x.IdEstadoResultadoIA = 4 THEN 1 ELSE 0 END),
		CASE WHEN EXISTS (SELECT 1 FROM @Documentos d WHERE d.IdPantalla = x.IdPantalla) THEN 1 ELSE 0 END
FROM (
	SELECT	v.RegistroTraspasoId, v.IdPantalla, v.IdEstadoResultadoIA,
			ROW_NUMBER() OVER (PARTITION BY v.RegistroTraspasoId, v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS Orden
	FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
	INNER JOIN @Base b ON b.RegistroTraspasoId = v.RegistroTraspasoId
) x
GROUP BY x.RegistroTraspasoId, x.IdPantalla
OPTION (RECOMPILE);		-- con el número real de folios elige bien el plan contra la tabla grande

/* ================================ Resultado, universo, origen y zona de cada folio ================================ */

DECLARE @Folio TABLE (
	RegistroTraspasoId		INT PRIMARY KEY,
	Resultado				VARCHAR(20),
	ResultadoSoloCatalogo	VARCHAR(20),	-- ignorando pantallas que no son documento del expediente (29 y otras)
	EnUniverso				BIT,			-- DEC-A07: EstatusId >= 23 y < 90
	Origen					VARCHAR(20),
	Zona					VARCHAR(120)
);

INSERT INTO @Folio (RegistroTraspasoId, Resultado, ResultadoSoloCatalogo, EnUniverso, Origen, Zona)
SELECT	b.RegistroTraspasoId,
		CASE	WHEN a.Docs = 0 THEN 'Sin validación IA'
				WHEN a.Fuera > 0 THEN 'Fuera'
				WHEN a.SinRegla > 0 THEN 'Sin regla'
				WHEN a.Rechazados > 0 THEN 'Rechazado'
				ELSE 'Aceptado' END,
		CASE	WHEN a.DocsCat = 0 THEN 'Sin validación IA'
				WHEN a.FueraCat > 0 THEN 'Fuera'
				WHEN a.SinReglaCat > 0 THEN 'Sin regla'
				WHEN a.RechazadosCat > 0 THEN 'Rechazado'
				ELSE 'Aceptado' END,
		CASE WHEN b.EstatusId >= 23 AND b.EstatusId < 90 THEN 1 ELSE 0 END,
		CASE	WHEN b.IdOrigenTramite = 2 THEN 'UEAP'
				WHEN b.IdOrigenTramite IS NULL OR b.IdOrigenTramite = 1 THEN 'APK'
				ELSE 'Otro (' + CONVERT(VARCHAR(10), b.IdOrigenTramite) + ')' END,
		CASE	WHEN ISNULL(RTRIM(b.SucursalPromotor), '') = '' THEN 'Sin zona: folio sin sucursal'
				WHEN suc.CveSucursal IS NULL THEN 'Sin zona: sucursal no está en el catálogo'
				WHEN suc.CveZona IS NULL OR suc.CveZona = '' THEN 'Sin zona: sucursal sin zona'
				WHEN z.CveZona IS NULL THEN 'Sin zona: zona ' + suc.CveZona + ' no está en el catálogo'
				WHEN RTRIM(z.Descripcion) IN ('NORTE', 'SUR') THEN RTRIM(z.Descripcion)
				ELSE 'Sin zona: ' + RTRIM(z.Descripcion) + ' (' + suc.CveZona + ')' END
FROM @Base b
OUTER APPLY (
	SELECT	COUNT(*) AS Docs,
			COUNT(CASE WHEN d.CuentaComo = 'Fuera' THEN 1 END) AS Fuera,
			COUNT(CASE WHEN d.CuentaComo = 'Sin regla' THEN 1 END) AS SinRegla,
			COUNT(CASE WHEN d.CuentaComo = 'Rechazado' THEN 1 END) AS Rechazados,
			COUNT(CASE WHEN d.EnCatalogo = 1 THEN 1 END) AS DocsCat,
			COUNT(CASE WHEN d.EnCatalogo = 1 AND d.CuentaComo = 'Fuera' THEN 1 END) AS FueraCat,
			COUNT(CASE WHEN d.EnCatalogo = 1 AND d.CuentaComo = 'Sin regla' THEN 1 END) AS SinReglaCat,
			COUNT(CASE WHEN d.EnCatalogo = 1 AND d.CuentaComo = 'Rechazado' THEN 1 END) AS RechazadosCat
	FROM @Doc d
	WHERE d.RegistroTraspasoId = b.RegistroTraspasoId
) a
OUTER APPLY (
	SELECT TOP 1 RTRIM(cs.CveSucursal) AS CveSucursal, RTRIM(cs.CveZona) AS CveZona
	FROM dbo.tbl_Catalogo_Sucursales cs WITH (NOLOCK)
	WHERE RTRIM(cs.CveSucursal) = RTRIM(b.SucursalPromotor)
) suc
LEFT JOIN dbo.tbl_Catalogo_Zonas z WITH (NOLOCK)
	ON RTRIM(z.CveZona) = suc.CveZona;

/* ================================ Parte 1: buscar candidatos ================================ */

IF @Parte = 1
BEGIN
	-- 1.1 Resumen de los folios revisados
	SELECT	COUNT(*) AS FoliosRevisados,
			MIN(b.FechaCreacion) AS CreadosDesde,
			MAX(b.FechaCreacion) AS CreadosHasta,
			COUNT(CASE WHEN f.EnUniverso = 1 THEN 1 END) AS EnUniversoPorEstatus,
			COUNT(CASE WHEN f.EnUniverso = 1 AND f.Resultado = 'Aceptado' THEN 1 END) AS Aceptados,
			COUNT(CASE WHEN f.EnUniverso = 1 AND f.Resultado = 'Rechazado' THEN 1 END) AS Rechazados,
			COUNT(CASE WHEN f.EnUniverso = 1 AND f.Resultado = 'Fuera' THEN 1 END) AS FueraPorIA,
			COUNT(CASE WHEN f.EnUniverso = 1 AND f.Resultado IN ('Sin regla', 'Sin validación IA') THEN 1 END) AS SinReglaORevisar
	FROM @Base b
	INNER JOIN @Folio f ON f.RegistroTraspasoId = b.RegistroTraspasoId;

	-- 1.2 Casos a verificar: cuántos hay y hasta 3 folios de ejemplo (los más recientes)
	DECLARE @Casos TABLE (Orden INT, RegistroTraspasoId INT);

	INSERT INTO @Casos (Orden, RegistroTraspasoId)
	SELECT 1, f.RegistroTraspasoId FROM @Folio f WHERE f.EnUniverso = 1 AND f.Resultado = 'Aceptado'
	UNION ALL
	SELECT 2, f.RegistroTraspasoId FROM @Folio f WHERE f.EnUniverso = 1 AND f.Resultado = 'Rechazado'
	UNION ALL
	SELECT DISTINCT 3, d.RegistroTraspasoId FROM @Doc d WHERE d.Hubo4 = 1 AND d.UltimoEstado = 2
	UNION ALL
	SELECT DISTINCT 4, d.RegistroTraspasoId FROM @Doc d WHERE d.UltimoEstado = 3
	UNION ALL
	SELECT DISTINCT 5, d.RegistroTraspasoId FROM @Doc d WHERE d.Hubo3 = 1 AND d.UltimoEstado = 2
	UNION ALL
	SELECT DISTINCT 6, d.RegistroTraspasoId FROM @Doc d WHERE d.UltimoEstado = 1
	UNION ALL
	SELECT 7, b.RegistroTraspasoId FROM @Base b WHERE b.EstatusId >= 90
	UNION ALL
	SELECT DISTINCT 8, d.RegistroTraspasoId FROM @Doc d WHERE d.IdPantalla = 28
	UNION ALL
	SELECT 9, f.RegistroTraspasoId FROM @Folio f WHERE f.EnUniverso = 1 AND f.Origen = 'UEAP'
	UNION ALL
	SELECT 10, f.RegistroTraspasoId FROM @Folio f WHERE f.EnUniverso = 1 AND f.Zona LIKE 'Sin zona%'
	UNION ALL
	SELECT 11, f.RegistroTraspasoId FROM @Folio f WHERE f.EnUniverso = 1 AND f.Resultado IN ('Sin regla', 'Sin validación IA')
	UNION ALL
	SELECT 12, f.RegistroTraspasoId FROM @Folio f WHERE f.Resultado <> f.ResultadoSoloCatalogo;

	SELECT	n.Orden, n.Caso, n.Esperado,
			(SELECT COUNT(*) FROM @Casos c WHERE c.Orden = n.Orden) AS Encontrados,
			STUFF((
				SELECT TOP 3 ', ' + b.FolioSolicitud
				FROM @Casos c
				INNER JOIN @Base b ON b.RegistroTraspasoId = c.RegistroTraspasoId
				WHERE c.Orden = n.Orden
				ORDER BY c.RegistroTraspasoId DESC
				FOR XML PATH('')
			), 1, 2, '') AS FoliosEjemplo
	FROM (VALUES
		(1,  'Aceptado',														'Aceptado'),
		(2,  'Rechazado',														'Rechazado'),
		(3,  'Recapturado: un documento pasó de 4 a 2',							'Aceptado si los demás están en 2'),
		(4,  'Documento en estado 3 (pasó por el calibrador)',					'Fuera (DEC-A13)'),
		(5,  'Documento con un 3 viejo y un 2 posterior',						'Cuenta como aceptado (último registro)'),
		(6,  'Documento en estado 1',											'Fuera'),
		(7,  'Cancelado (EstatusId >= 90)',										'Fuera del universo por estatus'),
		(8,  'Con Enrolamiento (pantalla 28)',									'Cuenta como un documento más'),
		(9,  'UEAP',															'Misma regla que APK'),
		(10, 'Sin zona Norte/Sur (P-31)',										'Pendiente P-31'),
		(11, 'REVISAR: estado sin regla o folio sin validación IA',				'Lo decide el dev o negocio'),
		(12, 'REVISAR: una pantalla fuera del catálogo cambia el resultado',	'Lo decide el dev o negocio')
	) AS n(Orden, Caso, Esperado)
	ORDER BY n.Orden;

	-- 1.3 Zona de los folios del universo con resultado Aceptado o Rechazado (P-31)
	SELECT	f.Zona,
			COUNT(CASE WHEN f.Origen = 'APK' THEN 1 END) AS APK,
			COUNT(CASE WHEN f.Origen = 'UEAP' THEN 1 END) AS UEAP,
			COUNT(*) AS Total
	FROM @Folio f
	WHERE f.EnUniverso = 1 AND f.Resultado IN ('Aceptado', 'Rechazado')
	GROUP BY f.Zona
	ORDER BY Total DESC;
END

/* ================================ Parte 2: explicar folios ================================ */

IF @Parte = 2
BEGIN
	-- 2.1 Un renglón por folio
	SELECT	fs.FolioSolicitud,
			b.RegistroTraspasoId,
			b.EstatusId,
			CASE	WHEN b.RegistroTraspasoId IS NULL THEN NULL
					WHEN f.EnUniverso = 1 THEN 'Sí'
					WHEN b.EstatusId >= 90 THEN 'No: cancelado'
					ELSE 'No: en proceso' END AS EnUniversoPorEstatus,
			f.Origen,
			ISNULL(ff.Fecha, b.FechaCreacion) AS FechaFirma,
			CASE	WHEN b.RegistroTraspasoId IS NULL THEN NULL
					WHEN ff.Fecha IS NULL THEN 'FechaCreacion (sin firma en bitácora)'
					ELSE 'Bitácora de firmas' END AS FuenteFechaFirma,
			b.SucursalPromotor,
			f.Zona,
			ISNULL(f.Resultado, 'FOLIO NO ENCONTRADO') AS ResultadoIA,
			CASE	WHEN f.Resultado = 'Aceptado' THEN 'Todos sus documentos en estado 2'
					WHEN f.Resultado = 'Sin validación IA' THEN 'El folio no tiene registros en ValidacionIA.tbl_ValidacionIA'
					WHEN f.Resultado IS NOT NULL THEN 'Pantalla(s): ' + STUFF((
						SELECT ', ' + CONVERT(VARCHAR(5), d.IdPantalla) + ' en estado ' + ISNULL(CONVERT(VARCHAR(5), d.UltimoEstado), 'NULL')
						FROM @Doc d
						WHERE d.RegistroTraspasoId = f.RegistroTraspasoId AND d.CuentaComo = f.Resultado
						ORDER BY d.IdPantalla
						FOR XML PATH('')
					), 1, 2, '') END AS Motivo,
			CASE WHEN f.Resultado <> f.ResultadoSoloCatalogo
				THEN 'Sí: sin ellas sería ' + f.ResultadoSoloCatalogo ELSE 'No' END AS CambiaSinPantallasFueraCatalogo
	FROM @Folios fs
	LEFT JOIN @Base b ON b.FolioSolicitud = fs.FolioSolicitud
	LEFT JOIN @Folio f ON f.RegistroTraspasoId = b.RegistroTraspasoId
	OUTER APPLY (
		SELECT TOP 1 g.Fecha
		FROM dbo.tbl_Bitacora_GeolocalizacionFirmas g WITH (NOLOCK)
		WHERE g.RegistroTraspasoId = b.RegistroTraspasoId AND g.ClaveDocumento = '01'
		ORDER BY g.GeolocalizacionFirmasId DESC
	) ff
	ORDER BY fs.FolioSolicitud;

	-- 2.2 Un renglón por documento: historial de estados del más viejo al último (el último es el que cuenta)
	SELECT	b.FolioSolicitud,
			d.IdPantalla,
			ISNULL(doc.Documento, 'No es documento del expediente') AS Documento,
			STUFF((
				SELECT ', ' + ISNULL(CONVERT(VARCHAR(5), v.IdEstadoResultadoIA), 'NULL')
				FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
				WHERE v.RegistroTraspasoId = d.RegistroTraspasoId AND v.IdPantalla = d.IdPantalla
				ORDER BY v.IdValidacionIA
				FOR XML PATH('')
			), 1, 2, '') AS Historial,
			d.UltimoEstado,
			d.CuentaComo,
			d.Registros
	FROM @Doc d
	INNER JOIN @Base b ON b.RegistroTraspasoId = d.RegistroTraspasoId
	LEFT JOIN @Documentos doc ON doc.IdPantalla = d.IdPantalla
	ORDER BY b.FolioSolicitud, d.IdPantalla;
END
GO
