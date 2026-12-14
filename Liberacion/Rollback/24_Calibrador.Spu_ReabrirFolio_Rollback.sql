USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 24_Calibrador.Spu_ReabrirFolio.sql. Elimina [Calibrador].[Spu_ReabrirFolio]
	Tarea					: C.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Spu_ReabrirFolio]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Spu_ReabrirFolio];
END
GO

SELECT 'OK' AS Resultado;
GO
