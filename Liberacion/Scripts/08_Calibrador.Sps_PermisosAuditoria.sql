USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_PermisosAuditoria]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_PermisosAuditoria] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_PermisosAuditoria]
(
	@p_Nomina	INT	= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Banderas de permisos del usuario para el layout de calibrador (pestañas Consulta general y
					  Auditoría, botón Reporte de auditorías) y los botones de Auditoría. Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 una fila con las columnas de Fn_PermisosAuditoria.

	Ejemplos
		EXEC [Calibrador].[Sps_PermisosAuditoria] @p_Nomina = 123456;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación (tarea A.1). Real desde el esqueleto.
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion		BIT				= 1,
		@Mensaje		VARCHAR(500)	= 'OK';

	DECLARE @Permisos TABLE (
		PerfilUsuarioId			INT,
		VerConsultaGeneral		BIT,
		VerAuditoria			BIT,
		PuedeGenerarMuestreo	BIT,
		VerTodosLosFolios		BIT,
		PuedeAuditar			BIT,
		PuedeReabrir			BIT,
		VerReporteAuditorias	BIT
	);

	BEGIN TRY
		INSERT INTO @Permisos (PerfilUsuarioId, VerConsultaGeneral, VerAuditoria, PuedeGenerarMuestreo, VerTodosLosFolios, PuedeAuditar, PuedeReabrir, VerReporteAuditorias)
		SELECT PerfilUsuarioId, VerConsultaGeneral, VerAuditoria, PuedeGenerarMuestreo, VerTodosLosFolios, PuedeAuditar, PuedeReabrir, VerReporteAuditorias
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_PermisosAuditoria] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT PerfilUsuarioId, VerConsultaGeneral, VerAuditoria, PuedeGenerarMuestreo, VerTodosLosFolios, PuedeAuditar, PuedeReabrir, VerReporteAuditorias
	FROM @Permisos
	WHERE @Ejecucion = 1;
END
GO
