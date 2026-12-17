USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Fn_ConfiguracionVigente]', 'IF') IS NULL
	EXEC('CREATE FUNCTION [Calibrador].[Fn_ConfiguracionVigente]() RETURNS TABLE AS RETURN (SELECT 1 AS Pendiente)');
GO

ALTER FUNCTION [Calibrador].[Fn_ConfiguracionVigente]()
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Configuración de la muestra vigente. Único lugar de la regla; la usan Sps_ConfiguracionVigente
					  (tarjeta) y Spp_GenerarMuestra (generación).
	Regla			: la última configuración de Calibrador.tbl_ConfiguracionMuestra, solo si se registró hoy (la HU fija
					  1 día). Si no, la predeterminada de los parámetros AUD_MUESTRA_*_DEFAULT con ambos orígenes
					  (IdConfiguracionMuestra, FechaRegistro y NominaRegistro en NULL).
	Resultado		: Una fila. Sin fila si no existe configuración de hoy y faltan los parámetros: quien la usa responde
					  con su mensaje.
	Ejemplo			: SELECT * FROM [Calibrador].[Fn_ConfiguracionVigente]();

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-17		Creación (tarea A.4.4): la regla estaba repetida en los SPs 10 y 13.
	----------------------------------------------------------------------------------------------------------------	*/
RETURNS TABLE
AS
RETURN
(
	SELECT TOP 1 x.IdConfiguracionMuestra, x.IncluyeAPK, x.IncluyeUEAP, x.FoliosAceptados, x.FoliosRechazados,
				 x.FechaRegistro, x.NominaRegistro
	FROM (
		SELECT	1 AS Orden, c.IdConfiguracionMuestra, c.IncluyeAPK, c.IncluyeUEAP, c.FoliosAceptados, c.FoliosRechazados,
				c.FechaRegistro, c.NominaRegistro
		FROM [Calibrador].[tbl_ConfiguracionMuestra] c
		WHERE c.FechaRegistro >= CONVERT(DATE, GETDATE())

		UNION ALL

		SELECT	2, CONVERT(INT, NULL), CONVERT(BIT, 1), CONVERT(BIT, 1), CONVERT(INT, a.Valor), CONVERT(INT, r.Valor),
				CONVERT(DATETIME, NULL), CONVERT(INT, NULL)
		FROM dbo.tbl_Catalogo_Parametros a
		INNER JOIN dbo.tbl_Catalogo_Parametros r ON r.Clave = 'AUD_MUESTRA_RECHAZADOS_DEFAULT'
		WHERE a.Clave = 'AUD_MUESTRA_ACEPTADOS_DEFAULT'
	) x
	ORDER BY x.Orden, x.IdConfiguracionMuestra DESC
);
GO
