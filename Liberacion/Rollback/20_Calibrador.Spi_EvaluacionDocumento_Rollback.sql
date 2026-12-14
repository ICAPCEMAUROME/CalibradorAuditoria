USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 20_Calibrador.Spi_EvaluacionDocumento.sql. Elimina [Calibrador].[Spi_EvaluacionDocumento]
	Tarea					: B.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Spi_EvaluacionDocumento]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Spi_EvaluacionDocumento];
END
GO

SELECT 'OK' AS Resultado;
GO
