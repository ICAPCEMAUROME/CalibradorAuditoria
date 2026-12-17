USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, A.4.5. Muestreo diario (vistas 1 y 2). SOLO DESA. NO SE LIBERA.
	Requiere los scripts 26, 27, 09 a 16. Todo corre en una transacción que se revierte.
	Captura las mismas nóminas y el mismo periodo que A4_Pruebas_Asignacion.sql.
	  @NominaCalib debe estar en la lista de asignadas (@Nom1, @Nom2 o @Nom3) para que vea folios.	*/

SET NOCOUNT ON;

DECLARE @Nomina INT = 0, @NominaCalib INT = 0, @Nom1 INT = 0, @Nom2 INT = 0, @Nom3 INT = 0;
DECLARE @Desde VARCHAR(8) = '20260902', @Hasta VARCHAR(8) = '20260907';
DECLARE @Lista VARCHAR(100) = CONVERT(VARCHAR(10), @Nom1) + ',' + CONVERT(VARCHAR(10), @Nom2) + ',' + CONVERT(VARCHAR(10), @Nom3);

BEGIN TRANSACTION;

EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta;
DECLARE @M INT = (SELECT MAX(IdMuestra) FROM [Calibrador].[tbl_Muestra]);
SELECT 'Muestra de prueba' AS Revision, @M AS IdMuestra, (SELECT COUNT(*) FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M) AS Folios;

/* 1. Vista 1 sin asignar (coordinador, sin IdMuestra = la última). Esperado: RS2 TotalRegistros = Folios, IdMuestra = @M,
	  PuedeAutoAsignar 1, PuedeVerReporte 1; todos 'Sin asignar' y Pendiente. Con la tabla vacía de muestras, IdMuestra NULL. */
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1;

/* 2. Vista 2 sin asignar. Esperado: 0 registros (la bandeja solo muestra los asignados) */
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2;

/* 3. Asignar y volver a consultar */
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = @M, @p_Nominas = @Lista;
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_TamanioPagina = 25;		-- todos, con nombre de quien tiene cada folio; PuedeAuditar 1, PuedeReabrir 0 (ninguno Finalizado)

/* 4. Calibrador: solo lo suyo, en las dos vistas. Esperado: los renglones de @NominaCalib y PuedeAutoAsignar 0 */
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @NominaCalib, @p_Vista = 1, @p_IdMuestra = @M;
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @NominaCalib, @p_Vista = 2;

/* 5. Filtros. Esperado: un solo folio; solo ese estatus; solo ese AP; solo ese rango de fechas */
DECLARE @Folio VARCHAR(11), @AP INT, @Dia VARCHAR(8);
SELECT TOP 1 @Folio = FolioSolicitud, @AP = NominaAP, @Dia = CONVERT(VARCHAR(8), FechaFirmaSolicitud, 112) FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M ORDER BY IdMuestraFolio;
UPDATE [Calibrador].[tbl_MuestraFolio] SET IdEstatusAuditoria = 3 WHERE IdMuestraFolio = (SELECT MIN(IdMuestraFolio) FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M);
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1, @p_IdMuestra = @M, @p_Folio = @Folio;
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1, @p_IdMuestra = @M, @p_IdEstatusAuditoria = 3;	-- Finalizado: PuedeReabrir 1 solo con perfil 1 o 29
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1, @p_IdMuestra = @M, @p_NominaAP = @AP;
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_FechaDesde = @Dia, @p_FechaHasta = @Dia;

/* 6. Orden y paginado. Esperado: Folio ascendente; páginas de 5 sin repetir folios; TotalRegistros igual en las dos */
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1, @p_IdMuestra = @M, @p_OrdenarPor = 'Folio', @p_Descendente = 0, @p_Pagina = 1, @p_TamanioPagina = 5;
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1, @p_IdMuestra = @M, @p_OrdenarPor = 'Folio', @p_Descendente = 0, @p_Pagina = 2, @p_TamanioPagina = 5;
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1, @p_IdMuestra = @M, @p_OrdenarPor = 'Asignacion';
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1, @p_IdMuestra = @M, @p_OrdenarPor = 'algo raro';	-- se toma FechaSolicitud

/* 7. Validaciones (EjecucionCorrecta 0 y RS2 y RS3 vacíos) */
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = 0, @p_Vista = 1;										-- Tu perfil no tiene acceso a Auditoría.
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_FechaDesde = '20260901';		-- Selecciona la fecha desde y la fecha hasta.
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_FechaDesde = '20260907', @p_FechaHasta = '20260901';	-- La fecha desde no puede ser mayor...
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_FechaDesde = '20260901', @p_FechaHasta = '29991231';	-- No se pueden consultar fechas futuras.

ROLLBACK TRANSACTION;
GO
