USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spi_DomicilioAP]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spi_DomicilioAP] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spi_DomicilioAP]
(
	@p_Nomina			INT				= NULL,
	@p_IdMuestraFolio	INT				= NULL,
	@p_Direccion		VARCHAR(500)	= NULL,		-- la que entregó Spp_PrepararDomicilioAP, sin cambios
	@p_Resultado		VARCHAR(15)		= NULL,		-- UBICADO, CALLE, COLONIA, SIN_RESULTADO o ERROR
	@p_Latitud			DECIMAL(9,6)	= NULL,		-- solo cuentan con UBICADO y CALLE
	@p_Longitud			DECIMAL(9,6)	= NULL,
	@p_Detalle			VARCHAR(500)	= NULL,		-- precisión o error de Google; sin la clave, la URL ni la dirección
	@p_ConsultoGoogle	BIT				= 1			-- 0 = no se llegó a llamar (ej. falta la clave)
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Guarda la respuesta de Google para el domicilio del AP de un folio y la anota en la bitácora
					  (SPEC §4.9). Una fila por AP: la nueva reemplaza a la anterior.
					  COLONIA y SIN_RESULTADO se guardan sin coordenadas, para no repetir la llamada en 30 días.
					  ERROR no se guarda; si lo que había es de otra dirección, se borra.
	Resultado		: RS1 EjecucionCorrecta, Mensaje.

	Ejemplos
		EXEC [Calibrador].[Spi_DomicilioAP] @p_Nomina = 123456, @p_IdMuestraFolio = 111, @p_Direccion = 'JUAREZ 123, CENTRO, 64000',
			@p_Resultado = 'UBICADO', @p_Latitud = 25.669122, @p_Longitud = -100.310013, @p_Detalle = 'ROOFTOP';
		EXEC [Calibrador].[Spi_DomicilioAP] @p_Nomina = 123456, @p_IdMuestraFolio = 111, @p_Direccion = 'JUAREZ 123, CENTRO, 64000',
			@p_Resultado = 'ERROR', @p_Detalle = 'OVER_QUERY_LIMIT';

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
		@NominaAsignado			INT;

	IF ISNULL(@p_Resultado, '') NOT IN ('UBICADO', 'CALLE')
		SELECT @p_Latitud = NULL, @p_Longitud = NULL;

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
			SELECT @Ejecucion = 0, @Mensaje = 'El folio no existe o no está asignado a ti.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. VALIDACIONES
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1 AND ISNULL(@p_Direccion, '') = ''
			SELECT @Ejecucion = 0, @Mensaje = 'Falta la dirección consultada.';

		IF @Ejecucion = 1 AND ISNULL(@p_Resultado, '') NOT IN ('UBICADO', 'CALLE', 'COLONIA', 'SIN_RESULTADO', 'ERROR')
			SELECT @Ejecucion = 0, @Mensaje = 'El resultado de la consulta no es válido.';

		IF @Ejecucion = 1 AND @p_Resultado IN ('UBICADO', 'CALLE')
			AND (@p_Latitud IS NULL OR @p_Longitud IS NULL OR ABS(@p_Latitud) > 90 OR ABS(@p_Longitud) > 180)
			SELECT @Ejecucion = 0, @Mensaje = 'Las coordenadas del domicilio no son válidas.';

		------------------------------------------------------------------------------------------------------------------
		-- 3. GUARDAR
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			BEGIN TRANSACTION;

			INSERT INTO [Calibrador].[tbl_BitacoraDomicilioAP] (IdMuestraFolio, NominaAP, Resultado, ConsultoGoogle, Detalle, Nomina)
			VALUES (@p_IdMuestraFolio, @NominaAP, @p_Resultado, ISNULL(@p_ConsultoGoogle, 1), @p_Detalle, @p_Nomina);

			IF @p_Resultado = 'ERROR'
				DELETE FROM [Calibrador].[tbl_DomicilioAP]
				WHERE NominaAP = @NominaAP
					AND Direccion <> @p_Direccion;
			ELSE
			BEGIN
				-- El bloqueo pone en fila a dos personas que abren folios del mismo AP a la vez
				UPDATE [Calibrador].[tbl_DomicilioAP] WITH (UPDLOCK, HOLDLOCK)
				SET Direccion = @p_Direccion,
					Latitud = @p_Latitud,
					Longitud = @p_Longitud,
					Resultado = @p_Resultado,
					FechaConsulta = GETDATE()
				WHERE NominaAP = @NominaAP;

				IF @@ROWCOUNT = 0
					INSERT INTO [Calibrador].[tbl_DomicilioAP] (NominaAP, Direccion, Latitud, Longitud, Resultado)
					VALUES (@NominaAP, @p_Direccion, @p_Latitud, @p_Longitud, @p_Resultado);
			END

			COMMIT TRANSACTION;

			SET @Mensaje = 'Consulta registrada.';
		END
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0
			ROLLBACK TRANSACTION;

		SET @Ejecucion = 0;
		SET @Mensaje = LEFT('[Calibrador].[Spi_DomicilioAP] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE()), 500);
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;
END
GO
