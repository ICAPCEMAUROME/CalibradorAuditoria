USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 17_Calibrador.Sps_ExpedienteAuditoria.sql. Elimina [Calibrador].[Sps_ExpedienteAuditoria]
	Tarea					: B.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Sps_ExpedienteAuditoria]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Sps_ExpedienteAuditoria];
END
GO

SELECT 'OK' AS Resultado;
GO
