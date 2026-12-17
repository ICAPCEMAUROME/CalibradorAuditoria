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
					  elegidas, que deben ser calibradores (perfil 31). Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. Sin RS2: el front vuelve a consultar Sps_MuestreoDiario.
	Reparto			: 1. Los folios en Pendiente de la muestra (asignados o no) se ordenan al azar y se numeran 1, 2, 3...
					  2. Las nóminas elegidas (sin repetir) se ordenan al azar: turno 1, 2, ..., k.
					  3. El folio número n va al turno ((n - 1) mod k) + 1. Con 80 folios y 3 nóminas, 27, 27 y 26;
					     a quién le toca el de más lo decide el orden al azar.
					  No toca En revisión ni Finalizado. Un renglón ASIGNAR por folio en la bitácora.
	Todo o nada		: una transacción con bloqueo por muestra; si algo falla no queda un reparto a medias.

	Ejemplos
		EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = 123456, @p_IdMuestra = 1, @p_Nominas = '654321,654322,654323';

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	0002	Mauro Mendez			2026-12-17		Reparto real (tarea A.4.5).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	DECLARE
		@Ejecucion			BIT				= 1,
		@Mensaje			VARCHAR(500)	= 'OK',
		@TranPropia			BIT				= CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END,	-- 0 si lo llaman dentro de otra transacción (pruebas)
		@Lista				VARCHAR(2001)	= ISNULL(@p_Nominas, '') + ',',
		@Posicion			INT,
		@Valor				VARCHAR(2000),
		@Orden				INT				= 0,
		@NominaInvalida		VARCHAR(2000),
		@Bloqueo			INT,
		@FoliosPendientes	INT				= 0,
		@Calibradores		INT				= 0;

	-- Nomina NULL = el valor no es una nómina
	DECLARE @Nominas TABLE (
		Orden		INT PRIMARY KEY,
		Valor		VARCHAR(2000),
		Nomina		INT
	);

	IF OBJECT_ID('tempdb..#Turnos') IS NOT NULL DROP TABLE #Turnos;
	IF OBJECT_ID('tempdb..#Folios') IS NOT NULL DROP TABLE #Folios;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- 1. VALIDACIONES (en el orden del contrato)
		------------------------------------------------------------------------------------------------------------------
		IF NOT EXISTS (SELECT 1 FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina) WHERE PuedeGenerarMuestreo = 1)
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite asignar folios.';

		IF @Ejecucion = 1 AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_Muestra] WHERE IdMuestra = @p_IdMuestra)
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
			WHERE n.Nomina IS NULL OR ISNULL(p.PerfilUsuarioId, 0) <> 31		-- solo calibradores (P-42)
			ORDER BY n.Orden;

			IF @NominaInvalida IS NOT NULL
				SELECT @Ejecucion = 0, @Mensaje = 'La nómina ' + @NominaInvalida + ' no es de un calibrador.';
		END

		------------------------------------------------------------------------------------------------------------------
		-- 2. BLOQUEO Y PENDIENTES (con el bloqueo tomado, para que nadie reparta lo mismo a la vez)
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			IF @TranPropia = 1 BEGIN TRANSACTION;

			DECLARE @Recurso NVARCHAR(100) = N'Calibrador.Spp_AsignarFolios.' + CONVERT(NVARCHAR(10), @p_IdMuestra);
			EXEC @Bloqueo = sp_getapplock @Resource = @Recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 0;

			IF @Bloqueo < 0
				SELECT @Ejecucion = 0, @Mensaje = 'Otro usuario está repartiendo los folios de esta muestra. Intenta de nuevo en unos segundos.';
		END

		IF @Ejecucion = 1
		BEGIN
			CREATE TABLE #Folios (Numero INT NOT NULL PRIMARY KEY, IdMuestraFolio INT NOT NULL);
			CREATE TABLE #Turnos (Turno INT NOT NULL PRIMARY KEY, Nomina INT NOT NULL);

			INSERT INTO #Folios (Numero, IdMuestraFolio)
			SELECT ROW_NUMBER() OVER (ORDER BY NEWID()), IdMuestraFolio
			FROM [Calibrador].[tbl_MuestraFolio]
			WHERE IdMuestra = @p_IdMuestra AND IdEstatusAuditoria = 1;

			SET @FoliosPendientes = @@ROWCOUNT;

			IF @FoliosPendientes = 0
				SELECT @Ejecucion = 0, @Mensaje = 'La muestra no tiene folios pendientes por asignar.';
		END

		------------------------------------------------------------------------------------------------------------------
		-- 3. REPARTIR: el folio número n va al turno ((n - 1) mod k) + 1
		------------------------------------------------------------------------------------------------------------------
		IF @Ejecucion = 1
		BEGIN
			INSERT INTO #Turnos (Turno, Nomina)
			SELECT ROW_NUMBER() OVER (ORDER BY NEWID()), Nomina
			FROM (SELECT DISTINCT Nomina FROM @Nominas) x;

			SET @Calibradores = @@ROWCOUNT;

			UPDATE mf
			SET mf.NominaAsignado = t.Nomina
			FROM [Calibrador].[tbl_MuestraFolio] mf
			INNER JOIN #Folios f ON f.IdMuestraFolio = mf.IdMuestraFolio
			INNER JOIN #Turnos t ON t.Turno = ((f.Numero - 1) % @Calibradores) + 1;

			INSERT INTO [Calibrador].[tbl_BitacoraEstatusFolio] (IdMuestraFolio, Accion, IdEstatusAnterior, IdEstatusNuevo, NominaAsignadoNuevo, Nomina, Fecha)
			SELECT f.IdMuestraFolio, 'ASIGNAR', 1, 1, t.Nomina, @p_Nomina, GETDATE()
			FROM #Folios f
			INNER JOIN #Turnos t ON t.Turno = ((f.Numero - 1) % @Calibradores) + 1;

			SET @Mensaje = 'Se repartieron ' + CONVERT(VARCHAR(10), @FoliosPendientes) + ' folios entre '
				+ CONVERT(VARCHAR(10), @Calibradores) + CASE WHEN @Calibradores = 1 THEN ' calibrador.' ELSE ' calibradores.' END;

			IF @TranPropia = 1 COMMIT TRANSACTION;
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Spp_AsignarFolios] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	-- Cualquier salida sin éxito (validación, bloqueo o error) deshace lo pendiente y libera el bloqueo
	IF @TranPropia = 1 AND @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;
END
GO
