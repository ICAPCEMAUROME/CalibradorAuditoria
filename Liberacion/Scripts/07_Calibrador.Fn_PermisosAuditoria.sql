USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Fn_PermisosAuditoria]', 'IF') IS NULL
	EXEC('CREATE FUNCTION [Calibrador].[Fn_PermisosAuditoria] (@p_Nomina INT) RETURNS TABLE AS RETURN (SELECT 1 AS PerfilUsuarioId)');
GO

ALTER FUNCTION [Calibrador].[Fn_PermisosAuditoria]
(
	@p_Nomina	INT
)
RETURNS TABLE
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Matriz de permisos de Auditoría por perfil (SPEC §5 y §10.A). Único lugar donde vive la regla:
					  los SPs la usan para dar banderas al front, filtrar datos y rechazar escrituras.
					  Cambiar quién ve qué = ALTER de esta función, sin tocar API ni front.
	Resultado		: Siempre una fila. Si la nómina no existe o no está activa, PerfilUsuarioId = NULL y todo en 0.
					  Solo usa los perfiles 1, 29, 30 y 31, que tienen el mismo Id en desa y producción.

	Ejemplos
		SELECT * FROM [Calibrador].[Fn_PermisosAuditoria](123456);

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación.
	----------------------------------------------------------------------------------------------------------------
	*/
RETURN
(
	SELECT
		p.PerfilUsuarioId																	AS PerfilUsuarioId,
		CONVERT(BIT, CASE WHEN p.PerfilUsuarioId <> 31				THEN 1 ELSE 0 END)		AS VerConsultaGeneral,
		CONVERT(BIT, CASE WHEN p.PerfilUsuarioId IN (1, 29, 30, 31)	THEN 1 ELSE 0 END)		AS VerAuditoria,
		CONVERT(BIT, CASE WHEN p.PerfilUsuarioId IN (1, 29, 30)		THEN 1 ELSE 0 END)		AS PuedeGenerarMuestreo,
		CONVERT(BIT, CASE WHEN p.PerfilUsuarioId IN (1, 29, 30)		THEN 1 ELSE 0 END)		AS VerTodosLosFolios,
		CONVERT(BIT, CASE WHEN p.PerfilUsuarioId IN (1, 29, 30, 31)	THEN 1 ELSE 0 END)		AS PuedeAuditar,
		CONVERT(BIT, CASE WHEN p.PerfilUsuarioId IN (1, 29)			THEN 1 ELSE 0 END)		AS PuedeReabrir,
		CONVERT(BIT, CASE WHEN p.PerfilUsuarioId IN (1, 29, 30)		THEN 1 ELSE 0 END)		AS VerReporteAuditorias
	FROM (SELECT 1 AS Fila) f
	OUTER APPLY (
		SELECT TOP 1 CONVERT(INT, u.PerfilUsuarioId) AS PerfilUsuarioId
		FROM dbo.tbl_Usuarios u WITH (NOLOCK)
		WHERE u.Nomina = @p_Nomina
			AND u.Activo = 1
		ORDER BY u.UsuarioId DESC
	) p
);
GO
