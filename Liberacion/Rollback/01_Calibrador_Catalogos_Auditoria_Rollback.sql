USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 01_Calibrador_Catalogos_Auditoria.sql. Borra los 4 catalogos de Auditoria.
							  Nunca borra el esquema Calibrador (ahi vive Calibrador.Sps_ReporteDetallado)
	Tablas involucradas		: Calibrador.tbl_CatDocumentoExpediente, Calibrador.tbl_CatObservacionMarcaje,
							  Calibrador.tbl_CatTipoHallazgo, Calibrador.tbl_CatEstatusAuditoria
	Ejecutar despues de		: el rollback de las tablas de negocio (si ya existen, sus llaves foraneas
							  impiden borrar los catalogos y este script falla sin borrar nada)

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	IF OBJECT_ID('Calibrador.tbl_CatDocumentoExpediente', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_CatDocumentoExpediente;

	IF OBJECT_ID('Calibrador.tbl_CatObservacionMarcaje', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_CatObservacionMarcaje;

	IF OBJECT_ID('Calibrador.tbl_CatTipoHallazgo', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_CatTipoHallazgo;

	IF OBJECT_ID('Calibrador.tbl_CatEstatusAuditoria', 'U') IS NOT NULL
		DROP TABLE Calibrador.tbl_CatEstatusAuditoria;

	COMMIT TRANSACTION;

	SELECT 'OK' AS Resultado;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
