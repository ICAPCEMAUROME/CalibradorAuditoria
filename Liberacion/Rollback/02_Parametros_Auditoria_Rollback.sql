USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 02_Parametros_Auditoria.sql. Borra las 4 claves AUD_* que agrega
	Tablas involucradas		: dbo.tbl_Catalogo_Parametros

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	DELETE FROM dbo.tbl_Catalogo_Parametros
	WHERE Clave IN (
		'AUD_MUESTRA_ACEPTADOS_DEFAULT',
		'AUD_MUESTRA_RECHAZADOS_DEFAULT',
		'AUD_DISTRIBUCION_FIN_SEMANA',
		'AUD_PROCESAR_RECHAZOS_EXCLUIDOS'
	);

	COMMIT TRANSACTION;

	SELECT 'OK' AS Resultado;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
