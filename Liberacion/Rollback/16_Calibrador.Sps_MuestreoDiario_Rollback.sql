USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 16_Calibrador.Sps_MuestreoDiario.sql. Elimina [Calibrador].[Sps_MuestreoDiario]
	Tarea					: A.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Sps_MuestreoDiario]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Sps_MuestreoDiario];
END
GO

SELECT 'OK' AS Resultado;
GO
