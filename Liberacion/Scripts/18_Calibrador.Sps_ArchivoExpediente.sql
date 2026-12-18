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
	Reglas			: folio de Calibrador.tbl_MuestraFolio; se puede abrir un documento de la lista o un apoyo de ella
					  (Calibrador.Fn_DocumentosFolio, SPEC §4.3).

	Ejemplos
		EXEC [Calibrador].[Sps_ArchivoExpediente] @p_Nomina = 123456, @p_IdMuestraFolio = 103, @p_IdDocumentoExpediente = 4;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea B.1).
	0002	Mauro Mendez			2026-12-14		Ejemplo: los folios pares salen sin Enrolamiento (documento que la IA no analizó).
	0003	Mauro Mendez			2026-12-18		Datos reales (tarea B.4.2). Mismas columnas.
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@VerTodosLosFolios		BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@RegistroTraspasoId		INT,
		@NominaAsignado			INT,
		@ClaveDocumento			VARCHAR(30),
		@Consecutivo			TINYINT;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeAuditar = PuedeAuditar
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeAuditar = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite auditar folios.';

		IF @Ejecucion = 1
			SELECT @RegistroTraspasoId = RegistroTraspasoId, @NominaAsignado = NominaAsignado
			FROM [Calibrador].[tbl_MuestraFolio] WITH (NOLOCK)
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

		IF @Ejecucion = 1 AND (@RegistroTraspasoId IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. DOCUMENTO DEL FOLIO (de la lista o apoyo del visor)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			SELECT @ClaveDocumento = ClaveDocumento, @Consecutivo = Consecutivo
			FROM [Calibrador].[Fn_DocumentosFolio](@RegistroTraspasoId)
			WHERE IdDocumentoExpediente = @p_IdDocumentoExpediente;

			IF @ClaveDocumento IS NULL
				SELECT @Ejecucion = 0, @Mensaje = 'El documento no pertenece al expediente del folio.';
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_ArchivoExpediente] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @RegistroTraspasoId AS RegistroTraspasoId, @ClaveDocumento AS ClaveDocumento, @Consecutivo AS Consecutivo
	WHERE @Ejecucion = 1;
END
GO
