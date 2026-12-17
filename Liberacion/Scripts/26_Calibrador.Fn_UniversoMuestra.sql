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
	@p_IncluyeUEAP	BIT
)
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Universo de folios de la muestra (SPEC §4.1 puntos 1 a 4 y §4.2). Único lugar de la regla:
					  la usan los indicadores, la configuración y la generación. NO aplica las exclusiones
					  (AP con riesgo, rechazos PROCESAR, muestras anteriores).
	Resultado		: Un renglón por folio. ResultadoIA: 1 Aceptado, 2 Rechazado. IdOrigenTramite: 1 APK, 2 UEAP.
	Ejemplo			: SELECT * FROM [Calibrador].[Fn_UniversoMuestra]('20261201', '20261203', 1, 1) OPTION (RECOMPILE);

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-16		Creación (tarea A.4.1).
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
);
GO
