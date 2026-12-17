USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO

-- Los índices únicos filtrados (WHERE Vigente = 1) exigen estas opciones al crearse y en quien escribe en la tabla
SET QUOTED_IDENTIFIER ON
GO

SET ARITHABORT ON
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Tablas de negocio de Auditoría: configuración de la muestra, muestra, folios de la
							  muestra (foto de sus datos), evaluación por documento, marcajes y bitácora de estatus
	Tablas involucradas		: Calibrador.tbl_ConfiguracionMuestra, Calibrador.tbl_Muestra,
							  Calibrador.tbl_MuestraFolio, Calibrador.tbl_EvaluacionDocumento,
							  Calibrador.tbl_MarcajeFolio, Calibrador.tbl_BitacoraEstatusFolio
	Rollback				: Liberacion/Rollback/03_Calibrador_Tablas_Auditoria_Rollback.sql
	Depende de				: 01_Calibrador_Catalogos_Auditoria.sql
	Re-ejecutable			: Sí. Crea solo las tablas que faltan
	Pruebas					: Pruebas/Fase1/03_Pruebas_Tablas_Auditoria.sql (no se libera)

	Reglas que protege la base:
		- Configuración y muestra: al menos un origen; periodo con fin >= inicio. Configuración: folios >= 0 y suma > 0
		- Folio: entra a una sola muestra (RegistroTraspasoId único); origen 1 APK o 2 UEAP; resultado IA 1 o 2
		- Evaluación (DEC-A04): Correcto sin hallazgo ni marca; Incorrecto con hallazgo o marca.
		  Una sola evaluación vigente por documento del folio
		- Marcaje: de un documento evaluado o de geolocalización (nunca ambos ni ninguno).
		  Una sola marca de geolocalización vigente por folio
		- Bitácora: acción GENERAR, ASIGNAR, EVALUAR, FINALIZAR o REABRIR

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-11		Creación
	0002	Mauro Mendez			2026-12-14		Evaluación y marcaje apuntan al documento (IdDocumentoExpediente), no a la pantalla IA (B.1)
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	IF OBJECT_ID('Calibrador.tbl_CatEstatusAuditoria', 'U') IS NULL
		OR OBJECT_ID('Calibrador.tbl_CatTipoHallazgo', 'U') IS NULL
		OR OBJECT_ID('Calibrador.tbl_CatObservacionMarcaje', 'U') IS NULL
		OR OBJECT_ID('Calibrador.tbl_CatDocumentoExpediente', 'U') IS NULL
	BEGIN
		THROW 50000, 'Faltan los catálogos de Auditoría. Ejecute primero 01_Calibrador_Catalogos_Auditoria.sql.', 1;
	END

	/* ---------- Configuración de la muestra (la que guarda el coordinador; sin fila = predeterminada) ---------- */
	IF OBJECT_ID('Calibrador.tbl_ConfiguracionMuestra', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_ConfiguracionMuestra (
			IdConfiguracionMuestra	INT				IDENTITY(1,1) NOT NULL,
			IdConfiguracionOrigen	INT				NULL,			-- no nulo = nació de Reutilizar
			IncluyeAPK				BIT				NOT NULL,
			IncluyeUEAP				BIT				NOT NULL,
			FoliosAceptados			INT				NOT NULL,
			FoliosRechazados		INT				NOT NULL,
			PeriodoDesde			DATE			NOT NULL,
			PeriodoHasta			DATE			NOT NULL,
			NominaRegistro			INT				NOT NULL,
			FechaRegistro			DATETIME		NOT NULL CONSTRAINT DF_tbl_ConfiguracionMuestra_FechaRegistro DEFAULT (GETDATE()),
			CONSTRAINT PK_tbl_ConfiguracionMuestra PRIMARY KEY (IdConfiguracionMuestra),
			CONSTRAINT FK_tbl_ConfiguracionMuestra_ConfiguracionOrigen FOREIGN KEY (IdConfiguracionOrigen)
				REFERENCES Calibrador.tbl_ConfiguracionMuestra (IdConfiguracionMuestra),
			CONSTRAINT CK_tbl_ConfiguracionMuestra_IncluyeOrigen CHECK (IncluyeAPK = 1 OR IncluyeUEAP = 1),
			CONSTRAINT CK_tbl_ConfiguracionMuestra_Folios
				CHECK (FoliosAceptados >= 0 AND FoliosRechazados >= 0 AND FoliosAceptados + FoliosRechazados > 0),
			CONSTRAINT CK_tbl_ConfiguracionMuestra_Periodo CHECK (PeriodoHasta >= PeriodoDesde)
		);
	END

	/* ---------- Muestra generada (lo que se pidió; lo logrado se cuenta en los folios) ---------- */
	IF OBJECT_ID('Calibrador.tbl_Muestra', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_Muestra (
			IdMuestra				INT				IDENTITY(1,1) NOT NULL,
			IdConfiguracionMuestra	INT				NULL,			-- NULL = configuración predeterminada
			PeriodoDesde			DATE			NOT NULL,
			PeriodoHasta			DATE			NOT NULL,
			IncluyeAPK				BIT				NOT NULL,
			IncluyeUEAP				BIT				NOT NULL,
			AceptadosSolicitados	INT				NOT NULL,
			RechazadosSolicitados	INT				NOT NULL,
			NominaGenera			INT				NOT NULL,
			FechaGeneracion			DATETIME		NOT NULL CONSTRAINT DF_tbl_Muestra_FechaGeneracion DEFAULT (GETDATE()),
			CONSTRAINT PK_tbl_Muestra PRIMARY KEY (IdMuestra),
			CONSTRAINT FK_tbl_Muestra_ConfiguracionMuestra FOREIGN KEY (IdConfiguracionMuestra)
				REFERENCES Calibrador.tbl_ConfiguracionMuestra (IdConfiguracionMuestra),
			CONSTRAINT CK_tbl_Muestra_IncluyeOrigen CHECK (IncluyeAPK = 1 OR IncluyeUEAP = 1),
			CONSTRAINT CK_tbl_Muestra_Periodo CHECK (PeriodoHasta >= PeriodoDesde)
		);
	END

	/* ---------- Folios de la muestra (foto de sus datos al generar; sin FK a dbo) ---------- */
	IF OBJECT_ID('Calibrador.tbl_MuestraFolio', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_MuestraFolio (
			IdMuestraFolio			INT				IDENTITY(1,1) NOT NULL,
			IdMuestra				INT				NOT NULL,
			RegistroTraspasoId		INT				NOT NULL,
			FolioSolicitud			VARCHAR(11)		NOT NULL,
			FechaFirmaSolicitud		DATETIME		NOT NULL,		-- su fecha es el "día" del folio
			NominaAP				INT				NOT NULL,		-- UsuarioCreacion
			IdOrigenTramite			TINYINT			NOT NULL,		-- 1 APK (incluye NULL del origen), 2 UEAP
			ResultadoIA				TINYINT			NOT NULL,		-- 1 Aceptado, 2 Rechazado
			IdPantallaRechazo		INT				NULL,			-- documento por el que cubrió "uno por tipo"
			CveSucursal				VARCHAR(10)		NULL,
			CveZona					VARCHAR(10)		NULL,			-- NULL = Sin zona
			IdEstatusAuditoria		TINYINT			NOT NULL CONSTRAINT DF_tbl_MuestraFolio_IdEstatusAuditoria DEFAULT (1),
			NominaAsignado			INT				NULL,
			RespuestaRiesgoGeo		BIT				NULL,			-- NULL sin responder, 0 No, 1 Sí
			CONSTRAINT PK_tbl_MuestraFolio PRIMARY KEY (IdMuestraFolio),
			CONSTRAINT FK_tbl_MuestraFolio_Muestra FOREIGN KEY (IdMuestra)
				REFERENCES Calibrador.tbl_Muestra (IdMuestra),
			CONSTRAINT FK_tbl_MuestraFolio_EstatusAuditoria FOREIGN KEY (IdEstatusAuditoria)
				REFERENCES Calibrador.tbl_CatEstatusAuditoria (IdEstatusAuditoria),
			CONSTRAINT UQ_tbl_MuestraFolio_RegistroTraspasoId UNIQUE (RegistroTraspasoId),
			CONSTRAINT CK_tbl_MuestraFolio_IdOrigenTramite CHECK (IdOrigenTramite IN (1, 2)),
			CONSTRAINT CK_tbl_MuestraFolio_ResultadoIA CHECK (ResultadoIA IN (1, 2))
		);

		CREATE INDEX IX_tbl_MuestraFolio_IdMuestra
			ON Calibrador.tbl_MuestraFolio (IdMuestra);

		CREATE INDEX IX_tbl_MuestraFolio_NominaAsignado
			ON Calibrador.tbl_MuestraFolio (NominaAsignado, IdEstatusAuditoria);
	END

	/* ---------- Evaluación por documento (la anterior queda con Vigente = 0 como historial) ---------- */
	IF OBJECT_ID('Calibrador.tbl_EvaluacionDocumento', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_EvaluacionDocumento (
			IdEvaluacionDocumento	INT				IDENTITY(1,1) NOT NULL,
			IdMuestraFolio			INT				NOT NULL,
			IdDocumentoExpediente	TINYINT			NOT NULL,
			ResultadoRevision		BIT				NOT NULL,		-- 1 Correcto, 0 Incorrecto
			IdTipoHallazgo			SMALLINT		NULL,
			ComentarioHallazgo		VARCHAR(500)	NULL,
			MarcaRiesgo				BIT				NOT NULL CONSTRAINT DF_tbl_EvaluacionDocumento_MarcaRiesgo DEFAULT (0),
			Vigente					BIT				NOT NULL CONSTRAINT DF_tbl_EvaluacionDocumento_Vigente DEFAULT (1),
			NominaEvalua			INT				NOT NULL,
			FechaEvaluacion			DATETIME		NOT NULL CONSTRAINT DF_tbl_EvaluacionDocumento_FechaEvaluacion DEFAULT (GETDATE()),
			CONSTRAINT PK_tbl_EvaluacionDocumento PRIMARY KEY (IdEvaluacionDocumento),
			CONSTRAINT FK_tbl_EvaluacionDocumento_MuestraFolio FOREIGN KEY (IdMuestraFolio)
				REFERENCES Calibrador.tbl_MuestraFolio (IdMuestraFolio),
			CONSTRAINT FK_tbl_EvaluacionDocumento_DocumentoExpediente FOREIGN KEY (IdDocumentoExpediente)
				REFERENCES Calibrador.tbl_CatDocumentoExpediente (IdDocumentoExpediente),
			CONSTRAINT FK_tbl_EvaluacionDocumento_TipoHallazgo FOREIGN KEY (IdTipoHallazgo)
				REFERENCES Calibrador.tbl_CatTipoHallazgo (IdTipoHallazgo),
			CONSTRAINT CK_tbl_EvaluacionDocumento_Resultado CHECK (
				(ResultadoRevision = 1 AND IdTipoHallazgo IS NULL AND MarcaRiesgo = 0)
				OR (ResultadoRevision = 0 AND (IdTipoHallazgo IS NOT NULL OR MarcaRiesgo = 1))
			)
		);

		CREATE UNIQUE INDEX UX_tbl_EvaluacionDocumento_Vigente
			ON Calibrador.tbl_EvaluacionDocumento (IdMuestraFolio, IdDocumentoExpediente)
			WHERE Vigente = 1;
	END

	/* ---------- Marcajes (de un documento evaluado o de geolocalización) ---------- */
	IF OBJECT_ID('Calibrador.tbl_MarcajeFolio', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_MarcajeFolio (
			IdMarcajeFolio			INT				IDENTITY(1,1) NOT NULL,
			IdMuestraFolio			INT				NOT NULL,
			IdEvaluacionDocumento	INT				NULL,			-- marca de revisión documental
			IdDocumentoEvidencia	TINYINT			NULL,			-- marca de geolocalización
			IdObservacionMarcaje	TINYINT			NOT NULL,
			Vigente					BIT				NOT NULL CONSTRAINT DF_tbl_MarcajeFolio_Vigente DEFAULT (1),
			NominaRegistra			INT				NOT NULL,
			FechaRegistro			DATETIME		NOT NULL CONSTRAINT DF_tbl_MarcajeFolio_FechaRegistro DEFAULT (GETDATE()),
			CONSTRAINT PK_tbl_MarcajeFolio PRIMARY KEY (IdMarcajeFolio),
			CONSTRAINT FK_tbl_MarcajeFolio_MuestraFolio FOREIGN KEY (IdMuestraFolio)
				REFERENCES Calibrador.tbl_MuestraFolio (IdMuestraFolio),
			CONSTRAINT FK_tbl_MarcajeFolio_EvaluacionDocumento FOREIGN KEY (IdEvaluacionDocumento)
				REFERENCES Calibrador.tbl_EvaluacionDocumento (IdEvaluacionDocumento),
			CONSTRAINT FK_tbl_MarcajeFolio_DocumentoEvidencia FOREIGN KEY (IdDocumentoEvidencia)
				REFERENCES Calibrador.tbl_CatDocumentoExpediente (IdDocumentoExpediente),
			CONSTRAINT FK_tbl_MarcajeFolio_ObservacionMarcaje FOREIGN KEY (IdObservacionMarcaje)
				REFERENCES Calibrador.tbl_CatObservacionMarcaje (IdObservacionMarcaje),
			CONSTRAINT CK_tbl_MarcajeFolio_Origen CHECK (
				(IdEvaluacionDocumento IS NOT NULL AND IdDocumentoEvidencia IS NULL)
				OR (IdEvaluacionDocumento IS NULL AND IdDocumentoEvidencia IS NOT NULL)
			)
		);

		CREATE INDEX IX_tbl_MarcajeFolio_IdMuestraFolio
			ON Calibrador.tbl_MarcajeFolio (IdMuestraFolio, Vigente);

		CREATE UNIQUE INDEX UX_tbl_MarcajeFolio_GeolocalizacionVigente
			ON Calibrador.tbl_MarcajeFolio (IdMuestraFolio)
			WHERE Vigente = 1 AND IdEvaluacionDocumento IS NULL;
	END

	/* ---------- Bitácora de estatus del folio (solo inserción) ---------- */
	IF OBJECT_ID('Calibrador.tbl_BitacoraEstatusFolio', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_BitacoraEstatusFolio (
			IdBitacoraEstatusFolio	INT				IDENTITY(1,1) NOT NULL,
			IdMuestraFolio			INT				NOT NULL,
			Accion					VARCHAR(20)		NOT NULL,
			IdEstatusAnterior		TINYINT			NULL,
			IdEstatusNuevo			TINYINT			NOT NULL,
			NominaAsignadoNuevo		INT				NULL,			-- solo ASIGNAR
			Nomina					INT				NOT NULL,
			Fecha					DATETIME		NOT NULL CONSTRAINT DF_tbl_BitacoraEstatusFolio_Fecha DEFAULT (GETDATE()),
			CONSTRAINT PK_tbl_BitacoraEstatusFolio PRIMARY KEY (IdBitacoraEstatusFolio),
			CONSTRAINT FK_tbl_BitacoraEstatusFolio_MuestraFolio FOREIGN KEY (IdMuestraFolio)
				REFERENCES Calibrador.tbl_MuestraFolio (IdMuestraFolio),
			CONSTRAINT FK_tbl_BitacoraEstatusFolio_EstatusAnterior FOREIGN KEY (IdEstatusAnterior)
				REFERENCES Calibrador.tbl_CatEstatusAuditoria (IdEstatusAuditoria),
			CONSTRAINT FK_tbl_BitacoraEstatusFolio_EstatusNuevo FOREIGN KEY (IdEstatusNuevo)
				REFERENCES Calibrador.tbl_CatEstatusAuditoria (IdEstatusAuditoria),
			CONSTRAINT CK_tbl_BitacoraEstatusFolio_Accion
				CHECK (Accion IN ('GENERAR', 'ASIGNAR', 'EVALUAR', 'FINALIZAR', 'REABRIR'))
		);

		CREATE INDEX IX_tbl_BitacoraEstatusFolio_IdMuestraFolio
			ON Calibrador.tbl_BitacoraEstatusFolio (IdMuestraFolio);
	END

	COMMIT TRANSACTION;

	-- Verificación: cada tabla con sus llaves foráneas, CHECK e índices (incluye PK y UNIQUE) esperados
	SELECT	e.Tabla,
			CASE	WHEN t.object_id IS NULL THEN 'NO EXISTE'
					WHEN fk.Total = e.FK AND ck.Total = e.CK AND ix.Total = e.IX THEN 'OK'
					ELSE 'REVISAR'
			END AS Resultado,
			fk.Total AS LlavesForaneas, e.FK AS LlavesForaneasEsperadas,
			ck.Total AS Checks, e.CK AS ChecksEsperados,
			ix.Total AS Indices, e.IX AS IndicesEsperados
	FROM (VALUES
		('tbl_ConfiguracionMuestra',	1, 3, 1),
		('tbl_Muestra',					1, 2, 1),
		('tbl_MuestraFolio',			2, 2, 4),
		('tbl_EvaluacionDocumento',		3, 1, 2),
		('tbl_MarcajeFolio',			4, 1, 3),
		('tbl_BitacoraEstatusFolio',	3, 1, 2)
	) AS e(Tabla, FK, CK, IX)
	LEFT JOIN sys.tables t ON t.name = e.Tabla AND t.schema_id = SCHEMA_ID('Calibrador')
	OUTER APPLY (SELECT COUNT(*) AS Total FROM sys.foreign_keys x WHERE x.parent_object_id = t.object_id) fk
	OUTER APPLY (SELECT COUNT(*) AS Total FROM sys.check_constraints x WHERE x.parent_object_id = t.object_id) ck
	OUTER APPLY (SELECT COUNT(*) AS Total FROM sys.indexes x WHERE x.object_id = t.object_id AND x.index_id > 0) ix;

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
