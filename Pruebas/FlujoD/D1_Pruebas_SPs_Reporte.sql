USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido		: 26021 Calibrador › Auditoría — tarea D.1
	Objetivo	: Probar en desa el script 25 (esqueleto con datos de ejemplo). NO se libera.
	Seguro		: solo lectura.
	Antes		: ejecutar el script 25.
	Cómo		: 1. Pon tu nómina en @Nomina (tu usuario con perfil 29; 1 también sirve).
				  2. Corre un bloque a la vez (selecciónalo junto con la DECLARE y F5) y compara con "Espera".
				  3. Bloque 6: cambia tu usuario al perfil 30 y luego al 31; después regrésalo.
	Folios		: 1-50 Pendiente sin observaciones; 51-65 En revisión Rechazado; 66-80 Finalizado, nones Aceptado y
				  pares Rechazado. Múltiplos de 4 sin zona ni sucursal; del resto, nones Norte y pares Sur.
				  Fecha firma: múltiplos de 3 hace 3 días; los que dejan residuo 1, hace 4; residuo 2, hace 5.
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;

DECLARE @Nomina INT = 8469;		-- <- tu nómina
DECLARE
	@Hace3		VARCHAR(8) = CONVERT(VARCHAR(8), DATEADD(DAY, -3, GETDATE()), 112),
	@Hace5		VARCHAR(8) = CONVERT(VARCHAR(8), DATEADD(DAY, -5, GETDATE()), 112),
	@Maniana	VARCHAR(8) = CONVERT(VARCHAR(8), DATEADD(DAY, 1, GETDATE()), 112);

------------------------------------------------------------------------------------------------------------------
-- 1. Sin filtros (al entrar)
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina;
	-- Espera: TotalRegistros 80; 10 filas de EJ000000080 a EJ000000071; Periodo de hace 5 a hace 3 días (dd/mm/yyyy);
	--         EJ000000080 sin zona ni sucursal, Rechazado, Finalizado;
	--         EJ000000079 Norte, MONTERREY 7, NSS 99000000079, Aceptado, Finalizado
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_Pagina = 8;		-- Espera: EJ000000010 a EJ000000001, observaciones NULL, Pendiente
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_Pagina = 9;		-- Espera: TotalRegistros 80 y RS3 vacío
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_TamanioPagina = 25;	-- Espera: 25 filas

------------------------------------------------------------------------------------------------------------------
-- 2. Filtros
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_Observaciones = 'Aceptado';	-- Espera: 7 (67, 69 ... 79)
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_Observaciones = 'Rechazado';	-- Espera: 23 (51 a 65 y los pares de 66 a 80)
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_Observaciones = '';			-- Espera: 80 (vacío = todos)
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_IdEstatusAuditoria = 3;		-- Espera: 15
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_IdEstatusAuditoria = 1, @p_Observaciones = 'Aceptado';
	-- Espera: TotalRegistros 0 y RS3 vacío (el front pinta "No se encontraron resultados")
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_FechaDesde = @Hace3, @p_FechaHasta = @Hace3;	-- Espera: 26 (múltiplos de 3)
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_FechaDesde = @Hace5, @p_FechaHasta = @Hace3;	-- Espera: 80

------------------------------------------------------------------------------------------------------------------
-- 3. Orden
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_OrdenarPor = 'Folio', @p_Descendente = 0;			-- Espera: EJ000000001 primero
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_OrdenarPor = 'Zona', @p_Descendente = 0;			-- Espera: primero los 20 sin zona (80, 76, 72...)
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_OrdenarPor = 'Observaciones', @p_Descendente = 1;	-- Espera: primero Rechazado (80, 78 ... 66, 65, 64...)
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_OrdenarPor = 'Estatus', @p_Descendente = 1;			-- Espera: primero Finalizado (80 a 71)
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_OrdenarPor = 'FechaSolicitud', @p_Descendente = 1;	-- Espera: primero los de hace 3 días (78, 75, 72...)
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_OrdenarPor = 'Otro';									-- Espera: igual que el bloque 1

------------------------------------------------------------------------------------------------------------------
-- 4. Excel (modo 2)
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_Modo = 2;									-- Espera: 80 filas, aunque @p_TamanioPagina sea 10
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_Modo = 2, @p_Observaciones = 'Aceptado', @p_OrdenarPor = 'Folio', @p_Descendente = 0;
	-- Espera: 7 filas de EJ000000067 a EJ000000079
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_Modo = 2, @p_IdEstatusAuditoria = 1, @p_Observaciones = 'Aceptado';
	-- Espera: TotalRegistros 0 y RS3 vacío

------------------------------------------------------------------------------------------------------------------
-- 5. Validaciones (RS2 y RS3 vacíos)
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = -1;												-- Espera: Tu perfil no tiene acceso al Reporte de auditorías.
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_FechaDesde = @Hace5;				-- Espera: Selecciona la fecha desde y la fecha hasta.
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_FechaDesde = '20261340', @p_FechaHasta = @Hace3;	-- Espera: La fecha no es válida.
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_FechaDesde = @Hace3, @p_FechaHasta = @Hace5;		-- Espera: La fecha desde no puede ser mayor que la fecha hasta.
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_FechaDesde = @Hace3, @p_FechaHasta = @Maniana;	-- Espera: No se pueden consultar fechas futuras.
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina, @p_Observaciones = 'Otro';			-- Espera: La observación no es válida.

------------------------------------------------------------------------------------------------------------------
-- 6. Perfiles (cambia el perfil de tu usuario antes de cada línea y regrésalo al terminar)
------------------------------------------------------------------------------------------------------------------
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina;		-- Perfil 30: igual que el bloque 1
EXEC [Calibrador].[Sps_ReporteAuditorias] @p_Nomina = @Nomina;		-- Perfil 31: Tu perfil no tiene acceso al Reporte de auditorías.
