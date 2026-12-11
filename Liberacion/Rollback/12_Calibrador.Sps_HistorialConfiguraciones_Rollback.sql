USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 12_Calibrador.Sps_HistorialConfiguraciones.sql. Elimina [Calibrador].[Sps_HistorialConfiguraciones]
	Tarea					: A.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Sps_HistorialConfiguraciones]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Sps_HistorialConfiguraciones];
END
GO

SELECT 'OK' AS Resultado;
GO
