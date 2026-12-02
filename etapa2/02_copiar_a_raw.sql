-- =============================================================================
-- 02_copiar_a_raw.sql
-- Copia lo importado en staging.carga_csv a staging.food_inspections_raw
-- (nombres de columna sin espacios) y revisa que la importacion haya salido
-- bien.
--
-- Requisito: haber importado el CSV en staging.carga_csv con el asistente de
-- DBeaver (pasos en docs/ETAPA_2.md, seccion "Pasos para la carga").
--
-- Como ejecutarlo en DBeaver: "Execute SQL Script" (Alt+X). La ultima consulta
-- muestra el control de calidad de la carga: ninguna fila debe decir REVISAR
-- (AVISO = menos del 0.1 % de filas; son errores del origen, no de la carga).
-- =============================================================================

TRUNCATE staging.food_inspections_raw;

INSERT INTO staging.food_inspections_raw (
    inspection_id, dba_name, aka_name, license_num, facility_type, risk,
    address, city, state, zip, inspection_date, inspection_type, results,
    violations, latitude, longitude, location)
SELECT  "Inspection ID", "DBA Name", "AKA Name", "License #", "Facility Type", "Risk",
        "Address", "City", "State", "Zip", "Inspection Date", "Inspection Type", "Results",
        "Violations", "Latitude", "Longitude", "Location"
FROM staging.carga_csv;

ANALYZE staging.food_inspections_raw;

-- -----------------------------------------------------------------------------
-- Control de calidad de la importacion.
-- Si el asistente de importacion leyo mal el CSV (delimitador, comillas o
-- saltos de linea dentro de "Violations"), las columnas quedan desalineadas:
-- aparecen ids que no son numeros, fechas que no son fechas, etc.
-- -----------------------------------------------------------------------------
WITH c AS (
    SELECT  COUNT(*)                                                                    AS filas,
            COUNT(*) FILTER (WHERE inspection_id = 'Inspection ID')                     AS encabezado_como_dato,
            COUNT(*) FILTER (WHERE inspection_id IS NOT NULL
                               AND btrim(inspection_id) !~ '^[0-9]+$')                  AS id_no_numerico,
            COUNT(*) FILTER (WHERE inspection_date IS NOT NULL
                               AND staging.a_fecha(inspection_date) IS NULL)            AS fecha_no_valida,
            COUNT(*) FILTER (WHERE latitude IS NOT NULL AND btrim(latitude) <> ''
                               AND staging.a_numerico(latitude) IS NULL)                AS latitud_no_numerica,
            COUNT(*) FILTER (WHERE location IS NOT NULL AND btrim(location) <> ''
                               AND location !~ '^\s*(\(|POINT)')                        AS location_mal_formada
    FROM staging.food_inspections_raw
)
SELECT 'Filas importadas (comparar con el total del portal)' AS control,
       filas::TEXT AS valor,
       CASE WHEN filas >= 5000 THEN 'OK' ELSE 'REVISAR: tabla vacia o incompleta' END AS estado
FROM c
UNION ALL
SELECT 'Encabezado importado como si fuera una fila', encabezado_como_dato::TEXT,
       CASE WHEN encabezado_como_dato = 0 THEN 'OK'
            ELSE 'REVISAR: marcar "Header position: top" al importar' END
FROM c
UNION ALL
SELECT 'Inspection ID que no es numero', id_no_numerico::TEXT,
       CASE WHEN id_no_numerico = 0 THEN 'OK'
            ELSE 'REVISAR: columnas desalineadas (comillas o saltos de linea)' END
FROM c
UNION ALL
SELECT 'Inspection Date que no es fecha', fecha_no_valida::TEXT,
       CASE WHEN fecha_no_valida = 0 THEN 'OK'
            WHEN fecha_no_valida <= 0.001 * filas THEN 'AVISO: pocos casos; se documentan en el EDA'
            ELSE 'REVISAR: columnas desalineadas o formato de fecha distinto' END
FROM c
UNION ALL
SELECT 'Latitude que no es numero', latitud_no_numerica::TEXT,
       CASE WHEN latitud_no_numerica = 0 THEN 'OK'
            WHEN latitud_no_numerica <= 0.001 * filas THEN 'AVISO: pocos casos; se documentan en el EDA'
            ELSE 'REVISAR: columnas desalineadas' END
FROM c
UNION ALL
SELECT 'Location con formato inesperado', location_mal_formada::TEXT,
       CASE WHEN location_mal_formada = 0 THEN 'OK'
            WHEN location_mal_formada <= 0.001 * filas THEN 'AVISO: pocos casos; se documentan en el EDA'
            ELSE 'REVISAR: columnas desalineadas' END
FROM c;
