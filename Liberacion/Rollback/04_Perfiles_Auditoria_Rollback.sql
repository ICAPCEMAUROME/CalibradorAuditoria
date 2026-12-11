USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 04_Perfiles_Auditoria.sql. Borra los perfiles 29 COORDINADOR A,
							  30 COORDINADOR B y 31 CALIBRADOR
	Tablas involucradas		: dbo.tbl_Catalogo_PerfilesUsuario
	Ejecutar despues de		: 05_MenuPerfilesUsuario_Auditoria_Rollback.sql
	Proteccion				: se detiene si algun usuario o menu todavia usa esos perfiles. Antes hay que regresar
							  a los usuarios a su perfil anterior
	Nota					: no regresa el contador de la tabla (queda en 31); volver a correr el 04 reusa los
							  mismos Ids

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	-- Literales de texto: sirven si la columna es INT o VARCHAR (en bo.tbl_MenuPerfilesUsuario es VARCHAR(40))
	IF EXISTS (SELECT 1 FROM dbo.tbl_Usuarios WHERE PerfilUsuarioId IN ('29', '30', '31'))
	BEGIN
		THROW 50000, 'Hay usuarios con los perfiles 29, 30 o 31. Regreselos a su perfil anterior antes de este rollback.', 1;
	END

	IF EXISTS (SELECT 1 FROM bo.tbl_MenuPerfilesUsuario WHERE PerfilUsuarioId IN ('29', '30', '31'))
	BEGIN
		THROW 50000, 'Los perfiles 29, 30 o 31 todavia tienen menu. Ejecute primero 05_MenuPerfilesUsuario_Auditoria_Rollback.sql.', 1;
	END

	DELETE FROM dbo.tbl_Catalogo_PerfilesUsuario
	WHERE PerfilUsuarioId IN (29, 30, 31);

	COMMIT TRANSACTION;

	SELECT 'OK' AS Resultado;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
