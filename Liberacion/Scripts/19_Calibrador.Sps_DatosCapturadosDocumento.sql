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
	Esqueleto (B.1)	: permiso real; folios 1 a 80 de ejemplo, como en Sps_ExpedienteAuditoria, con una persona ficticia.
					  En la B.4: datos particulares y domicilio capturados (SPEC §4.3).

	Ejemplos
		EXEC [Calibrador].[Sps_DatosCapturadosDocumento] @p_Nomina = 123456, @p_IdMuestraFolio = 52, @p_IdDocumentoExpediente = 2;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-14		Creación: esqueleto con datos de ejemplo (tarea B.1).
	0002	Mauro Mendez			2026-12-14		Ejemplo: los folios pares salen sin Enrolamiento (documento que la IA no analizó).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@VerTodosLosFolios		BIT				= 0,
		@PuedeAuditar			BIT				= 0,
		@IdEstatusAuditoria		TINYINT,
		@NominaAsignado			INT;

	DECLARE @Campos TABLE (
		Orden			TINYINT,
		Etiqueta		VARCHAR(50),
		Valor			VARCHAR(200),
		MediaColumna	BIT
	);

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

		-- B.4: los documentos de las pantallas del folio en ValidacionIA.tbl_ValidacionIA
		IF @Ejecucion = 1 AND NOT EXISTS (
			SELECT 1
			FROM [Calibrador].[tbl_CatDocumentoExpediente] WITH (NOLOCK)
			WHERE IdDocumentoExpediente = @p_IdDocumentoExpediente
				AND NOT (@p_IdMuestraFolio % 2 = 0 AND IdDocumentoExpediente = 14)
		)
			SELECT @Ejecucion = 0, @Mensaje = 'El documento no pertenece al expediente del folio.';

		------------------------------------------------------------------------------------------------------------------
		-- 2. CAMPOS (ejemplo: persona ficticia)
		------------------------------------------------------------------------------------------------------------------
		-- CURP Datos (2) e INE Anverso Datos (6); la CURP solo en el primero
		IF @Ejecucion = 1 AND @p_IdDocumentoExpediente IN (2, 6)
			INSERT INTO @Campos (Orden, Etiqueta, Valor, MediaColumna)
			SELECT v.Orden, v.Etiqueta, v.Valor, 0
			FROM (VALUES
				(1, 'Nombre(s)',			'JUANA'),
				(2, 'Apellido Paterno',		'EJEMPLO'),
				(3, 'Apellido Materno',		'PRUEBA'),
				(4, 'Fecha Nacimiento',		'1990/01/15'),
				(5, 'Género',				'Mujer'),
				(6, 'CURP capturada',		'EEPJ900115MNLXXX00')
			) AS v (Orden, Etiqueta, Valor)
			WHERE v.Orden <= 5 OR @p_IdDocumentoExpediente = 2;

		-- Comprobante Domicilio Datos (8)
		IF @Ejecucion = 1 AND @p_IdDocumentoExpediente = 8
			INSERT INTO @Campos (Orden, Etiqueta, Valor, MediaColumna)
			VALUES	(1, 'Estado',			'Nuevo León',		0),
					(2, 'Municipio',		'Monterrey',		0),
					(3, 'Código Postal',	'64000',			0),
					(4, 'Colonia',			'Colonia Ejemplo',	0),
					(5, 'Calle',			'Calle Ejemplo',	0),
					(6, 'No. Ext',			'125',				1),
					(7, 'No. Int',			'A',				1);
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
