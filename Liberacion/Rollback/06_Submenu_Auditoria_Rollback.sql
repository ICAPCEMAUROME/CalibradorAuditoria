USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 06_Submenu_Auditoria.sql. Quita el submenu "auditoria" del menu
							  "Calibrador". No toca "reporte-detallado" de HU-01
	Tablas involucradas		: bo.tbl_Submenu

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	DECLARE @IdMenu INT = (SELECT IdMenu FROM bo.tbl_Menu WHERE UrlMenu = 'calibrador');

	DELETE FROM bo.tbl_Submenu
	WHERE UrlSubmenu = 'auditoria' AND IdMenu = @IdMenu;

	COMMIT TRANSACTION;

	SELECT 'OK' AS Resultado;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
