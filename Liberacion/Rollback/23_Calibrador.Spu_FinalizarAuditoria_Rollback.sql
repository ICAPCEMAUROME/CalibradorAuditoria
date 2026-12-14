USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 23_Calibrador.Spu_FinalizarAuditoria.sql. Elimina [Calibrador].[Spu_FinalizarAuditoria]
	Tarea					: C.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Spu_FinalizarAuditoria]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Spu_FinalizarAuditoria];
END
GO

SELECT 'OK' AS Resultado;
GO
