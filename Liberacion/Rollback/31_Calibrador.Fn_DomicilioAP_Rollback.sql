USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 31_Calibrador.Fn_DomicilioAP.sql. Elimina [Calibrador].[Fn_DomicilioAP]
	Tarea					: C.4.3
	Ejecutar despues de		: el rollback 21, que usa la funcion

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-18		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Fn_DomicilioAP]', 'IF') IS NOT NULL
BEGIN
	DROP FUNCTION [Calibrador].[Fn_DomicilioAP];
END
GO

SELECT 'OK' AS Resultado;
GO
