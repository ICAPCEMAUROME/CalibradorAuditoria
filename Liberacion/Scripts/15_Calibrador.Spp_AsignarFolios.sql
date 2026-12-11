USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spp_AsignarFolios]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spp_AsignarFolios] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spp_AsignarFolios]
(
	@p_Nomina		INT				= NULL,
	@p_IdMuestra	INT				= NULL,
	@p_Nominas		VARCHAR(2000)	= NULL		-- Nóminas que reciben folios, separadas por coma
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Botón Repartir automáticamente: reparte los folios Pendiente de la muestra entre las nóminas
					  elegidas. Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. Sin RS2: el front vuelve a consultar Sps_MuestreoDiario.
	Esqueleto (A.1)	: permiso y validaciones de entrada reales; NO ESCRIBE y su mensaje de éxito termina en [EJEMPLO].
					  Con datos de ejemplo: solo existe la muestra 1, con 50 folios Pendiente; las nóminas ficticias
					  999991 a 999994 de Sps_CalibradoresDisponibles se aceptan; cualquier otra se valida de verdad
					  (Fn_PermisosAuditoria, PuedeAuditar).
					  En la A.4: folios Pendiente (asignados o no), en orden aleatorio, por turnos entre las nóminas,
					  también en orden aleatorio; renglón ASIGNAR en la bitácora. No toca En revisión ni Finalizado.

	Ejemplos
		EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = 123456, @p_IdMuestra = 1, @p_Nominas = '999991,999992,999993';

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion			BIT				= 1,
		@Mensaje			VARCHAR(500)	= 'OK',
		@Lista				VARCHAR(2001)	= ISNULL(@p_Nominas, '') + ',',
		@Posicion			INT,
		@Valor				VARCHAR(2000),
		@Orden				INT				= 0,
		@NominaInvalida		VARCHAR(2000),
		@FoliosPendientes	INT				= 0,
		@Calibradores		INT				= 0;

	-- Nomina NULL = el valor no es una nómina
	DECLARE @Nominas TABLE (
		Orden		INT PRIMARY KEY,
		Valor		VARCHAR(2000),
		Nomina		INT
	);

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. VALIDACIONES (en el orden del contrato)
		------------------------------------------------------------------------------------------------------------------
		IF NOT EXISTS (SELECT 1 FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina) WHERE PuedeGenerarMuestreo = 1)
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite asignar folios.';

		-- Ejemplo: solo existe la muestra 1 (A.4: Calibrador.tbl_Muestra)
		IF @Ejecucion = 1 AND ISNULL(@p_IdMuestra, 0) <> 1
			SELECT @Ejecucion = 0, @Mensaje = 'La muestra no existe.';

		-- Separar la lista (sin STRING_SPLIT por el nivel de compatibilidad)
		WHILE @Ejecucion = 1 AND LEN(@Lista) > 0
		BEGIN
			SET @Posicion	= CHARINDEX(',', @Lista);
			SET @Valor		= LTRIM(RTRIM(LEFT(@Lista, @Posicion - 1)));
			SET @Lista		= SUBSTRING(@Lista, @Posicion + 1, 2001);

			IF @Valor <> ''
			BEGIN
				SET @Orden = @Orden + 1;
				INSERT INTO @Nominas (Orden, Valor, Nomina)
				VALUES (@Orden, @Valor, CASE WHEN LEN(@Valor) <= 9 AND @Valor NOT LIKE '%[^0-9]%' THEN CONVERT(INT, @Valor) END);
			END
		END

		IF @Ejecucion = 1 AND NOT EXISTS (SELECT 1 FROM @Nominas)
			SELECT @Ejecucion = 0, @Mensaje = 'Selecciona al menos un calibrador.';

		IF @Ejecucion = 1
		BEGIN
			SELECT TOP 1 @NominaInvalida = n.Valor
			FROM @Nominas n
			CROSS APPLY [Calibrador].[Fn_PermisosAuditoria](n.Nomina) p
			WHERE n.Nomina IS NULL
				OR (n.Nomina NOT IN (999991, 999992, 999993, 999994)		-- nóminas de ejemplo (A.4: se quita)
					AND p.PuedeAuditar = 0)
			ORDER BY n.Orden;

			IF @NominaInvalida IS NOT NULL
				SELECT @Ejecucion = 0, @Mensaje = 'La nómina ' + @NominaInvalida + ' no tiene perfil para auditar.';
		END

		-- Ejemplo: 50 folios Pendiente en la muestra 1 (A.4: Calibrador.tbl_MuestraFolio)
		IF @Ejecucion = 1
		BEGIN
			SET @FoliosPendientes = 50;

			IF @FoliosPendientes = 0
				SELECT @Ejecucion = 0, @Mensaje = 'La muestra no tiene folios pendientes por asignar.';
		END

		------------------------------------------------------------------------------------------------------------------
		-- 2. REPARTIR (A.4: UPDATE de NominaAsignado por turnos y bitácora ASIGNAR, en una transacción)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			SELECT @Calibradores = COUNT(DISTINCT Nomina) FROM @Nominas;

			SET @Mensaje = 'Se repartieron ' + CONVERT(VARCHAR(10), @FoliosPendientes) + ' folios entre '
				+ CONVERT(VARCHAR(10), @Calibradores) + CASE WHEN @Calibradores = 1 THEN ' calibrador.' ELSE ' calibradores.' END
				+ ' [EJEMPLO]';
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spp_AsignarFolios] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;
END
GO
