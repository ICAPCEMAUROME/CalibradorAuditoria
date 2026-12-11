USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 03_Calibrador_Tablas_Auditoria.sql. Borra las 6 tablas de negocio de
							  Auditoria en orden inverso a sus llaves foraneas. Borra tambien sus datos.
							  No toca los catalogos (script 01) ni el esquema Calibrador
	Tablas involucradas		: Calibrador.tbl_BitacoraEstatusFolio, Calibrador.tbl_MarcajeFolio,
							  Calibrador.tbl_EvaluacionDocumento, Calibrador.tbl_MuestraFolio,
							  Calibrador.tbl_Muestra, Calibrador.tbl_ConfiguracionMuestra
	Ejecutar antes de		: 01_Calibrador_Catalogos_Auditoria_Rollback.sql

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	IF OBJECT_ID('Calibrador.tbl_BitacoraEstatusFolio', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_BitacoraEstatusFolio;

	IF OBJECT_ID('Calibrador.tbl_MarcajeFolio', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_MarcajeFolio;

	IF OBJECT_ID('Calibrador.tbl_EvaluacionDocumento', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_EvaluacionDocumento;

	IF OBJECT_ID('Calibrador.tbl_MuestraFolio', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_MuestraFolio;

	IF OBJECT_ID('Calibrador.tbl_Muestra', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_Muestra;

	IF OBJECT_ID('Calibrador.tbl_ConfiguracionMuestra', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_ConfiguracionMuestra;

	COMMIT TRANSACTION;

	SELECT 'OK' AS Resultado;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
