USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 26_Calibrador.Fn_UniversoMuestra.sql. Elimina [Calibrador].[Fn_UniversoMuestra]
	Tarea					: A.4.1
	Ejecutar despues de		: los rollbacks de los SPs que usan la funcion (09, 11 y 13)

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-16		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Fn_UniversoMuestra]', 'IF') IS NOT NULL
BEGIN
	DROP FUNCTION [Calibrador].[Fn_UniversoMuestra];
END
GO

SELECT 'OK' AS Resultado;
GO
