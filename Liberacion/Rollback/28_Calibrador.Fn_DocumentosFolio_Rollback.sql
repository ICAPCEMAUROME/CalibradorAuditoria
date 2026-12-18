USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 28_Calibrador.Fn_DocumentosFolio.sql. Elimina [Calibrador].[Fn_DocumentosFolio]
	Tarea					: B.4.2
	Ejecutar despues de		: los rollbacks de los SPs que usan la funcion (17, 18, 19 y 20)

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-18		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Fn_DocumentosFolio]', 'IF') IS NOT NULL
BEGIN
	DROP FUNCTION [Calibrador].[Fn_DocumentosFolio];
END
GO

SELECT 'OK' AS Resultado;
GO
