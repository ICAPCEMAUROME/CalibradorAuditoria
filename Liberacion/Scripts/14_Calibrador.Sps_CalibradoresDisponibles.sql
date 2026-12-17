USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_CalibradoresDisponibles]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_CalibradoresDisponibles] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_CalibradoresDisponibles]
(
	@p_Nomina		INT		= NULL,
	@p_IdMuestra	INT		= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Modal Auto-asignar: folios por asignar de la muestra y personas que pueden recibir folios.
					  Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 FoliosPorAsignar. RS3 personas (orden por nombre).
	Lógica			: FoliosPorAsignar = folios en Pendiente de la muestra (asignados o no: Repartir los vuelve a repartir).
					  Personas = usuarios activos con perfil 31 Calibrador: los folios se asignan solo a calibradores (HU-04, P-42).
					  El perfil sale de Fn_PermisosAuditoria, igual que al validar la asignación. Disponible siempre 1 (P-08).

	Ejemplos
		EXEC [Calibrador].[Sps_CalibradoresDisponibles] @p_Nomina = 123456, @p_IdMuestra = 1;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	0002	Mauro Mendez			2026-12-17		Lógica real (tarea A.4.5).
	0003	Mauro Mendez			2026-12-17		Solo perfil 31 Calibrador (P-42).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion			BIT				= 1,
		@Mensaje			VARCHAR(500)	= 'OK',
		@FoliosPorAsignar	INT				= 0;

	DECLARE @Personas TABLE (
		Nomina		INT PRIMARY KEY,
		Nombre		VARCHAR(150),
		Perfil		VARCHAR(50),
		Disponible	BIT
	);

	BEGIN TRY
		IF NOT EXISTS (SELECT 1 FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina) WHERE PuedeGenerarMuestreo = 1)
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite asignar folios.';

		IF @Ejecucion = 1 AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_Muestra] WHERE IdMuestra = @p_IdMuestra)
			SELECT @Ejecucion = 0, @Mensaje = 'La muestra no existe.';

		IF @Ejecucion = 1
		BEGIN
			SELECT @FoliosPorAsignar = COUNT(*)
			FROM [Calibrador].[tbl_MuestraFolio]
			WHERE IdMuestra = @p_IdMuestra AND IdEstatusAuditoria = 1;

			INSERT INTO @Personas (Nomina, Nombre, Perfil, Disponible)
			SELECT	n.Nomina,
					ISNULL(RTRIM(u.Nombre), '') + ISNULL(' ' + NULLIF(RTRIM(u.ApellidoPaterno), ''), '') + ISNULL(' ' + NULLIF(RTRIM(u.ApellidoMaterno), ''), ''),
					'Calibrador',
					1
			FROM (SELECT DISTINCT Nomina FROM dbo.tbl_Usuarios WITH (NOLOCK)
				  WHERE Activo = 1 AND PerfilUsuarioId = 31 AND Nomina IS NOT NULL) n
			CROSS APPLY [Calibrador].[Fn_PermisosAuditoria](n.Nomina) p
			OUTER APPLY (
				SELECT TOP 1 x.Nombre, x.ApellidoPaterno, x.ApellidoMaterno
				FROM dbo.tbl_Usuarios x WITH (NOLOCK)
				WHERE x.Nomina = n.Nomina AND x.Activo = 1
				ORDER BY x.UsuarioId DESC
			) u
			WHERE p.PerfilUsuarioId = 31;
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_CalibradoresDisponibles] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
		DELETE FROM @Personas;
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @FoliosPorAsignar AS FoliosPorAsignar
	WHERE @Ejecucion = 1;

	SELECT Nomina, Nombre, Perfil, Disponible
	FROM @Personas
	WHERE @Ejecucion = 1
	ORDER BY Nombre;
END
GO
