USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 08_Calibrador.Sps_PermisosAuditoria.sql. Elimina [Calibrador].[Sps_PermisosAuditoria]
	Tarea					: A.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Sps_PermisosAuditoria]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Sps_PermisosAuditoria];
END
GO

SELECT 'OK' AS Resultado;
GO
