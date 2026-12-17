USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador › Auditoría — tarea B.1
	Objetivo	: Probar en desa los scripts 17 a 20 (esqueleto con datos de ejemplo). NO se libera.
	Seguro		: solo lectura. Spi_EvaluacionDocumento valida y no escribe.
	Antes		: rollback 03, rollback 01, script 01, script 03 y Pruebas/Fase1/03_Pruebas_Tablas_Auditoria.sql.
	Cómo		: 1. Pon tu nómina en @Nomina (tu usuario con perfil 29; 1 o 30 también sirven).
				  2. Corre un bloque a la vez (selecciónalo junto con la DECLARE y F5) y compara con "Espera".
				  3. Bloque 7: cambia tu usuario al perfil 31 (Calibrador) y corre ese bloque; luego regrésalo.
	Folios		: 1-50 Pendiente, 51-65 En revisión, 66-80 Finalizado. Múltiplos de 4 = UEAP, asignados a ti.
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;

DECLARE @Nomina INT = 8469;		-- <- tu nómina

------------------------------------------------------------------------------------------------------------------
-- 1. Archivos del folio real del script 18: qué encuentra cada documento con su clave y su consecutivo
--    Espera: INE Anverso e INE Anv - Datos = 08 con 1; INE Reverso = 08 con 2; un solo renglón por documento.
--    Archivo 'NO TIENE' = ese folio no trae el documento: en la B.2 saldrá como archivo no encontrado
------------------------------------------------------------------------------------------------------------------
DECLARE @RegistroTraspasoId INT = 10000479;		-- el mismo de @RegistroTraspasoEjemplo en el script 18

SELECT
	c.IdDocumentoExpediente,
	c.NombreCorto,
	c.ClaveDocumento												AS ClaveCatalogo,
	c.Consecutivo													AS ConsecutivoCatalogo,
	CASE WHEN a.Clave IS NULL THEN 'NO TIENE' ELSE 'OK' END			AS Archivo,
	a.Clave,
	a.Consecutivo
FROM [Calibrador].[tbl_CatDocumentoExpediente] c
LEFT JOIN (
	SELECT RTRIM(dt.ClaveDocumento) AS Clave, ed.Consecutivo
	FROM dbo.tbl_Solicitud_ExpedienteElectronico s WITH (NOLOCK)
	INNER JOIN ICAP_Documental.dbo.tbl_Documental_ExpedienteDetalle ed WITH (NOLOCK) ON ed.ExpedienteId = s.ExpedienteId
	INNER JOIN ICAP_Documental.dbo.tbl_Catalogo_DocumentoTipo dt WITH (NOLOCK) ON dt.DocumentoTipoId = ed.DocumentoTipoId
	WHERE s.RegistroTraspasoId = @RegistroTraspasoId
) a
	ON ',' + c.ClaveDocumento + ',' LIKE '%,' + a.Clave + ',%'
	AND (c.Consecutivo IS NULL OR c.Consecutivo = a.Consecutivo)
ORDER BY c.Orden, a.Clave, a.Consecutivo;

------------------------------------------------------------------------------------------------------------------
-- 2. Sps_ExpedienteAuditoria: los tres estatus
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33;
	-- Espera: Pendiente, 0 de 14, PuedeEvaluar 1, Marcado NULL; 14 documentos Pendiente y Aceptado; RS5 vacío; 20 y 6 en catálogos
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54;
	-- Espera: En revisión, 12 de 13 (la IA no analizó Enrolamiento: no se lista; falta Ex. Video). 'Marcado: Suplantación - Documentos alterados' (Suplantación una vez).
	--         CURP Datos, Fotografía, Video y DRN = Registrado; los demás Evaluado. RS5 con esos 4.
	--         ResultadoIA Rechazado en CURP Datos e INE Anverso, con su diagnóstico
	--         RS4: Fotografía = INE Anverso y Fotografía; Video = INE Anverso, Fotografía y Video; Solicitud = INE Anverso, INE Reverso y Solicitud
	--         RS4 IdDocumentoArchivo: CURP y CURP Datos = 1; INE Anverso e INE Anverso Datos = 4; domicilio y sus datos = 7
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 52;
	-- Espera: UEAP, 12 de 13 (sin Enrolamiento; falta Ex. Video)
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 53;
	-- Espera: APK, 13 de 14 (la IA sí analizó Enrolamiento y es el que falta)
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 67;
	-- Espera: Finalizado, 14 de 14, PuedeEvaluar 0, todos Evaluado, RS5 vacío

------------------------------------------------------------------------------------------------------------------
-- 3. Sps_ExpedienteAuditoria: errores. Los demás result sets salen vacíos
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = -1, @p_IdMuestraFolio = 33;			-- Espera: Tu perfil no permite auditar folios.
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 999;	-- Espera: El folio no existe o no está asignado a ti.

------------------------------------------------------------------------------------------------------------------
-- 4. Sps_ArchivoExpediente
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ArchivoExpediente] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54, @p_IdDocumentoExpediente = 4;	-- Espera: 10000479, 08 y 1 (anverso)
EXEC [Calibrador].[Sps_ArchivoExpediente] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54, @p_IdDocumentoExpediente = 5;	-- Espera: 10000479, 08 y 2 (reverso)
EXEC [Calibrador].[Sps_ArchivoExpediente] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54, @p_IdDocumentoExpediente = 10;	-- Espera: 10000479, INTVD y NULL
EXEC [Calibrador].[Sps_ArchivoExpediente] @p_Nomina = @Nomina, @p_IdMuestraFolio = 52, @p_IdDocumentoExpediente = 14;
	-- Espera: El documento no pertenece al expediente del folio. (la IA no analizó Enrolamiento)

------------------------------------------------------------------------------------------------------------------
-- 5. Sps_DatosCapturadosDocumento
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_DatosCapturadosDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54, @p_IdDocumentoExpediente = 2;	-- Espera: 6 campos, con CURP
EXEC [Calibrador].[Sps_DatosCapturadosDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54, @p_IdDocumentoExpediente = 6;	-- Espera: 5 campos, sin CURP
EXEC [Calibrador].[Sps_DatosCapturadosDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54, @p_IdDocumentoExpediente = 8;	-- Espera: 7 campos; No. Ext y No. Int con MediaColumna 1
EXEC [Calibrador].[Sps_DatosCapturadosDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54, @p_IdDocumentoExpediente = 1;	-- Espera: OK y RS2 vacío

------------------------------------------------------------------------------------------------------------------
-- 6. Spi_EvaluacionDocumento
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 1;
	-- Espera: Evaluación guardada. [EJEMPLO] · siguiente 2
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 14, @p_ResultadoRevision = 1;
	-- Espera: guardada · siguiente 1 (ya no hay pendientes adelante)
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 54, @p_IdDocumentoExpediente = 13, @p_ResultadoRevision = 1;
	-- Espera: guardada · siguiente NULL (era el último pendiente)
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 2, @p_ResultadoRevision = 0, @p_IdTipoHallazgo = 13;
	-- Espera: guardada (solo hallazgo)
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 9, @p_ResultadoRevision = 0, @p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = 3;
	-- Espera: guardada (solo marca)

EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 1;
	-- Espera: Selecciona el resultado de revisión.
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 0, @p_ComentarioHallazgo = 'Solo comentario';
	-- Espera: Selecciona un tipo de hallazgo o marca al asesor como riesgo.
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 0, @p_IdTipoHallazgo = 99;
	-- Espera: El tipo de hallazgo no es válido.
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 0, @p_MarcaRiesgo = 1;
	-- Espera: Selecciona la observación del marcaje.
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 0, @p_MarcaRiesgo = 1, @p_IdObservacionMarcaje = 9;
	-- Espera: La observación del marcaje no es válida.
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 67, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 1;
	-- Espera: El folio ya está finalizado. Solo se puede consultar.
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 99, @p_ResultadoRevision = 1;
	-- Espera: El documento no pertenece al expediente del folio.

------------------------------------------------------------------------------------------------------------------
-- 7. Con tu usuario en perfil 31 (Calibrador): solo tus folios (múltiplos de 4, del 32 al 80)
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 32;	-- Espera: OK, Pendiente, 0 de 13
EXEC [Calibrador].[Sps_ExpedienteAuditoria] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33;	-- Espera: El folio no existe o no está asignado a ti.
EXEC [Calibrador].[Spi_EvaluacionDocumento] @p_Nomina = @Nomina, @p_IdMuestraFolio = 33, @p_IdDocumentoExpediente = 1, @p_ResultadoRevision = 1;
	-- Espera: El folio no existe o no está asignado a ti.
GO
