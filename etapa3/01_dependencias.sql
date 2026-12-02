-- =============================================================================
-- 01_dependencias.sql  (Etapa 3)
-- Prueba empirica de dependencias funcionales (DF) y multivaluadas (DMV)
-- candidatas sobre staging.inspecciones_limpias.
--
-- Una DF  X -> Y  se VIOLA en los datos si existe un valor de X asociado a mas
-- de un valor de Y. Una DF solo puede declararse si (a) tiene sentido en el
-- dominio y (b) no la contradicen los datos. Las decisiones se documentan en
-- docs/ETAPA_3.md.
--
-- Crea:
--   * esquema "etapa3" con una VISTA por cada prueba (d1 ... d7);
--   * staging.v_relacion_universal y la funcion staging.probar_df;
--   * staging.violaciones_1fn: la columna violations separada en filas (1FN),
--     que usa 03_carga_normalizado.sql.
--
-- Como ejecutarlo en DBeaver: "Execute SQL Script" (Alt+X). Tarda alrededor de
-- un minuto (separa todas las violaciones). Despues: F5 en el Navegador y abrir
-- Schemas > etapa3 > Vistas. Las vistas d1 y d3 ejecutan varias pruebas y
-- tardan algunos segundos en abrir.
-- Requisito: Etapa 2 completa (staging.inspecciones_limpias).
-- =============================================================================
SET client_min_messages = warning;
DROP SCHEMA IF EXISTS etapa3 CASCADE;
CREATE SCHEMA etapa3;
-- -----------------------------------------------------------------------------
-- Vista de trabajo: la tabla limpia mas la categoria de version del catalogo
-- de violaciones (cambio de procedimiento del 1-jul-2018).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW staging.v_relacion_universal AS
SELECT  l.*,
        CASE WHEN l.inspection_date < DATE '2018-07-01' THEN 'ANTES_2018_07'
             WHEN l.inspection_date >= DATE '2018-07-01' THEN 'DESDE_2018_07'
        END AS version_catalogo
FROM staging.inspecciones_limpias l;
-- -----------------------------------------------------------------------------
-- Funcion generica para probar  lhs -> rhs  sobre cualquier tabla/vista.
-- Ignora las filas donde alguna columna de lhs es NULL (no se puede agrupar
-- por un determinante desconocido). En rhs, NULL cuenta como un valor mas.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION staging.probar_df(tabla TEXT, lhs TEXT[], rhs TEXT[])
RETURNS TABLE (dependencia TEXT, grupos_x BIGINT, grupos_que_violan BIGINT,
               pct_grupos_que_violan NUMERIC, filas_en_grupos_que_violan BIGINT)
LANGUAGE plpgsql AS $$
DECLARE
    x_cols   TEXT := (SELECT string_agg(format('%I', c), ', ') FROM unnest(lhs) c);
    x_nn     TEXT := (SELECT string_agg(format('%I IS NOT NULL', c), ' AND ') FROM unnest(lhs) c);
    y_expr   TEXT := (SELECT string_agg(format('COALESCE(%I::TEXT, ''<NULL>'')', c), ' || ''|'' || ') FROM unnest(rhs) c);
BEGIN
    RETURN QUERY EXECUTE format($q$
        SELECT  %L::TEXT,
                COUNT(*)::BIGINT,
                COUNT(*) FILTER (WHERE n_y > 1)::BIGINT,
                ROUND(100.0 * COUNT(*) FILTER (WHERE n_y > 1) / NULLIF(COUNT(*), 0), 3),
                COALESCE(SUM(n_filas) FILTER (WHERE n_y > 1), 0)::BIGINT
        FROM (
            SELECT COUNT(DISTINCT %s) AS n_y, COUNT(*) AS n_filas
            FROM %s
            WHERE %s
            GROUP BY %s
        ) g $q$,
        '{' || array_to_string(lhs, ', ') || '} -> {' || array_to_string(rhs, ', ') || '}',
        y_expr, tabla, x_nn, x_cols);
END;
$$;
-- -----------------------------------------------------------------------------
-- D1. DF candidatas en la relacion universal (grupos_que_violan = 0: los datos no la refutan).
-- -----------------------------------------------------------------------------
CREATE VIEW etapa3.d1_df_relacion_universal AS
SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['inspection_id'],
        ARRAY['dba_name','aka_name','license_num','facility_type','risk','address','city','state',
              'zip','inspection_date','inspection_type','results','violations','latitude','longitude'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['risk'],            ARRAY['risk_nivel'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['inspection_date'], ARRAY['version_catalogo'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['license_num'],     ARRAY['dba_name'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['license_num'],     ARRAY['aka_name'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['license_num'],     ARRAY['address','city','state','zip'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['license_num'],     ARRAY['facility_type'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['license_num'],     ARRAY['risk'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['dba_name','address'], ARRAY['license_num'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['address','city','state','zip'], ARRAY['latitude','longitude'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['latitude','longitude'], ARRAY['address'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['address'],         ARRAY['zip'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['zip'],             ARRAY['city'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['zip'],             ARRAY['state'])
UNION ALL SELECT * FROM staging.probar_df('staging.v_relacion_universal', ARRAY['license_num','inspection_date','inspection_type'], ARRAY['results']);
COMMENT ON VIEW etapa3.d1_df_relacion_universal IS 'D1. DF candidatas en la relacion universal (grupos_que_violan = 0: los datos no la refutan).';
-- -----------------------------------------------------------------------------
-- Primera forma normal: violations no es atomico. Se expande a una fila por
-- violacion para estudiar las dependencias del detalle. Una violacion empieza
-- con "<codigo>. "; los fragmentos que no empiezan asi son continuacion del
-- comentario anterior (el comentario contenia " | ") y se vuelven a unir.
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS staging.violaciones_1fn;
CREATE TABLE staging.violaciones_1fn AS
WITH fragmentos AS (
    SELECT  r.inspection_id, r.version_catalogo, f.txt, f.pos,
            SUM(CASE WHEN btrim(f.txt) ~ '^[0-9]+\. ' THEN 1 ELSE 0 END)
                OVER (PARTITION BY r.inspection_id ORDER BY f.pos) AS orden
    FROM staging.v_relacion_universal r
    CROSS JOIN LATERAL regexp_split_to_table(r.violations, '\s\|\s') WITH ORDINALITY AS f(txt, pos)
    WHERE r.violations IS NOT NULL
),
violaciones AS (
    SELECT  inspection_id, version_catalogo, orden,
            btrim(string_agg(txt, ' | ' ORDER BY pos)) AS texto
    FROM fragmentos
    GROUP BY inspection_id, version_catalogo, orden
)
SELECT  inspection_id,
        version_catalogo,
        orden::SMALLINT                                                    AS orden,
        substring(texto FROM '^([0-9]+)\.')::SMALLINT                      AS codigo,
        upper(staging.limpia_texto(regexp_replace(
            CASE WHEN strpos(texto, ' - Comments:') > 0
                 THEN left(texto, strpos(texto, ' - Comments:') - 1)
                 ELSE texto END,
            '^[0-9]+\.\s*', '')))                                          AS descripcion,
        CASE WHEN strpos(texto, ' - Comments:') > 0
             THEN NULLIF(btrim(substr(texto, strpos(texto, ' - Comments:') + length(' - Comments:'))), '')
        END                                                                AS comentario,
        texto
FROM violaciones;
-- -----------------------------------------------------------------------------
-- D2. Fragmentos de violations que no empiezan con un codigo (orden = 0).
-- -----------------------------------------------------------------------------
CREATE VIEW etapa3.d2_fragmentos_sin_codigo AS
SELECT COUNT(*) AS fragmentos_sin_codigo, COUNT(DISTINCT inspection_id) AS inspecciones_afectadas
FROM staging.violaciones_1fn WHERE orden = 0;
COMMENT ON VIEW etapa3.d2_fragmentos_sin_codigo IS 'D2. Fragmentos de violations que no empiezan con un codigo (orden = 0).';
-- -----------------------------------------------------------------------------
-- D3. DF en el detalle de violaciones (relacion en 1FN).
-- -----------------------------------------------------------------------------
CREATE VIEW etapa3.d3_df_detalle_violaciones AS
SELECT * FROM staging.probar_df('staging.violaciones_1fn', ARRAY['inspection_id','orden'], ARRAY['codigo','descripcion','comentario'])
UNION ALL SELECT * FROM staging.probar_df('staging.violaciones_1fn', ARRAY['codigo'],                    ARRAY['descripcion'])
UNION ALL SELECT * FROM staging.probar_df('staging.violaciones_1fn', ARRAY['version_catalogo','codigo'], ARRAY['descripcion'])
UNION ALL SELECT * FROM staging.probar_df('staging.violaciones_1fn', ARRAY['version_catalogo','descripcion'], ARRAY['codigo'])
UNION ALL SELECT * FROM staging.probar_df('staging.violaciones_1fn', ARRAY['inspection_id','codigo'],    ARRAY['comentario']);
COMMENT ON VIEW etapa3.d3_df_detalle_violaciones IS 'D3. DF en el detalle de violaciones (relacion en 1FN).';
-- -----------------------------------------------------------------------------
-- D4. Codigos con mas de una descripcion dentro de la misma version del catalogo.
-- -----------------------------------------------------------------------------
CREATE VIEW etapa3.d4_codigos_varias_descripciones AS
SELECT  version_catalogo, codigo,
        COUNT(DISTINCT descripcion) AS descripciones,
        COUNT(*)                    AS citas,
        (SELECT d.descripcion FROM staging.violaciones_1fn d
          WHERE d.version_catalogo = v.version_catalogo AND d.codigo = v.codigo
          GROUP BY d.descripcion ORDER BY COUNT(*) DESC, d.descripcion LIMIT 1) AS descripcion_mas_frecuente
FROM staging.violaciones_1fn v
WHERE codigo IS NOT NULL
GROUP BY version_catalogo, codigo
HAVING COUNT(DISTINCT descripcion) > 1
ORDER BY version_catalogo, codigo;
COMMENT ON VIEW etapa3.d4_codigos_varias_descripciones IS 'D4. Codigos con mas de una descripcion dentro de la misma version del catalogo.';
-- -----------------------------------------------------------------------------
-- D5. Un mismo codigo citado mas de una vez en la misma inspeccion.
-- -----------------------------------------------------------------------------
CREATE VIEW etapa3.d5_codigo_repetido_en_inspeccion AS
SELECT COUNT(*) AS pares_inspeccion_codigo_repetidos
FROM (SELECT inspection_id, codigo FROM staging.violaciones_1fn
      WHERE codigo IS NOT NULL GROUP BY 1, 2 HAVING COUNT(*) > 1) t;
COMMENT ON VIEW etapa3.d5_codigo_repetido_en_inspeccion IS 'D5. Un mismo codigo citado mas de una vez en la misma inspeccion.';
-- -----------------------------------------------------------------------------
-- D6. Redundancia de la relacion en 1FN (cuantas veces se repite cada inspeccion).
-- -----------------------------------------------------------------------------
-- Dependencia multivaluada  inspection_id ->> {orden, codigo, descripcion, comentario}
-- En la relacion 1FN (atributos de la inspeccion repetidos en cada fila de
-- violacion) el conjunto de violaciones de una inspeccion es independiente del
-- resto de sus atributos. Se mide la redundancia que produce.
-- -----------------------------------------------------------------------------
CREATE VIEW etapa3.d6_redundancia_1fn AS
SELECT  (SELECT COUNT(*) FROM staging.inspecciones_limpias)                  AS inspecciones,
        (SELECT COUNT(*) FROM staging.violaciones_1fn WHERE orden > 0)       AS filas_de_violacion,
        (SELECT COUNT(*) FROM staging.inspecciones_limpias WHERE violations IS NULL) AS inspecciones_sin_violaciones,
        (SELECT COUNT(*) FROM staging.violaciones_1fn WHERE orden > 0)
          + (SELECT COUNT(*) FROM staging.inspecciones_limpias WHERE violations IS NULL) AS filas_relacion_1fn,
        ROUND(((SELECT COUNT(*) FROM staging.violaciones_1fn WHERE orden > 0)
          + (SELECT COUNT(*) FROM staging.inspecciones_limpias WHERE violations IS NULL))::NUMERIC
          / NULLIF((SELECT COUNT(*) FROM staging.inspecciones_limpias), 0), 3) AS veces_que_se_repite_cada_inspeccion;
COMMENT ON VIEW etapa3.d6_redundancia_1fn IS 'D6. Redundancia de la relacion en 1FN (cuantas veces se repite cada inspeccion).';
-- -----------------------------------------------------------------------------
-- D7. Descomposicion sin perdida segun la DMV: join de las proyecciones = relacion 1FN.
-- Si inspection_id ->> violacion, la proyeccion de la relacion 1FN sobre
-- (inspection_id, atributos) y sobre (inspection_id, violacion) y su join
-- natural reconstruyen exactamente la relacion: el numero de filas coincide.
-- -----------------------------------------------------------------------------
CREATE VIEW etapa3.d7_dmv_sin_perdida AS
WITH r1fn AS (
    SELECT l.inspection_id, l.dba_name, l.results, v.orden, v.codigo, v.comentario
    FROM staging.inspecciones_limpias l
    JOIN staging.violaciones_1fn v USING (inspection_id)
    WHERE v.orden > 0
),
p1 AS (SELECT DISTINCT inspection_id, dba_name, results FROM r1fn),
p2 AS (SELECT DISTINCT inspection_id, orden, codigo, comentario FROM r1fn)
SELECT  (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM r1fn) t)        AS filas_1fn,
        (SELECT COUNT(*) FROM p1 JOIN p2 USING (inspection_id))       AS filas_join_proyecciones,
        (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM r1fn) t)
          = (SELECT COUNT(*) FROM p1 JOIN p2 USING (inspection_id))   AS dmv_se_cumple;
COMMENT ON VIEW etapa3.d7_dmv_sin_perdida IS 'D7. Descomposicion sin perdida segun la DMV: join de las proyecciones = relacion 1FN.';
-- -----------------------------------------------------------------------------
-- Indice de las vistas de la Etapa 3 (incluye las v1 ... v8 que crea
-- 04_verificacion_normalizado.sql).
-- -----------------------------------------------------------------------------
CREATE VIEW etapa3.indice AS
SELECT  c.relname              AS vista,
        obj_description(c.oid) AS descripcion
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'etapa3' AND c.relkind = 'v' AND c.relname <> 'indice'
ORDER BY c.relname;
SELECT * FROM etapa3.indice;
