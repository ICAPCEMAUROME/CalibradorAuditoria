USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 21_Calibrador.Sps_GeolocalizacionFolio.sql. Elimina [Calibrador].[Sps_GeolocalizacionFolio]
	Tarea					: C.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Sps_GeolocalizacionFolio]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Sps_GeolocalizacionFolio];
END
GO

SELECT 'OK' AS Resultado;
GO
