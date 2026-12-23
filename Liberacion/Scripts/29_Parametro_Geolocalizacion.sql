USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoría (HU-04 a HU-08)
	Objetivo				: Tolerancia de la geolocalización: metros entre la captura y el domicilio del AP hasta los
							  que se considera que coinciden: 30 m, el mismo predio con el margen del GPS (P-10)
	Tablas involucradas		: dbo.tbl_Catalogo_Parametros
	Rollback				: Liberacion/Rollback/29_Parametro_Geolocalizacion_Rollback.sql
	Depende de				: (ninguno)
	Re-ejecutable			: Sí. Inserta solo si falta la clave y no modifica el valor existente

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-18		Creación (tarea C.4.3)
	0002	Mauro Mendez			2026-12-23		Valor inicial 30 en lugar de 200 (tarea C.7.4)
	----------------------------------------------------------------------------------------------------------------	*/

SET NOCOUNT ON;

INSERT INTO dbo.tbl_Catalogo_Parametros (Clave, Valor, Descripcion)
SELECT 'AUD_GEO_TOLERANCIA_METROS', '30',
	'Auditoría: metros hasta los que una captura coincide con el domicilio del AP'
WHERE NOT EXISTS (SELECT 1 FROM dbo.tbl_Catalogo_Parametros p WHERE p.Clave = 'AUD_GEO_TOLERANCIA_METROS');

SELECT Clave, Valor, Descripcion
FROM dbo.tbl_Catalogo_Parametros
WHERE Clave = 'AUD_GEO_TOLERANCIA_METROS';
GO
