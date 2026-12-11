USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_ConfiguracionVigente]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_ConfiguracionVigente] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_ConfiguracionVigente]
(
	@p_Nomina	INT	= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Generación de muestreo: tarjeta de configuración de la muestra (vigente o predeterminada) y datos
					  para precargar el modal Editar. Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 una fila con la configuración y sus textos.
	Esqueleto (A.1)	: permiso real; configuración de ejemplo: la 12 del historial de ejemplo, registrada hoy a las
					  09:15 (APK y UEAP, 40 / 40). En la A.4: la última de Calibrador.tbl_ConfiguracionMuestra si es de
					  hoy; si no, la predeterminada de los parámetros AUD_MUESTRA_*_DEFAULT con los dos orígenes.

	Ejemplos
		EXEC [Calibrador].[Sps_ConfiguracionVigente] @p_Nomina = 123456;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@Hoy					DATETIME		= DATEADD(DAY, DATEDIFF(DAY, 0, GETDATE()), 0),
		@PuedeGenerarMuestreo	BIT				= 0,
		@TotalConfiguraciones	INT				= 0;

	-- IdConfiguracionMuestra NULL = predeterminada
	DECLARE @Configuracion TABLE (
		IdConfiguracionMuestra	INT,
		IncluyeAPK				BIT,
		IncluyeUEAP				BIT,
		FoliosAceptados			INT,
		FoliosRechazados		INT,
		FechaRegistro			DATETIME,
		Usuario					VARCHAR(150)
	);

	BEGIN TRY
		SELECT @PuedeGenerarMuestreo = PuedeGenerarMuestreo
		FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina);

		-- Ejemplo (A.4: configuración vigente real y conteo sin reutilizadas)
		INSERT INTO @Configuracion (IdConfiguracionMuestra, IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados, FechaRegistro, Usuario)
		VALUES (12, 1, 1, 40, 40, DATEADD(MINUTE, 555, @Hoy), 'Sara Ejemplo Tres');

		SET @TotalConfiguraciones = 11;
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_ConfiguracionVigente] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT
		c.IdConfiguracionMuestra															AS IdConfiguracionMuestra,
		c.IncluyeAPK																		AS IncluyeAPK,
		c.IncluyeUEAP																		AS IncluyeUEAP,
		c.FoliosAceptados																	AS FoliosAceptados,
		c.FoliosRechazados																	AS FoliosRechazados,
		c.FoliosAceptados + c.FoliosRechazados												AS TotalFolios,
		CONVERT(VARCHAR(200), CASE
			WHEN c.IdConfiguracionMuestra IS NULL THEN 'Última ejecución: Configuración predeterminada'
			ELSE 'Última ejecución: ' + CONVERT(VARCHAR(10), c.FechaRegistro, 103) + ' ' + CONVERT(VARCHAR(5), c.FechaRegistro, 108)
				+ ' hrs por ' + ISNULL(c.Usuario, '')
		END)																				AS UltimaEjecucion,
		CONVERT(VARCHAR(100), 'Muestra configurada ' + CONVERT(VARCHAR(10), c.FoliosAceptados + c.FoliosRechazados)
			+ ' folios (' + CONVERT(VARCHAR(10), c.FoliosAceptados) + ' . ' + CONVERT(VARCHAR(10), c.FoliosRechazados) + ')')	AS MuestraConfigurada,
		@TotalConfiguraciones																AS TotalConfiguraciones,
		@PuedeGenerarMuestreo																AS PuedeEditar
	FROM @Configuracion c
	WHERE @Ejecucion = 1;
END
GO
