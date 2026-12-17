USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Fn_UniversoMuestra]', 'IF') IS NULL
	EXEC('CREATE FUNCTION [Calibrador].[Fn_UniversoMuestra]() RETURNS TABLE AS RETURN (SELECT 1 AS Pendiente)');
GO

ALTER FUNCTION [Calibrador].[Fn_UniversoMuestra]
(
	@p_Desde		DATE,	-- fecha firma, inclusive
	@p_Hasta		DATE,	-- fecha firma, inclusive
	@p_IncluyeAPK	BIT,
	@p_IncluyeUEAP	BIT,
	@p_ConExclusiones	BIT		-- 1 = candidatos (sin excluidos): lo que usan indicadores, configuración y generación. 0 = universo completo (solo para explicar un folio)
)
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Folios que pueden entrar a la muestra (SPEC §4.1 puntos 1 a 5 y §4.2). Único lugar de la regla:
					  la usan los indicadores, la configuración y la generación, así que las tres ven lo mismo.
					  Con @p_ConExclusiones = 1 quita los excluidos: AP con marca de riesgo vigente hoy, rechazo de PROCESAR con
					  una clave de AUD_PROCESAR_RECHAZOS_EXCLUIDOS y folios que ya están en una muestra.
					  Con 0 devuelve el universo completo (QA_Explicar_Folio.sql).
	Resultado		: Un renglón por folio. ResultadoIA: 1 Aceptado, 2 Rechazado. IdOrigenTramite: 1 APK, 2 UEAP.
	Ejemplo			: SELECT * FROM [Calibrador].[Fn_UniversoMuestra]('20261201', '20261203', 1, 1, 1) OPTION (RECOMPILE);

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-16		Creación (tarea A.4.1).
	0002	Mauro Mendez			2026-12-17		Aplica las exclusiones (parámetro @p_ConExclusiones): los indicadores muestran lo que la generación puede elegir.
	----------------------------------------------------------------------------------------------------------------	*/
RETURNS TABLE
AS
RETURN
(
	SELECT
		s.RegistroTraspasoId,
		s.FolioSolicitud,
		ISNULL(f.Fecha, s.FechaCreacion)								AS FechaFirmaSolicitud,
		CONVERT(TINYINT, CASE WHEN s.IdOrigenTramite = 2 THEN 2 ELSE 1 END)	AS IdOrigenTramite,
		s.UsuarioCreacion												AS NominaAP,
		s.SucursalPromotor,
		CONVERT(TINYINT, CASE WHEN ia.Rechazado = 1 THEN 2 ELSE 1 END)	AS ResultadoIA
	FROM dbo.tbl_Solicitud_RegistroTraspaso s WITH (NOLOCK)
	-- Fecha firma: última de la clave 01 (Registro y Traspaso); sin firma, la de creación
	OUTER APPLY (
		SELECT MAX(g.Fecha) AS Fecha
		FROM dbo.tbl_Bitacora_GeolocalizacionFirmas g WITH (NOLOCK)
		WHERE g.RegistroTraspasoId = s.RegistroTraspasoId AND g.ClaveDocumento = '01'
	) f
	-- Último registro de IA de cada pantalla. Sin registros, las tres columnas son NULL y el folio queda fuera
	CROSS APPLY (
		SELECT
			MAX(CASE WHEN u.IdEstadoResultadoIA IN (2, 4, 5) THEN 0 ELSE 1 END)	AS Fuera,
			MAX(CASE WHEN u.IdEstadoResultadoIA IN (4, 5) THEN 1 ELSE 0 END)	AS Rechazado,
			MAX(CASE WHEN u.IdEstadoResultadoIA = 5 THEN 1 ELSE 0 END)			AS Definitivo
		FROM (
			SELECT	v.IdEstadoResultadoIA,
					ROW_NUMBER() OVER (PARTITION BY v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS Orden
			FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
			WHERE v.RegistroTraspasoId = s.RegistroTraspasoId
		) u
		WHERE u.Orden = 1
	) ia
	-- Claves de rechazo de PROCESAR que excluyen, como lista ",026,027,494," para comparar con LIKE (sin XML)
	OUTER APPLY (
		SELECT TOP 1 ',' + REPLACE(REPLACE(pa.Valor, ' ', ''), CHAR(9), '') + ',' AS Lista
		FROM dbo.tbl_Catalogo_Parametros pa WITH (NOLOCK)
		WHERE pa.Clave = 'AUD_PROCESAR_RECHAZOS_EXCLUIDOS'
	) cl
	-- shortcut: un folio firmado más de 30 días después de crearse no entra (máximo visto en producción: 11);
	-- ampliar la ventana si aparece alguno
	WHERE s.FechaCreacion >= CONVERT(DATETIME, DATEADD(DAY, -30, @p_Desde))
		AND s.FechaCreacion < CONVERT(DATETIME, DATEADD(DAY, 1, @p_Hasta))
		AND ISNULL(f.Fecha, s.FechaCreacion) >= CONVERT(DATETIME, @p_Desde)
		AND ISNULL(f.Fecha, s.FechaCreacion) < CONVERT(DATETIME, DATEADD(DAY, 1, @p_Hasta))
		AND ((s.IdOrigenTramite = 2 AND @p_IncluyeUEAP = 1)
			OR (ISNULL(s.IdOrigenTramite, 1) = 1 AND @p_IncluyeAPK = 1))
		-- Concluido, o cancelado por la IA (DEC-A07 y DEC-A19)
		AND ((s.EstatusId >= 23 AND s.EstatusId < 90) OR (s.EstatusId = 91 AND ia.Definitivo = 1))
		AND ia.Fuera = 0
		-- Exclusiones (SPEC §4.1 punto 5)
		AND (@p_ConExclusiones = 0 OR (
				-- a) AP con marca de riesgo vigente el día de la consulta
				NOT EXISTS (SELECT 1 FROM dbo.tbl_Investigacion_PromotorRiesgo r WITH (NOLOCK)
							WHERE r.Nomina = s.UsuarioCreacion AND r.FechaVigencia >= CONVERT(DATE, GETDATE()))
				-- b) rechazo de PROCESAR con una de las claves del parámetro (Registro y Traspaso)
				AND NOT EXISTS (SELECT 1 FROM dbo.tbl_PROCESAR_RespuestaOP10 p WITH (NOLOCK)
								WHERE p.RegistroTraspasoId = s.RegistroTraspasoId AND p.ResultadoOperacion = '02'
									AND cl.Lista LIKE '%,' + LTRIM(RTRIM(p.IdMotivos)) + ',%')
				AND NOT EXISTS (SELECT 1 FROM dbo.tbl_Procesar_RespuestaCertificadoTraspasos p WITH (NOLOCK)
								WHERE p.RegistroTraspasoId = s.RegistroTraspasoId AND p.codigoRespuesta = '02'
									AND cl.Lista LIKE '%,' + LTRIM(RTRIM(p.Motivo)) + ',%')
				-- c) ya está en una muestra
				AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_MuestraFolio] mf WHERE mf.RegistroTraspasoId = s.RegistroTraspasoId)
			))
);
GO
