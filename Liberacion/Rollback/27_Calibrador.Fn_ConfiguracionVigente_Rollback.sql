USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 27_Calibrador.Fn_ConfiguracionVigente.sql. Elimina [Calibrador].[Fn_ConfiguracionVigente]
	Tarea					: A.4.4
	Ejecutar despues de		: los rollbacks 10 y 13 (esos SPs usan la funcion)

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-17		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Fn_ConfiguracionVigente]', 'IF') IS NOT NULL
BEGIN
	DROP FUNCTION [Calibrador].[Fn_ConfiguracionVigente];
END
GO

SELECT 'OK' AS Resultado;
GO
