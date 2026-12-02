-- =============================================================================
-- 04_limpieza.sql
-- Limpieza de staging.food_inspections_raw -> staging.inspecciones_limpias
--
-- Reglas aplicadas (cada una responde a un hallazgo de 03_eda.sql):
--   1. Tipos: inspection_id y license_num -> BIGINT, inspection_date -> DATE,
--      latitude/longitude -> NUMERIC, zip -> TEXT de 5 digitos.
--   2. Texto: se quitan espacios al inicio/fin, se colapsan espacios multiples,
--      la cadena vacia pasa a NULL y los campos categoricos y nombres se pasan a
--      MAYUSCULAS para unificar variantes ("Restaurant" / "RESTAURANT").
--   3. license_num = 0 -> NULL (0 no es un numero de licencia valido).
--   4. city: variantes con error de captura de CHICAGO (p. ej. "CCHICAGO")
--      -> "CHICAGO". No se tocan ciudades distintas como "CHICAGO HEIGHTS".
--   5. risk: se separa en risk_nivel (1, 2, 3) y se conserva el texto.
--      "All" no corresponde a ningun nivel -> risk_nivel NULL.
--   6. location se elimina por ser redundante con latitude/longitude; antes se
--      usa para rellenar latitude/longitude cuando estas vienen vacias.
--   7. Fechas posteriores al dia de la carga -> NULL. Coordenadas fuera de
--      la caja aproximada de Chicago (lat 41.6 a 42.1, lon -88.0 a -87.5),
--      como (0, 0) -> NULL (se anulan latitud y longitud juntas).
--   8. Registros sin inspection_id valido se descartan; si un inspection_id se
--      repite se conserva una sola fila (la que tiene mas campos llenos).
--      Todo lo descartado queda en staging.registros_descartados.
--
-- Como ejecutarlo en DBeaver: "Execute SQL Script" (Alt+X). La ultima consulta
-- muestra el resumen: filas en raw, filas limpias y filas descartadas por motivo.
-- =============================================================================

SET client_min_messages = warning;

DROP TABLE IF EXISTS staging.inspecciones_limpias;
DROP TABLE IF EXISTS staging.registros_descartados;

-- -----------------------------------------------------------------------------
-- Paso 1. Conversion de tipos y normalizacion de texto
-- -----------------------------------------------------------------------------
CREATE TEMP TABLE tmp_convertidas AS
WITH base AS (
    SELECT  r.*,
            -- coordenadas contenidas en "location" (dos formatos posibles)
            CASE
              WHEN r.location ~ '^\s*POINT' THEN
                   staging.a_numerico((regexp_match(r.location, '\(\s*(-?[0-9.]+)\s+(-?[0-9.]+)\s*\)'))[2])
              ELSE staging.a_numerico((regexp_match(r.location, '\(\s*(-?[0-9.]+)\s*,\s*(-?[0-9.]+)\s*\)'))[1])
            END AS loc_lat,
            CASE
              WHEN r.location ~ '^\s*POINT' THEN
                   staging.a_numerico((regexp_match(r.location, '\(\s*(-?[0-9.]+)\s+(-?[0-9.]+)\s*\)'))[1])
              ELSE staging.a_numerico((regexp_match(r.location, '\(\s*(-?[0-9.]+)\s*,\s*(-?[0-9.]+)\s*\)'))[2])
            END AS loc_lon
    FROM staging.food_inspections_raw r
)
SELECT
    staging.a_entero(inspection_id)                         AS inspection_id,
    upper(staging.limpia_texto(dba_name))                   AS dba_name,
    upper(staging.limpia_texto(aka_name))                   AS aka_name,
    NULLIF(staging.a_entero(license_num), 0)                AS license_num,
    upper(staging.limpia_texto(facility_type))              AS facility_type,
    upper(staging.limpia_texto(risk))                       AS risk,
    (regexp_match(upper(risk), 'RISK\s*([123])'))[1]::SMALLINT AS risk_nivel,
    upper(staging.limpia_texto(address))                    AS address,
    CASE
      WHEN upper(staging.limpia_texto(city)) ~ '^C?C?H?CHICAGO(CHICAGO|I|\.|,)?$' THEN 'CHICAGO'
      ELSE upper(staging.limpia_texto(city))
    END                                                     AS city,
    upper(staging.limpia_texto(state))                      AS state,
    substring(btrim(zip) FROM '^([0-9]{5})(\.0+)?$')        AS zip,
    CASE WHEN staging.a_fecha(inspection_date) <= CURRENT_DATE
         THEN staging.a_fecha(inspection_date) END          AS inspection_date,
    upper(staging.limpia_texto(inspection_type))            AS inspection_type,
    upper(staging.limpia_texto(results))                    AS results,
    NULLIF(btrim(violations), '')                           AS violations,
    CASE WHEN COALESCE(staging.a_numerico(latitude),  loc_lat) BETWEEN 41.6  AND 42.1
          AND COALESCE(staging.a_numerico(longitude), loc_lon) BETWEEN -88.0 AND -87.5
         THEN COALESCE(staging.a_numerico(latitude),  loc_lat) END AS latitude,
    CASE WHEN COALESCE(staging.a_numerico(latitude),  loc_lat) BETWEEN 41.6  AND 42.1
          AND COALESCE(staging.a_numerico(longitude), loc_lon) BETWEEN -88.0 AND -87.5
         THEN COALESCE(staging.a_numerico(longitude), loc_lon) END AS longitude,
    to_jsonb(base) - 'loc_lat' - 'loc_lon'                  AS fila_original
FROM base;

-- -----------------------------------------------------------------------------
-- Paso 2. Seleccion de una fila por inspection_id
-- -----------------------------------------------------------------------------
CREATE TEMP TABLE tmp_ordenadas AS
SELECT  c.*,
        ROW_NUMBER() OVER (
            PARTITION BY c.inspection_id
            ORDER BY
                -- primero la fila con mas campos no nulos
                ( (c.dba_name IS NOT NULL)::INT + (c.aka_name IS NOT NULL)::INT
                + (c.license_num IS NOT NULL)::INT + (c.facility_type IS NOT NULL)::INT
                + (c.risk IS NOT NULL)::INT + (c.address IS NOT NULL)::INT
                + (c.city IS NOT NULL)::INT + (c.state IS NOT NULL)::INT
                + (c.zip IS NOT NULL)::INT + (c.inspection_date IS NOT NULL)::INT
                + (c.inspection_type IS NOT NULL)::INT + (c.results IS NOT NULL)::INT
                + (c.violations IS NOT NULL)::INT + (c.latitude IS NOT NULL)::INT
                + (c.longitude IS NOT NULL)::INT ) DESC,
                -- desempate determinista
                c.fila_original::TEXT
        ) AS rn
FROM tmp_convertidas c;

-- -----------------------------------------------------------------------------
-- Paso 3. Tabla de registros descartados (auditoria)
-- -----------------------------------------------------------------------------
CREATE TABLE staging.registros_descartados AS
SELECT  fila_original->>'inspection_id'                        AS inspection_id_original,
        CASE WHEN inspection_id IS NULL THEN 'inspection_id nulo o no numerico'
             ELSE 'inspection_id repetido' END                 AS motivo,
        fila_original
FROM tmp_ordenadas
WHERE inspection_id IS NULL OR rn > 1;

COMMENT ON TABLE staging.registros_descartados IS
    'Filas de food_inspections_raw que no pasaron a inspecciones_limpias, con el motivo.';

-- -----------------------------------------------------------------------------
-- Paso 4. Tabla limpia
-- -----------------------------------------------------------------------------
CREATE TABLE staging.inspecciones_limpias (
    inspection_id    BIGINT   PRIMARY KEY,
    dba_name         TEXT,
    aka_name         TEXT,
    license_num      BIGINT,
    facility_type    TEXT,
    risk             TEXT,
    risk_nivel       SMALLINT CHECK (risk_nivel BETWEEN 1 AND 3),
    address          TEXT,
    city             TEXT,
    state            TEXT,
    zip              CHAR(5)  CHECK (zip ~ '^[0-9]{5}$'),
    inspection_date  DATE,
    inspection_type  TEXT,
    results          TEXT,
    violations       TEXT,
    latitude         NUMERIC  CHECK (latitude  BETWEEN -90  AND 90),
    longitude        NUMERIC  CHECK (longitude BETWEEN -180 AND 180)
);

INSERT INTO staging.inspecciones_limpias
SELECT  inspection_id, dba_name, aka_name, license_num, facility_type,
        risk, risk_nivel, address, city, state, zip, inspection_date,
        inspection_type, results, violations, latitude, longitude
FROM tmp_ordenadas
WHERE inspection_id IS NOT NULL AND rn = 1;

COMMENT ON TABLE staging.inspecciones_limpias IS
    'Food Inspections con tipos correctos y texto normalizado; una fila por inspection_id. Sin location (redundante).';

DROP TABLE tmp_ordenadas;
DROP TABLE tmp_convertidas;

ANALYZE staging.inspecciones_limpias;

-- Resumen de la limpieza
SELECT concepto, registros
FROM (
    SELECT 1 AS orden, 'filas en raw' AS concepto, COUNT(*) AS registros FROM staging.food_inspections_raw
    UNION ALL
    SELECT 2, 'filas en inspecciones_limpias', COUNT(*) FROM staging.inspecciones_limpias
    UNION ALL
    SELECT 3, 'descartadas: ' || motivo, COUNT(*) FROM staging.registros_descartados GROUP BY motivo
) t
ORDER BY orden, concepto;
