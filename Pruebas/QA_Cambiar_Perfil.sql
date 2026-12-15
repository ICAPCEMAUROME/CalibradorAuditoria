USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo	: Herramienta de QA para desaiis01. Cambia el perfil de TU usuario para ver la pantalla como otro rol
				  (29 Coordinador A, 30 Coordinador B, 31 Calibrador, 1 Administrador)
	NO se libera: no va a producción ni al paquete de liberación

	Cómo usarlo
		1. Captura tu nómina en @Nomina y el perfil que quieres probar en @PerfilNuevo.
		2. Ejecuta todo el script. Anota el "PerfilOriginal" que aparece en el resultado.
		3. Cierra sesión en la plataforma y vuelve a entrar (el perfil se lee al iniciar sesión).
		4. Para volver a tu perfil, pon el PerfilOriginal en @PerfilNuevo y ejecuta de nuevo.
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @Nomina			INT = 0;	-- <== tu nómina
DECLARE @PerfilNuevo	INT = 29;	-- <== 1(ADMINISTRADOR), 29(COORDINADOR A), 30(COORDINADOR B), 31(CALIBRADOR) (o tu perfil original para restaurarlo)

BEGIN TRY

	IF @Nomina = 0
		THROW 50000, 'Captura tu nómina en @Nomina.', 1;

	IF NOT EXISTS (SELECT 1 FROM dbo.tbl_Catalogo_PerfilesUsuario WHERE PerfilUsuarioId = @PerfilNuevo)
		THROW 50000, 'El perfil no existe en dbo.tbl_Catalogo_PerfilesUsuario.', 1;

	-- Mismo usuario que lee Calibrador.Fn_PermisosAuditoria: activo y el más reciente
	DECLARE @UsuarioId INT = (
		SELECT TOP 1 u.UsuarioId
		FROM dbo.tbl_Usuarios u
		WHERE u.Nomina = @Nomina AND u.Activo = 1
		ORDER BY u.UsuarioId DESC
	);

	IF @UsuarioId IS NULL
		THROW 50000, 'No hay un usuario activo con esa nómina en dbo.tbl_Usuarios. No se cambió nada.', 1;

	DECLARE @PerfilOriginal INT = (SELECT CONVERT(INT, PerfilUsuarioId) FROM dbo.tbl_Usuarios WHERE UsuarioId = @UsuarioId);

	UPDATE dbo.tbl_Usuarios
	SET PerfilUsuarioId = @PerfilNuevo
	WHERE UsuarioId = @UsuarioId;

	SELECT	@Nomina AS Nomina,
			@PerfilOriginal AS PerfilOriginal,
			(SELECT Descripcion FROM dbo.tbl_Catalogo_PerfilesUsuario WHERE PerfilUsuarioId = @PerfilOriginal) AS DescripcionOriginal,
			@PerfilNuevo AS PerfilNuevo,
			(SELECT Descripcion FROM dbo.tbl_Catalogo_PerfilesUsuario WHERE PerfilUsuarioId = @PerfilNuevo) AS DescripcionNueva,
			'Cierra sesión y vuelve a entrar para ver el cambio.' AS Aviso;

END TRY
BEGIN CATCH

	THROW;

END CATCH
GO
