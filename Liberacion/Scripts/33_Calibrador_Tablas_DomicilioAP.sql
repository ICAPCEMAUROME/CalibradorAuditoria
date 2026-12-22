USE [ICAP_Afiliacion]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Domicilio del AP en coordenadas (Google Geocoding) y bitácora de sus consultas (SPEC §4.9)
	Tablas involucradas		: Calibrador.tbl_DomicilioAP, Calibrador.tbl_BitacoraDomicilioAP
	Rollback				: Liberacion/Rollback/33_Calibrador_Tablas_DomicilioAP_Rollback.sql
	Depende de				: 03_Calibrador_Tablas_Auditoria.sql
	Ejecutar antes de		: 31_Calibrador.Fn_DomicilioAP.sql, que lee tbl_DomicilioAP
	Re-ejecutable			: Sí. Crea solo las tablas que faltan

	Reglas que protege la base:
		- Domicilio: una fila por AP; con coordenadas solo si Google ubicó el número o la calle
		- Bitácora: solo los siete resultados de SPEC §4.9. Sin dirección ni coordenadas: la bitácora no vence y
		  Google permite guardar coordenadas 30 días como máximo

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-21		Creación (tarea C.7.2)
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

BEGIN TRY

	IF OBJECT_ID('Calibrador.tbl_MuestraFolio', 'U') IS NULL
	BEGIN
		THROW 50000, 'Faltan las tablas de Auditoría. Ejecute primero 03_Calibrador_Tablas_Auditoria.sql.', 1;
	END

	/* ---------- Domicilio de cada AP (vigencia de 30 días) ---------- */
	IF OBJECT_ID('Calibrador.tbl_DomicilioAP', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_DomicilioAP (
			NominaAP				INT				NOT NULL,
			Direccion				VARCHAR(500)	NOT NULL,		-- la que se consultó; si cambia en RH, se consulta otra vez
			Latitud					DECIMAL(9,6)	NULL,
			Longitud				DECIMAL(9,6)	NULL,
			Resultado				VARCHAR(15)		NOT NULL,
			FechaConsulta			DATETIME		NOT NULL CONSTRAINT DF_tbl_DomicilioAP_FechaConsulta DEFAULT (GETDATE()),
			CONSTRAINT PK_tbl_DomicilioAP PRIMARY KEY (NominaAP),
			CONSTRAINT CK_tbl_DomicilioAP_Resultado CHECK (
				(Resultado IN ('UBICADO', 'CALLE') AND Latitud IS NOT NULL AND Longitud IS NOT NULL)
				OR (Resultado IN ('COLONIA', 'SIN_RESULTADO') AND Latitud IS NULL AND Longitud IS NULL))
		);
	END

	/* ---------- Qué pasó cada vez que se abrió Geolocalización (solo inserción) ---------- */
	IF OBJECT_ID('Calibrador.tbl_BitacoraDomicilioAP', 'U') IS NULL
	BEGIN
		CREATE TABLE Calibrador.tbl_BitacoraDomicilioAP (
			IdBitacoraDomicilioAP	INT				IDENTITY(1,1) NOT NULL,
			IdMuestraFolio			INT				NOT NULL,
			NominaAP				INT				NOT NULL,
			Resultado				VARCHAR(15)		NOT NULL,
			ConsultoGoogle			BIT				NOT NULL,
			Detalle					VARCHAR(500)	NULL,			-- precisión que dio Google o el error
			Nomina					INT				NOT NULL,		-- quien abrió el folio
			Fecha					DATETIME		NOT NULL CONSTRAINT DF_tbl_BitacoraDomicilioAP_Fecha DEFAULT (GETDATE()),
			CONSTRAINT PK_tbl_BitacoraDomicilioAP PRIMARY KEY (IdBitacoraDomicilioAP),
			CONSTRAINT FK_tbl_BitacoraDomicilioAP_MuestraFolio FOREIGN KEY (IdMuestraFolio)
				REFERENCES Calibrador.tbl_MuestraFolio (IdMuestraFolio),
			CONSTRAINT CK_tbl_BitacoraDomicilioAP_Resultado
				CHECK (Resultado IN ('SIN_DOMICILIO', 'GUARDADO', 'UBICADO', 'CALLE', 'COLONIA', 'SIN_RESULTADO', 'ERROR'))
		);

		CREATE INDEX IX_tbl_BitacoraDomicilioAP_IdMuestraFolio
			ON Calibrador.tbl_BitacoraDomicilioAP (IdMuestraFolio);
	END

	COMMIT TRANSACTION;

	SELECT	e.Tabla,
			CASE WHEN OBJECT_ID('Calibrador.' + e.Tabla, 'U') IS NULL THEN 'NO EXISTE' ELSE 'OK' END AS Resultado
	FROM (VALUES ('tbl_DomicilioAP'), ('tbl_BitacoraDomicilioAP')) AS e(Tabla);

END TRY
BEGIN CATCH

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION;

	THROW;

END CATCH
GO
