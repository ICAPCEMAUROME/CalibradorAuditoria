USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

SET ARITHABORT ON
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Probar en desa las reglas que protegen las tablas del script 03. Cada caso intenta un
							  INSERT válido o inválido y anota si la base lo aceptó o lo rechazó.
	NO SE LIBERA			: todo corre dentro de una transacción que se deshace al final; no deja datos.
							  Usa folios ficticios (RegistroTraspasoId negativo) y la nómina 999999.
	Resultado				: tabla de casos con Esperado / Obtenido / Resultado (OK o FALLA) y un resumen.
							  En los rechazos, Detalle trae el mensaje de SQL Server con la regla que se activó.

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación
	0002	Mauro Mendez			2026-12-14		Documentos con llave propia (B.1); caso 12b: dos documentos de la misma pantalla IA
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT OFF;		-- un rechazo no debe deshacer los casos siguientes

IF OBJECT_ID('Calibrador.tbl_BitacoraEstatusFolio', 'U') IS NULL
BEGIN
	THROW 50000, 'Faltan las tablas de Auditoría. Ejecute primero 03_Calibrador_Tablas_Auditoria.sql.', 1;
END

DECLARE @Resultados TABLE (
	Orden		INT IDENTITY(1,1),
	Caso		VARCHAR(100),
	Esperado	VARCHAR(10),
	Obtenido	VARCHAR(10),
	Detalle		NVARCHAR(2048)
);

DECLARE @Caso VARCHAR(100), @Esperado VARCHAR(10);
DECLARE @Hoy DATE = CONVERT(DATE, GETDATE());
DECLARE @Nomina INT = 999999;
DECLARE @IdConfiguracion INT, @IdMuestra INT, @IdMuestraFolio INT, @IdEvaluacion INT, @IdEvaluacion2 INT;

BEGIN TRANSACTION;

/* ================================ Configuración ================================ */

SELECT @Caso = '01 Configuración válida (APK, 40 y 40, hoy)', @Esperado = 'ACEPTA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_ConfiguracionMuestra (IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados, PeriodoDesde, PeriodoHasta, NominaRegistro)
	VALUES (1, 0, 40, 40, @Hoy, @Hoy, @Nomina);
	SET @IdConfiguracion = SCOPE_IDENTITY();
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '02 Configuración sin APK ni UEAP', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_ConfiguracionMuestra (IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados, PeriodoDesde, PeriodoHasta, NominaRegistro)
	VALUES (0, 0, 40, 40, @Hoy, @Hoy, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '03 Configuración con 0 aceptados y 0 rechazados', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_ConfiguracionMuestra (IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados, PeriodoDesde, PeriodoHasta, NominaRegistro)
	VALUES (1, 1, 0, 0, @Hoy, @Hoy, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '04 Configuración con fin antes del inicio', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_ConfiguracionMuestra (IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados, PeriodoDesde, PeriodoHasta, NominaRegistro)
	VALUES (1, 1, 40, 40, @Hoy, DATEADD(DAY, -1, @Hoy), @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '05 Configuración reutilizada de una que no existe', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_ConfiguracionMuestra (IdConfiguracionOrigen, IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados, PeriodoDesde, PeriodoHasta, NominaRegistro)
	VALUES (-1, 1, 0, 40, 40, @Hoy, @Hoy, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

/* ================================ Muestra ================================ */

SELECT @Caso = '06 Muestra válida con la configuración del caso 01', @Esperado = 'ACEPTA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_Muestra (IdConfiguracionMuestra, PeriodoDesde, PeriodoHasta, IncluyeAPK, IncluyeUEAP, AceptadosSolicitados, RechazadosSolicitados, NominaGenera)
	VALUES (@IdConfiguracion, @Hoy, @Hoy, 1, 0, 40, 40, @Nomina);
	SET @IdMuestra = SCOPE_IDENTITY();
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '07 Muestra sin APK ni UEAP', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_Muestra (IdConfiguracionMuestra, PeriodoDesde, PeriodoHasta, IncluyeAPK, IncluyeUEAP, AceptadosSolicitados, RechazadosSolicitados, NominaGenera)
	VALUES (NULL, @Hoy, @Hoy, 0, 0, 40, 40, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

/* ================================ Folios de la muestra ================================ */

SELECT @Caso = '08 Folio válido (estatus Pendiente por omisión)', @Esperado = 'ACEPTA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_MuestraFolio (IdMuestra, RegistroTraspasoId, FolioSolicitud, FechaFirmaSolicitud, NominaAP, IdOrigenTramite, ResultadoIA, IdPantallaRechazo)
	VALUES (@IdMuestra, -1, 'PRUEBA00001', GETDATE(), @Nomina, 1, 2, 7);
	SET @IdMuestraFolio = SCOPE_IDENTITY();
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '09 El mismo folio otra vez (un folio entra a una sola muestra)', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_MuestraFolio (IdMuestra, RegistroTraspasoId, FolioSolicitud, FechaFirmaSolicitud, NominaAP, IdOrigenTramite, ResultadoIA)
	VALUES (@IdMuestra, -1, 'PRUEBA00001', GETDATE(), @Nomina, 1, 1);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '10 Folio con origen 3 (solo 1 APK o 2 UEAP)', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_MuestraFolio (IdMuestra, RegistroTraspasoId, FolioSolicitud, FechaFirmaSolicitud, NominaAP, IdOrigenTramite, ResultadoIA)
	VALUES (@IdMuestra, -2, 'PRUEBA00002', GETDATE(), @Nomina, 3, 1);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '11 Folio con resultado IA 0 (solo 1 Aceptado o 2 Rechazado)', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_MuestraFolio (IdMuestra, RegistroTraspasoId, FolioSolicitud, FechaFirmaSolicitud, NominaAP, IdOrigenTramite, ResultadoIA)
	VALUES (@IdMuestra, -3, 'PRUEBA00003', GETDATE(), @Nomina, 1, 0);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

/* ================================ Evaluación por documento (DEC-A04) ================================ */

SELECT @Caso = '12 Evaluación Correcta sin hallazgo ni marca (Constancia CURP)', @Esperado = 'ACEPTA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, NominaEvalua)
	VALUES (@IdMuestraFolio, 1, 1, @Nomina);
	SET @IdEvaluacion = SCOPE_IDENTITY();
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '12b Otro documento de la misma pantalla IA (CURP Datos)', @Esperado = 'ACEPTA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, NominaEvalua)
	VALUES (@IdMuestraFolio, 2, 1, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '13 Evaluación Correcta con hallazgo', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, IdTipoHallazgo, NominaEvalua)
	VALUES (@IdMuestraFolio, 4, 1, 1, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '14 Evaluación Incorrecta sin hallazgo ni marca', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, NominaEvalua)
	VALUES (@IdMuestraFolio, 4, 0, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '15 Segunda evaluación vigente del mismo documento', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, NominaEvalua)
	VALUES (@IdMuestraFolio, 1, 1, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '16 Reevaluación: la anterior deja de ser vigente y entra Incorrecta con hallazgo', @Esperado = 'ACEPTA';
BEGIN TRY
	UPDATE Calibrador.tbl_EvaluacionDocumento SET Vigente = 0 WHERE IdEvaluacionDocumento = @IdEvaluacion;
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, IdTipoHallazgo, ComentarioHallazgo, MarcaRiesgo, NominaEvalua)
	VALUES (@IdMuestraFolio, 1, 0, 1, 'Prueba', 1, @Nomina);
	SET @IdEvaluacion2 = SCOPE_IDENTITY();
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '17 Evaluación de un documento que no está en el catálogo', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente, ResultadoRevision, NominaEvalua)
	VALUES (@IdMuestraFolio, 99, 1, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

/* ================================ Marcajes ================================ */

SELECT @Caso = '18 Marca de un documento evaluado (la evaluación del caso 16)', @Esperado = 'ACEPTA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_MarcajeFolio (IdMuestraFolio, IdEvaluacionDocumento, IdObservacionMarcaje, NominaRegistra)
	VALUES (@IdMuestraFolio, @IdEvaluacion2, 1, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '19 Marca sin documento ni geolocalización', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_MarcajeFolio (IdMuestraFolio, IdObservacionMarcaje, NominaRegistra)
	VALUES (@IdMuestraFolio, 2, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '20 Marca de documento y de geolocalización a la vez', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_MarcajeFolio (IdMuestraFolio, IdEvaluacionDocumento, IdDocumentoEvidencia, IdObservacionMarcaje, NominaRegistra)
	VALUES (@IdMuestraFolio, @IdEvaluacion2, 9, 2, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '21 Marca de geolocalización (evidencia: Fotografía)', @Esperado = 'ACEPTA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_MarcajeFolio (IdMuestraFolio, IdDocumentoEvidencia, IdObservacionMarcaje, NominaRegistra)
	VALUES (@IdMuestraFolio, 9, 4, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '22 Segunda marca de geolocalización vigente del mismo folio', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_MarcajeFolio (IdMuestraFolio, IdDocumentoEvidencia, IdObservacionMarcaje, NominaRegistra)
	VALUES (@IdMuestraFolio, 10, 5, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

/* ================================ Bitácora ================================ */

SELECT @Caso = '23 Bitácora GENERAR (sin estatus anterior, nuevo Pendiente)', @Esperado = 'ACEPTA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_BitacoraEstatusFolio (IdMuestraFolio, Accion, IdEstatusAnterior, IdEstatusNuevo, Nomina)
	VALUES (@IdMuestraFolio, 'GENERAR', NULL, 1, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

SELECT @Caso = '24 Bitácora con una acción que no existe (BORRAR)', @Esperado = 'RECHAZA';
BEGIN TRY
	INSERT INTO Calibrador.tbl_BitacoraEstatusFolio (IdMuestraFolio, Accion, IdEstatusAnterior, IdEstatusNuevo, Nomina)
	VALUES (@IdMuestraFolio, 'BORRAR', 1, 2, @Nomina);
	INSERT INTO @Resultados (Caso, Esperado, Obtenido) VALUES (@Caso, @Esperado, 'ACEPTA');
END TRY
BEGIN CATCH
	INSERT INTO @Resultados (Caso, Esperado, Obtenido, Detalle) VALUES (@Caso, @Esperado, 'RECHAZA', ERROR_MESSAGE());
END CATCH

/* ================================ Fin: se deshace todo ================================ */

IF @@TRANCOUNT > 0
	ROLLBACK TRANSACTION;

SELECT	Orden, Caso, Esperado, Obtenido,
		CASE WHEN Esperado = Obtenido THEN 'OK' ELSE 'FALLA' END AS Resultado,
		Detalle
FROM @Resultados
ORDER BY Orden;

SELECT	CASE WHEN EXISTS (SELECT 1 FROM @Resultados WHERE Esperado <> Obtenido)
			THEN 'HAY CASOS QUE FALLAN' ELSE 'TODOS LOS CASOS OK' END AS Resumen,
		(SELECT COUNT(*) FROM @Resultados) AS Casos,
		(SELECT COUNT(*) FROM Calibrador.tbl_MuestraFolio WHERE RegistroTraspasoId < 0) AS FoliosDePruebaQueQuedaron;
GO
