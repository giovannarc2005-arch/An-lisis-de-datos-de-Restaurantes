-- =============================================================================
-- 01_crear_staging.sql
-- Proyecto final - Bases de Datos
-- Conjunto de datos: Food Inspections (City of Chicago, id 4ijn-s7e5)
--
-- Crea el esquema "staging" con:
--   * staging.carga_csv: tabla donde DBeaver importa el CSV. Sus columnas se
--     llaman EXACTAMENTE como el encabezado del CSV para que el asistente de
--     importacion las asigne solo.
--   * staging.food_inspections_raw: la misma informacion con nombres de
--     columna sin espacios ni simbolos (la llena 02_copiar_a_raw.sql).
--   * Funciones de conversion segura que devuelven NULL en lugar de error.
--
-- Como ejecutarlo en DBeaver: abrir el archivo en un editor SQL conectado a la
-- base de datos y usar "Execute SQL Script" (Alt+X).
-- ATENCION: borra y vuelve a crear el esquema staging completo.
-- =============================================================================

SET client_min_messages = warning;

DROP SCHEMA IF EXISTS staging CASCADE;
CREATE SCHEMA staging;

-- -----------------------------------------------------------------------------
-- Tabla de importacion: nombres identicos al encabezado del CSV (por eso van
-- entre comillas dobles). Todo TEXT para que DBeaver no intente convertir
-- tipos ni rechace filas.
-- -----------------------------------------------------------------------------
CREATE TABLE staging.carga_csv (
    "Inspection ID"    TEXT,
    "DBA Name"         TEXT,
    "AKA Name"         TEXT,
    "License #"        TEXT,
    "Facility Type"    TEXT,
    "Risk"             TEXT,
    "Address"          TEXT,
    "City"             TEXT,
    "State"            TEXT,
    "Zip"              TEXT,
    "Inspection Date"  TEXT,
    "Inspection Type"  TEXT,
    "Results"          TEXT,
    "Violations"       TEXT,
    "Latitude"         TEXT,
    "Longitude"        TEXT,
    "Location"         TEXT
);
COMMENT ON TABLE staging.carga_csv IS
    'Destino del asistente de importacion de DBeaver: columnas con los nombres exactos del CSV.';
-- -----------------------------------------------------------------------------
-- Tabla cruda: una columna TEXT por cada columna del CSV, en el mismo orden.
-- Se usa TEXT para que ningun valor mal formado haga fallar la carga; los
-- tipos se asignan despues, en 04_limpieza.sql. La llena 02_copiar_a_raw.sql.
-- -----------------------------------------------------------------------------
CREATE TABLE staging.food_inspections_raw (
    inspection_id    TEXT,  -- "Inspection ID"
    dba_name         TEXT,  -- "DBA Name"
    aka_name         TEXT,  -- "AKA Name"
    license_num      TEXT,  -- "License #"
    facility_type    TEXT,  -- "Facility Type"
    risk             TEXT,  -- "Risk"
    address          TEXT,  -- "Address"
    city             TEXT,  -- "City"
    state            TEXT,  -- "State"
    zip              TEXT,  -- "Zip"
    inspection_date  TEXT,  -- "Inspection Date"
    inspection_type  TEXT,  -- "Inspection Type"
    results          TEXT,  -- "Results"
    violations       TEXT,  -- "Violations"
    latitude         TEXT,  -- "Latitude"
    longitude        TEXT,  -- "Longitude"
    location         TEXT   -- "Location"
);

COMMENT ON TABLE staging.food_inspections_raw IS
    'Carga cruda del CSV Food Inspections (Chicago Data Portal, 4ijn-s7e5). Todo TEXT, sin transformar.';

-- -----------------------------------------------------------------------------
-- Funciones de conversion segura
-- -----------------------------------------------------------------------------

-- Texto limpio: quita espacios al inicio/fin, colapsa espacios internos
-- multiples y convierte la cadena vacia en NULL.
CREATE OR REPLACE FUNCTION staging.limpia_texto(t TEXT)
RETURNS TEXT
LANGUAGE sql IMMUTABLE AS $$
    SELECT NULLIF(regexp_replace(btrim(t), '\s+', ' ', 'g'), '');
$$;

-- Entero: acepta "123", "1,234" o "123.0"; cualquier otra cosa -> NULL.
CREATE OR REPLACE FUNCTION staging.a_entero(t TEXT)
RETURNS BIGINT
LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE
             WHEN replace(btrim(t), ',', '') ~ '^-?[0-9]{1,18}(\.0+)?$'
             THEN split_part(replace(btrim(t), ',', ''), '.', 1)::BIGINT
           END;
$$;

-- Numerico decimal: acepta "41.88", "-87.6"; cualquier otra cosa -> NULL.
CREATE OR REPLACE FUNCTION staging.a_numerico(t TEXT)
RETURNS NUMERIC
LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE
             WHEN btrim(t) ~ '^-?[0-9]+(\.[0-9]+)?$'
             THEN btrim(t)::NUMERIC
           END;
$$;

-- Fecha: el portal ha publicado la fecha como MM/DD/YYYY (exportacion CSV
-- clasica) y como YYYY-MM-DD[THH:MI:SS.mmm] (API / exportacion nueva).
-- Se aceptan ambos formatos; fechas imposibles (p. ej. 02/30/2020) -> NULL.
CREATE OR REPLACE FUNCTION staging.a_fecha(t TEXT)
RETURNS DATE
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    t := btrim(t);
    IF t ~ '^[0-9]{2}/[0-9]{2}/[0-9]{4}' THEN
        RETURN make_date(substr(t, 7, 4)::INT, substr(t, 1, 2)::INT, substr(t, 4, 2)::INT);
    ELSIF t ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}' THEN
        RETURN make_date(substr(t, 1, 4)::INT, substr(t, 6, 2)::INT, substr(t, 9, 2)::INT);
    END IF;
    RETURN NULL;
EXCEPTION
    WHEN others THEN
        RETURN NULL;  -- fecha con formato correcto pero inexistente
END;
$$;
