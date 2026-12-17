USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, A.4.5. Calibradores disponibles y repartir folios. SOLO DESA. NO SE LIBERA.
	Requiere los scripts 26, 27, 09 a 15. Todo corre en una transacción que se revierte: no deja muestras ni asignaciones.
	Captura:
	  @Nomina      : coordinador (perfil 1, 29 o 30)
	  @NominaCalib : calibrador (perfil 31)
	  @Nom1..@Nom3 : tres nóminas activas con perfil 31 Calibrador (se asigna solo a calibradores, P-42)
	  periodo      : un día o rango de desa con folios (Pruebas/QA/QA_Buscar_Periodo.sql). Sin aceptados en desa, la muestra sale solo de rechazados.	*/

SET NOCOUNT ON;

DECLARE @Nomina INT = 0, @NominaCalib INT = 0, @Nom1 INT = 0, @Nom2 INT = 0, @Nom3 INT = 0;
DECLARE @Desde VARCHAR(8) = '20260902', @Hasta VARCHAR(8) = '20260907';
DECLARE @Lista VARCHAR(100) = CONVERT(VARCHAR(10), @Nom1) + ',' + CONVERT(VARCHAR(10), @Nom2) + ',' + CONVERT(VARCHAR(10), @Nom3);

BEGIN TRANSACTION;

/* 0. Una muestra de la que trabajar */
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Desde, @p_FechaHasta = @Hasta;
DECLARE @M INT = (SELECT MAX(IdMuestra) FROM [Calibrador].[tbl_Muestra]);
SELECT 'Muestra de prueba' AS Revision, @M AS IdMuestra, (SELECT COUNT(*) FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M) AS Folios;

/* 1. Calibradores disponibles. Esperado: FoliosPorAsignar = Folios de arriba; la lista trae solo a los activos con perfil 31 */
EXEC [Calibrador].[Sps_CalibradoresDisponibles] @p_Nomina = @Nomina, @p_IdMuestra = @M;

/* 2. Repartir entre 3. Esperado: 'Se repartieron N folios entre 3 calibradores.' */
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = @M, @p_Nominas = @Lista;

-- Folios por nómina: la diferencia entre la que más y la que menos tiene es 0 o 1; nada sin asignar; todos siguen Pendiente
SELECT 'Reparto' AS Revision, NominaAsignado, COUNT(*) AS Folios
FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M GROUP BY NominaAsignado ORDER BY NominaAsignado;
SELECT 'Bitácora' AS Revision,
		(SELECT COUNT(*) FROM [Calibrador].[tbl_BitacoraEstatusFolio] b INNER JOIN [Calibrador].[tbl_MuestraFolio] f ON f.IdMuestraFolio = b.IdMuestraFolio
			WHERE f.IdMuestra = @M AND b.Accion = 'ASIGNAR') AS RenglonesAsignar,						-- esperado = Folios
		(SELECT COUNT(*) FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M AND IdEstatusAuditoria <> 1) AS NoPendientes;	-- esperado 0

/* 3. Repartir otra vez, ahora a una sola nómina. Esperado: vuelve a repartir todos los Pendiente y el mensaje dice "entre 1 calibrador." */
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = @M, @p_Nominas = @Nom1;
SELECT 'Una sola nómina' AS Revision, NominaAsignado, COUNT(*) AS Folios FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M GROUP BY NominaAsignado;

/* 4. Un folio En revisión no se toca. Esperado: el mensaje cuenta un folio menos y ese folio conserva su nómina */
DECLARE @F INT = (SELECT TOP 1 IdMuestraFolio FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestra = @M ORDER BY IdMuestraFolio);
UPDATE [Calibrador].[tbl_MuestraFolio] SET IdEstatusAuditoria = 2, NominaAsignado = @Nom1 WHERE IdMuestraFolio = @F;
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = @M, @p_Nominas = @Nom2;
SELECT 'Folio En revisión' AS Revision, IdEstatusAuditoria, NominaAsignado FROM [Calibrador].[tbl_MuestraFolio] WHERE IdMuestraFolio = @F;	-- esperado 2 y @Nom1

/* 5. Validaciones (EjecucionCorrecta 0, en este orden) */
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @NominaCalib, @p_IdMuestra = @M, @p_Nominas = @Lista;	-- Tu perfil no permite asignar folios.
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = 0, @p_Nominas = @Lista;			-- La muestra no existe.
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = @M, @p_Nominas = '';			-- Selecciona al menos un calibrador.
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = @M, @p_Nominas = 'abc';			-- La nómina abc no es de un calibrador.
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = @M, @p_Nominas = '1';			-- La nómina 1 no es de un calibrador. (una nómina que no exista)
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = @M, @p_Nominas = @Nomina;		-- La nómina del coordinador no es de un calibrador.
UPDATE [Calibrador].[tbl_MuestraFolio] SET IdEstatusAuditoria = 3 WHERE IdMuestra = @M;
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = @M, @p_Nominas = @Lista;		-- La muestra no tiene folios pendientes por asignar.

EXEC [Calibrador].[Sps_CalibradoresDisponibles] @p_Nomina = @NominaCalib, @p_IdMuestra = @M;				-- Tu perfil no permite asignar folios.
EXEC [Calibrador].[Sps_CalibradoresDisponibles] @p_Nomina = @Nomina, @p_IdMuestra = 0;					-- La muestra no existe.

ROLLBACK TRANSACTION;

SELECT 'Nada quedó guardado' AS Revision, (SELECT COUNT(*) FROM [Calibrador].[tbl_BitacoraEstatusFolio] WHERE Accion = 'ASIGNAR' AND Nomina = @Nomina AND Fecha >= DATEADD(MINUTE, -5, GETDATE())) AS AsignacionesRecientes;	-- esperado 0
GO

/* 6. Dos repartos a la vez (manual, dos ventanas de SSMS con la nómina de un coordinador y una muestra con pendientes):
	  Ventana 1:  BEGIN TRANSACTION;  EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = <n>, @p_IdMuestra = <m>, @p_Nominas = '<a>,<b>';   (NO cerrar)
	  Ventana 2:  EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = <n>, @p_IdMuestra = <m>, @p_Nominas = '<a>,<b>';
	  Esperado en la ventana 2: 'Otro usuario está repartiendo los folios de esta muestra. Intenta de nuevo en unos segundos.'
	  Ventana 1:  ROLLBACK TRANSACTION;  (deshace el reparto)
	  Esta prueba necesita una muestra guardada en desa: genérala en una prueba y bórrala después o usa una de QA.	*/
