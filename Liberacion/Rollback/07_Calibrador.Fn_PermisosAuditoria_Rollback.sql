USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 07_Calibrador.Fn_PermisosAuditoria.sql. Elimina [Calibrador].[Fn_PermisosAuditoria]
	Tarea					: A.1
	Ejecutar despues de		: los rollbacks 08 a 16 (esos SPs usan la funcion)

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Fn_PermisosAuditoria]', 'IF') IS NOT NULL
BEGIN
	DROP FUNCTION [Calibrador].[Fn_PermisosAuditoria];
END
GO

SELECT 'OK' AS Resultado;
GO
