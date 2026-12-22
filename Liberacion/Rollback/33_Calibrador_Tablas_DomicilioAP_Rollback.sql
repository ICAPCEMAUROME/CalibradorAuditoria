USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 33_Calibrador_Tablas_DomicilioAP.sql. Borra las dos tablas y sus datos
	Tablas involucradas		: Calibrador.tbl_BitacoraDomicilioAP, Calibrador.tbl_DomicilioAP
	Tarea					: C.7.2
	Ejecutar antes de		: el rollback 03 (la bitacora apunta a tbl_MuestraFolio)

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-21		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

IF OBJECT_ID('Calibrador.tbl_BitacoraDomicilioAP', 'U') IS NOT NULL
	DROP TABLE Calibrador.tbl_BitacoraDomicilioAP;

IF OBJECT_ID('Calibrador.tbl_DomicilioAP', 'U') IS NOT NULL
	DROP TABLE Calibrador.tbl_DomicilioAP;
GO

SELECT 'OK' AS Resultado;
GO
