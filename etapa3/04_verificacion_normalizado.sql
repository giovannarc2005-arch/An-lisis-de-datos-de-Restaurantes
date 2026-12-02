-- =============================================================================
-- 04_verificacion_normalizado.sql  (Etapa 3)
-- Comprueba que la descomposicion es sin perdida (se reconstruye la tabla
-- limpia con joins) y que en las tablas finales no hay DF cuyo determinante no
-- sea superllave (FNBC).
--
-- Crea la vista normalizado.v_inspeccion_completa (reconstruccion) y las
-- vistas etapa3.v1 ... etapa3.v8 con cada verificacion.
--
-- Como ejecutarlo en DBeaver: "Execute SQL Script" (Alt+X). Tarda segundos; al
-- final muestra el indice de vistas. Abrir cada vista en Schemas > etapa3 >
-- Vistas (F5 para refrescar). v8 ejecuta varias pruebas y tarda un poco mas.
-- Requisito: 03_carga_normalizado.sql.
-- =============================================================================
SET client_min_messages = warning;
-- Reconstruccion de la relacion original a partir del esquema normalizado
CREATE OR REPLACE VIEW normalizado.v_inspeccion_completa AS
SELECT  i.inspeccion_id,
        e.nombre_dba, e.nombre_aka, e.numero_licencia,
        te.nombre      AS tipo_establecimiento,
        te.categoria   AS categoria_establecimiento,
        ri.descripcion AS riesgo, ri.nivel AS riesgo_nivel,
        d.calle, d.ciudad, d.estado, d.codigo_postal, d.latitud, d.longitud,
        i.fecha,
        ti.nombre      AS tipo_inspeccion,
        r.nombre       AS resultado,
        e.establecimiento_id, d.direccion_id
FROM normalizado.inspeccion i
JOIN normalizado.establecimiento e           ON e.establecimiento_id = i.establecimiento_id
LEFT JOIN normalizado.direccion d            ON d.direccion_id = e.direccion_id
LEFT JOIN normalizado.tipo_establecimiento te ON te.tipo_establecimiento_id = i.tipo_establecimiento_id
LEFT JOIN normalizado.riesgo ri              ON ri.riesgo_id = i.riesgo_id
LEFT JOIN normalizado.tipo_inspeccion ti     ON ti.tipo_inspeccion_id = i.tipo_inspeccion_id
LEFT JOIN normalizado.resultado r            ON r.resultado_id = i.resultado_id;
COMMENT ON VIEW normalizado.v_inspeccion_completa IS
    'Reconstruccion de la relacion original (sin violations) a partir del esquema normalizado.';
-- -----------------------------------------------------------------------------
-- V1. Filas: tabla limpia vs inspecciones normalizadas (coinciden = true).
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS etapa3.v1_filas;
CREATE VIEW etapa3.v1_filas AS
SELECT  (SELECT COUNT(*) FROM staging.inspecciones_limpias) AS limpias,
        (SELECT COUNT(*) FROM normalizado.inspeccion)       AS normalizadas,
        (SELECT COUNT(*) FROM staging.inspecciones_limpias)
          = (SELECT COUNT(*) FROM normalizado.inspeccion)   AS coinciden;
COMMENT ON VIEW etapa3.v1_filas IS 'V1. Filas: tabla limpia vs inspecciones normalizadas (coinciden = true).';
-- -----------------------------------------------------------------------------
-- V2. Diferencias por atributo entre la tabla limpia y la reconstruccion por joins (todas deben ser 0).
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS etapa3.v2_reconstruccion;
CREATE VIEW etapa3.v2_reconstruccion AS
SELECT  COUNT(*) FILTER (WHERE v.inspeccion_id IS NULL)                                  AS inspecciones_faltantes,
        COUNT(*) FILTER (WHERE l.dba_name        IS DISTINCT FROM v.nombre_dba)           AS dba_name,
        COUNT(*) FILTER (WHERE l.aka_name        IS DISTINCT FROM v.nombre_aka)           AS aka_name,
        COUNT(*) FILTER (WHERE l.license_num     IS DISTINCT FROM v.numero_licencia)      AS license_num,
        COUNT(*) FILTER (WHERE l.facility_type   IS DISTINCT FROM v.tipo_establecimiento) AS facility_type,
        COUNT(*) FILTER (WHERE l.risk            IS DISTINCT FROM v.riesgo)               AS risk,
        COUNT(*) FILTER (WHERE l.address         IS DISTINCT FROM v.calle)                AS address,
        COUNT(*) FILTER (WHERE l.address IS NOT NULL AND l.city  IS DISTINCT FROM v.ciudad)        AS city,
        COUNT(*) FILTER (WHERE l.address IS NOT NULL AND l.state IS DISTINCT FROM v.estado)        AS state,
        COUNT(*) FILTER (WHERE l.address IS NOT NULL AND l.zip   IS DISTINCT FROM v.codigo_postal) AS zip,
        COUNT(*) FILTER (WHERE l.inspection_date IS DISTINCT FROM v.fecha)                AS inspection_date,
        COUNT(*) FILTER (WHERE l.inspection_type IS DISTINCT FROM v.tipo_inspeccion)      AS inspection_type,
        COUNT(*) FILTER (WHERE l.results         IS DISTINCT FROM v.resultado)            AS results
FROM staging.inspecciones_limpias l
LEFT JOIN normalizado.v_inspeccion_completa v ON v.inspeccion_id = l.inspection_id;
COMMENT ON VIEW etapa3.v2_reconstruccion IS 'V2. Diferencias por atributo entre la tabla limpia y la reconstruccion por joins (todas deben ser 0).';
-- -----------------------------------------------------------------------------
-- V2b. Inspecciones sin calle: city/state/zip sin direccion a la cual asociarlos.
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS etapa3.v2b_inspecciones_sin_calle;
CREATE VIEW etapa3.v2b_inspecciones_sin_calle AS
SELECT  COUNT(*)                                                   AS inspecciones_sin_calle,
        COUNT(*) FILTER (WHERE city IS NOT NULL OR state IS NOT NULL
                            OR zip IS NOT NULL)                    AS con_ciudad_estado_o_cp
FROM staging.inspecciones_limpias
WHERE address IS NULL;
COMMENT ON VIEW etapa3.v2b_inspecciones_sin_calle IS 'V2b. Inspecciones sin calle: city/state/zip sin direccion a la cual asociarlos.';
-- -----------------------------------------------------------------------------
-- V3. Efecto de usar la moda de coordenadas por direccion.
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS etapa3.v3_coordenadas;
CREATE VIEW etapa3.v3_coordenadas AS
SELECT  COUNT(*) FILTER (WHERE l.latitude IS NOT NULL
                           AND (l.latitude, l.longitude) IS DISTINCT FROM (v.latitud, v.longitud)) AS coordenadas_distintas_a_la_original,
        COUNT(*) FILTER (WHERE l.latitude IS NULL AND v.latitud IS NOT NULL)                      AS coordenadas_completadas,
        ROUND(MAX(ABS(l.latitude - v.latitud)), 6)                                               AS max_dif_latitud,
        ROUND(MAX(ABS(l.longitude - v.longitud)), 6)                                             AS max_dif_longitud
FROM staging.inspecciones_limpias l
JOIN normalizado.v_inspeccion_completa v ON v.inspeccion_id = l.inspection_id;
COMMENT ON VIEW etapa3.v3_coordenadas IS 'V3. Efecto de usar la moda de coordenadas por direccion.';
-- -----------------------------------------------------------------------------
-- V4. Violaciones: filas en 1FN vs cargadas vs no cargadas.
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS etapa3.v4_violaciones;
CREATE VIEW etapa3.v4_violaciones AS
SELECT  (SELECT COUNT(*) FROM staging.violaciones_1fn WHERE orden > 0)   AS violaciones_1fn,
        (SELECT COUNT(*) FROM normalizado.inspeccion_violacion)          AS cargadas,
        (SELECT COUNT(*) FROM staging.violaciones_no_cargadas)           AS no_cargadas;
COMMENT ON VIEW etapa3.v4_violaciones IS 'V4. Violaciones: filas en 1FN vs cargadas vs no cargadas.';
-- -----------------------------------------------------------------------------
-- V5. Citas cuya descripcion original difiere de la del catalogo (efecto de la moda).
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS etapa3.v5_descripciones;
CREATE VIEW etapa3.v5_descripciones AS
SELECT  COUNT(*) AS citas_con_descripcion_distinta
FROM staging.violaciones_1fn v
JOIN normalizado.inspeccion_violacion iv ON iv.inspeccion_id = v.inspection_id AND iv.orden = v.orden
JOIN normalizado.violacion c             ON c.violacion_id = iv.violacion_id
WHERE v.descripcion IS DISTINCT FROM c.descripcion;
COMMENT ON VIEW etapa3.v5_descripciones IS 'V5. Citas cuya descripcion original difiere de la del catalogo (efecto de la moda).';
-- -----------------------------------------------------------------------------
-- V6. Comentarios distintos al texto original (debe ser 0).
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS etapa3.v6_comentarios;
CREATE VIEW etapa3.v6_comentarios AS
SELECT COUNT(*) AS comentarios_distintos
FROM staging.violaciones_1fn v
JOIN normalizado.inspeccion_violacion iv ON iv.inspeccion_id = v.inspection_id AND iv.orden = v.orden
WHERE v.comentario IS DISTINCT FROM iv.comentario;
COMMENT ON VIEW etapa3.v6_comentarios IS 'V6. Comentarios distintos al texto original (debe ser 0).';
-- -----------------------------------------------------------------------------
-- V7. Tipos de establecimiento por categoria (revisar la clasificacion).
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS etapa3.v7_categorias_establecimiento;
CREATE VIEW etapa3.v7_categorias_establecimiento AS
SELECT  te.categoria,
        COUNT(DISTINCT te.tipo_establecimiento_id) AS tipos,
        COUNT(i.inspeccion_id)                     AS inspecciones,
        left(string_agg(DISTINCT te.nombre, '; '), 150) AS ejemplos
FROM normalizado.tipo_establecimiento te
LEFT JOIN normalizado.inspeccion i ON i.tipo_establecimiento_id = te.tipo_establecimiento_id
GROUP BY te.categoria
ORDER BY inspecciones DESC;
COMMENT ON VIEW etapa3.v7_categorias_establecimiento IS 'V7. Tipos de establecimiento por categoria (revisar la clasificacion).';
-- -----------------------------------------------------------------------------
-- V8. DF candidatas en las tablas finales: grupos_que_violan > 0 = los datos la refutan; 0 = se decide por semantica.
-- grupos_que_violan > 0: los datos refutan la DF, por lo que no puede violar la FNBC.
-- grupos_que_violan = 0: los datos no la refutan; se decide por semantica (ver docs/ETAPA_3.md).
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS etapa3.v8_fnbc;
CREATE VIEW etapa3.v8_fnbc AS
SELECT * FROM staging.probar_df('normalizado.direccion',       ARRAY['latitud','longitud'], ARRAY['calle'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.direccion',       ARRAY['codigo_postal'],      ARRAY['ciudad'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.direccion',       ARRAY['calle'],              ARRAY['codigo_postal'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.establecimiento', ARRAY['numero_licencia'],    ARRAY['nombre_dba'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.establecimiento', ARRAY['numero_licencia'],    ARRAY['direccion_id'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.establecimiento', ARRAY['nombre_dba','direccion_id'], ARRAY['numero_licencia'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.establecimiento', ARRAY['direccion_id'],       ARRAY['nombre_dba'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.inspeccion',      ARRAY['establecimiento_id','fecha'], ARRAY['resultado_id'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.inspeccion',      ARRAY['establecimiento_id'], ARRAY['tipo_establecimiento_id'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.inspeccion',      ARRAY['establecimiento_id'], ARRAY['riesgo_id'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.inspeccion_violacion', ARRAY['inspeccion_id','violacion_id'], ARRAY['comentario'])
UNION ALL SELECT * FROM staging.probar_df('normalizado.violacion',       ARRAY['descripcion'],        ARRAY['codigo']);
COMMENT ON VIEW etapa3.v8_fnbc IS 'V8. DF candidatas en las tablas finales: grupos_que_violan > 0 = los datos la refutan; 0 = se decide por semantica.';
SELECT * FROM etapa3.indice;
