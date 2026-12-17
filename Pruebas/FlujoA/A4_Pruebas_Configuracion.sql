USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, A.4.2. Configuración de la muestra: vigente, guardar, reutilizar e historial. SOLO DESA. NO SE LIBERA.
	Requiere los scripts 26 y 09 a 12. Todo corre dentro de una transacción que se revierte al final.
	Cambiar @NominaCoord (perfil 1, 29 o 30), @NominaCalibrador (perfil 31) y un periodo de una semana con datos.	*/

SET NOCOUNT ON;

DECLARE @NominaCoord INT = 8469, @NominaCalibrador INT = 22223, @Desde VARCHAR(8) = '20261207', @Hasta VARCHAR(8) = '20261213';
DECLARE @IdA INT, @IdB INT, @IdReutilizada INT;

DECLARE @Id TABLE (Id INT);
DECLARE @Resultado TABLE (Ejecucion BIT, Mensaje VARCHAR(500));

BEGIN TRANSACTION;

-- Partir de cero: las configuraciones de hoy pasan a ayer
UPDATE [Calibrador].[tbl_ConfiguracionMuestra] SET FechaRegistro = DATEADD(DAY, -1, FechaRegistro)
WHERE FechaRegistro >= CONVERT(DATE, GETDATE());

/* 1. Sin configuración de hoy. Esperado: IdConfiguracionMuestra NULL, 'Última ejecución: Configuración predeterminada',
	  'Muestra configurada 80 folios (40 . 40)', PuedeEditar 1 */
EXEC [Calibrador].[Sps_ConfiguracionVigente] @p_Nomina = @NominaCoord;

/* 2. Guardar una configuración. Esperado: 'Configuración guardada.' y un Id. Cambiar 5 y 5 si el periodo tiene menos */
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 5, @p_FoliosRechazados = 5;

/* 3. Vigente. Esperado: la configuración nueva ('Última ejecución: dd/mm/yyyy hh:mm hrs por <tu nombre>', 10 folios (5 . 5)).
	  Historial: una fila 'En curso' con tu nombre y el periodo; el botón Historial cuenta 1 más que antes */
EXEC [Calibrador].[Sps_ConfiguracionVigente] @p_Nomina = @NominaCoord;
EXEC [Calibrador].[Sps_HistorialConfiguraciones] @p_Nomina = @NominaCoord;

/* 4. Una segunda configuración. Esperado: la primera pasa a 'Histórico' y la segunda queda 'En curso' */
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 0, @p_FoliosAceptados = 3, @p_FoliosRechazados = 2;
EXEC [Calibrador].[Sps_HistorialConfiguraciones] @p_Nomina = @NominaCoord;

/* 5. Reutilizar la Histórica (la de 10 folios). Esperado: 'Se reutilizó la configuración.', es la nueva 'En curso' con 10 folios (5 . 5),
	  y TotalConfiguraciones de Sps_ConfiguracionVigente NO sube */
SELECT TOP 1 @IdA = IdConfiguracionMuestra FROM [Calibrador].[tbl_ConfiguracionMuestra]
WHERE FoliosAceptados = 5 AND FoliosRechazados = 5 AND IdConfiguracionOrigen IS NULL ORDER BY IdConfiguracionMuestra DESC;

EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta,
	@p_IdConfiguracionReutilizar = @IdA;
EXEC [Calibrador].[Sps_ConfiguracionVigente] @p_Nomina = @NominaCoord;
EXEC [Calibrador].[Sps_HistorialConfiguraciones] @p_Nomina = @NominaCoord;

-- Ninguna configuración anterior se modificó (esperado: las 3 filas guardadas siguen con su cantidad original)
SELECT IdConfiguracionMuestra, IdConfiguracionOrigen, IncluyeAPK, IncluyeUEAP, FoliosAceptados, FoliosRechazados, PeriodoDesde, PeriodoHasta
FROM [Calibrador].[tbl_ConfiguracionMuestra] WHERE FechaRegistro >= CONVERT(DATE, GETDATE()) ORDER BY IdConfiguracionMuestra;

/* 6. Paginado del historial. Esperado: TotalRegistros igual en las dos y filas distintas */
EXEC [Calibrador].[Sps_HistorialConfiguraciones] @p_Nomina = @NominaCoord, @p_Pagina = 1, @p_TamanioPagina = 2;
EXEC [Calibrador].[Sps_HistorialConfiguraciones] @p_Nomina = @NominaCoord, @p_Pagina = 2, @p_TamanioPagina = 2;

/* 7. Entradas inválidas. Esperado, en orden (EjecucionCorrecta 0 y este Mensaje): */
-- 'Tu perfil no permite configurar la muestra.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCalibrador, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 1, @p_FoliosRechazados = 1;
-- 'Selecciona el periodo antes de configurar la muestra.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 1, @p_FoliosRechazados = 1;
-- 'Selecciona al menos un origen.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta,
	@p_IncluyeAPK = 0, @p_IncluyeUEAP = 0, @p_FoliosAceptados = 1, @p_FoliosRechazados = 1;
-- 'Captura al menos un folio aceptado o rechazado.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 0, @p_FoliosRechazados = 0;
-- 'Hay N folios aceptados disponibles; no puedes pedir 99999.' (N = FoliosAceptados de Sps_IndicadoresMuestra para el mismo periodo)
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 99999, @p_FoliosRechazados = 1;
-- 'Hay N folios rechazados disponibles; no puedes pedir 99999.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 1, @p_FoliosRechazados = 99999;
-- 'La configuración que quieres reutilizar no existe.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta,
	@p_IdConfiguracionReutilizar = 999999;
-- 'No se pueden consultar fechas futuras.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @NominaCoord, @p_FechaDesde = @Desde, @p_FechaHasta = '29991231',
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 1, @p_FoliosRechazados = 1;

/* 8. La personalizada dura un día. Esperado: con todo registrado ayer vuelve la predeterminada y el historial no tiene 'En curso' */
UPDATE [Calibrador].[tbl_ConfiguracionMuestra] SET FechaRegistro = DATEADD(DAY, -1, FechaRegistro)
WHERE FechaRegistro >= CONVERT(DATE, GETDATE());
EXEC [Calibrador].[Sps_ConfiguracionVigente] @p_Nomina = @NominaCoord;
EXEC [Calibrador].[Sps_HistorialConfiguraciones] @p_Nomina = @NominaCoord;

ROLLBACK TRANSACTION;
GO
