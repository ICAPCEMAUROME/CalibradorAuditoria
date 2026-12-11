USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID('[Calibrador].[Sps_CalibradoresDisponibles]', 'P') IS NULL
	EXEC('CREATE PROCEDURE [Calibrador].[Sps_CalibradoresDisponibles] AS RETURN 0');
GO

ALTER PROCEDURE [Calibrador].[Sps_CalibradoresDisponibles]
(
	@p_Nomina		INT		= NULL,
	@p_IdMuestra	INT		= NULL
)
AS
/*	----------------------------------------------------------------------------------------------------------------
	Proyecto		: Plataforma Comercial Operativa - Calibrador › Auditoría (pedido 26021)
	Base de Datos	: [ICAP_Afiliacion]
	Objetivo		: Modal Auto-asignar: folios por asignar de la muestra y personas que pueden recibir folios.
					  Contrato: SPEC §10.A.
	Resultado		: RS1 EjecucionCorrecta, Mensaje. RS2 FoliosPorAsignar. RS3 personas (orden por nombre).
	Esqueleto (A.1)	: permiso real; la única muestra de ejemplo es la 1, con 50 folios Pendiente, y hay 4 personas
					  ficticias (nóminas 999991 a 999994). En la A.4: folios Pendiente de Calibrador.tbl_MuestraFolio y
					  usuarios activos con perfil 29, 30 o 31. Disponible siempre 1 (P-08).

	Ejemplos
		EXEC [Calibrador].[Sps_CalibradoresDisponibles] @p_Nomina = 123456, @p_IdMuestra = 1;

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación: esqueleto con datos de ejemplo (tarea A.1).
	----------------------------------------------------------------------------------------------------------------
	*/
BEGIN
	SET NOCOUNT ON;

	DECLARE
		@Ejecucion			BIT				= 1,
		@Mensaje			VARCHAR(500)	= 'OK',
		@FoliosPorAsignar	INT				= 0;

	DECLARE @Personas TABLE (
		Nomina		INT PRIMARY KEY,
		Nombre		VARCHAR(150),
		Perfil		VARCHAR(50),
		Disponible	BIT
	);

	BEGIN TRY
		IF NOT EXISTS (SELECT 1 FROM [Calibrador].[Fn_PermisosAuditoria](@p_Nomina) WHERE PuedeGenerarMuestreo = 1)
			SELECT @Ejecucion = 0, @Mensaje = 'Tu perfil no permite asignar folios.';

		-- Ejemplo: solo existe la muestra 1 (A.4: Calibrador.tbl_Muestra)
		IF @Ejecucion = 1 AND ISNULL(@p_IdMuestra, 0) <> 1
			SELECT @Ejecucion = 0, @Mensaje = 'La muestra no existe.';

		IF @Ejecucion = 1
		BEGIN
			SET @FoliosPorAsignar = 50;

			INSERT INTO @Personas (Nomina, Nombre, Perfil, Disponible)
			VALUES	(999991, 'Ana Ejemplo Uno',			'Calibrador',		1),
					(999992, 'Luis Ejemplo Dos',		'Calibrador',		1),
					(999993, 'Sara Ejemplo Tres',		'Coordinador B',	1),
					(999994, 'Mario Ejemplo Cuatro',	'Coordinador A',	1);
		END
	END TRY
	BEGIN CATCH
		SET @Ejecucion = 0;
		SET @Mensaje = '[Calibrador].[Sps_CalibradoresDisponibles] ERROR: ' + ERROR_MESSAGE() + ' En línea ' + CONVERT(VARCHAR(10), ERROR_LINE());
	END CATCH

	SELECT @Ejecucion AS EjecucionCorrecta, @Mensaje AS Mensaje;

	SELECT @FoliosPorAsignar AS FoliosPorAsignar
	WHERE @Ejecucion = 1;

	SELECT Nomina, Nombre, Perfil, Disponible
	FROM @Personas
	WHERE @Ejecucion = 1
	ORDER BY Nombre;
END
GO
