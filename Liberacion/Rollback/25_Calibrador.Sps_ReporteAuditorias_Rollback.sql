USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 25_Calibrador.Sps_ReporteAuditorias.sql. Elimina [Calibrador].[Sps_ReporteAuditorias]
	Tarea					: D.1

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('[Calibrador].[Sps_ReporteAuditorias]', 'P') IS NOT NULL
BEGIN
	DROP PROCEDURE [Calibrador].[Sps_ReporteAuditorias];
END
GO

SELECT 'OK' AS Resultado;
GO
