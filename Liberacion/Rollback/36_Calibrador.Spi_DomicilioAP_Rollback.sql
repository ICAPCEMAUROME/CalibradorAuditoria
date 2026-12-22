USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 36_Calibrador.Spi_DomicilioAP.sql. Elimina [Calibrador].[Spi_DomicilioAP]
	Tarea					: C.7.2

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-21		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Spi_DomicilioAP]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Spi_DomicilioAP];
END
GO

SELECT 'OK' AS Resultado;
GO
