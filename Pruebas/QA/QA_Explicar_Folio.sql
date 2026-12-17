USE [ICAP_Afiliacion]
GO

/*	Pedido 26021, A.4.4. ¿Por qué entró o no un folio a la muestra? SOLO LECTURA. NO SE LIBERA. Sirve en desa.
	Los pasos llevan el mismo número que SPEC §6 y Docs/Flujo_GeneracionMuestreo/Algoritmo_Muestreo.md.
	Uso: poner el folio y el periodo (si el folio ya está en una muestra, se toma el periodo de esa muestra).
	Devuelve un renglón por paso: Paso, Resultado y Detalle.	*/

SET NOCOUNT ON;

DECLARE @Folio VARCHAR(11) = '2260002161', @Desde DATE = '20261111', @Hasta DATE = '20261111';	-- fechas solo si el folio aún no está en una muestra

DECLARE @Id INT, @Hoy DATE = GETDATE();
DECLARE @R TABLE (Orden INT IDENTITY(1,1), Paso VARCHAR(30), Resultado VARCHAR(30), Detalle VARCHAR(500));

SELECT @Id = RegistroTraspasoId FROM dbo.tbl_Solicitud_RegistroTraspaso WITH (NOLOCK) WHERE FolioSolicitud = @Folio;

IF @Id IS NULL
	INSERT INTO @R (Paso, Resultado, Detalle) VALUES ('Folio', 'No existe', 'El folio no está en tbl_Solicitud_RegistroTraspaso.');
ELSE
BEGIN
	DECLARE @IdMuestra INT, @IdPantallaRechazo INT, @ResultadoMuestra TINYINT, @CveZona VARCHAR(10), @Estatus INT, @Origen INT, @Nomina INT;

	SELECT @Estatus = EstatusId, @Origen = IdOrigenTramite, @Nomina = UsuarioCreacion
	FROM dbo.tbl_Solicitud_RegistroTraspaso WITH (NOLOCK) WHERE RegistroTraspasoId = @Id;

	SELECT @IdMuestra = mf.IdMuestra, @IdPantallaRechazo = mf.IdPantallaRechazo, @ResultadoMuestra = mf.ResultadoIA, @CveZona = mf.CveZona,
			@Desde = ISNULL(@Desde, m.PeriodoDesde), @Hasta = ISNULL(@Hasta, m.PeriodoHasta)
	FROM [Calibrador].[tbl_MuestraFolio] mf INNER JOIN [Calibrador].[tbl_Muestra] m ON m.IdMuestra = mf.IdMuestra
	WHERE mf.RegistroTraspasoId = @Id;

	IF @Desde IS NULL OR @Hasta IS NULL
		INSERT INTO @R (Paso, Resultado, Detalle) VALUES ('Periodo', 'Falta', 'El folio no está en una muestra: captura @Desde y @Hasta.');
	ELSE
	BEGIN
		-- PASO 1. Universo (sin exclusiones: las revisan los pasos 2a a 2c)
		DECLARE @EnUniverso BIT = 0, @ResultadoIA TINYINT, @Dia DATE;
		SELECT @EnUniverso = 1, @ResultadoIA = ResultadoIA, @Dia = CONVERT(DATE, FechaFirmaSolicitud)
		FROM [Calibrador].[Fn_UniversoMuestra](@Desde, @Hasta, 1, 1, 0) WHERE RegistroTraspasoId = @Id OPTION (RECOMPILE);

		INSERT INTO @R (Paso, Resultado, Detalle)
		VALUES ('1. Universo', CASE WHEN @EnUniverso = 1 THEN 'Entra' ELSE 'No entra' END,
				CASE WHEN @EnUniverso = 1
					THEN 'Fecha firma ' + CONVERT(VARCHAR(10), @Dia, 103) + '; resultado IA ' + CASE @ResultadoIA WHEN 1 THEN 'Aceptado' ELSE 'Rechazado' END + '; estatus ' + CONVERT(VARCHAR(10), @Estatus)
					ELSE 'Estatus ' + CONVERT(VARCHAR(10), @Estatus) + ' (entran 23 a 89, o 91 con rechazo definitivo de la IA); revisa también que la fecha firma esté en el periodo, que el origen ' + CASE WHEN @Origen = 2 THEN 'UEAP' ELSE 'APK' END + ' esté incluido y que ningún documento termine en estado 1 o 3.' END);

		-- PASO 2. Exclusiones
		INSERT INTO @R (Paso, Resultado, Detalle)
		SELECT '2a. AP con riesgo', CASE WHEN EXISTS (SELECT 1 FROM dbo.tbl_Investigacion_PromotorRiesgo r WITH (NOLOCK) WHERE r.Nomina = @Nomina AND r.FechaVigencia >= @Hoy) THEN 'Excluye' ELSE 'No excluye' END,
			'Marca vigente el día de hoy';

		INSERT INTO @R (Paso, Resultado, Detalle)
		SELECT '2b. Rechazo PROCESAR',
			CASE WHEN EXISTS (SELECT 1 FROM dbo.tbl_PROCESAR_RespuestaOP10 p WITH (NOLOCK)
							  WHERE p.RegistroTraspasoId = @Id AND p.ResultadoOperacion = '02' AND LTRIM(RTRIM(p.IdMotivos)) IN ('026', '027', '494'))
					OR EXISTS (SELECT 1 FROM dbo.tbl_Procesar_RespuestaCertificadoTraspasos p WITH (NOLOCK)
							  WHERE p.RegistroTraspasoId = @Id AND p.codigoRespuesta = '02' AND LTRIM(RTRIM(p.Motivo)) IN ('026', '027', '494'))
				THEN 'Excluye' ELSE 'No excluye' END,
			'Claves 026, 027 y 494 (parámetro AUD_PROCESAR_RECHAZOS_EXCLUIDOS)';

		INSERT INTO @R (Paso, Resultado, Detalle)
		SELECT '2c. Ya en una muestra', CASE WHEN @IdMuestra IS NOT NULL THEN 'Sí' ELSE 'No' END,
			CASE WHEN @IdMuestra IS NOT NULL THEN 'Está en la muestra ' + CONVERT(VARCHAR(10), @IdMuestra) ELSE 'Nunca se muestreó' END;

		-- PASOS 3 a 5. Selección
		IF @IdMuestra IS NOT NULL
			INSERT INTO @R (Paso, Resultado, Detalle)
			VALUES ('3 a 5. Selección', 'Eligió',
				CASE @ResultadoMuestra WHEN 1 THEN 'Aceptado' ELSE 'Rechazado' END
				+ CASE WHEN @IdPantallaRechazo IS NOT NULL THEN '; elegido para cubrir el tipo de documento (pantalla) ' + CONVERT(VARCHAR(10), @IdPantallaRechazo) ELSE '' END
				+ '; zona ' + ISNULL(@CveZona, 'Sin zona') + '. Elegido al azar dentro de su grupo y su día.');
		ELSE IF @EnUniverso = 1 AND EXISTS (SELECT 1 FROM @R WHERE Resultado = 'Excluye')
			INSERT INTO @R (Paso, Resultado, Detalle)
			VALUES ('3 a 5. Selección', 'No participa', 'Lo excluyó el paso 2: no entra a la selección.');
		ELSE IF @EnUniverso = 1
			INSERT INTO @R (Paso, Resultado, Detalle)
			VALUES ('3 a 5. Selección', 'No elegido', 'Estaba disponible; el día y el grupo ya completaron su cupo y la selección es al azar.');
	END
END

SELECT Paso, Resultado, Detalle FROM @R ORDER BY Orden;
GO
