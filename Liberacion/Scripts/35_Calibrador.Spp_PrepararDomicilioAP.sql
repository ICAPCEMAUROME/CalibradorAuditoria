USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spp_PrepararDomicilioAP]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spp_PrepararDomicilioAP] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spp_PrepararDomicilioAP]
(
	@p_Nomina			INT		= NULL,
	@p_IdMuestraFolio	INT		= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Decide si hay que pedirle a Google el domicilio del AP de un folio (SPEC §4.9). El API lo ejecuta al
					  abrir Geolocalización, antes de Sps_GeolocalizacionFolio.
					  Anota en la bitácora los casos sin llamada: SIN_DOMICILIO, GUARDADO y ERROR (falla de RH). Los
					  demás los anota Spi_DomicilioAP con la respuesta de Google.
					  Borra los domicilios de cualquier AP con 30 días o más: Google no permite guardarlos más tiempo.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 Direccion y CodigoPostal, solo si hay que llamar a Google.

	Ejemplos
		EXEC [Calibrador].[Spp_PrepararDomicilioAP] @p_Nomina = 123456, @p_IdMuestraFolio = 111;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-21		Creación (tarea C.7.2).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@VerTodosLosFolios		BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@NominaAP				INT,
		@NominaAsignado			INT,
		@Direccion				VARCHAR(500),
		@CodigoPostal			VARCHAR(5),
		@ResultadoGuardado		VARCHAR(15),
		@LlamarGoogle			BIT				= 0;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO Y FOLIO
		------------------------------------------------------------------------------------------------------------------
		SELECT @VerTodosLosFolios = VerTodosLosFolios, @PuedeAuditar = PuedeAuditar
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		IF @PuedeAuditar = 0
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite auditar folios.';

		IF @Ejecucion = 1
			SELECT @NominaAP = NominaAP, @NominaAsignado = NominaAsignado
			FROM [Calibrador].[tbl_MuestraFolio] WITH (NOLOCK)
			WHERE IdMuestraFolio = @p_IdMuestraFolio;

		IF @Ejecucion = 1 AND (@NominaAP IS NULL OR (@VerTodosLosFolios = 0 AND ISNULL(@NominaAsignado, 0) <> @p_Nomina))
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.', @NominaAP = NULL;

		IF @Ejecucion = 1
		BEGIN
			--------------------------------------------------------------------------------------------------------------
			-- 2. DOMICILIO EN RH
			--------------------------------------------------------------------------------------------------------------
			DELETE FROM [Calibrador].[tbl_DomicilioAP]
			WHERE FechaConsulta <= DATEADD(DAY, -30, GETDATE());

			EXEC [Calibrador].[Sps_DireccionAP] @NominaAP, @Direccion OUTPUT, @CodigoPostal OUTPUT;

			--------------------------------------------------------------------------------------------------------------
			-- 3. ¿HAY QUE LLAMAR A GOOGLE?
			--------------------------------------------------------------------------------------------------------------
			SELECT @ResultadoGuardado = Resultado
			FROM [Calibrador].[tbl_DomicilioAP]
			WHERE NominaAP = @NominaAP
				AND Direccion = @Direccion;

			IF @Direccion IS NULL
			BEGIN
				DELETE FROM [Calibrador].[tbl_DomicilioAP] WHERE NominaAP = @NominaAP;

				INSERT INTO [Calibrador].[tbl_BitacoraDomicilioAP] (IdMuestraFolio, NominaAP, Resultado, ConsultoGoogle, Detalle, Nomina)
				VALUES (@p_IdMuestraFolio, @NominaAP, 'SIN_DOMICILIO', 0, 'Sin registro o sin calle en RH (empresa 3)', @p_Nomina);
			END
			ELSE IF @ResultadoGuardado IS NOT NULL
				INSERT INTO [Calibrador].[tbl_BitacoraDomicilioAP] (IdMuestraFolio, NominaAP, Resultado, ConsultoGoogle, Detalle, Nomina)
				VALUES (@p_IdMuestraFolio, @NominaAP, 'GUARDADO', 0, 'Se usó el resultado guardado: ' + @ResultadoGuardado, @p_Nomina);
			ELSE
				SET @LlamarGoogle = 1;
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @LlamarGoogle = 0;
		SET @Mensaje = LEFT('[Calibrador].[Spp_PrepararDomicilioAP] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE()), 500);

		-- Si tampoco se puede anotar, el API recibe el mensaje y lo deja en su log
		IF @NominaAP IS NOT NULL AND XACT_STATE() <> -1
		BEGIN
			BEGIN TRY
				INSERT INTO [Calibrador].[tbl_BitacoraDomicilioAP] (IdMuestraFolio, NominaAP, Resultado, ConsultoGoogle, Detalle, Nomina)
				VALUES (@p_IdMuestraFolio, @NominaAP, 'ERROR', 0, @Mensaje, @p_Nomina);
			END TRY
			BEGIN CATCH
				SET @Mensaje = LEFT(@Mensaje + ' Sin bitácora: ' + ERROR_MESSAGE(), 500);
			END CATCH
		END
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	-- RS2 Lo que se le pide a Google
	SELECT @Direccion AS Direccion, @CodigoPostal AS CodigoPostal
	WHERE @LlamarGoogle = 1;
END
GO
