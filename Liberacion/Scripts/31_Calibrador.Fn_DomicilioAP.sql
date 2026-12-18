USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Fn_DomicilioAP]', 'IF') IS NULL
	EXEC('CREATE FUNCTION [Calibrador].[Fn_DomicilioAP]() RETURNS TABLE AS RETURN (SELECT 1 AS Pendiente)');
GO

ALTER FUNCTION [Calibrador].[Fn_DomicilioAP]
(
	@p_RegistroTraspasoId	INT
)
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Coordenadas del domicilio del AP de un folio.
					  -- PENDIENTE (P-10): PROVISIONAL, devuelve las de la Constancia CURP del mismo folio. Cuando se
					  sepa la fuente real solo cambia esta función.
	Resultado		: Latitud y Longitud; sin renglones si no hay dato.
	Ejemplo			: SELECT * FROM [Calibrador].[Fn_DomicilioAP](10000457);

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-18		Creación (tarea C.4.3).
	----------------------------------------------------------------------------------------------------------------	*/
RETURNS TABLE
AS
RETURN
(
	SELECT Latitud, Longitud
	FROM [Calibrador].[Fn_CoordenadasFolio](@p_RegistroTraspasoId)
	WHERE IdDocumentoExpediente = 1			-- Constancia CURP
		AND Latitud IS NOT NULL
);
GO
