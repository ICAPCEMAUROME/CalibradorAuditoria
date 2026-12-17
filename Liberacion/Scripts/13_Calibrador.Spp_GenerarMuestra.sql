USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Spp_GenerarMuestra]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Spp_GenerarMuestra] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Spp_GenerarMuestra]
(
	@p_Nomina		INT				= NULL,
	@p_FechaDesde	VARCHAR(10)		= NULL,		-- 'yyyymmdd', obligatoria
	@p_FechaHasta	VARCHAR(10)		= NULL		-- 'yyyymmdd', obligatoria
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Botón Generar: genera la muestra del periodo con la configuración vigente. Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje (con lo solicitado y lo logrado). RS2 IdMuestra (solo con éxito).
	Algoritmo		: SPEC §6 y Docs/Algoritmo_Muestreo.md. Los PASOS de abajo llevan el mismo número que SPEC §6.
						PASO 0  Validaciones y bloqueo      PASO 1  Universo          PASO 2  Exclusiones
						PASO 3  Cupos por día               PASO 4  Rechazados        PASO 5  Aceptados
						PASO 6  Guardar (todo o nada)
					  Cualquier cambio de la regla se hace en los tres: este SP, SPEC §6 y el documento.
	Todo o nada		: una sola transacción con sp_getapplock; si algo falla no queda muestra parcial.
	Aleatorio		: ORDER BY NEWID() dentro de cada grupo; dos ejecuciones con los mismos datos pueden elegir distinto.

	Ejemplos
		EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = 123456, @p_FechaDesde = '20261201', @p_FechaHasta = '20261203';

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	0002	Mauro Mendez			2026-12-17		Algoritmo real de la muestra (tarea A.4.4).
	0003	Mauro Mendez			2026-12-17		La configuración vigente sale de Fn_ConfiguracionVigente.
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	DECLARE
		@Ejecucion				BIT				= 1,
		@Mensaje				VARCHAR(500)	= 'OK',
		@Hoy					DATE			= GETDATE(),
		@Desde					DATE,
		@Hasta					DATE,
		@DiasEnPeriodo			VARCHAR(400),
		@Bloqueo				INT,
		@TranPropia				BIT				= CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END,	-- 0 si lo llaman dentro de otra transacción (pruebas)
		-- configuración vigente
		@IdConfiguracion		INT,
		@IncluyeAPK				BIT,
		@IncluyeUEAP			BIT,
		@AceptadosSolicitados	INT,
		@RechazadosSolicitados	INT,
		-- resultado
		@AceptadosDisponibles	INT,
		@RechazadosDisponibles	INT,
		@AceptadosLogrados		INT,
		@RechazadosLogrados		INT,
		@IdMuestra				INT,
		-- variables de trabajo
		@Dias					INT,
		@Idx					INT,
		@Dia					DATE,
		@Cupo					INT,
		@Tipo					INT,
		@Id						INT,
		@Zona					TINYINT,
		@N						INT,
		@S						INT,
		@Z						INT,
		@CupoZ					INT,
		@CupoN					INT,
		@CupoS					INT,
		@Faltan					INT,
		@Partes					VARCHAR(100);

	IF @p_FechaDesde = ''	SET @p_FechaDesde = NULL;
	IF @p_FechaHasta = ''	SET @p_FechaHasta = NULL;

	BEGIN TRY
		------------------------------------------------------------------------------------------------------------------
		-- PASO 0. VALIDACIONES Y BLOQUEO (en el orden del contrato)
		------------------------------------------------------------------------------------------------------------------
		IF NOT EXISTS (SELECT 1 FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina) WHERE PuedeGenerarMuestreo = 1)
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite generar la muestra.';

		IF @Ejecucion = 1 AND (@p_FechaDesde IS NULL OR @p_FechaHasta IS NULL)
			SELECT @Ejecucion = 0, @Mensaje = 'Selecciona la fecha desde y la fecha hasta.';

		IF @Ejecucion = 1
			AND (LEN(@p_FechaDesde) <> 8 OR @p_FechaDesde LIKE '%[^0-9]%' OR ISDATE(@p_FechaDesde) = 0
				OR LEN(@p_FechaHasta) <> 8 OR @p_FechaHasta LIKE '%[^0-9]%' OR ISDATE(@p_FechaHasta) = 0)
			SELECT @Ejecucion = 0, @Mensaje = 'La fecha no es válida.';

		IF @Ejecucion = 1
			SELECT @Desde = CONVERT(DATE, @p_FechaDesde, 112), @Hasta = CONVERT(DATE, @p_FechaHasta, 112);

		IF @Ejecucion = 1 AND @Desde > @Hasta
			SELECT @Ejecucion = 0, @Mensaje = 'La fecha desde no puede ser mayor que la fecha hasta.';

		IF @Ejecucion = 1 AND @Hasta > @Hoy
			SELECT @Ejecucion = 0, @Mensaje = 'No se pueden consultar fechas futuras.';

		-- Bloqueo: dos coordinadores no generan a la vez. Se toma antes de revisar los días usados para que la
		-- revisión y la inserción no se separen (si dos generan el mismo periodo, el segundo ve el bloqueo)
		IF @Ejecucion = 1
		BEGIN
			IF @TranPropia = 1 BEGIN TRANSACTION;

			EXEC @Bloqueo = sp_getapplock @Resource = 'Calibrador.Spp_GenerarMuestra', @LockMode = 'Exclusive',
				@LockOwner = 'Transaction', @LockTimeout = 0;

			IF @Bloqueo < 0
				SELECT @Ejecucion = 0, @Mensaje = 'Otro usuario está generando una muestra. Intenta de nuevo en unos segundos.';
		END

		-- Días ya muestreados dentro del periodo
		IF @Ejecucion = 1
		BEGIN
			;WITH Dias AS (
				SELECT PeriodoDesde AS Fecha, PeriodoHasta FROM [Calibrador].[tbl_Muestra]
				WHERE PeriodoDesde <= @Hasta AND PeriodoHasta >= @Desde
				UNION ALL
				SELECT DATEADD(DAY, 1, Fecha), PeriodoHasta FROM Dias WHERE Fecha < PeriodoHasta
			)
			SELECT @DiasEnPeriodo = STUFF((
				SELECT ', ' + CONVERT(VARCHAR(10), x.Fecha, 103)
				FROM (SELECT DISTINCT Fecha FROM Dias WHERE Fecha BETWEEN @Desde AND @Hasta) x
				ORDER BY x.Fecha
				FOR XML PATH('')
			), 1, 2, '')
			OPTION (MAXRECURSION 0);

			IF @DiasEnPeriodo IS NOT NULL
				SELECT @Ejecucion = 0, @Mensaje = 'El periodo incluye días que ya se muestrearon: ' + @DiasEnPeriodo + '.';
		END

		-- Configuración vigente: la regla vive en Fn_ConfiguracionVigente (última de hoy o la predeterminada)
		IF @Ejecucion = 1
		BEGIN
			SELECT @IdConfiguracion = v.IdConfiguracionMuestra, @IncluyeAPK = v.IncluyeAPK, @IncluyeUEAP = v.IncluyeUEAP,
				   @AceptadosSolicitados = v.FoliosAceptados, @RechazadosSolicitados = v.FoliosRechazados
			FROM [Calibrador].[Fn_ConfiguracionVigente]() v;

			IF @@ROWCOUNT = 0
				SELECT @Ejecucion = 0, @Mensaje = 'Falta configurar los parámetros de la muestra predeterminada.';
		END

		IF @Ejecucion = 1
		BEGIN
			IF OBJECT_ID('tempdb..#Cand') IS NOT NULL DROP TABLE #Cand;
			IF OBJECT_ID('tempdb..#Tipos') IS NOT NULL DROP TABLE #Tipos;
			IF OBJECT_ID('tempdb..#Cubiertos') IS NOT NULL DROP TABLE #Cubiertos;
			IF OBJECT_ID('tempdb..#Dias') IS NOT NULL DROP TABLE #Dias;
			IF OBJECT_ID('tempdb..#Elegidos') IS NOT NULL DROP TABLE #Elegidos;

			DECLARE @Claves TABLE (Clave VARCHAR(10) PRIMARY KEY);

			--------------------------------------------------------------------------------------------------------------
			-- PASO 1. UNIVERSO (Fn_UniversoMuestra: SPEC §4.1 puntos 1 a 4) y PASO 2. EXCLUSIONES (§4.1 punto 5)
			-- Zona: 1 Norte, 2 Sur, 0 Sin zona (SPEC §4.4, DEC-A18)
			--------------------------------------------------------------------------------------------------------------
			INSERT INTO @Claves (Clave)
			SELECT DISTINCT LTRIM(RTRIM(x.i.value('.', 'VARCHAR(10)')))
			FROM (SELECT CAST('<i>' + REPLACE(Valor, ',', '</i><i>') + '</i>' AS XML) AS d
				  FROM dbo.tbl_Catalogo_Parametros WHERE Clave = 'AUD_PROCESAR_RECHAZOS_EXCLUIDOS') p
			CROSS APPLY p.d.nodes('/i') x(i);

			IF NOT EXISTS (SELECT 1 FROM @Claves)
				SELECT @Ejecucion = 0, @Mensaje = 'Falta configurar las claves de rechazo de PROCESAR que excluyen folios.';
		END

		IF @Ejecucion = 1
		BEGIN
			CREATE TABLE #Cand (
				RegistroTraspasoId	INT				NOT NULL PRIMARY KEY,
				FolioSolicitud		VARCHAR(11)		NOT NULL,
				FechaFirmaSolicitud	DATETIME		NOT NULL,
				Dia					DATE			NOT NULL,
				IdOrigenTramite		TINYINT			NOT NULL,
				NominaAP			INT				NOT NULL,
				CveSucursal			VARCHAR(10)		NULL,
				CveZona				VARCHAR(10)		NULL,
				Zona				TINYINT			NOT NULL,
				ResultadoIA			TINYINT			NOT NULL
			);
			CREATE INDEX IX_Cand ON #Cand (ResultadoIA, Dia, Zona);

			INSERT INTO #Cand (RegistroTraspasoId, FolioSolicitud, FechaFirmaSolicitud, Dia, IdOrigenTramite, NominaAP,
							   CveSucursal, CveZona, Zona, ResultadoIA)
			SELECT	u.RegistroTraspasoId, u.FolioSolicitud, u.FechaFirmaSolicitud, CONVERT(DATE, u.FechaFirmaSolicitud),
					u.IdOrigenTramite, u.NominaAP, NULLIF(RTRIM(u.SucursalPromotor), ''),
					CASE WHEN z.CveZona IS NOT NULL THEN RTRIM(z.CveZona) END,
					CASE RTRIM(z.Descripcion) WHEN 'NORTE' THEN 1 WHEN 'SUR' THEN 2 ELSE 0 END,
					u.ResultadoIA
			FROM [Calibrador].[Fn_UniversoMuestra](@Desde, @Hasta, @IncluyeAPK, @IncluyeUEAP) u
			OUTER APPLY (
				SELECT TOP 1 RTRIM(cs.CveZona) AS CveZona
				FROM dbo.tbl_Catalogo_Sucursales cs WITH (NOLOCK)
				WHERE RTRIM(cs.CveSucursal) = RTRIM(u.SucursalPromotor)
			) suc
			LEFT JOIN dbo.tbl_Catalogo_Zonas z WITH (NOLOCK)
				ON RTRIM(z.CveZona) = suc.CveZona AND RTRIM(z.Descripcion) IN ('NORTE', 'SUR')
			WHERE
				-- a) AP con marca de riesgo vigente el día de la generación
				NOT EXISTS (SELECT 1 FROM dbo.tbl_Investigacion_PromotorRiesgo r WITH (NOLOCK)
							WHERE r.Nomina = u.NominaAP AND r.FechaVigencia >= @Hoy)
				-- b) rechazo de PROCESAR con una de las claves del parámetro (Registro y Traspaso)
				AND NOT EXISTS (SELECT 1 FROM dbo.tbl_PROCESAR_RespuestaOP10 p WITH (NOLOCK)
								INNER JOIN @Claves k ON k.Clave = LTRIM(RTRIM(p.IdMotivos))
								WHERE p.RegistroTraspasoId = u.RegistroTraspasoId AND p.ResultadoOperacion = '02')
				AND NOT EXISTS (SELECT 1 FROM dbo.tbl_Procesar_RespuestaCertificadoTraspasos p WITH (NOLOCK)
								INNER JOIN @Claves k ON k.Clave = LTRIM(RTRIM(p.Motivo))
								WHERE p.RegistroTraspasoId = u.RegistroTraspasoId AND p.codigoRespuesta = '02')
				-- c) ya usado en una muestra anterior
				AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_MuestraFolio] mf WHERE mf.RegistroTraspasoId = u.RegistroTraspasoId)
			OPTION (RECOMPILE);

			SELECT	@AceptadosDisponibles	= ISNULL(SUM(CASE WHEN ResultadoIA = 1 THEN 1 ELSE 0 END), 0),
					@RechazadosDisponibles	= ISNULL(SUM(CASE WHEN ResultadoIA = 2 THEN 1 ELSE 0 END), 0)
			FROM #Cand;

			IF @AceptadosDisponibles + @RechazadosDisponibles = 0
				SELECT @Ejecucion = 0, @Mensaje = 'No hay folios disponibles en el periodo para generar la muestra.';
		END

		IF @Ejecucion = 1
		BEGIN
			--------------------------------------------------------------------------------------------------------------
			-- PASO 3. CUPOS POR DÍA. d = número de días del rango, TODOS los del calendario, tengan folios o no.
			--
			--   Cada día recibe una parte igual de lo pedido (A aceptados y R rechazados). Si no se divide exacto, el
			--   sobrante (el residuo) se reparte de uno en uno:
			--     aceptados:  cupo = A div d, y +1 a los primeros (A mod d) días.
			--     rechazados: cupo = R div d, y +1 a los (R mod d) días que siguen DONDE TERMINÓ el sobrante de aceptados,
			--                 dando la vuelta al final del rango.
			--   Así, cuando un día recibe un aceptado de más, el rechazado de más cae en otro día, y los totales de cada
			--   día (aceptados + rechazados) no se separan más de 1 entre sí. Es la regla de la HU, generalizada:
			--
			--     Rango   Pedidos A/R   Aceptados por día   Rechazados por día   Total por día
			--     3 días  40/40         14, 13, 13          13, 14, 13           27, 27, 26     (viernes a domingo, HU-04)
			--     4 días  40/40         10, 10, 10, 10      10, 10, 10, 10       20 cada uno    (puente, HU-04)
			--     3 días  41/40         14, 14, 13          13, 13, 14           27, 27, 27
			--     4 días  50/30         13, 13, 12, 12      7, 7, 8, 8           20 cada uno
			--
			--   Un día sin folios NO pierde su cupo: lo cubren los otros días (pasos 4b y 5c).
			--   En SQL: el día de posición i (0 es el primero) da un rechazado extra si (i - A mod d + d) mod d < R mod d.
			--------------------------------------------------------------------------------------------------------------
			SET @Dias = DATEDIFF(DAY, @Desde, @Hasta) + 1;

			CREATE TABLE #Dias (Dia DATE NOT NULL PRIMARY KEY, Idx INT NOT NULL, CupoA INT NOT NULL, CupoR INT NOT NULL);

			;WITH D AS (
				SELECT @Desde AS Dia
				UNION ALL
				SELECT DATEADD(DAY, 1, Dia) FROM D WHERE Dia < @Hasta
			)
			INSERT INTO #Dias (Dia, Idx, CupoA, CupoR)
			SELECT	Dia, DATEDIFF(DAY, @Desde, Dia),
					@AceptadosSolicitados / @Dias
						+ CASE WHEN DATEDIFF(DAY, @Desde, Dia) < @AceptadosSolicitados % @Dias THEN 1 ELSE 0 END,
					@RechazadosSolicitados / @Dias
						+ CASE WHEN (DATEDIFF(DAY, @Desde, Dia) - (@AceptadosSolicitados % @Dias) + @Dias) % @Dias
								< @RechazadosSolicitados % @Dias THEN 1 ELSE 0 END
			FROM D
			OPTION (MAXRECURSION 0);

			CREATE TABLE #Elegidos (
				RegistroTraspasoId	INT		NOT NULL PRIMARY KEY,
				Dia					DATE	NOT NULL,
				ResultadoIA			TINYINT	NOT NULL,
				Zona				TINYINT	NOT NULL,
				IdPantallaRechazo	INT		NULL
			);

			--------------------------------------------------------------------------------------------------------------
			-- PASO 4. RECHAZADOS (R folios)
			--------------------------------------------------------------------------------------------------------------
			-- Pantallas rechazadas (último registro 4 o 5) de cada folio rechazado: los "tipos de documento"
			CREATE TABLE #Tipos (RegistroTraspasoId INT NOT NULL, IdPantalla INT NOT NULL, PRIMARY KEY (RegistroTraspasoId, IdPantalla));
			CREATE TABLE #Cubiertos (IdPantalla INT NOT NULL PRIMARY KEY);

			INSERT INTO #Tipos (RegistroTraspasoId, IdPantalla)
			SELECT x.RegistroTraspasoId, x.IdPantalla
			FROM (
				SELECT	v.RegistroTraspasoId, v.IdPantalla, v.IdEstadoResultadoIA,
						ROW_NUMBER() OVER (PARTITION BY v.RegistroTraspasoId, v.IdPantalla ORDER BY v.IdValidacionIA DESC) AS Orden
				FROM ValidacionIA.tbl_ValidacionIA v WITH (NOLOCK)
				INNER JOIN #Cand c ON c.RegistroTraspasoId = v.RegistroTraspasoId AND c.ResultadoIA = 2
			) x
			WHERE x.Orden = 1 AND x.IdEstadoResultadoIA IN (4, 5)
			OPTION (RECOMPILE);

			-- 4a. Uno por tipo de documento, del tipo con menos folios al que tiene más. Un folio con varios tipos los cubre todos
			WHILE (SELECT COUNT(*) FROM #Elegidos WHERE ResultadoIA = 2) < @RechazadosSolicitados
			BEGIN
				SET @Tipo = NULL;
				SELECT TOP 1 @Tipo = t.IdPantalla
				FROM #Tipos t
				WHERE NOT EXISTS (SELECT 1 FROM #Cubiertos cu WHERE cu.IdPantalla = t.IdPantalla)
				GROUP BY t.IdPantalla
				ORDER BY COUNT(*), t.IdPantalla;

				IF @Tipo IS NULL BREAK;

				SET @Id = NULL;
				SELECT TOP 1 @Id = t.RegistroTraspasoId FROM #Tipos t WHERE t.IdPantalla = @Tipo ORDER BY NEWID();

				INSERT INTO #Elegidos (RegistroTraspasoId, Dia, ResultadoIA, Zona, IdPantallaRechazo)
				SELECT c.RegistroTraspasoId, c.Dia, 2, c.Zona, @Tipo FROM #Cand c WHERE c.RegistroTraspasoId = @Id;

				INSERT INTO #Cubiertos (IdPantalla)
				SELECT t.IdPantalla FROM #Tipos t
				WHERE t.RegistroTraspasoId = @Id AND NOT EXISTS (SELECT 1 FROM #Cubiertos cu WHERE cu.IdPantalla = t.IdPantalla);

				UPDATE d SET CupoR = d.CupoR - 1
				FROM #Dias d INNER JOIN #Cand c ON c.Dia = d.Dia
				WHERE c.RegistroTraspasoId = @Id;
			END

			-- 4b. Completar hasta R: día con más cupo pendiente; sin cupo pendiente, el día con más folios sin elegir
			WHILE (SELECT COUNT(*) FROM #Elegidos WHERE ResultadoIA = 2) < @RechazadosSolicitados
			BEGIN
				SET @Dia = NULL;
				SELECT TOP 1 @Dia = x.Dia
				FROM (
					SELECT d.Dia, d.CupoR,
						(SELECT COUNT(*) FROM #Cand c
						 WHERE c.ResultadoIA = 2 AND c.Dia = d.Dia
						   AND NOT EXISTS (SELECT 1 FROM #Elegidos e WHERE e.RegistroTraspasoId = c.RegistroTraspasoId)) AS Quedan
					FROM #Dias d
				) x
				WHERE x.Quedan > 0
				ORDER BY CASE WHEN x.CupoR > 0 THEN 0 ELSE 1 END,
						 CASE WHEN x.CupoR > 0 THEN x.CupoR ELSE x.Quedan END DESC, x.Dia;

				IF @Dia IS NULL BREAK;

				INSERT INTO #Elegidos (RegistroTraspasoId, Dia, ResultadoIA, Zona, IdPantallaRechazo)
				SELECT TOP 1 c.RegistroTraspasoId, c.Dia, 2, c.Zona, NULL
				FROM #Cand c
				WHERE c.ResultadoIA = 2 AND c.Dia = @Dia
				  AND NOT EXISTS (SELECT 1 FROM #Elegidos e WHERE e.RegistroTraspasoId = c.RegistroTraspasoId)
				ORDER BY NEWID();

				UPDATE #Dias SET CupoR = CupoR - 1 WHERE Dia = @Dia;
			END

			--------------------------------------------------------------------------------------------------------------
			-- PASO 5. ACEPTADOS (A folios)
			--------------------------------------------------------------------------------------------------------------
			-- 5a y 5b. Día por día: cupo repartido en Sin zona (proporcional), Norte y Sur; si falta, de la otra zona del mismo día
			SET @Idx = 0;
			WHILE @Idx < @Dias
			BEGIN
				SELECT @Dia = Dia, @Cupo = CupoA FROM #Dias WHERE Idx = @Idx;

				SELECT	@N = ISNULL(SUM(CASE WHEN Zona = 1 THEN 1 ELSE 0 END), 0),
						@S = ISNULL(SUM(CASE WHEN Zona = 2 THEN 1 ELSE 0 END), 0),
						@Z = ISNULL(SUM(CASE WHEN Zona = 0 THEN 1 ELSE 0 END), 0)
				FROM #Cand WHERE ResultadoIA = 1 AND Dia = @Dia;

				IF @Cupo > 0 AND @N + @S + @Z > 0
				BEGIN
					SET @CupoZ = CONVERT(INT, ROUND(CONVERT(DECIMAL(18, 6), @Cupo) * @Z / (@N + @S + @Z), 0));
					SET @CupoN = (@Cupo - @CupoZ) / 2;
					SET @CupoS = (@Cupo - @CupoZ) / 2;
					IF (@Cupo - @CupoZ) % 2 = 1
					BEGIN
						IF @S > @N SET @CupoS = @CupoS + 1
						ELSE SET @CupoN = @CupoN + 1;
					END

					INSERT INTO #Elegidos (RegistroTraspasoId, Dia, ResultadoIA, Zona, IdPantallaRechazo)
					SELECT TOP (@CupoN) RegistroTraspasoId, Dia, 1, Zona, NULL FROM #Cand
					WHERE ResultadoIA = 1 AND Dia = @Dia AND Zona = 1 ORDER BY NEWID();

					INSERT INTO #Elegidos (RegistroTraspasoId, Dia, ResultadoIA, Zona, IdPantallaRechazo)
					SELECT TOP (@CupoS) RegistroTraspasoId, Dia, 1, Zona, NULL FROM #Cand
					WHERE ResultadoIA = 1 AND Dia = @Dia AND Zona = 2 ORDER BY NEWID();

					INSERT INTO #Elegidos (RegistroTraspasoId, Dia, ResultadoIA, Zona, IdPantallaRechazo)
					SELECT TOP (@CupoZ) RegistroTraspasoId, Dia, 1, Zona, NULL FROM #Cand
					WHERE ResultadoIA = 1 AND Dia = @Dia AND Zona = 0 ORDER BY NEWID();

					-- 5b. Faltan folios en ese día: primero la otra zona (la que lleve menos), después Sin zona
					SELECT @Faltan = @Cupo - COUNT(*) FROM #Elegidos WHERE ResultadoIA = 1 AND Dia = @Dia;

					WHILE @Faltan > 0
					BEGIN
						SET @Zona = NULL;
						SELECT TOP 1 @Zona = g.Zona
						FROM (
							SELECT z.Zona,
								(SELECT COUNT(*) FROM #Cand c
								 WHERE c.ResultadoIA = 1 AND c.Dia = @Dia AND c.Zona = z.Zona
								   AND NOT EXISTS (SELECT 1 FROM #Elegidos e WHERE e.RegistroTraspasoId = c.RegistroTraspasoId)) AS Quedan,
								(SELECT COUNT(*) FROM #Elegidos e WHERE e.ResultadoIA = 1 AND e.Dia = @Dia AND e.Zona = z.Zona) AS Elegidos
							FROM (VALUES (1), (2), (0)) z (Zona)
						) g
						WHERE g.Quedan > 0
						ORDER BY CASE WHEN g.Zona IN (1, 2) THEN 0 ELSE 1 END, g.Elegidos, g.Zona;

						IF @Zona IS NULL BREAK;

						INSERT INTO #Elegidos (RegistroTraspasoId, Dia, ResultadoIA, Zona, IdPantallaRechazo)
						SELECT TOP 1 c.RegistroTraspasoId, c.Dia, 1, c.Zona, NULL
						FROM #Cand c
						WHERE c.ResultadoIA = 1 AND c.Dia = @Dia AND c.Zona = @Zona
						  AND NOT EXISTS (SELECT 1 FROM #Elegidos e WHERE e.RegistroTraspasoId = c.RegistroTraspasoId)
						ORDER BY NEWID();

						SET @Faltan = @Faltan - 1;
					END
				END

				SET @Idx = @Idx + 1;
			END

			-- 5c. Si en total faltan aceptados: del día con más aceptados sin elegir, y del grupo que lleve menos en toda la muestra
			WHILE (SELECT COUNT(*) FROM #Elegidos WHERE ResultadoIA = 1) < @AceptadosSolicitados
			BEGIN
				SET @Dia = NULL;
				SELECT TOP 1 @Dia = x.Dia
				FROM (
					SELECT d.Dia,
						(SELECT COUNT(*) FROM #Cand c
						 WHERE c.ResultadoIA = 1 AND c.Dia = d.Dia
						   AND NOT EXISTS (SELECT 1 FROM #Elegidos e WHERE e.RegistroTraspasoId = c.RegistroTraspasoId)) AS Quedan
					FROM #Dias d
				) x
				WHERE x.Quedan > 0
				ORDER BY x.Quedan DESC, x.Dia;

				IF @Dia IS NULL BREAK;

				SET @Zona = NULL;
				SELECT TOP 1 @Zona = g.Zona
				FROM (
					SELECT z.Zona,
						(SELECT COUNT(*) FROM #Cand c
						 WHERE c.ResultadoIA = 1 AND c.Dia = @Dia AND c.Zona = z.Zona
						   AND NOT EXISTS (SELECT 1 FROM #Elegidos e WHERE e.RegistroTraspasoId = c.RegistroTraspasoId)) AS Quedan,
						(SELECT COUNT(*) FROM #Elegidos e WHERE e.ResultadoIA = 1 AND e.Zona = z.Zona) AS Elegidos
					FROM (VALUES (1), (2), (0)) z (Zona)
				) g
				WHERE g.Quedan > 0
				ORDER BY CASE WHEN g.Zona IN (1, 2) THEN 0 ELSE 1 END, g.Elegidos, g.Zona;

				INSERT INTO #Elegidos (RegistroTraspasoId, Dia, ResultadoIA, Zona, IdPantallaRechazo)
				SELECT TOP 1 c.RegistroTraspasoId, c.Dia, 1, c.Zona, NULL
				FROM #Cand c
				WHERE c.ResultadoIA = 1 AND c.Dia = @Dia AND c.Zona = @Zona
				  AND NOT EXISTS (SELECT 1 FROM #Elegidos e WHERE e.RegistroTraspasoId = c.RegistroTraspasoId)
				ORDER BY NEWID();
			END

			--------------------------------------------------------------------------------------------------------------
			-- PASO 6. GUARDAR: muestra, folios (Pendiente, sin asignar, con su foto) y un renglón GENERAR por folio
			--------------------------------------------------------------------------------------------------------------
			SELECT	@AceptadosLogrados	= ISNULL(SUM(CASE WHEN ResultadoIA = 1 THEN 1 ELSE 0 END), 0),
					@RechazadosLogrados	= ISNULL(SUM(CASE WHEN ResultadoIA = 2 THEN 1 ELSE 0 END), 0)
			FROM #Elegidos;

			INSERT INTO [Calibrador].[tbl_Muestra]
				(IdConfiguracionMuestra, PeriodoDesde, PeriodoHasta, IncluyeAPK, IncluyeUEAP,
				 AceptadosSolicitados, RechazadosSolicitados, NominaGenera, FechaGeneracion)
			VALUES
				(@IdConfiguracion, @Desde, @Hasta, @IncluyeAPK, @IncluyeUEAP,
				 @AceptadosSolicitados, @RechazadosSolicitados, @p_Nomina, GETDATE());

			SET @IdMuestra = SCOPE_IDENTITY();

			INSERT INTO [Calibrador].[tbl_MuestraFolio]
				(IdMuestra, RegistroTraspasoId, FolioSolicitud, FechaFirmaSolicitud, NominaAP, IdOrigenTramite,
				 ResultadoIA, IdPantallaRechazo, CveSucursal, CveZona)
			SELECT	@IdMuestra, c.RegistroTraspasoId, c.FolioSolicitud, c.FechaFirmaSolicitud, c.NominaAP, c.IdOrigenTramite,
					c.ResultadoIA, e.IdPantallaRechazo, c.CveSucursal, c.CveZona
			FROM #Elegidos e
			INNER JOIN #Cand c ON c.RegistroTraspasoId = e.RegistroTraspasoId;

			INSERT INTO [Calibrador].[tbl_BitacoraEstatusFolio] (IdMuestraFolio, Accion, IdEstatusAnterior, IdEstatusNuevo, Nomina, Fecha)
			SELECT mf.IdMuestraFolio, 'GENERAR', NULL, 1, @p_Nomina, GETDATE()
			FROM [Calibrador].[tbl_MuestraFolio] mf
			WHERE mf.IdMuestra = @IdMuestra;

			IF @AceptadosLogrados = @AceptadosSolicitados AND @RechazadosLogrados = @RechazadosSolicitados
				SET @Mensaje = 'Muestra generada con ' + CONVERT(VARCHAR(10), @AceptadosLogrados + @RechazadosLogrados) + ' folios ('
					+ CONVERT(VARCHAR(10), @AceptadosLogrados) + ' aceptados y ' + CONVERT(VARCHAR(10), @RechazadosLogrados) + ' rechazados).';
			ELSE
			BEGIN
				-- Solo se nombra lo que no alcanzó: si faltan los dos, "35 aceptados y 37 rechazados"
				SET @Partes = CASE WHEN @AceptadosLogrados < @AceptadosSolicitados THEN CONVERT(VARCHAR(10), @AceptadosLogrados) + ' aceptados' ELSE '' END
					+ CASE WHEN @AceptadosLogrados < @AceptadosSolicitados AND @RechazadosLogrados < @RechazadosSolicitados THEN ' y ' ELSE '' END
					+ CASE WHEN @RechazadosLogrados < @RechazadosSolicitados THEN CONVERT(VARCHAR(10), @RechazadosLogrados) + ' rechazados' ELSE '' END;

				SET @Mensaje = 'Muestra generada con ' + CONVERT(VARCHAR(10), @AceptadosLogrados + @RechazadosLogrados) + ' de '
					+ CONVERT(VARCHAR(10), @AceptadosSolicitados + @RechazadosSolicitados) + ' folios: en el periodo solo había '
					+ @Partes + ' disponibles.';
			END

			IF @TranPropia = 1 COMMIT TRANSACTION;
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @IdMuestra = NULL;
		SET @Mensaje = '[Calibrador].[Spp_GenerarMuestra] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	-- Cualquier salida sin éxito (validación, bloqueo o error) deshace lo pendiente y libera el bloqueo
	IF @TranPropia = 1 AND @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @IdMuestra AS IdMuestra
	WHERE @Ejecucion = 1;
END
GO
