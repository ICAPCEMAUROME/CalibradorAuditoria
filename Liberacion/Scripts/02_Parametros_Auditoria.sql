USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Parámetros de Auditoría que leen los SPs de la muestra: cantidades de la
							  configuración predeterminada, reparto de fin de semana y claves de rechazo de
							  PROCESAR que excluyen un folio
	Tablas involucradas		: dbo.tbl_Catalogo_Parametros
	Rollback				: Liberacion/Rollback/02_Parametros_Auditoria_Rollback.sql
	Depende de				: (ninguno)
	Re-ejecutable			: Sí. Inserta solo las claves que faltan y no modifica valores existentes

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	INSERT INTO dbo.tbl_Catalogo_Parametros (Clave, Valor, Descripcion)
	SELECT v.Clave, v.Valor, v.Descripcion
	FROM (VALUES
		('AUD_MUESTRA_ACEPTADOS_DEFAULT',	'40',
			'Auditoría: folios aceptados por IA de la configuración predeterminada de la muestra'),
		('AUD_MUESTRA_RECHAZADOS_DEFAULT',	'40',
			'Auditoría: folios rechazados por IA de la configuración predeterminada de la muestra'),
		('AUD_DISTRIBUCION_FIN_SEMANA',		'14,13;13,14;13,13',
			'Auditoría: aceptados,rechazados de viernes;sábado;domingo con la configuración predeterminada'),
		('AUD_PROCESAR_RECHAZOS_EXCLUIDOS',	'026,027,494',
			'Auditoría: claves de rechazo de PROCESAR que excluyen un folio de la muestra')
	) AS v(Clave, Valor, Descripcion)
	WHERE NOT EXISTS (SELECT 1 FROM dbo.tbl_Catalogo_Parametros p WHERE p.Clave = v.Clave);

	COMMIT TRANSACTION;

	SELECT Clave, Valor, Descripcion
	FROM dbo.tbl_Catalogo_Parametros
	WHERE Clave LIKE 'AUD[_]%'
	ORDER BY Clave;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
