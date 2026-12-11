USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Catálogos de Auditoría con Ids fijos (iguales en desa y producción) y sus filas:
							  estatus de auditoría (3), tipos de hallazgo (20), observaciones de marcaje (6)
							  y documentos del expediente (11, llave = pantalla IA)
	Tablas involucradas		: Calibrador.tbl_CatEstatusAuditoria, Calibrador.tbl_CatTipoHallazgo,
							  Calibrador.tbl_CatObservacionMarcaje, Calibrador.tbl_CatDocumentoExpediente
	Rollback				: Liberacion/Rollback/01_Calibrador_Catalogos_Auditoria_Rollback.sql
	Depende de				: Esquema Calibrador (script 01 de Reporte Detallado, ya en producción)
	Re-ejecutable			: Sí. Crea solo lo que falta y no modifica filas existentes

	Pruebas que deben fallar (se ejecutan aparte, después del script):
		INSERT INTO Calibrador.tbl_CatDocumentoExpediente (IdPantalla, Documento, PlantillaVisor, Orden)
		VALUES (999, 'Prueba', 'XLS', 99);											-- CK_tbl_CatDocumentoExpediente_PlantillaVisor
		INSERT INTO Calibrador.tbl_CatTipoHallazgo (IdTipoHallazgo, TipoHallazgo, Orden)
		VALUES (999, 'ID no vigente', 99);											-- UQ_tbl_CatTipoHallazgo_TipoHallazgo

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	IF SCHEMA_ID('Calibrador') IS NULL
	BEGIN
		THROW 50000, 'No existe el esquema Calibrador. Lo crea el script 01 de Reporte Detallado.', 1;
	END

	/* ---------- Estatus de auditoría del folio ---------- */
	IF OBJECT_ID('Calibrador.tbl_CatEstatusAuditoria', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_CatEstatusAuditoria (
			IdEstatusAuditoria		TINYINT			NOT NULL,
			EstatusAuditoria		VARCHAR(30)		NOT NULL,
			CONSTRAINT PK_tbl_CatEstatusAuditoria PRIMARY KEY (IdEstatusAuditoria)
		);
	END

	INSERT INTO Calibrador.tbl_CatEstatusAuditoria (IdEstatusAuditoria, EstatusAuditoria)
	SELECT v.Id, v.Nombre
	FROM (VALUES
		(1, 'Pendiente'),
		(2, 'En revisión'),
		(3, 'Finalizado')
	) AS v(Id, Nombre)
	WHERE NOT EXISTS (SELECT 1 FROM Calibrador.tbl_CatEstatusAuditoria t WHERE t.IdEstatusAuditoria = v.Id);

	/* ---------- Tipos de hallazgo (HU-06) ---------- */
	IF OBJECT_ID('Calibrador.tbl_CatTipoHallazgo', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_CatTipoHallazgo (
			IdTipoHallazgo			SMALLINT		NOT NULL,
			TipoHallazgo			VARCHAR(100)	NOT NULL,
			Orden					SMALLINT		NOT NULL,
			Activo					BIT				NOT NULL CONSTRAINT DF_tbl_CatTipoHallazgo_Activo DEFAULT (1),
			CONSTRAINT PK_tbl_CatTipoHallazgo PRIMARY KEY (IdTipoHallazgo),
			CONSTRAINT UQ_tbl_CatTipoHallazgo_TipoHallazgo UNIQUE (TipoHallazgo)
		);
	END

	INSERT INTO Calibrador.tbl_CatTipoHallazgo (IdTipoHallazgo, TipoHallazgo, Orden)
	SELECT v.Id, v.Nombre, v.Id
	FROM (VALUES
		(1,  'ID no vigente'),
		(2,  'Error en LTN'),
		(3,  'Correo no válido'),
		(4,  'Error en Domicilio'),
		(5,  'Doc no válido'),
		(6,  'Imagen Incompleta'),
		(7,  'Doc Ilegible'),
		(8,  'Correo del AP en SAFRE'),
		(9,  'Inconsistencia en firmas del AP'),
		(10, 'Firmas distintas vs ID'),
		(11, 'Captura incorrecta'),
		(12, '2 IDs en el mismo trámite'),
		(13, 'Datos no pertenecen al titular'),
		(14, 'ID alterada'),
		(15, 'ID no oficial'),
		(16, 'Persona Visiblemente Distinta Vs Id'),
		(17, 'Documento Alterado'),
		(18, 'Fotografía de persona distinta vs ID'),
		(19, 'ID Copia'),
		(20, 'Simulación de Lectura TN')
	) AS v(Id, Nombre)
	WHERE NOT EXISTS (SELECT 1 FROM Calibrador.tbl_CatTipoHallazgo t WHERE t.IdTipoHallazgo = v.Id);

	/* ---------- Observaciones de marcaje (HU-06 y HU-07) ---------- */
	IF OBJECT_ID('Calibrador.tbl_CatObservacionMarcaje', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_CatObservacionMarcaje (
			IdObservacionMarcaje	TINYINT			NOT NULL,
			ObservacionMarcaje		VARCHAR(100)	NOT NULL,
			Orden					TINYINT			NOT NULL,
			Activo					BIT				NOT NULL CONSTRAINT DF_tbl_CatObservacionMarcaje_Activo DEFAULT (1),
			CONSTRAINT PK_tbl_CatObservacionMarcaje PRIMARY KEY (IdObservacionMarcaje),
			CONSTRAINT UQ_tbl_CatObservacionMarcaje_ObservacionMarcaje UNIQUE (ObservacionMarcaje)
		);
	END

	INSERT INTO Calibrador.tbl_CatObservacionMarcaje (IdObservacionMarcaje, ObservacionMarcaje, Orden)
	SELECT v.Id, v.Nombre, v.Id
	FROM (VALUES
		(1, 'Documentos alterados'),
		(2, 'Datos de AP'),
		(3, 'Suplantación'),
		(4, 'Geolocalización-Residencia AP'),
		(5, 'Geolocalización-Fuera de Zona'),
		(6, 'Copia de Documentos')
	) AS v(Id, Nombre)
	WHERE NOT EXISTS (SELECT 1 FROM Calibrador.tbl_CatObservacionMarcaje t WHERE t.IdObservacionMarcaje = v.Id);

	/* ---------- Documentos del expediente (llave = pantalla IA) ----------
	   ClaveDocumento: claves del expediente separadas por coma (el folio solo trae las que le tocan).
	   PlantillaVisor: plantilla con la que el front pinta el documento. */
	IF OBJECT_ID('Calibrador.tbl_CatDocumentoExpediente', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_CatDocumentoExpediente (
			IdPantalla				INT				NOT NULL,
			Documento				VARCHAR(60)		NOT NULL,
			ClaveDocumento			VARCHAR(30)		NULL,
			PlantillaVisor			VARCHAR(20)		NOT NULL,
			Orden					TINYINT			NOT NULL,
			CONSTRAINT PK_tbl_CatDocumentoExpediente PRIMARY KEY (IdPantalla),
			CONSTRAINT CK_tbl_CatDocumentoExpediente_PlantillaVisor
				CHECK (PlantillaVisor IN ('DATOS', 'FOTOGRAFIA', 'VIDEO', 'PDF', 'IMAGEN'))
		);
	END

	INSERT INTO Calibrador.tbl_CatDocumentoExpediente (IdPantalla, Documento, ClaveDocumento, PlantillaVisor, Orden)
	SELECT v.IdPantalla, v.Documento, v.ClaveDocumento, v.PlantillaVisor, v.Orden
	FROM (VALUES
		(4,  'Constancia CURP',				'58',			'DATOS',		1),
		(6,  'Aviso de privacidad',			'INTAP',		'PDF',			2),
		(7,  'Identificación oficial (INE)',	'08,081,082',	'DATOS',		3),
		(16, 'Comprobante de domicilio',		'15',			'IMAGEN',		4),
		(17, 'Datos de domicilio',			NULL,			'DATOS',		5),
		(18, 'Fotografía',					'31',			'FOTOGRAFIA',	6),
		(19, 'Video de voluntad',				'INTVD',		'VIDEO',		7),
		(23, 'Solicitud',						'01,68',		'PDF',			8),
		(24, 'DRN',							'34',			'PDF',			9),
		(25, 'Formato excepción de video',	'14',			'PDF',			10),
		(28, 'Enrolamiento',					'96',			'PDF',			11)
	) AS v(IdPantalla, Documento, ClaveDocumento, PlantillaVisor, Orden)
	WHERE NOT EXISTS (SELECT 1 FROM Calibrador.tbl_CatDocumentoExpediente t WHERE t.IdPantalla = v.IdPantalla);

	COMMIT TRANSACTION;

	SELECT 'tbl_CatEstatusAuditoria' AS Catalogo, COUNT(*) AS Filas, 3 AS Esperadas FROM Calibrador.tbl_CatEstatusAuditoria
	UNION ALL
	SELECT 'tbl_CatTipoHallazgo', COUNT(*), 20 FROM Calibrador.tbl_CatTipoHallazgo
	UNION ALL
	SELECT 'tbl_CatObservacionMarcaje', COUNT(*), 6 FROM Calibrador.tbl_CatObservacionMarcaje
	UNION ALL
	SELECT 'tbl_CatDocumentoExpediente', COUNT(*), 11 FROM Calibrador.tbl_CatDocumentoExpediente;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
