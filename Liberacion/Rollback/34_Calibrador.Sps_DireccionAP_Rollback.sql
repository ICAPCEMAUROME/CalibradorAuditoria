USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 34_Calibrador.Sps_DireccionAP.sql. Elimina [Calibrador].[Sps_DireccionAP]
	Tarea					: C.7.2

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-21		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Sps_DireccionAP]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Sps_DireccionAP];
END
GO

SELECT 'OK' AS Resultado;
GO
