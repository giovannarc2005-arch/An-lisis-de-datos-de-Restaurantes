-- =============================================================================
-- 05_verificacion.sql
-- Comprueba el resultado de la limpieza (staging.inspecciones_limpias).
-- Crea vistas eda.v1 ... eda.v7 en el mismo esquema que el EDA.
--
-- Como ejecutarlo en DBeaver: "Execute SQL Script" (Alt+X). La ultima consulta
-- muestra V1, que debe tener diferencia_debe_ser_0 = 0. Las demas vistas se
-- abren desde el Navegador (Schemas > eda > Views).
-- Requisito: haber ejecutado 03_eda.sql (crea el esquema eda) y 04_limpieza.sql.
-- =============================================================================
-- -----------------------------------------------------------------------------
-- V1. Filas: raw = limpias + descartadas (diferencia debe ser 0).
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS eda.v1_conteo_filas;
CREATE VIEW eda.v1_conteo_filas AS
SELECT  (SELECT COUNT(*) FROM staging.food_inspections_raw)   AS raw,
        (SELECT COUNT(*) FROM staging.inspecciones_limpias)   AS limpias,
        (SELECT COUNT(*) FROM staging.registros_descartados)  AS descartadas,
        (SELECT COUNT(*) FROM staging.food_inspections_raw)
          - (SELECT COUNT(*) FROM staging.inspecciones_limpias)
          - (SELECT COUNT(*) FROM staging.registros_descartados) AS diferencia_debe_ser_0;
COMMENT ON VIEW eda.v1_conteo_filas IS 'V1. Filas: raw = limpias + descartadas (diferencia debe ser 0).';
-- -----------------------------------------------------------------------------
-- V2. Nulos por columna despues de la limpieza.
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS eda.v2_nulos_limpia;
CREATE VIEW eda.v2_nulos_limpia AS
SELECT  j.key                                            AS columna,
        COUNT(*) FILTER (WHERE j.value IS NULL)          AS nulos,
        ROUND(100.0 * COUNT(*) FILTER (WHERE j.value IS NULL) / COUNT(*), 2) AS porcentaje
FROM staging.inspecciones_limpias l
CROSS JOIN LATERAL jsonb_each_text(to_jsonb(l)) AS j(key, value)
GROUP BY j.key
ORDER BY nulos DESC;
COMMENT ON VIEW eda.v2_nulos_limpia IS 'V2. Nulos por columna despues de la limpieza.';
-- -----------------------------------------------------------------------------
-- V3. Categorias distintas despues de la limpieza.
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS eda.v3_categorias_limpia;
CREATE VIEW eda.v3_categorias_limpia AS
SELECT  COUNT(DISTINCT facility_type)   AS facility_type,
        COUNT(DISTINCT inspection_type) AS inspection_type,
        COUNT(DISTINCT risk)            AS risk,
        COUNT(DISTINCT results)         AS results,
        COUNT(DISTINCT city)            AS city,
        COUNT(DISTINCT state)           AS state,
        COUNT(DISTINCT zip)             AS zip
FROM staging.inspecciones_limpias;
COMMENT ON VIEW eda.v3_categorias_limpia IS 'V3. Categorias distintas despues de la limpieza.';
-- -----------------------------------------------------------------------------
-- V4. Rango de fechas y coordenadas despues de la limpieza.
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS eda.v4_rangos_limpia;
CREATE VIEW eda.v4_rangos_limpia AS
SELECT  MIN(inspection_date) AS fecha_min, MAX(inspection_date) AS fecha_max,
        MIN(latitude)  AS lat_min, MAX(latitude)  AS lat_max,
        MIN(longitude) AS lon_min, MAX(longitude) AS lon_max
FROM staging.inspecciones_limpias;
COMMENT ON VIEW eda.v4_rangos_limpia IS 'V4. Rango de fechas y coordenadas despues de la limpieza.';
-- -----------------------------------------------------------------------------
-- V5. city despues de la correccion.
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS eda.v5_city_limpia;
CREATE VIEW eda.v5_city_limpia AS
SELECT city, COUNT(*) AS registros
FROM staging.inspecciones_limpias
GROUP BY city
ORDER BY registros DESC;
COMMENT ON VIEW eda.v5_city_limpia IS 'V5. city despues de la correccion.';
-- -----------------------------------------------------------------------------
-- V6. risk y risk_nivel.
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS eda.v6_risk_limpia;
CREATE VIEW eda.v6_risk_limpia AS
SELECT risk, risk_nivel, COUNT(*) AS registros
FROM staging.inspecciones_limpias
GROUP BY risk, risk_nivel
ORDER BY risk_nivel NULLS LAST, risk;
COMMENT ON VIEW eda.v6_risk_limpia IS 'V6. risk y risk_nivel.';
-- -----------------------------------------------------------------------------
-- V7. results despues de la limpieza.
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS eda.v7_results_limpia;
CREATE VIEW eda.v7_results_limpia AS
SELECT results, COUNT(*) AS registros
FROM staging.inspecciones_limpias
GROUP BY results
ORDER BY registros DESC;
COMMENT ON VIEW eda.v7_results_limpia IS 'V7. results despues de la limpieza.';
SELECT * FROM eda.v1_conteo_filas;
