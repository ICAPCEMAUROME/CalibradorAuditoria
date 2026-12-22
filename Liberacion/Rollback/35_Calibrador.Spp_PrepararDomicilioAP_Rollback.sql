USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 35_Calibrador.Spp_PrepararDomicilioAP.sql. Elimina [Calibrador].[Spp_PrepararDomicilioAP]
	Tarea					: C.7.2

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-21		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Spp_PrepararDomicilioAP]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Spp_PrepararDomicilioAP];
END
GO

SELECT 'OK' AS Resultado;
GO
