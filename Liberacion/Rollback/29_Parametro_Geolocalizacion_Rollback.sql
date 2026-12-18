USE [ICAP_Afiliacion]
GO

/*	----------------------------------------------------------------------------------------------------------------
	Pedido					: 26021 Calibrador - Auditoria (HU-04 a HU-08)
	Objetivo				: Reversa de 29_Parametro_Geolocalizacion.sql. Borra la clave AUD_GEO_TOLERANCIA_METROS
	Tarea					: C.4.3

	CONS	AUTOR					FECHA			MODIFICACION
	----------------------------------------------------------------------------------------------------------------
	0001	Mauro Mendez			2026-12-18		Creacion
	----------------------------------------------------------------------------------------------------------------	*/

DELETE FROM dbo.tbl_Catalogo_Parametros
WHERE Clave = 'AUD_GEO_TOLERANCIA_METROS';
GO

SELECT 'OK' AS Resultado;
GO
