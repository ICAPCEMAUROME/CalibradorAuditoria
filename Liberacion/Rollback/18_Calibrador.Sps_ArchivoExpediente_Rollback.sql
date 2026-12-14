USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 18_Calibrador.Sps_ArchivoExpediente.sql. Elimina [Calibrador].[Sps_ArchivoExpediente]
	Tarea					: B.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Sps_ArchivoExpediente]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Sps_ArchivoExpediente];
END
GO

SELECT 'OK' AS Resultado;
GO
