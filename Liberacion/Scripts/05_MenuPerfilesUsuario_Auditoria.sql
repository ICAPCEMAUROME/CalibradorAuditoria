USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Acceso al menú "Calibrador" para los perfiles 29 COORDINADOR A, 30 COORDINADOR B y
							  31 CALIBRADOR. Qué pestañas ve cada uno lo decide el front (SPEC §5)
	Tablas involucradas		: bo.tbl_MenuPerfilesUsuario (PerfilUsuarioId es VARCHAR(40): el Id va como texto)
	Rollback				: Liberacion/Rollback/05_MenuPerfilesUsuario_Auditoria_Rollback.sql
	Depende de				: 04_Perfiles_Auditoria.sql y el menú "calibrador" (ReporteDetallado, script 03 de HU-01)
	Re-ejecutable			: Sí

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

	IF (SELECT COUNT(*) FROM dbo.tbl_Catalogo_PerfilesUsuario WHERE PerfilUsuarioId IN (29, 30, 31)) < 3
	BEGIN
		THROW 50000, 'Faltan los perfiles 29, 30 o 31. Ejecute primero 04_Perfiles_Auditoria.sql.', 1;
	END

	INSERT INTO bo.tbl_MenuPerfilesUsuario (PerfilUsuarioId, IdMenu)
	SELECT p.PerfilUsuarioId, @IdMenu
	FROM (VALUES ('29'), ('30'), ('31')) AS p(PerfilUsuarioId)
	WHERE NOT EXISTS (
		SELECT 1 FROM bo.tbl_MenuPerfilesUsuario mpu
		WHERE mpu.PerfilUsuarioId = p.PerfilUsuarioId AND mpu.IdMenu = @IdMenu
	);

	COMMIT TRANSACTION;

	SELECT	mpu.PerfilUsuarioId, c.Descripcion, mpu.IdMenu, m.NombreMenu
	FROM bo.tbl_MenuPerfilesUsuario mpu
	INNER JOIN bo.tbl_Menu m ON m.IdMenu = mpu.IdMenu
	INNER JOIN dbo.tbl_Catalogo_PerfilesUsuario c ON CONVERT(VARCHAR(40), c.PerfilUsuarioId) = mpu.PerfilUsuarioId
	WHERE mpu.IdMenu = @IdMenu AND mpu.PerfilUsuarioId IN ('29', '30', '31')
	ORDER BY c.PerfilUsuarioId;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
