USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 22_Calibrador.Spi_MarcajeGeolocalizacion.sql. Elimina [Calibrador].[Spi_MarcajeGeolocalizacion]
	Tarea					: C.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Spi_MarcajeGeolocalizacion]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Spi_MarcajeGeolocalizacion];
END
GO

SELECT 'OK' AS Resultado;
GO
