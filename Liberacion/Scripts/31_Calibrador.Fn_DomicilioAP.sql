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
	Objetivo		: Coordenadas del domicilio del AP de un folio de la muestra (SPEC §4.9). Lee lo que guardó
					  Spi_DomicilioAP con la respuesta de Google; aquí no se llama a Google ni a RH.
	Resultado		: Latitud, Longitud y Aproximado (1 = Google solo ubicó la calle, no el número). Sin renglones si no hay
					  domicilio ubicado o ya venció (30 días).
	Ejemplo			: SELECT * FROM [Calibrador].[Fn_DomicilioAP](10000457);

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-18		Creación (tarea C.4.3).
	0002	Mauro Mendez			2026-12-21		Domicilio real en lugar de la Constancia CURP; agrega Aproximado (tarea C.7.2).
	----------------------------------------------------------------------------------------------------------------	*/
RETURNS TABLE
AS
RETURN
(
	SELECT
		d.Latitud,
		d.Longitud,
		CONVERT(BIT, CASE WHEN d.Resultado = 'CALLE' THEN 1 ELSE 0 END) AS Aproximado
	FROM [Calibrador].[tbl_MuestraFolio] f WITH (NOLOCK)
	INNER JOIN [Calibrador].[tbl_DomicilioAP] d WITH (NOLOCK)
		ON d.NominaAP = f.NominaAP
	WHERE f.RegistroTraspasoId = @p_RegistroTraspasoId
		AND d.Latitud IS NOT NULL
		AND d.FechaConsulta > DATEADD(DAY, -30, GETDATE())
);
GO
