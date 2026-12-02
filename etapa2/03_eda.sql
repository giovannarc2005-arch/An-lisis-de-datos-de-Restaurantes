-- =============================================================================
-- 03_eda.sql
-- Analisis exploratorio (EDA) sobre los datos SIN limpiar
-- (staging.food_inspections_raw).
--
-- Crea el esquema "eda" con una VISTA por cada consulta del analisis. Las
-- vistas se recalculan cada vez que se abren, asi que siempre reflejan la
-- carga actual.
--
-- Como ejecutarlo en DBeaver:
--   1. "Execute SQL Script" (Alt+X). Solo crea las vistas: tarda segundos.
--   2. En el Navegador de bases de datos, refrescar (F5) y abrir
--      <base> > Schemas > eda > Views. Doble clic en una vista > pestana "Data".
--      Las vistas con jsonb o expresiones regulares tardan algunos segundos.
--   3. Para pasar un resultado al documento: clic derecho sobre la vista >
--      "Export Data" > formato "Markdown" (o copiar desde la cuadricula).
--   SELECT * FROM eda.indice; lista todas las vistas con su descripcion.
--
-- Las conversiones de tipo usan las funciones seguras de 01_crear_staging.sql.
-- =============================================================================
DROP SCHEMA IF EXISTS eda CASCADE;
CREATE SCHEMA eda;
-- -----------------------------------------------------------------------------
-- 0. Dimensiones del conjunto de datos
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s0_dimensiones AS
SELECT  (SELECT COUNT(*) FROM staging.food_inspections_raw) AS filas,
        (SELECT COUNT(*) FROM information_schema.columns
          WHERE table_schema = 'staging' AND table_name = 'food_inspections_raw') AS columnas;
COMMENT ON VIEW eda.s0_dimensiones IS '0. Numero de filas y columnas cargadas.';
-- -----------------------------------------------------------------------------
-- 1a. Valores distintos y no nulos por columna; es_unica = todos los valores son distintos y no nulos.
-- -----------------------------------------------------------------------------
-- Se convierte cada fila a JSON para recorrer todas las columnas con una sola
-- consulta; la cadena vacia se trata como nulo.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s1a_valores_unicos AS
SELECT  j.key                                                      AS columna,
        COUNT(*)                                                   AS filas,
        COUNT(NULLIF(btrim(j.value), ''))                          AS no_nulos,
        COUNT(DISTINCT NULLIF(btrim(j.value), ''))                 AS distintos,
        COUNT(DISTINCT NULLIF(btrim(j.value), '')) = COUNT(*)      AS es_unica
FROM staging.food_inspections_raw r
CROSS JOIN LATERAL jsonb_each_text(to_jsonb(r)) AS j(key, value)
GROUP BY j.key
ORDER BY distintos DESC;
COMMENT ON VIEW eda.s1a_valores_unicos IS '1a. Valores distintos y no nulos por columna; es_unica = todos los valores son distintos y no nulos.';
-- -----------------------------------------------------------------------------
-- 1b. inspection_id repetidos (candidato a llave).
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s1b_ids_repetidos AS
SELECT  COUNT(*)                     AS ids_repetidos,
        COALESCE(SUM(veces - 1), 0)  AS filas_sobrantes
FROM (
    SELECT inspection_id, COUNT(*) AS veces
    FROM staging.food_inspections_raw
    GROUP BY inspection_id
    HAVING COUNT(*) > 1
) d;
COMMENT ON VIEW eda.s1b_ids_repetidos IS '1b. inspection_id repetidos (candidato a llave).';
-- -----------------------------------------------------------------------------
-- 2a. Fecha minima y maxima de inspeccion, fechas no validas y futuras.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s2a_rango_fechas AS
SELECT  MIN(staging.a_fecha(inspection_date))                         AS fecha_min,
        MAX(staging.a_fecha(inspection_date))                         AS fecha_max,
        COUNT(*) FILTER (WHERE inspection_date IS NOT NULL
                           AND staging.a_fecha(inspection_date) IS NULL) AS fechas_no_validas,
        COUNT(*) FILTER (WHERE staging.a_fecha(inspection_date) > CURRENT_DATE) AS fechas_futuras
FROM staging.food_inspections_raw;
COMMENT ON VIEW eda.s2a_rango_fechas IS '2a. Fecha minima y maxima de inspeccion, fechas no validas y futuras.';
-- -----------------------------------------------------------------------------
-- 2b. Numero de inspecciones por anio.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s2b_inspecciones_por_anio AS
SELECT  EXTRACT(YEAR FROM staging.a_fecha(inspection_date))::INT AS anio,
        COUNT(*)                                                AS inspecciones
FROM staging.food_inspections_raw
GROUP BY 1
ORDER BY 1;
COMMENT ON VIEW eda.s2b_inspecciones_por_anio IS '2b. Numero de inspecciones por anio.';
-- -----------------------------------------------------------------------------
-- 3. Minimo, maximo, promedio y desviacion estandar de los atributos numericos (y del numero de violaciones).
-- -----------------------------------------------------------------------------
-- inspection_id y license_num son identificadores: sus estadisticas solo
-- sirven para detectar valores atipicos (p. ej. licencia 0), no tienen
-- significado aritmetico.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s3_estadisticas_numericas AS
SELECT 'inspection_id' AS atributo,
       MIN(v) AS minimo, MAX(v) AS maximo, ROUND(AVG(v), 4) AS promedio,
       ROUND(STDDEV(v), 4) AS desv_est, COUNT(v) AS n
FROM (SELECT staging.a_entero(inspection_id)::NUMERIC AS v FROM staging.food_inspections_raw) t
UNION ALL
SELECT 'license_num',
       MIN(v), MAX(v), ROUND(AVG(v), 4), ROUND(STDDEV(v), 4), COUNT(v)
FROM (SELECT staging.a_entero(license_num)::NUMERIC AS v FROM staging.food_inspections_raw) t
UNION ALL
SELECT 'latitude',
       MIN(v), MAX(v), ROUND(AVG(v), 6), ROUND(STDDEV(v), 6), COUNT(v)
FROM (SELECT staging.a_numerico(latitude) AS v FROM staging.food_inspections_raw) t
UNION ALL
SELECT 'longitude',
       MIN(v), MAX(v), ROUND(AVG(v), 6), ROUND(STDDEV(v), 6), COUNT(v)
FROM (SELECT staging.a_numerico(longitude) AS v FROM staging.food_inspections_raw) t
UNION ALL
-- Atributo derivado: numero de violaciones citadas en cada inspeccion.
-- Cada violacion empieza con "<numero>. " y se separan con " | ".
SELECT 'num_violaciones (derivado)',
       MIN(v), MAX(v), ROUND(AVG(v), 4), ROUND(STDDEV(v), 4), COUNT(v)
FROM (
    SELECT (SELECT COUNT(*)
            FROM regexp_matches(COALESCE(violations, ''), '(^|\| )([0-9]+)\. ', 'g'))::NUMERIC AS v
    FROM staging.food_inspections_raw
) t;
COMMENT ON VIEW eda.s3_estadisticas_numericas IS '3. Minimo, maximo, promedio y desviacion estandar de los atributos numericos (y del numero de violaciones).';
-- -----------------------------------------------------------------------------
-- 4a. Filas identicas en todas las columnas.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s4a_filas_identicas AS
SELECT  COUNT(*)                     AS grupos_duplicados,
        COALESCE(SUM(veces - 1), 0)  AS filas_sobrantes
FROM (
    SELECT COUNT(*) AS veces
    FROM staging.food_inspections_raw r
    GROUP BY r.*
    HAVING COUNT(*) > 1
) d;
COMMENT ON VIEW eda.s4a_filas_identicas IS '4a. Filas identicas en todas las columnas.';
-- -----------------------------------------------------------------------------
-- 4b. Misma licencia, fecha, tipo y resultado con distinto inspection_id.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s4b_posibles_reportes_duplicados AS
SELECT  COUNT(*)                     AS grupos,
        COALESCE(SUM(veces - 1), 0)  AS filas_posiblemente_duplicadas
FROM (
    SELECT COUNT(DISTINCT inspection_id) AS veces
    FROM staging.food_inspections_raw
    WHERE staging.a_entero(license_num) > 0
    GROUP BY staging.a_entero(license_num),
             staging.a_fecha(inspection_date),
             upper(staging.limpia_texto(inspection_type)),
             upper(staging.limpia_texto(results))
    HAVING COUNT(DISTINCT inspection_id) > 1
) d;
COMMENT ON VIEW eda.s4b_posibles_reportes_duplicados IS '4b. Misma licencia, fecha, tipo y resultado con distinto inspection_id.';
-- -----------------------------------------------------------------------------
-- 4c. Un mismo valor categorico escrito de varias formas (mayusculas/espacios).
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s4c_variantes_categoricas AS
WITH valores AS (
    SELECT 'facility_type' AS columna, facility_type AS valor FROM staging.food_inspections_raw
    UNION ALL SELECT 'inspection_type', inspection_type FROM staging.food_inspections_raw
    UNION ALL SELECT 'risk',            risk            FROM staging.food_inspections_raw
    UNION ALL SELECT 'results',         results         FROM staging.food_inspections_raw
    UNION ALL SELECT 'city',            city            FROM staging.food_inspections_raw
    UNION ALL SELECT 'state',           state           FROM staging.food_inspections_raw
)
SELECT  columna,
        upper(staging.limpia_texto(valor))               AS valor_normalizado,
        COUNT(DISTINCT valor)                            AS variantes,
        string_agg(DISTINCT '"' || valor || '"', ', ')   AS formas_encontradas,
        COUNT(*)                                         AS registros
FROM valores
WHERE staging.limpia_texto(valor) IS NOT NULL
GROUP BY columna, upper(staging.limpia_texto(valor))
HAVING COUNT(DISTINCT valor) > 1
ORDER BY columna, registros DESC;
COMMENT ON VIEW eda.s4c_variantes_categoricas IS '4c. Un mismo valor categorico escrito de varias formas (mayusculas/espacios).';
-- -----------------------------------------------------------------------------
-- 4d. Valores distintos antes y despues de normalizar mayusculas y espacios.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s4d_resumen_variantes AS
WITH valores AS (
    SELECT 'facility_type' AS columna, facility_type AS valor FROM staging.food_inspections_raw
    UNION ALL SELECT 'inspection_type', inspection_type FROM staging.food_inspections_raw
    UNION ALL SELECT 'risk',            risk            FROM staging.food_inspections_raw
    UNION ALL SELECT 'results',         results         FROM staging.food_inspections_raw
    UNION ALL SELECT 'city',            city            FROM staging.food_inspections_raw
    UNION ALL SELECT 'state',           state           FROM staging.food_inspections_raw
    UNION ALL SELECT 'dba_name',        dba_name        FROM staging.food_inspections_raw
    UNION ALL SELECT 'aka_name',        aka_name        FROM staging.food_inspections_raw
    UNION ALL SELECT 'address',         address         FROM staging.food_inspections_raw
)
SELECT  columna,
        COUNT(DISTINCT valor)                              AS distintos_originales,
        COUNT(DISTINCT upper(staging.limpia_texto(valor))) AS distintos_normalizados
FROM valores
GROUP BY columna
ORDER BY columna;
COMMENT ON VIEW eda.s4d_resumen_variantes IS '4d. Valores distintos antes y despues de normalizar mayusculas y espacios.';
-- -----------------------------------------------------------------------------
-- 5a. Coincidencia entre location y latitude/longitude.
-- -----------------------------------------------------------------------------
-- location se publica como "(lat, lon)" o como "POINT (lon lat)". Se extraen
-- los dos numeros y se comparan contra latitude/longitude.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s5a_location_vs_coordenadas AS
WITH loc AS (
    SELECT  staging.a_numerico(latitude)  AS lat,
            staging.a_numerico(longitude) AS lon,
            CASE
              WHEN location ~ '^\s*POINT' THEN
                   staging.a_numerico((regexp_match(location, '\(\s*(-?[0-9.]+)\s+(-?[0-9.]+)\s*\)'))[2])
              ELSE staging.a_numerico((regexp_match(location, '\(\s*(-?[0-9.]+)\s*,\s*(-?[0-9.]+)\s*\)'))[1])
            END AS loc_lat,
            CASE
              WHEN location ~ '^\s*POINT' THEN
                   staging.a_numerico((regexp_match(location, '\(\s*(-?[0-9.]+)\s+(-?[0-9.]+)\s*\)'))[1])
              ELSE staging.a_numerico((regexp_match(location, '\(\s*(-?[0-9.]+)\s*,\s*(-?[0-9.]+)\s*\)'))[2])
            END AS loc_lon
    FROM staging.food_inspections_raw
)
SELECT  COUNT(*) FILTER (WHERE lat IS NOT NULL AND loc_lat IS NOT NULL)          AS ambos_presentes,
        COUNT(*) FILTER (WHERE ABS(lat - loc_lat) < 1e-6
                           AND ABS(lon - loc_lon) < 1e-6)                        AS coinciden,
        COUNT(*) FILTER (WHERE ABS(lat - loc_lat) >= 1e-6
                            OR ABS(lon - loc_lon) >= 1e-6)                       AS no_coinciden,
        COUNT(*) FILTER (WHERE lat IS NULL AND loc_lat IS NOT NULL)              AS solo_location,
        COUNT(*) FILTER (WHERE lat IS NOT NULL AND loc_lat IS NULL)              AS solo_lat_lon
FROM loc;
COMMENT ON VIEW eda.s5a_location_vs_coordenadas IS '5a. Coincidencia entre location y latitude/longitude.';
-- -----------------------------------------------------------------------------
-- 5b. Porcentaje de registros con city = CHICAGO y state = IL.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s5b_columnas_casi_constantes AS
SELECT  'city = CHICAGO (sin importar mayusculas)' AS criterio,
        ROUND(100.0 * COUNT(*) FILTER (WHERE upper(staging.limpia_texto(city)) = 'CHICAGO')
              / NULLIF(COUNT(*), 0), 2) AS porcentaje
FROM staging.food_inspections_raw
UNION ALL
SELECT  'state = IL',
        ROUND(100.0 * COUNT(*) FILTER (WHERE upper(staging.limpia_texto(state)) = 'IL')
              / NULLIF(COUNT(*), 0), 2)
FROM staging.food_inspections_raw;
COMMENT ON VIEW eda.s5b_columnas_casi_constantes IS '5b. Porcentaje de registros con city = CHICAGO y state = IL.';
-- -----------------------------------------------------------------------------
-- 5c. Cuantas veces aka_name es igual a dba_name.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s5c_aka_vs_dba AS
SELECT  COUNT(*) FILTER (WHERE upper(staging.limpia_texto(aka_name)) =  upper(staging.limpia_texto(dba_name))) AS aka_igual_dba,
        COUNT(*) FILTER (WHERE upper(staging.limpia_texto(aka_name)) <> upper(staging.limpia_texto(dba_name))) AS aka_distinto_dba,
        COUNT(*) FILTER (WHERE staging.limpia_texto(aka_name) IS NULL)                                         AS aka_nulo
FROM staging.food_inspections_raw;
COMMENT ON VIEW eda.s5c_aka_vs_dba IS '5c. Cuantas veces aka_name es igual a dba_name.';
-- -----------------------------------------------------------------------------
-- 6a. Distribucion de risk.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s6a_dist_risk AS
SELECT risk, COUNT(*) AS registros,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS porcentaje
FROM staging.food_inspections_raw GROUP BY risk ORDER BY registros DESC;
COMMENT ON VIEW eda.s6a_dist_risk IS '6a. Distribucion de risk.';
-- -----------------------------------------------------------------------------
-- 6b. Distribucion de results.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s6b_dist_results AS
SELECT results, COUNT(*) AS registros,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS porcentaje
FROM staging.food_inspections_raw GROUP BY results ORDER BY registros DESC;
COMMENT ON VIEW eda.s6b_dist_results IS '6b. Distribucion de results.';
-- -----------------------------------------------------------------------------
-- 6c. Distribucion de inspection_type (numero de filas = numero de categorias).
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s6c_dist_inspection_type AS
SELECT inspection_type, COUNT(*) AS registros,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS porcentaje
FROM staging.food_inspections_raw GROUP BY inspection_type ORDER BY registros DESC;
COMMENT ON VIEW eda.s6c_dist_inspection_type IS '6c. Distribucion de inspection_type (numero de filas = numero de categorias).';
-- -----------------------------------------------------------------------------
-- 6d. Distribucion de facility_type (numero de filas = numero de categorias).
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s6d_dist_facility_type AS
SELECT facility_type, COUNT(*) AS registros,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS porcentaje
FROM staging.food_inspections_raw GROUP BY facility_type ORDER BY registros DESC;
COMMENT ON VIEW eda.s6d_dist_facility_type IS '6d. Distribucion de facility_type (numero de filas = numero de categorias).';
-- -----------------------------------------------------------------------------
-- 6e. Distribucion de city.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s6e_dist_city AS
SELECT city, COUNT(*) AS registros
FROM staging.food_inspections_raw GROUP BY city ORDER BY registros DESC;
COMMENT ON VIEW eda.s6e_dist_city IS '6e. Distribucion de city.';
-- -----------------------------------------------------------------------------
-- 6f. Distribucion de state.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s6f_dist_state AS
SELECT state, COUNT(*) AS registros
FROM staging.food_inspections_raw GROUP BY state ORDER BY registros DESC;
COMMENT ON VIEW eda.s6f_dist_state IS '6f. Distribucion de state.';
-- -----------------------------------------------------------------------------
-- 6g. Distribucion de zip (numero de filas = numero de codigos postales).
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s6g_dist_zip AS
SELECT zip, COUNT(*) AS registros
FROM staging.food_inspections_raw GROUP BY zip ORDER BY registros DESC;
COMMENT ON VIEW eda.s6g_dist_zip IS '6g. Distribucion de zip (numero de filas = numero de codigos postales).';
-- -----------------------------------------------------------------------------
-- 6h. Veces que se cita cada codigo de violacion.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s6h_dist_codigo_violacion AS
SELECT  m[2]::INT  AS codigo_violacion,
        COUNT(*)   AS veces_citada
FROM staging.food_inspections_raw r
CROSS JOIN LATERAL regexp_matches(COALESCE(r.violations, ''), '(^|\| )([0-9]+)\. ', 'g') AS m
GROUP BY 1
ORDER BY veces_citada DESC;
COMMENT ON VIEW eda.s6h_dist_codigo_violacion IS '6h. Veces que se cita cada codigo de violacion.';
-- -----------------------------------------------------------------------------
-- 7. Valores nulos (NULL o cadena vacia) por columna.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s7_nulos AS
SELECT  j.key                                                        AS columna,
        COUNT(*) FILTER (WHERE NULLIF(btrim(j.value), '') IS NULL)   AS nulos,
        ROUND(100.0 * COUNT(*) FILTER (WHERE NULLIF(btrim(j.value), '') IS NULL)
              / COUNT(*), 2)                                         AS porcentaje
FROM staging.food_inspections_raw r
CROSS JOIN LATERAL jsonb_each_text(to_jsonb(r)) AS j(key, value)
GROUP BY j.key
ORDER BY nulos DESC;
COMMENT ON VIEW eda.s7_nulos IS '7. Valores nulos (NULL o cadena vacia) por columna.';
-- -----------------------------------------------------------------------------
-- 8a. Valores que no se pueden convertir a su tipo esperado; licencias = 0; zip invalidos.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8a_conversion_de_tipos AS
SELECT 'inspection_id no entero' AS problema, COUNT(*) AS registros
FROM staging.food_inspections_raw
WHERE inspection_id IS NOT NULL AND staging.a_entero(inspection_id) IS NULL
UNION ALL
SELECT 'license_num no entero', COUNT(*)
FROM staging.food_inspections_raw
WHERE license_num IS NOT NULL AND staging.a_entero(license_num) IS NULL
UNION ALL
SELECT 'license_num = 0 (licencia no valida)', COUNT(*)
FROM staging.food_inspections_raw
WHERE staging.a_entero(license_num) = 0
UNION ALL
SELECT 'zip que no tiene 5 digitos', COUNT(*)
FROM staging.food_inspections_raw
WHERE zip IS NOT NULL AND btrim(zip) !~ '^[0-9]{5}(\.0+)?$'
UNION ALL
SELECT 'latitude/longitude no numericas', COUNT(*)
FROM staging.food_inspections_raw
WHERE (latitude IS NOT NULL AND staging.a_numerico(latitude) IS NULL)
   OR (longitude IS NOT NULL AND staging.a_numerico(longitude) IS NULL);
COMMENT ON VIEW eda.s8a_conversion_de_tipos IS '8a. Valores que no se pueden convertir a su tipo esperado; licencias = 0; zip invalidos.';
-- -----------------------------------------------------------------------------
-- 8b. Coordenadas fuera de la caja aproximada de Chicago (lat 41.6-42.1, lon -88.0 a -87.5).
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8b_coordenadas_fuera_de_rango AS
SELECT  COUNT(*) AS registros_fuera_de_rango
FROM staging.food_inspections_raw
WHERE staging.a_numerico(latitude)  NOT BETWEEN 41.6 AND 42.1
   OR staging.a_numerico(longitude) NOT BETWEEN -88.0 AND -87.5;
COMMENT ON VIEW eda.s8b_coordenadas_fuera_de_rango IS '8b. Coordenadas fuera de la caja aproximada de Chicago (lat 41.6-42.1, lon -88.0 a -87.5).';
-- -----------------------------------------------------------------------------
-- 8c. city Chicago con state distinto de IL.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8c_chicago_fuera_de_il AS
SELECT  state, city, COUNT(*) AS registros
FROM staging.food_inspections_raw
WHERE upper(staging.limpia_texto(state)) IS DISTINCT FROM 'IL'
  AND upper(staging.limpia_texto(city)) ~ '^C?C?H?CHICAGO(CHICAGO|I|\.|,)?$'
GROUP BY state, city
ORDER BY registros DESC;
COMMENT ON VIEW eda.s8c_chicago_fuera_de_il IS '8c. city Chicago con state distinto de IL.';
-- -----------------------------------------------------------------------------
-- 8d. Inspecciones con y sin violaciones por resultado.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8d_resultado_vs_violaciones AS
SELECT  results,
        COUNT(*) FILTER (WHERE staging.limpia_texto(violations) IS NULL)     AS sin_violaciones,
        COUNT(*) FILTER (WHERE staging.limpia_texto(violations) IS NOT NULL) AS con_violaciones
FROM staging.food_inspections_raw
GROUP BY results
ORDER BY results;
COMMENT ON VIEW eda.s8d_resultado_vs_violaciones IS '8d. Inspecciones con y sin violaciones por resultado.';
-- -----------------------------------------------------------------------------
-- 8e. Licencias con varios nombres, tipos, direcciones o riesgos.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8e_licencia_con_varios_valores AS
SELECT  COUNT(*) FILTER (WHERE n_nombres   > 1) AS licencias_con_varios_dba_name,
        COUNT(*) FILTER (WHERE n_tipos     > 1) AS licencias_con_varios_facility_type,
        COUNT(*) FILTER (WHERE n_dirs      > 1) AS licencias_con_varias_direcciones,
        COUNT(*) FILTER (WHERE n_riesgos   > 1) AS licencias_con_varios_risk,
        COUNT(*)                                AS licencias_totales
FROM (
    SELECT  staging.a_entero(license_num)                         AS lic,
            COUNT(DISTINCT upper(staging.limpia_texto(dba_name)))      AS n_nombres,
            COUNT(DISTINCT upper(staging.limpia_texto(facility_type))) AS n_tipos,
            COUNT(DISTINCT upper(staging.limpia_texto(address)))       AS n_dirs,
            COUNT(DISTINCT upper(staging.limpia_texto(risk)))          AS n_riesgos
    FROM staging.food_inspections_raw
    WHERE staging.a_entero(license_num) > 0
    GROUP BY 1
) t;
COMMENT ON VIEW eda.s8e_licencia_con_varios_valores IS '8e. Licencias con varios nombres, tipos, direcciones o riesgos.';
-- -----------------------------------------------------------------------------
-- 8f. Direcciones con mas de un par de coordenadas.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8f_direccion_con_varias_coordenadas AS
SELECT COUNT(*) AS direcciones_con_varias_coordenadas
FROM (
    SELECT upper(staging.limpia_texto(address))
    FROM staging.food_inspections_raw
    WHERE latitude IS NOT NULL
    GROUP BY 1
    HAVING COUNT(DISTINCT (latitude, longitude)) > 1
) t;
COMMENT ON VIEW eda.s8f_direccion_con_varias_coordenadas IS '8f. Direcciones con mas de un par de coordenadas.';
-- -----------------------------------------------------------------------------
-- 8g. Rango de codigos de violacion antes y despues del 1-jul-2018.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8g_codigos_por_periodo AS
SELECT  CASE WHEN staging.a_fecha(r.inspection_date) < DATE '2018-07-01'
             THEN 'antes de 2018-07-01' ELSE 'desde 2018-07-01' END AS periodo,
        MIN(m[2]::INT)              AS codigo_min,
        MAX(m[2]::INT)              AS codigo_max,
        COUNT(DISTINCT m[2]::INT)   AS codigos_distintos,
        COUNT(*)                    AS violaciones_citadas
FROM staging.food_inspections_raw r
CROSS JOIN LATERAL regexp_matches(COALESCE(r.violations, ''), '(^|\| )([0-9]+)\. ', 'g') AS m
WHERE staging.a_fecha(r.inspection_date) IS NOT NULL
GROUP BY 1
ORDER BY 1;
COMMENT ON VIEW eda.s8g_codigos_por_periodo IS '8g. Rango de codigos de violacion antes y despues del 1-jul-2018.';
-- -----------------------------------------------------------------------------
-- 8h. Codigos de violacion con mas de una descripcion, por periodo.
-- La descripcion es el texto entre "<codigo>. " y " - Comments:" (o el
-- separador " | " si no hay comentarios).
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8h_codigo_con_varias_descripciones AS
WITH v AS (
    SELECT  btrim(x)                                                        AS violacion,
            staging.a_fecha(r.inspection_date) < DATE '2018-07-01'          AS antes_2018
    FROM staging.food_inspections_raw r
    CROSS JOIN LATERAL regexp_split_to_table(r.violations, '\s\|\s') AS x
    WHERE r.violations IS NOT NULL
)
SELECT  CASE WHEN antes_2018 THEN 'antes de 2018-07-01' ELSE 'desde 2018-07-01' END AS periodo,
        COUNT(*)                                       AS codigos,
        COUNT(*) FILTER (WHERE descripciones > 1)      AS codigos_con_varias_descripciones
FROM (
    SELECT  antes_2018,
            substring(violacion FROM '^([0-9]+)\.')                                   AS codigo,
            COUNT(DISTINCT upper(btrim(regexp_replace(split_part(violacion, ' - Comments:', 1),
                                                       '^[0-9]+\.\s*', ''))))     AS descripciones
    FROM v
    WHERE violacion ~ '^[0-9]+\.'
      AND antes_2018 IS NOT NULL
    GROUP BY 1, 2
) t
GROUP BY 1
ORDER BY 1;
COMMENT ON VIEW eda.s8h_codigo_con_varias_descripciones IS '8h. Codigos de violacion con mas de una descripcion, por periodo.';
-- -----------------------------------------------------------------------------
-- 8i. Valores de risk fuera de los niveles 1-3.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8i_risk_fuera_de_niveles AS
SELECT risk, COUNT(*) AS registros
FROM staging.food_inspections_raw
WHERE upper(staging.limpia_texto(risk)) IS NULL
   OR upper(staging.limpia_texto(risk)) !~ '^RISK [123] '
GROUP BY risk
ORDER BY registros DESC;
COMMENT ON VIEW eda.s8i_risk_fuera_de_niveles IS '8i. Valores de risk fuera de los niveles 1-3.';
-- -----------------------------------------------------------------------------
-- 8j. Registros sin fecha valida, sin resultado o sin nombre.
-- -----------------------------------------------------------------------------
CREATE VIEW eda.s8j_registros_incompletos AS
SELECT  COUNT(*) FILTER (WHERE staging.a_fecha(inspection_date) IS NULL) AS sin_fecha_valida,
        COUNT(*) FILTER (WHERE staging.limpia_texto(results) IS NULL)    AS sin_resultado,
        COUNT(*) FILTER (WHERE staging.limpia_texto(dba_name) IS NULL)   AS sin_dba_name
FROM staging.food_inspections_raw;
COMMENT ON VIEW eda.s8j_registros_incompletos IS '8j. Registros sin fecha valida, sin resultado o sin nombre.';
-- -----------------------------------------------------------------------------
-- Indice de las vistas del EDA
-- -----------------------------------------------------------------------------
CREATE VIEW eda.indice AS
SELECT  c.relname                 AS vista,
        obj_description(c.oid)    AS descripcion
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'eda' AND c.relkind = 'v' AND c.relname <> 'indice'
ORDER BY c.relname;
SELECT * FROM eda.indice;
