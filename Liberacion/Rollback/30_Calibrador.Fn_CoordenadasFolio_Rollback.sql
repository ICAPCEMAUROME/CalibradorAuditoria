USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 30_Calibrador.Fn_CoordenadasFolio.sql. Elimina [Calibrador].[Fn_CoordenadasFolio]
	Tarea					: C.4.3
	Ejecutar despues de		: los rollbacks 21 y 31, que usan la funcion

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-18		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Fn_CoordenadasFolio]', 'IF') IS NOT NULL
BEGIN
	DROP FUNCTION [Calibrador].[Fn_CoordenadasFolio];
END
GO

SELECT 'OK' AS Resultado;
GO
