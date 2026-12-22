USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, Generación de muestreo. REINICIAR MUESTRAS DE PRUEBA. SOLO DESA. NO SE LIBERA. NO EJECUTAR EN PRODUCCIÓN.

	Para qué sirve : borra las muestras de prueba que indiques. Al borrarlas se liberan sus días (los días ya muestreados salen de
					 Calibrador.tbl_Muestra) y sus folios (un folio no puede estar en dos muestras), para volver a probar el mismo periodo.
	Cómo se usa    : 1. Corre el script tal cual: solo lista las muestras recientes y no borra nada.
					 2. Pon en @IdMuestras los Id que quieres borrar (separados por coma) y tu nómina en @Nomina. Corre otra vez:
					    sigue sin borrar, pero te dice qué se borraría y si algo lo impide.
					 3. Con @Confirmar = 1 borra. Todo o nada: si algo falla, no se borra nada.
	Rollback total : con @Todo = 1 deshace toda la operación de Auditoría: TODAS las muestras, de cualquier nómina y con su avance,
					 y TODAS las configuraciones. Ignora @IdMuestras y las protecciones de abajo. Sin @Confirmar = 1 solo cuenta lo
					 que borraría. No toca catálogos, parámetros, perfiles ni nada de fuera del esquema Calibrador.
	Cuidado        : desa se comparte con QA y con desarrollo. Con @Nomina solo se pueden borrar las muestras que generó esa nómina.
					 Una muestra con folios En revisión o Finalizados no se borra salvo que pongas @BorrarConAvance = 1.
	Qué borra      : marcajes, evaluaciones, bitácoras (estatus y domicilio del AP), folios y la muestra, en ese orden. Con @BorrarConfiguracionesDeHoy = 1 también
					 las configuraciones de muestra registradas hoy (las de tu nómina) que ya no use ninguna muestra, para que la
					 configuración vigente vuelva a ser la predeterminada.		*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @IdMuestras VARCHAR(500)	= '';		-- Ej. '12,13'. Vacío = solo listar
DECLARE @Nomina INT					= 8469;		-- Tu nómina. Recomendado siempre
DECLARE @BorrarConAvance BIT		= 1;		-- 1 = permite borrar muestras con folios En revisión o Finalizados
DECLARE @BorrarConfiguracionesDeHoy BIT = 1;	-- 1 = borra también tus configuraciones de hoy que nadie use
DECLARE @Confirmar BIT				= 1;		-- 1 = ahora sí borra
DECLARE @Todo BIT					= 1;		-- 1 = rollback total (ver arriba)

DECLARE @Hoy DATE = GETDATE(), @Mensaje VARCHAR(500) = NULL, @Texto VARCHAR(500) = LTRIM(RTRIM(ISNULL(@IdMuestras, '')));
DECLARE @Ids TABLE (IdMuestra INT PRIMARY KEY);

SELECT 'Dónde estás' AS Revision, @@SERVERNAME AS Servidor, DB_NAME() AS BaseDeDatos;

IF @Texto LIKE '%[^0-9, ]%'
	SET @Mensaje = 'Escribe en @IdMuestras solo números separados por coma.';
ELSE IF @Texto <> ''
BEGIN
	DECLARE @Xml XML = CAST('<i>' + REPLACE(@Texto, ',', '</i><i>') + '</i>' AS XML);
	INSERT INTO @Ids (IdMuestra)
	SELECT DISTINCT CONVERT(INT, v)
	FROM (SELECT LTRIM(RTRIM(t.i.value('.', 'VARCHAR(20)'))) AS v FROM @Xml.nodes('/i') t(i)) q
	WHERE v <> '' AND LEN(v) <= 9;
END

IF @Todo = 1
BEGIN
	SET @Mensaje = NULL;
	DELETE FROM @Ids;
	INSERT INTO @Ids (IdMuestra) SELECT IdMuestra FROM [Calibrador].[tbl_Muestra];
END

-- Muestras recientes, con lo que tienen guardado
SELECT TOP 50
	'Muestras' AS Revision, m.IdMuestra,
	CONVERT(VARCHAR(10), m.PeriodoDesde, 103) AS Desde, CONVERT(VARCHAR(10), m.PeriodoHasta, 103) AS Hasta,
	m.NominaGenera, CONVERT(VARCHAR(16), m.FechaGeneracion, 120) AS Generada,
	f.Folios, f.Asignados, f.EnRevision, f.Finalizados,
	(SELECT COUNT(*) FROM [Calibrador].[tbl_EvaluacionDocumento] e INNER JOIN [Calibrador].[tbl_MuestraFolio] x ON x.IdMuestraFolio = e.IdMuestraFolio WHERE x.IdMuestra = m.IdMuestra) AS Evaluaciones,
	CASE WHEN i.IdMuestra IS NOT NULL THEN 'SÍ' ELSE '' END AS EnTuLista
FROM [Calibrador].[tbl_Muestra] m
OUTER APPLY (
	SELECT	COUNT(*) AS Folios,
			ISNULL(SUM(CASE WHEN NominaAsignado IS NOT NULL THEN 1 ELSE 0 END), 0) AS Asignados,
			ISNULL(SUM(CASE WHEN IdEstatusAuditoria = 2 THEN 1 ELSE 0 END), 0) AS EnRevision,
			ISNULL(SUM(CASE WHEN IdEstatusAuditoria = 3 THEN 1 ELSE 0 END), 0) AS Finalizados
	FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = m.IdMuestra
) f
LEFT JOIN @Ids i ON i.IdMuestra = m.IdMuestra
ORDER BY m.IdMuestra DESC;

SELECT 'Configuraciones de hoy' AS Revision, c.IdConfiguracionMuestra, c.NominaRegistro, CONVERT(VARCHAR(16), c.FechaRegistro, 120) AS Registrada,
		c.FoliosAceptados, c.FoliosRechazados, c.IdConfiguracionOrigen AS ReutilizaDe,
		CASE WHEN EXISTS (SELECT 1 FROM [Calibrador].[tbl_Muestra] m WHERE m.IdConfiguracionMuestra = c.IdConfiguracionMuestra) THEN 'La usa una muestra' ELSE '' END AS Uso
FROM [Calibrador].[tbl_ConfiguracionMuestra] c
WHERE c.FechaRegistro >= @Hoy
ORDER BY c.IdConfiguracionMuestra DESC;

-- Validaciones antes de borrar
IF @Mensaje IS NULL AND EXISTS (SELECT 1 FROM @Ids i WHERE NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_Muestra] m WHERE m.IdMuestra = i.IdMuestra))
	SET @Mensaje = 'Hay Id de muestra que no existen.';

IF @Mensaje IS NULL AND @Todo = 0 AND @Nomina IS NOT NULL
	AND EXISTS (SELECT 1 FROM [Calibrador].[tbl_Muestra] m INNER JOIN @Ids i ON i.IdMuestra = m.IdMuestra WHERE ISNULL(m.NominaGenera, 0) <> @Nomina)
	SET @Mensaje = 'Alguna muestra de la lista la generó otra nómina: no se borra.';

IF @Mensaje IS NULL AND @Todo = 0 AND @BorrarConAvance = 0
	AND EXISTS (SELECT 1 FROM [Calibrador].[tbl_MuestraFolio] f INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra WHERE f.IdEstatusAuditoria IN (2, 3))
	SET @Mensaje = 'Alguna muestra tiene folios En revisión o Finalizados. Si quieres borrarla, pon @BorrarConAvance = 1.';

IF @Mensaje IS NULL AND @Todo = 0 AND NOT EXISTS (SELECT 1 FROM @Ids) AND @BorrarConfiguracionesDeHoy = 0
	SET @Mensaje = 'Solo listado: no hay nada en @IdMuestras.';

IF @Mensaje IS NULL AND @Confirmar = 0
	SET @Mensaje = 'Revisa la lista de arriba (columna EnTuLista) y los conteos. Para borrar pon @Confirmar = 1.';

-- Lo que hay en las muestras elegidas; con @Todo, antes y después de borrar se ve toda la operación
SELECT 'Antes de borrar' AS Revision,
	(SELECT COUNT(*) FROM @Ids)																			AS Muestras,
	(SELECT COUNT(*) FROM [Calibrador].[tbl_MuestraFolio] f INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra)	AS Folios,
	(SELECT COUNT(*) FROM [Calibrador].[tbl_BitacoraEstatusFolio] b INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = b.IdMuestraFolio INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra)	AS Bitacora,
	(SELECT COUNT(*) FROM [Calibrador].[tbl_EvaluacionDocumento] e INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = e.IdMuestraFolio INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra)	AS Evaluaciones,
	(SELECT COUNT(*) FROM [Calibrador].[tbl_MarcajeFolio] mc INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = mc.IdMuestraFolio INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra)		AS Marcajes,
	CASE WHEN @Todo = 1 THEN (SELECT COUNT(*) FROM [Calibrador].[tbl_ConfiguracionMuestra]) END			AS Configuraciones;

IF @Mensaje IS NOT NULL
BEGIN
	SELECT 'Resultado' AS Revision, 'No se borró nada' AS Estado, @Mensaje AS Mensaje;
END
ELSE
BEGIN
	DECLARE @Marcajes INT = 0, @Evaluaciones INT = 0, @Bitacora INT = 0, @Folios INT = 0, @Muestras INT = 0, @Configuraciones INT = 0, @n INT;

	BEGIN TRY
		BEGIN TRANSACTION;

		DELETE mc FROM [Calibrador].[tbl_MarcajeFolio] mc
		INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = mc.IdMuestraFolio
		INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra;
		SET @Marcajes = @@ROWCOUNT;

		DELETE e FROM [Calibrador].[tbl_EvaluacionDocumento] e
		INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = e.IdMuestraFolio
		INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra;
		SET @Evaluaciones = @@ROWCOUNT;

		DELETE b FROM [Calibrador].[tbl_BitacoraEstatusFolio] b
		INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = b.IdMuestraFolio
		INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra;
		SET @Bitacora = @@ROWCOUNT;

		DELETE b FROM [Calibrador].[tbl_BitacoraDomicilioAP] b
		INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = b.IdMuestraFolio
		INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra;

		DELETE f FROM [Calibrador].[tbl_MuestraFolio] f INNER JOIN @Ids i ON i.IdMuestra = f.IdMuestra;
		SET @Folios = @@ROWCOUNT;

		DELETE m FROM [Calibrador].[tbl_Muestra] m INNER JOIN @Ids i ON i.IdMuestra = m.IdMuestra;
		SET @Muestras = @@ROWCOUNT;

		-- Rollback total: ya sin muestras, todas las configuraciones (la predeterminada vive en parámetros)
		IF @Todo = 1
		BEGIN
			DELETE FROM [Calibrador].[tbl_ConfiguracionMuestra];
			SET @Configuraciones = @@ROWCOUNT;
		END
		-- Configuraciones de hoy que ya nadie usa: primero las que no son origen de otra, y se repite
		ELSE IF @BorrarConfiguracionesDeHoy = 1
		BEGIN
			SET @n = 1;
			WHILE @n > 0
			BEGIN
				DELETE c FROM [Calibrador].[tbl_ConfiguracionMuestra] c
				WHERE c.FechaRegistro >= @Hoy
					AND (@Nomina IS NULL OR c.NominaRegistro = @Nomina)
					AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_Muestra] m WHERE m.IdConfiguracionMuestra = c.IdConfiguracionMuestra)
					AND NOT EXISTS (SELECT 1 FROM [Calibrador].[tbl_ConfiguracionMuestra] o WHERE o.IdConfiguracionOrigen = c.IdConfiguracionMuestra);
				SET @n = @@ROWCOUNT;
				SET @Configuraciones = @Configuraciones + @n;
			END
		END

		COMMIT TRANSACTION;

		SELECT 'Resultado' AS Revision, 'Borrado' AS Estado,
				@Muestras AS Muestras, @Folios AS Folios, @Bitacora AS Bitacora, @Evaluaciones AS Evaluaciones, @Marcajes AS Marcajes, @Configuraciones AS Configuraciones;

		-- Con @Todo = 1 todo debe quedar en 0
		SELECT 'Quedan' AS Revision,
			(SELECT COUNT(*) FROM [Calibrador].[tbl_Muestra])				AS Muestras,
			(SELECT COUNT(*) FROM [Calibrador].[tbl_MuestraFolio])			AS Folios,
			(SELECT COUNT(*) FROM [Calibrador].[tbl_BitacoraEstatusFolio])	AS Bitacora,
			(SELECT COUNT(*) FROM [Calibrador].[tbl_EvaluacionDocumento])	AS Evaluaciones,
			(SELECT COUNT(*) FROM [Calibrador].[tbl_MarcajeFolio])			AS Marcajes,
			(SELECT COUNT(*) FROM [Calibrador].[tbl_ConfiguracionMuestra])	AS Configuraciones;
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
		SELECT 'Resultado' AS Revision, 'Error: no se borró nada' AS Estado, ERROR_MESSAGE() AS Mensaje;
	END CATCH
END
GO
