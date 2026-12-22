USE [ICAP_Afiliacion]
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador › Auditoría, tarea C.7.2. Domicilio del AP (scripts 33, 31, 34, 35, 36 y 21). SPEC §4.9.
				  NO se libera. SOLO DESA. No llama a Google: las respuestas son simuladas.
	Seguro		: el bloque 2 termina siempre en ROLLBACK. El bloque 3 no puede ir en una transacción (consulta el servidor
				  de RH): guarda lo que había del AP y del folio, y lo restaura al final aunque algo falle.
	Antes		: ejecutar 33, 31, 34, 35, 36 y 21, con al menos un folio en la muestra.
	Cómo		: pon tu nómina en @Nomina (perfil 29 o 1) y corre todo. Que nadie más abra ese folio mientras tanto.
	Espera		: 1. direcciones completas y legibles: calle con número, colonia, CP de 5 dígitos, ciudad y estado.
				  2A, 2B y 3B. todos los renglones en 'OK'.
				  2C. RS2 con DomicilioAproximado = 1 y las coordenadas 25.7853, -100.3010.
				  3A. cinco ejecuciones: traen dirección (RS2 con un renglón) la 1, la 3 y la 4; la 2 y la 5 van vacías.
	----------------------------------------------------------------------------------------------------------------	*/
SET NOCOUNT ON;

DECLARE @Nomina INT = 8469;				-- <- tu nómina
DECLARE @IdMuestraFolio INT = NULL;		-- NULL = el último folio cuyo AP tenga domicilio en RH (de los 20 APs del bloque 1)

DECLARE @RegistroTraspasoId INT, @NominaAP INT, @Direccion VARCHAR(500), @CodigoPostal VARCHAR(5);

----------------------------------------------------------------------------------------------------------------------
-- 1. DIRECCIONES REALES de hasta 20 APs de la muestra
----------------------------------------------------------------------------------------------------------------------
DECLARE @APs TABLE (Orden INT IDENTITY(1,1), NominaAP INT, Direccion VARCHAR(500), CodigoPostal VARCHAR(5));
DECLARE @i INT = 1;

INSERT INTO @APs (NominaAP)
SELECT TOP 20 NominaAP
FROM Calibrador.tbl_MuestraFolio
WHERE @IdMuestraFolio IS NULL OR IdMuestraFolio = @IdMuestraFolio
GROUP BY NominaAP
ORDER BY MAX(IdMuestraFolio) DESC;

WHILE EXISTS (SELECT 1 FROM @APs WHERE Orden = @i)
BEGIN
	SELECT @NominaAP = NominaAP FROM @APs WHERE Orden = @i;
	EXEC Calibrador.Sps_DireccionAP @NominaAP, @Direccion OUTPUT, @CodigoPostal OUTPUT;
	UPDATE @APs SET Direccion = @Direccion, CodigoPostal = @CodigoPostal WHERE Orden = @i;
	SET @i = @i + 1;
END

SELECT '1' AS Bloque, NominaAP, Direccion, CodigoPostal,
	CASE WHEN Direccion IS NULL THEN 'Sin domicilio en RH' WHEN CodigoPostal IS NULL THEN 'REVISAR: sin CP' ELSE 'OK' END AS Resultado
FROM @APs
ORDER BY Orden;

SELECT @NominaAP = NULL, @Direccion = NULL;

SELECT TOP 1 @NominaAP = NominaAP, @Direccion = Direccion
FROM @APs
WHERE Direccion IS NOT NULL
ORDER BY Orden;

IF @NominaAP IS NULL
BEGIN
	PRINT 'Ningún AP de la muestra tiene domicilio en RH: genera otra muestra o elige otro folio.';
	RETURN;
END

SELECT TOP 1 @IdMuestraFolio = IdMuestraFolio, @RegistroTraspasoId = RegistroTraspasoId
FROM Calibrador.tbl_MuestraFolio
WHERE NominaAP = @NominaAP
	AND (@IdMuestraFolio IS NULL OR IdMuestraFolio = @IdMuestraFolio)
ORDER BY IdMuestraFolio DESC;

----------------------------------------------------------------------------------------------------------------------
-- 2. GUARDAR LA RESPUESTA DE GOOGLE (Spi_DomicilioAP y Fn_DomicilioAP)
----------------------------------------------------------------------------------------------------------------------
DECLARE @R TABLE (Paso INT IDENTITY(1,1), Correcto BIT, Mensaje VARCHAR(500));
DECLARE @Estado TABLE (Orden INT IDENTITY(1,1), Dato VARCHAR(60), Esperado VARCHAR(120), Obtenido VARCHAR(120));
DECLARE @UltimaBitacora INT;

BEGIN TRY
	BEGIN TRANSACTION;

	DELETE FROM Calibrador.tbl_DomicilioAP WHERE NominaAP = @NominaAP;
	SELECT @UltimaBitacora = ISNULL(MAX(IdBitacoraDomicilioAP), 0) FROM Calibrador.tbl_BitacoraDomicilioAP;

	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, -1, 'DIR A', 'UBICADO', 25.785259, -100.300980;				-- 1
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, @IdMuestraFolio, '', 'UBICADO', 25.785259, -100.300980;		-- 2
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, @IdMuestraFolio, 'DIR A', 'OTRO';								-- 3
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, @IdMuestraFolio, 'DIR A', 'UBICADO';							-- 4

	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, @IdMuestraFolio, 'DIR A', 'UBICADO', 25.785259, -100.300980, 'ROOFTOP';	-- 5
	INSERT INTO @Estado (Dato, Esperado, Obtenido)
	SELECT 'UBICADO: coordenadas y exacto', '25.785259 -100.300980 0',
		(SELECT CONVERT(VARCHAR(12), Latitud) + ' ' + CONVERT(VARCHAR(12), Longitud) + ' ' + CONVERT(VARCHAR(1), Aproximado) FROM Calibrador.Fn_DomicilioAP(@RegistroTraspasoId));

	UPDATE Calibrador.tbl_DomicilioAP SET FechaConsulta = DATEADD(DAY, -30, GETDATE()) WHERE NominaAP = @NominaAP;
	INSERT INTO @Estado (Dato, Esperado, Obtenido)
	SELECT 'Con 30 días ya no se usa', '0', (SELECT CONVERT(VARCHAR(5), COUNT(*)) FROM Calibrador.Fn_DomicilioAP(@RegistroTraspasoId));

	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, @IdMuestraFolio, 'DIR B', 'COLONIA', 25.1, -100.1, 'APPROXIMATE';		-- 6
	INSERT INTO @Estado (Dato, Esperado, Obtenido)
	SELECT 'COLONIA: se guarda sin coordenadas', 'DIR B COLONIA sin / 0',
		(SELECT Direccion + ' ' + Resultado + CASE WHEN Latitud IS NULL AND Longitud IS NULL THEN ' sin' ELSE ' con' END FROM Calibrador.tbl_DomicilioAP WHERE NominaAP = @NominaAP)
		+ ' / ' + (SELECT CONVERT(VARCHAR(5), COUNT(*)) FROM Calibrador.Fn_DomicilioAP(@RegistroTraspasoId));

	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, @IdMuestraFolio, 'DIR B', 'SIN_RESULTADO';						-- 7
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, @IdMuestraFolio, 'DIR B', 'CALLE', 25.785259, -100.300980, 'GEOMETRIC_CENTER';	-- 8
	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, @IdMuestraFolio, 'DIR B', 'ERROR', NULL, NULL, 'OVER_QUERY_LIMIT';	-- 9
	INSERT INTO @Estado (Dato, Esperado, Obtenido)
	SELECT 'CALLE: aproximado; ERROR con la misma dirección la conserva', '1',
		(SELECT CONVERT(VARCHAR(1), Aproximado) FROM Calibrador.Fn_DomicilioAP(@RegistroTraspasoId));

	-- 2C: la pantalla con domicilio aproximado
	SELECT '2C' AS Bloque;
	EXEC Calibrador.Sps_GeolocalizacionFolio @p_Nomina = @Nomina, @p_IdMuestraFolio = @IdMuestraFolio;

	INSERT INTO @R (Correcto, Mensaje) EXEC Calibrador.Spi_DomicilioAP @Nomina, @IdMuestraFolio, 'DIR C', 'ERROR', NULL, NULL, 'Sin clave', 0;		-- 10
	INSERT INTO @Estado (Dato, Esperado, Obtenido)
	SELECT 'ERROR con otra dirección borra la anterior', '0', CONVERT(VARCHAR(5), COUNT(*)) FROM Calibrador.tbl_DomicilioAP WHERE NominaAP = @NominaAP;

	INSERT INTO @Estado (Dato, Esperado, Obtenido)
	SELECT 'Bitácora (1 = consultó a Google)', 'UBICADO1 COLONIA1 SIN_RESULTADO1 CALLE1 ERROR1 ERROR0', RTRIM((
		SELECT Resultado + CONVERT(VARCHAR(1), ConsultoGoogle) + ' '
		FROM Calibrador.tbl_BitacoraDomicilioAP
		WHERE IdMuestraFolio = @IdMuestraFolio AND IdBitacoraDomicilioAP > @UltimaBitacora
		ORDER BY IdBitacoraDomicilioAP
		FOR XML PATH('')));

	ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;
END CATCH

SELECT '2A' AS Bloque, e.Paso, r.Mensaje, e.Mensaje AS Esperado,
	CASE WHEN r.Mensaje = e.Mensaje THEN 'OK' ELSE 'FALLA' END AS Resultado
FROM (VALUES
	(1,  'El folio no existe o no está asignado a ti.'),
	(2,  'Falta la dirección consultada.'),
	(3,  'El resultado de la consulta no es válido.'),
	(4,  'Las coordenadas del domicilio no son válidas.'),
	(5,  'Consulta registrada.'),
	(6,  'Consulta registrada.'),
	(7,  'Consulta registrada.'),
	(8,  'Consulta registrada.'),
	(9,  'Consulta registrada.'),
	(10, 'Consulta registrada.')
) AS e(Paso, Mensaje)
LEFT JOIN @R r ON r.Paso = e.Paso
ORDER BY e.Paso;

SELECT '2B' AS Bloque, Dato, Obtenido, Esperado,
	CASE WHEN Obtenido = Esperado THEN 'OK' ELSE 'FALLA' END AS Resultado
FROM @Estado
ORDER BY Orden;

----------------------------------------------------------------------------------------------------------------------
-- 3. DECIDIR SI SE LLAMA A GOOGLE (Spp_PrepararDomicilioAP, con RH de verdad)
----------------------------------------------------------------------------------------------------------------------
DECLARE @Respaldo TABLE (NominaAP INT, Direccion VARCHAR(500), Latitud DECIMAL(9,6), Longitud DECIMAL(9,6), Resultado VARCHAR(15), FechaConsulta DATETIME);
DECLARE @Pasos TABLE (Paso INT, Esperado VARCHAR(60), Obtenido VARCHAR(60));
DECLARE @Error VARCHAR(2000);

INSERT INTO @Respaldo
SELECT NominaAP, Direccion, Latitud, Longitud, Resultado, FechaConsulta
FROM Calibrador.tbl_DomicilioAP
WHERE NominaAP = @NominaAP;

SELECT @UltimaBitacora = ISNULL(MAX(IdBitacoraDomicilioAP), 0) FROM Calibrador.tbl_BitacoraDomicilioAP;

SELECT '3A' AS Bloque;

BEGIN TRY
	-- 1: sin nada guardado, pide llamar
	DELETE FROM Calibrador.tbl_DomicilioAP WHERE NominaAP = @NominaAP;
	EXEC Calibrador.Spp_PrepararDomicilioAP @Nomina, @IdMuestraFolio;

	-- 2: misma dirección y vigente, no llama
	INSERT INTO Calibrador.tbl_DomicilioAP (NominaAP, Direccion, Latitud, Longitud, Resultado)
	VALUES (@NominaAP, @Direccion, 25.785259, -100.300980, 'UBICADO');
	EXEC Calibrador.Spp_PrepararDomicilioAP @Nomina, @IdMuestraFolio;

	-- 3: cambió la dirección en RH, pide llamar
	UPDATE Calibrador.tbl_DomicilioAP SET Direccion = 'OTRA DIRECCION' WHERE NominaAP = @NominaAP;
	EXEC Calibrador.Spp_PrepararDomicilioAP @Nomina, @IdMuestraFolio;

	-- 4: misma dirección pero vencida, la borra y pide llamar
	UPDATE Calibrador.tbl_DomicilioAP SET Direccion = @Direccion, FechaConsulta = DATEADD(DAY, -31, GETDATE()) WHERE NominaAP = @NominaAP;
	EXEC Calibrador.Spp_PrepararDomicilioAP @Nomina, @IdMuestraFolio;

	INSERT INTO @Pasos
	SELECT 4, 'Vencida borrada: 0 filas', 'Vencida borrada: ' + CONVERT(VARCHAR(5), COUNT(*)) + ' filas'
	FROM Calibrador.tbl_DomicilioAP
	WHERE NominaAP = @NominaAP;

	-- 5: nómina que no existe en RH
	UPDATE Calibrador.tbl_MuestraFolio SET NominaAP = -1 WHERE IdMuestraFolio = @IdMuestraFolio;
	EXEC Calibrador.Spp_PrepararDomicilioAP @Nomina, @IdMuestraFolio;

	INSERT INTO @Pasos
	SELECT 5, 'GUARDADO0 SIN_DOMICILIO0', RTRIM((
		SELECT Resultado + CONVERT(VARCHAR(1), ConsultoGoogle) + ' '
		FROM Calibrador.tbl_BitacoraDomicilioAP
		WHERE IdMuestraFolio = @IdMuestraFolio AND IdBitacoraDomicilioAP > @UltimaBitacora
		ORDER BY IdBitacoraDomicilioAP
		FOR XML PATH('')));
END TRY
BEGIN CATCH
	SET @Error = ERROR_MESSAGE();
END CATCH

-- Deja todo como estaba
UPDATE Calibrador.tbl_MuestraFolio SET NominaAP = @NominaAP WHERE IdMuestraFolio = @IdMuestraFolio;
DELETE FROM Calibrador.tbl_BitacoraDomicilioAP WHERE IdMuestraFolio = @IdMuestraFolio AND IdBitacoraDomicilioAP > @UltimaBitacora;
DELETE FROM Calibrador.tbl_DomicilioAP WHERE NominaAP = @NominaAP;
INSERT INTO Calibrador.tbl_DomicilioAP (NominaAP, Direccion, Latitud, Longitud, Resultado, FechaConsulta)
SELECT NominaAP, Direccion, Latitud, Longitud, Resultado, FechaConsulta FROM @Respaldo;

SELECT '3B' AS Bloque, Paso, Obtenido, Esperado, CASE WHEN Obtenido = Esperado THEN 'OK' ELSE 'FALLA' END AS Resultado
FROM @Pasos
UNION ALL
SELECT '3B', 0, @Error, 'Sin error', 'FALLA' WHERE @Error IS NOT NULL;
GO
