USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_DireccionAP]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_DireccionAP] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_DireccionAP]
(
	@p_NominaAP			INT,
	@p_Direccion		VARCHAR(500)	= NULL OUTPUT,		-- NULL = no está en RH o no tiene calle
	@p_CodigoPostal		VARCHAR(5)		= NULL OUTPUT		-- NULL = no sirve
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Domicilio de un AP como texto, listo para Google (SPEC §4.9). Sale del último registro de RH en la
					  empresa 3. Nunca lleva nómina ni nombre.
	Resultado		: Uso interno de Spp_PrepararDomicilioAP: responde en los parámetros de salida, sin result sets, y deja
					  subir los errores. Va aparte porque, si el servidor de RH no responde, el error solo lo puede
					  atrapar el SP que llama.

	Ejemplos
		DECLARE @Direccion VARCHAR(500), @CodigoPostal VARCHAR(5);
		EXEC [Calibrador].[Sps_DireccionAP] 123456, @Direccion OUTPUT, @CodigoPostal OUTPUT;
		SELECT @Direccion, @CodigoPostal;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-21		Creación (tarea C.7.2).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Calle		VARCHAR(300),
		@NumExt		VARCHAR(50),
		@Colonia	VARCHAR(300),
		@Cp			VARCHAR(20),
		@Ciudad		VARCHAR(100),
		@Estado		VARCHAR(100);

	SELECT @p_Direccion = NULL, @p_CodigoPostal = NULL;

	SELECT TOP 1
		@Calle		= LTRIM(RTRIM(CALLE)),
		@NumExt		= LTRIM(RTRIM(CONVERT(VARCHAR(50), NUM_EXT))),
		@Colonia	= LTRIM(RTRIM(COLONIA)),
		@Cp			= LTRIM(RTRIM(CONVERT(VARCHAR(20), CP))),
		@Ciudad		= LTRIM(RTRIM(CIUDAD)),
		@Estado		= LTRIM(RTRIM(ESTADO))
	FROM [EPC].[Synonym_DatosEspecialista]
	WHERE CLA_TRAB = @p_NominaAP
		AND CLA_EMPRESA = 3
	ORDER BY FECHA_ING DESC;

	IF ISNULL(@Calle, '') = ''
		RETURN 0;

	-- El número se agrega solo si la calle no termina ya en él: "JUAREZ 123" o "JUAREZ #123"
	IF ISNULL(@NumExt, '') NOT IN ('', '0') AND @Calle NOT LIKE '%[^0-9]' + @NumExt
		SET @Calle = @Calle + ' ' + @NumExt;

	-- RH guarda sin el cero inicial los CP que empiezan con 0
	IF LEN(@Cp) IN (4, 5) AND @Cp NOT LIKE '%[^0-9]%'
		SET @p_CodigoPostal = RIGHT('0' + @Cp, 5);

	SET @p_Direccion = @Calle
		+ ISNULL(', ' + NULLIF(@Colonia, ''), '')
		+ ISNULL(', ' + @p_CodigoPostal, '')
		+ ISNULL(', ' + NULLIF(@Ciudad, ''), '')
		+ ISNULL(', ' + NULLIF(@Estado, ''), '');
END
GO
