USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 05_MenuPerfilesUsuario_Auditoria.sql. Quita el acceso de los perfiles
							  29, 30 y 31 al menu "Calibrador". No toca a los perfiles 1, 2, 3 ni 25 de HU-01
	Tablas involucradas		: bo.tbl_MenuPerfilesUsuario
	Ejecutar antes de		: 04_Perfiles_Auditoria_Rollback.sql

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	DECLARE @IdMenu INT = (SELECT IdMenu FROM bo.tbl_Menu WHERE UrlMenu = 'calibrador');

	DELETE FROM bo.tbl_MenuPerfilesUsuario
	WHERE IdMenu = @IdMenu AND PerfilUsuarioId IN ('29', '30', '31');

	COMMIT TRANSACTION;

	SELECT 'OK' AS Resultado;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
