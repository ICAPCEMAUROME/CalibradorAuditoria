USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 15_Calibrador.Spp_AsignarFolios.sql. Elimina [Calibrador].[Spp_AsignarFolios]
	Tarea					: A.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Spp_AsignarFolios]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Spp_AsignarFolios];
END
GO

SELECT 'OK' AS Resultado;
GO
