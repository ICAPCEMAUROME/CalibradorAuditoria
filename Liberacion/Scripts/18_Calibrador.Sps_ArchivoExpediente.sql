USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_ArchivoExpediente]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_ArchivoExpediente] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_ArchivoExpediente]
(
	@p_Nomina					INT			= NULL,
	@p_IdMuestraFolio			INT			= NULL,
	@p_IdDocumentoExpediente	TINYINT		= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Comprueba que la persona puede ver el documento y le dice al API qué archivo abrir. El API busca la
					  ruta con ICAP_Documental.dbo.Sps_Documental_ExpedienteDetalle, y el script del video con
					  dbo.Sps_Video_ObtieneScript. Uso interno: nada de esto llega al front. Contrato: SPEC §10.B.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 RegistroTraspasoId, ClaveDocumento (claves separadas por coma,
					  en orden de preferencia: se abre la primera que exista en el expediente) y
					  Consecutivo (archivo de esa clave: en la INE 1 anverso y 2 reverso; NULL = trae uno solo).
	Esqueleto (B.1)	: permiso real; folios 1 a 80 de ejemplo, como en Sps_ExpedienteAuditoria. Todos apuntan a un mismo
					  folio REAL de desa (@RegistroTraspasoEjemplo), para probar los archivos desde la B.2. El bloque 1 de
					  Pruebas/FlujoB/B1_Pruebas_SPs_Expediente.sql muestra qué documentos trae.
					  En la B.4: RegistroTraspasoId de Calibrador.tbl_MuestraFolio.

	Ejemplos
		EXEC [Calibrador].[Sps_ArchivoExpediente] @p_Nomina = 123456, @p_IdMuestraFolio = 52, @p_IdDocumentoExpediente = 4;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea B.1).
	0002	Mauro Mendez			2026-12-14		Ejemplo: los folios pares salen sin Enrolamiento (documento que la IA no analizó).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE @RegistroTraspasoEjemplo INT = 10000479;		-- <- folio real de desa (solo esqueleto)

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@VerTodosLosFolios		BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@IdEstatusAuditoria		TINYINT,
		@NominaAsignado			INT,
		@ClaveDocumento			VARCHAR(30),
		@Consecutivo			TINYINT;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO (ejemplo: misma regla que la bandeja; B.4: Calibrador.tbl_MuestraFolio)
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeAuditar = PuedeAuditar
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeAuditar = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite auditar folios.';

		IF @Ejecucion = 1 AND @p_IdMuestraFolio BETWEEN 1 AND 80
			SELECT
				@IdEstatusAuditoria	= CASE WHEN @p_IdMuestraFolio <= 50 THEN 1 WHEN @p_IdMuestraFolio <= 65 THEN 2 ELSE 3 END,
				@NominaAsignado		= CASE WHEN @p_IdMuestraFolio <= 30 THEN NULL
										WHEN @p_IdMuestraFolio % 4 = 0 THEN @p_Nomina
										ELSE 999990 + @p_IdMuestraFolio % 4 END;

		IF @Ejecucion = 1 AND (@IdEstatusAuditoria IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. DOCUMENTO DEL FOLIO (B.4: los de sus pantallas en ValidacionIA.tbl_ValidacionIA)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			SELECT @ClaveDocumento = ClaveDocumento, @Consecutivo = Consecutivo
			FROM [Calibrador].[tbl_CatDocumentoExpediente] WITH (NOLOCK)
			WHERE IdDocumentoExpediente = @p_IdDocumentoExpediente
				AND NOT (@p_IdMuestraFolio % 2 = 0 AND IdDocumentoExpediente = 14);

			IF @ClaveDocumento IS NULL
				SELECT @Ejecucion = 0, @Mensaje = 'El documento no pertenece al expediente del folio.';
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_ArchivoExpediente] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @RegistroTraspasoEjemplo AS RegistroTraspasoId, @ClaveDocumento AS ClaveDocumento, @Consecutivo AS Consecutivo
	WHERE @Ejecucion = 1;
END
GO
