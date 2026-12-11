USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 11_Calibrador.Spi_ConfiguracionMuestra.sql. Elimina [Calibrador].[Spi_ConfiguracionMuestra]
	Tarea					: A.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Spi_ConfiguracionMuestra]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Spi_ConfiguracionMuestra];
END
GO

SELECT 'OK' AS Resultado;
GO
