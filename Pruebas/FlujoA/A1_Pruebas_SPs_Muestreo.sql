USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador › Auditoría — tarea A.1
	Objetivo	: Probar en desa los scripts 07 a 16 (esqueleto con datos de ejemplo). NO se libera.
	Seguro		: solo lectura. Los SPs de escritura del esqueleto validan y no escriben.
	Cómo		: 1. Pon tu nómina en @Nomina (tu usuario con perfil 29; 1 o 30 también sirven).
				  2. Corre un bloque a la vez (selecciónalo junto con las DECLARE y F5) y compara con "Espera".
				  3. Bloque 9: cambia tu usuario al perfil 31 (Calibrador) y corre ese bloque; luego regrésalo.
	Fechas		: los días ya muestreados de ejemplo son hace 5, 4 y 3 días.
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;

DECLARE @Nomina INT = 8469;		-- <- tu nómina

DECLARE
	@Hoy		VARCHAR(8)	= CONVERT(VARCHAR(8), GETDATE(), 112),
	@Manana		VARCHAR(8)	= CONVERT(VARCHAR(8), DATEADD(DAY, 1, GETDATE()), 112),
	@Hace2		VARCHAR(8)	= CONVERT(VARCHAR(8), DATEADD(DAY, -2, GETDATE()), 112),
	@Hace4		VARCHAR(8)	= CONVERT(VARCHAR(8), DATEADD(DAY, -4, GETDATE()), 112),
	@Hace8		VARCHAR(8)	= CONVERT(VARCHAR(8), DATEADD(DAY, -8, GETDATE()), 112),
	@Hace10		VARCHAR(8)	= CONVERT(VARCHAR(8), DATEADD(DAY, -10, GETDATE()), 112),
	@MiLista	VARCHAR(50);
SET @MiLista = '999991,' + CONVERT(VARCHAR(10), @Nomina);

------------------------------------------------------------------------------------------------------------------
-- 1. Fn_PermisosAuditoria: un usuario activo de cada perfil
--    Espera (VerConsultaGeneral, VerAuditoria, PuedeGenerarMuestreo, VerTodosLosFolios, PuedeAuditar, PuedeReabrir, VerReporteAuditorias):
--    1 y 29 = 1 1 1 1 1 1 1 · 30 = 1 1 1 1 1 0 1 · 31 = 0 1 0 0 1 0 0 · 2 y 3 = 1 0 0 0 0 0 0
------------------------------------------------------------------------------------------------------------------
SELECT u.PerfilUsuarioId AS PerfilDelUsuario, p.*
FROM (
	SELECT PerfilUsuarioId, MAX(Nomina) AS Nomina
	FROM dbo.tbl_Usuarios WITH (NOLOCK)
	WHERE Activo = 1 AND PerfilUsuarioId IN ('1', '2', '3', '29', '30', '31')
	GROUP BY PerfilUsuarioId
) u
CROSS APPLY [Calibrador].[Fn_PermisosAuditoria](u.Nomina) p
ORDER BY p.PerfilUsuarioId;

------------------------------------------------------------------------------------------------------------------
-- 2. Sps_PermisosAuditoria
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_PermisosAuditoria] @p_Nomina = @Nomina;		-- Espera: la fila de tu perfil
EXEC [Calibrador].[Sps_PermisosAuditoria] @p_Nomina = -1;			-- Espera: OK; PerfilUsuarioId NULL y todo en 0

------------------------------------------------------------------------------------------------------------------
-- 3. Sps_IndicadoresMuestra
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina;
	-- Espera: cifras NULL, PeriodoDisponible 1, PuedeGenerar 0, FechaMaxima = hoy; RS3 = 3 días (hace 5, 4 y 3)
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8;
	-- Espera: 130 (85 / 45), PeriodoDisponible 1, PuedeGenerar 1
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8, @p_IncluyeUEAP = 0;
	-- Espera: 96 (63 / 33)
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8, @p_IncluyeAPK = 0;
	-- Espera: 34 (22 / 12)
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace8, @p_FechaHasta = @Hace8;
	-- Espera: 72 (35 / 37)
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hoy, @p_FechaHasta = @Hoy;
	-- Espera: 0 (0 / 0), PuedeGenerar 0
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace4, @p_FechaHasta = @Hace2;
	-- Espera: PeriodoDisponible 0, MensajePeriodo con hace 4 y hace 3 días, PuedeGenerar 0
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace8;
	-- Espera: 0, 'Selecciona la fecha desde y la fecha hasta.'; RS2 y RS3 vacíos
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = '20261332', @p_FechaHasta = @Hace8;
	-- Espera: 'La fecha no es válida.'
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace2, @p_FechaHasta = @Hace8;
	-- Espera: 'La fecha desde no puede ser mayor que la fecha hasta.'
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace2, @p_FechaHasta = @Manana;
	-- Espera: 'No se pueden consultar fechas futuras.'
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8, @p_IncluyeAPK = 0, @p_IncluyeUEAP = 0;
	-- Espera: 'Selecciona al menos un origen.'

------------------------------------------------------------------------------------------------------------------
-- 4. Sps_ConfiguracionVigente y Sps_HistorialConfiguraciones
------------------------------------------------------------------------------------------------------------------


EXEC [Calibrador].[Sps_ConfiguracionVigente] @p_Nomina = @Nomina;
	-- Espera: Id 12, APK y UEAP, 40 / 40, 80; 'Última ejecución: <hoy> 09:15 hrs por Sara Ejemplo Tres';
	--         'Muestra configurada 80 folios (40 . 40)'; TotalConfiguraciones 11; PuedeEditar 1
EXEC [Calibrador].[Sps_HistorialConfiguraciones] @p_Nomina = @Nomina, @p_Pagina = 1, @p_TamanioPagina = 10;
	-- Espera: TotalRegistros 12; 10 filas de la 12 a la 3; la 12 'En curso' con PuedeReutilizar 0; la 12 'APK, UEAP' '80 folios (40/40)'; la 10 'APK' '80 folios (45/35)'
EXEC [Calibrador].[Sps_HistorialConfiguraciones] @p_Nomina = @Nomina, @p_Pagina = 2, @p_TamanioPagina = 10;
	-- Espera: 2 filas (la 2 y la 1)

------------------------------------------------------------------------------------------------------------------
-- 5. Spi_ConfiguracionMuestra (no escribe)
------------------------------------------------------------------------------------------------------------------


EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 40, @p_FoliosRechazados = 40;
	-- Espera: 1, 'Configuración guardada. [EJEMPLO]'; RS2 una fila NULL
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8, @p_IdConfiguracionReutilizar = 11;
	-- Espera: 1, 'Se reutilizó la configuración. [EJEMPLO]'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8, @p_IdConfiguracionReutilizar = 8;
	-- Espera: 'Hay 22 folios aceptados disponibles; no puedes pedir 30.' (la 8 es solo UEAP, 30 / 30)
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8, @p_IdConfiguracionReutilizar = 99;
	-- Espera: 'La configuración que quieres reutilizar no existe.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @Nomina,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 40, @p_FoliosRechazados = 40;
	-- Espera: 'Selecciona el periodo antes de configurar la muestra.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 90, @p_FoliosRechazados = 40;
	-- Espera: 'Hay 85 folios aceptados disponibles; no puedes pedir 90.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 40, @p_FoliosRechazados = 50;
	-- Espera: 'Hay 45 folios rechazados disponibles; no puedes pedir 50.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 0, @p_FoliosRechazados = 0;
	-- Espera: 'Captura al menos un folio aceptado o rechazado.' (igual con un negativo)
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8,
	@p_IncluyeAPK = 0, @p_IncluyeUEAP = 0, @p_FoliosAceptados = 40, @p_FoliosRechazados = 40;
	-- Espera: 'Selecciona al menos un origen.'
EXEC [Calibrador].[Spi_ConfiguracionMuestra] @p_Nomina = -1, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8,
	@p_IncluyeAPK = 1, @p_IncluyeUEAP = 1, @p_FoliosAceptados = 40, @p_FoliosRechazados = 40;
	-- Espera: 'Tu perfil no permite configurar la muestra.'; RS2 vacío

------------------------------------------------------------------------------------------------------------------
-- 6. Spp_GenerarMuestra (no escribe)
------------------------------------------------------------------------------------------------------------------


EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8;
	-- Espera: 'Muestra generada con 80 folios (40 aceptados y 40 rechazados). [EJEMPLO]'
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace8, @p_FechaHasta = @Hace8;
	-- Espera: 'Muestra generada con 72 de 80 folios: en el periodo solo había 35 aceptados y 37 rechazados disponibles. [EJEMPLO]'
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hoy, @p_FechaHasta = @Hoy;
	-- Espera: 'No hay folios disponibles en el periodo para generar la muestra.'
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace4, @p_FechaHasta = @Hace2;
	-- Espera: 'El periodo incluye días que ya se muestrearon: <hace 4>, <hace 3>.'
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina;
	-- Espera: 'Selecciona la fecha desde y la fecha hasta.'
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = -1, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8;
	-- Espera: 'Tu perfil no permite generar la muestra.'

------------------------------------------------------------------------------------------------------------------
-- 7. Sps_CalibradoresDisponibles y Spp_AsignarFolios (no escribe)
------------------------------------------------------------------------------------------------------------------


EXEC [Calibrador].[Sps_CalibradoresDisponibles] @p_Nomina = @Nomina, @p_IdMuestra = 1;
	-- Espera: FoliosPorAsignar 50; 4 personas por nombre: Ana, Luis, Mario, Sara; Disponible 1
EXEC [Calibrador].[Sps_CalibradoresDisponibles] @p_Nomina = @Nomina, @p_IdMuestra = 2;
	-- Espera: 'La muestra no existe.'
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = 1, @p_Nominas = '999991,999992,999993';
	-- Espera: 'Se repartieron 50 folios entre 3 calibradores. [EJEMPLO]'
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = 1, @p_Nominas = @MiLista;
	-- Espera: 'Se repartieron 50 folios entre 2 calibradores. [EJEMPLO]' (tu nómina es real y tu perfil audita)
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = 1, @p_Nominas = ' 999991 , ';
	-- Espera: 'Se repartieron 50 folios entre 1 calibrador. [EJEMPLO]'
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = 1, @p_Nominas = '';
	-- Espera: 'Selecciona al menos un calibrador.'
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = 1, @p_Nominas = '999991,abc';
	-- Espera: 'La nómina abc no tiene perfil para auditar.'
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = 1, @p_Nominas = '999991,0';
	-- Espera: 'La nómina 0 no tiene perfil para auditar.'
EXEC [Calibrador].[Spp_AsignarFolios] @p_Nomina = @Nomina, @p_IdMuestra = 2, @p_Nominas = '999991';
	-- Espera: 'La muestra no existe.'

------------------------------------------------------------------------------------------------------------------
-- 8. Sps_MuestreoDiario
------------------------------------------------------------------------------------------------------------------




EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1;
	-- Espera: TotalRegistros 80, IdMuestra 1, PuedeAutoAsignar 1, PuedeVerReporte 1; 10 filas, fecha firma más reciente primero
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 1, @p_IdMuestra = 2;
	-- Espera: TotalRegistros 0, IdMuestra NULL, banderas 0, sin filas
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2;
	-- Espera: TotalRegistros 50 (solo asignados), IdMuestra NULL, banderas 0
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_IdEstatusAuditoria = 3;
	-- Espera: 15 'Finalizado'; PuedeReabrir 1 solo con perfil 1 o 29
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_IdEstatusAuditoria = 2;
	-- Espera: 15 'En revisión'
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_Folio = 'EJ000000045';
	-- Espera: 1 fila
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_NominaAP = 990100;
	-- Espera: 7
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_FechaDesde = @Hace4, @p_FechaHasta = @Hace4;
	-- Espera: 17, todas con fecha de hace 4 días
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_OrdenarPor = 'Folio', @p_Descendente = 0;
	-- Espera: empieza en EJ000000031
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_OrdenarPor = 'Asignacion', @p_Descendente = 0;
	-- Espera: orden alfabético del responsable: 'Ana Ejemplo Uno' primero, salvo que tu nombre vaya antes
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_Pagina = 5, @p_TamanioPagina = 10;
	-- Espera: 10 filas; con @p_Pagina = 6, ninguna
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2, @p_FechaDesde = @Hace2, @p_FechaHasta = @Manana;
	-- Espera: 'No se pueden consultar fechas futuras.'; RS2 y RS3 vacíos
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = -1, @p_Vista = 2;
	-- Espera: 'Tu perfil no tiene acceso a Auditoría.'

------------------------------------------------------------------------------------------------------------------
-- 9. Con tu usuario en perfil 31 (Calibrador). Después regrésalo a su perfil.
------------------------------------------------------------------------------------------------------------------

EXEC [Calibrador].[Sps_PermisosAuditoria] @p_Nomina = @Nomina;
	-- Espera: 0 1 0 0 1 0 0
EXEC [Calibrador].[Sps_MuestreoDiario] @p_Nomina = @Nomina, @p_Vista = 2;
	-- Espera: TotalRegistros 13, todas asignadas a ti; PuedeReabrir 0
EXEC [Calibrador].[Sps_IndicadoresMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8;
	-- Espera: 130, PuedeGenerar 0
EXEC [Calibrador].[Spp_GenerarMuestra] @p_Nomina = @Nomina, @p_FechaDesde = @Hace10, @p_FechaHasta = @Hace8;
	-- Espera: 'Tu perfil no permite generar la muestra.'
