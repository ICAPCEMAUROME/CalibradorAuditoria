USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_DatosCapturadosDocumento]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_DatosCapturadosDocumento] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_DatosCapturadosDocumento]
(
	@p_Nomina					INT			= NULL,
	@p_IdMuestraFolio			INT			= NULL,
	@p_IdDocumentoExpediente	TINYINT		= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Formulario "Datos del Trabajador" que se compara contra la imagen (plantilla DATOS): lo capturado en
					  el trámite. Contrato: SPEC §10.B.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 campos en orden (Etiqueta, Valor, MediaColumna). Los documentos
					  que no son de datos devuelven RS2 vacío.
	Reglas			: mismos permisos que Sps_ArchivoExpediente. Fuentes, las de ValidacionIA.ISpu_EvaluarResultado:
					  nombre y fecha de los datos particulares (sin fecha, la de la CURP); género, la letra 11 de la
					  CURP; domicilio de ValidacionIA.tbl_Domicilio (pantalla 17) o, si no hay, el de la solicitud.

	Ejemplos
		EXEC [Calibrador].[Sps_DatosCapturadosDocumento] @p_Nomina = 123456, @p_IdMuestraFolio = 103, @p_IdDocumentoExpediente = 2;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación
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
		@Nombre					VARCHAR(200),
		@ApellidoPaterno		VARCHAR(200),
		@ApellidoMaterno		VARCHAR(200),
		@Fecha					VARCHAR(30),
		@CURP					VARCHAR(18),
		@Genero					VARCHAR(50),
		@IdValidacionDomicilio	INT;

	DECLARE @Campos TABLE (
		Orden			TINYINT,
		Etiqueta		VARCHAR(50),
		Valor			VARCHAR(200),
		MediaColumna	BIT
	);

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. PERMISO, FOLIO Y DOCUMENTO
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

		IF @Ejecucion = 1 AND NOT EXISTS (
			SELECT 1 FROM [Calibrador].[Fn_DocumentosFolio](@RegistroTraspasoId)
			WHERE IdDocumentoExpediente = @p_IdDocumentoExpediente
		)
			SELECT @Ejecucion = 0, @Mensaje = 'El documento no pertenece al expediente del folio.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. CURP Datos (2) e INE Anverso Datos (6)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1 AND @p_IdDocumentoExpediente IN (2, 6)
		BEGIN
			SELECT @CURP = RTRIM(CURPTrabajador)
			FROM dbo.tbl_Solicitud_RegistroTraspaso WITH (NOLOCK)
			WHERE RegistroTraspasoId = @RegistroTraspasoId;

			SELECT TOP 1
				@Nombre				= RTRIM(Nombre),
				@ApellidoPaterno	= RTRIM(ApellidoPaterno),
				@ApellidoMaterno	= RTRIM(ApellidoMaterno),
				@Fecha				= LTRIM(RTRIM(CONVERT(VARCHAR(30), FechaNacimiento, 121)))
			FROM dbo.tbl_Solicitud_RegistroTraspaso_DatosParticulares WITH (NOLOCK)
			WHERE RegistroTraspasoId = @RegistroTraspasoId;

			-- A aaaa/mm/dd sin depender del idioma del servidor; otro formato se muestra como viene
			SET @Fecha = CASE
				WHEN @Fecha LIKE '[12][0-9][0-9][0-9][-/][01][0-9][-/][0-3][0-9]%' THEN REPLACE(LEFT(@Fecha, 10), '-', '/')
				WHEN @Fecha LIKE '[0-3][0-9][-/][01][0-9][-/][12][0-9][0-9][0-9]%' THEN SUBSTRING(@Fecha, 7, 4) + '/' + SUBSTRING(@Fecha, 4, 2) + '/' + LEFT(@Fecha, 2)
				WHEN @Fecha LIKE '[12][0-9][0-9][0-9][01][0-9][0-3][0-9]' THEN LEFT(@Fecha, 4) + '/' + SUBSTRING(@Fecha, 5, 2) + '/' + RIGHT(@Fecha, 2)
				ELSE NULLIF(@Fecha, '')
			END;

			-- Sin fecha capturada: la de la CURP (posición 17: dígito = 1900, letra = 2000)
			IF @Fecha IS NULL AND LEN(@CURP) = 18
				SET @Fecha = CASE WHEN SUBSTRING(@CURP, 17, 1) LIKE '[0-9]' THEN '19' ELSE '20' END
					+ SUBSTRING(@CURP, 5, 2) + '/' + SUBSTRING(@CURP, 7, 2) + '/' + SUBSTRING(@CURP, 9, 2);

			SELECT TOP 1 @Genero = RTRIM(Genero)
			FROM dbo.tbl_Genero WITH (NOLOCK)
			WHERE ClaveGenero = SUBSTRING(@CURP, 11, 1);

			INSERT INTO @Campos (Orden, Etiqueta, Valor, MediaColumna)
			VALUES	(1, 'Nombre(s)',			@Nombre,			0),
					(2, 'Apellido Paterno',		@ApellidoPaterno,	0),
					(3, 'Apellido Materno',		@ApellidoMaterno,	0),
					(4, 'Fecha Nacimiento',		@Fecha,				0),
					(5, 'Género',				@Genero,			0),
					(6, 'CURP capturada',		@CURP,				0);
		END

		------------------------------------------------------------------------------------------------------------------
		-- 3. Comprobante Domicilio Datos (8)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1 AND @p_IdDocumentoExpediente = 8
		BEGIN
			SELECT TOP 1 @IdValidacionDomicilio = IdValidacionIA
			FROM ValidacionIA.tbl_ValidacionIA WITH (NOLOCK)
			WHERE RegistroTraspasoId = @RegistroTraspasoId
				AND IdPantalla = 17
			ORDER BY IdValidacionIA DESC;

			INSERT INTO @Campos (Orden, Etiqueta, Valor, MediaColumna)
			SELECT v.Orden, v.Etiqueta, v.Valor, v.MediaColumna
			FROM (
				SELECT TOP 1 *
				FROM (
					SELECT 1 AS Prioridad, EntidadFederativa, Municipio, CodigoPostal, Colonia, Calle, NumeroExterior, NumeroInterior
					FROM ValidacionIA.tbl_Domicilio WITH (NOLOCK)
					WHERE IdValidacionIA = @IdValidacionDomicilio
					UNION ALL
					SELECT 2, EntidadFederativa, Municipio, CodigoPostal, Colonia, Calle, NumeroExterior, NumeroInterior
					FROM dbo.tbl_Solicitud_RegistroTraspaso_Domicilio WITH (NOLOCK)
					WHERE RegistroTraspasoId = @RegistroTraspasoId
				) x
				ORDER BY Prioridad
			) d
			CROSS APPLY (VALUES
				(1, 'Estado',			CONVERT(VARCHAR(200), d.EntidadFederativa),	0),
				(2, 'Municipio',		CONVERT(VARCHAR(200), d.Municipio),			0),
				(3, 'Código Postal',	CONVERT(VARCHAR(200), d.CodigoPostal),		0),
				(4, 'Colonia',			CONVERT(VARCHAR(200), d.Colonia),			0),
				(5, 'Calle',			CONVERT(VARCHAR(200), d.Calle),				0),
				(6, 'No. Ext',			CONVERT(VARCHAR(200), d.NumeroExterior),	1),
				(7, 'No. Int',			CONVERT(VARCHAR(200), d.NumeroInterior),	1)
			) AS v (Orden, Etiqueta, Valor, MediaColumna);
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_DatosCapturadosDocumento] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT Etiqueta, Valor, MediaColumna
	FROM @Campos
	WHERE @Ejecucion = 1
	ORDER BY Orden;
END
GO
