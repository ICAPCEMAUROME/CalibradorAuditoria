USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Alta del submenú (pestaña) "Auditoría" bajo el menú "Calibrador"
	Tablas involucradas		: bo.tbl_Submenu
	Rollback				: Liberacion/Rollback/06_Submenu_Auditoria_Rollback.sql
	Depende de				: el menú "calibrador" (ReporteDetallado, script 03 de HU-01)
	Re-ejecutable			: Sí
	CUÁNDO SE EJECUTA		: en desa, hasta la tarea A.3, cuando exista la pantalla. Los submenús no filtran por
							  perfil: antes de eso, quien ve Calibrador vería una pestaña que no abre nada.
							  UrlSubmenu "auditoria" debe ser igual al path de la ruta en calibrador.routes.ts

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	DECLARE @IdMenu INT = (SELECT IdMenu FROM bo.tbl_Menu WHERE UrlMenu = 'calibrador');

	IF @IdMenu IS NULL
	BEGIN
		THROW 50000, 'No existe el menú "calibrador". Ejecute primero el script 03 de HU-01 (ReporteDetallado).', 1;
	END

	IF NOT EXISTS (SELECT 1 FROM bo.tbl_Submenu WHERE UrlSubmenu = 'auditoria' AND IdMenu = @IdMenu)
	BEGIN
		INSERT INTO bo.tbl_Submenu (NombreSubMenu, UrlSubmenu, IdMenu)
		VALUES (N'Auditoría', 'auditoria', @IdMenu);
	END

	COMMIT TRANSACTION;

	SELECT idSubmenu, NombreSubMenu, UrlSubmenu, IdMenu FROM bo.tbl_Submenu WHERE IdMenu = @IdMenu ORDER BY idSubmenu;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
