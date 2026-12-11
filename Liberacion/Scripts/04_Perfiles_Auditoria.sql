USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Alta de los perfiles de Auditoría con Id fijo, igual en desa y producción, porque el
							  front decide pestañas y botones por Id: 29 COORDINADOR A, 30 COORDINADOR B, 31 CALIBRADOR
	Tablas involucradas		: dbo.tbl_Catalogo_PerfilesUsuario
	Rollback				: Liberacion/Rollback/04_Perfiles_Auditoria_Rollback.sql
	Re-ejecutable			: Sí. Si el Id ya existe con el mismo nombre, no hace nada
	Protección				: si el 29, 30 o 31 existe con otro nombre, o alguno de los nombres existe con otro Id,
							  se detiene sin insertar (nunca da Auditoría a un perfil ajeno)
	Nota					: con IDENTITY_INSERT el contador de la tabla sube a 31; el siguiente perfil que se cree
							  será el 32. No afecta a los perfiles existentes

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @Perfiles TABLE (PerfilUsuarioId INT NOT NULL, Descripcion VARCHAR(50) NOT NULL);

INSERT INTO @Perfiles (PerfilUsuarioId, Descripcion)
VALUES	(29, 'COORDINADOR A'),
		(30, 'COORDINADOR B'),
		(31, 'CALIBRADOR');

BEGIN TRANSACTION;

BEGIN TRY

	IF EXISTS (
		SELECT 1
		FROM dbo.tbl_Catalogo_PerfilesUsuario c
		INNER JOIN @Perfiles p
			ON (c.PerfilUsuarioId = p.PerfilUsuarioId AND c.Descripcion <> p.Descripcion)
			OR (c.Descripcion = p.Descripcion AND c.PerfilUsuarioId <> p.PerfilUsuarioId)
	)
	BEGIN
		THROW 50000, 'Los Ids 29 a 31 o los nombres de los perfiles de Auditoría ya los usa otro perfil. Revise dbo.tbl_Catalogo_PerfilesUsuario antes de continuar.', 1;
	END

	SET IDENTITY_INSERT dbo.tbl_Catalogo_PerfilesUsuario ON;

	INSERT INTO dbo.tbl_Catalogo_PerfilesUsuario (PerfilUsuarioId, Descripcion)
	SELECT p.PerfilUsuarioId, p.Descripcion
	FROM @Perfiles p
	WHERE NOT EXISTS (
		SELECT 1 FROM dbo.tbl_Catalogo_PerfilesUsuario c
		WHERE c.PerfilUsuarioId = p.PerfilUsuarioId
	);

	SET IDENTITY_INSERT dbo.tbl_Catalogo_PerfilesUsuario OFF;

	COMMIT TRANSACTION;

	SELECT	c.PerfilUsuarioId, c.Descripcion,
			IDENT_CURRENT('dbo.tbl_Catalogo_PerfilesUsuario') AS IdentidadActual
	FROM dbo.tbl_Catalogo_PerfilesUsuario c
	WHERE c.PerfilUsuarioId IN (29, 30, 31)
	ORDER BY c.PerfilUsuarioId;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	-- IDENTITY_INSERT es de la sesión y la transacción no lo deshace
	SET IDENTITY_INSERT dbo.tbl_Catalogo_PerfilesUsuario OFF;

	THROW;

END CATCH
GO
