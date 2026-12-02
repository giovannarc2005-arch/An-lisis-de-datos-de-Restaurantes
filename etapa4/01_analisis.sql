-- =============================================================================
-- 01_analisis.sql  (Etapa 4)
-- Consultas de analisis sobre el esquema normalizado.
--
-- Se crea el esquema "analisis" con:
--   * mv_inspeccion_enriquecida: una fila por inspeccion con atributos
--     enriquecidos (derivados de los atributos naturales) y calculados con
--     funciones de ventana (historial de cada negocio).
--   * q01 ... q11: una vista por pregunta de analisis.
--
-- Como ejecutarlo en DBeaver: "Execute SQL Script" (Alt+X). Tarda menos de un
-- minuto (calcula la vista materializada). Despues: F5 en el Navegador y abrir
-- Schemas > analisis > Vistas; doble clic en q01 ... q11 > pestana "Data".
-- Al final muestra analisis.indice con la descripcion de cada consulta.
-- Requisito: Etapa 3 completa (esquema normalizado cargado).
-- ATENCION: borra y vuelve a crear el esquema "analisis".
-- =============================================================================

SET client_min_messages = warning;

DROP SCHEMA IF EXISTS analisis CASCADE;
CREATE SCHEMA analisis;

-- =============================================================================
-- Tabla base enriquecida
-- =============================================================================
-- Atributos enriquecidos:
--   clave_negocio     : identifica al negocio a lo largo del tiempo. Se usa la
--                       licencia cuando existe (un negocio con varios nombres o
--                       variantes de captura conserva su licencia); si no hay
--                       licencia, el establecimiento.
--   anio, mes, ...    : componentes de la fecha.
--   version_catalogo  : catalogo de violaciones vigente (corte 2018-07-01).
--   motivo            : tipo de inspeccion sin el sufijo RE-INSPECTION.
--   es_reinspeccion   : si el tipo termina en RE-INSPECTION.
--   es_concluyente    : el resultado es PASS, PASS W/ CONDITIONS o FAIL
--                       (excluye OUT OF BUSINESS, NO ENTRY, NOT READY, etc.).
--   falla             : 1 si FAIL, 0 si PASS / PASS W/ CONDITIONS, NULL si no
--                       es concluyente. Su promedio es la tasa de falla.
--   num_violaciones   : violaciones citadas en la inspeccion.
--   n_inspeccion      : numero de inspeccion del negocio (ROW_NUMBER).
--   dias_desde_previa : dias desde la inspeccion anterior del negocio (LAG).
--   dias_a_siguiente  : dias hasta la siguiente inspeccion del negocio (LEAD).
--   resultado_siguiente, siguiente_es_reinspeccion : de la siguiente inspeccion (LEAD).
-- =============================================================================
CREATE MATERIALIZED VIEW analisis.mv_inspeccion_enriquecida AS
WITH base AS (
    SELECT  i.inspeccion_id,
            i.establecimiento_id,
            COALESCE('L' || e.numero_licencia::TEXT, 'E' || e.establecimiento_id::TEXT) AS clave_negocio,
            i.fecha,
            EXTRACT(YEAR    FROM i.fecha)::INT       AS anio,
            EXTRACT(MONTH   FROM i.fecha)::INT       AS mes,
            EXTRACT(ISODOW  FROM i.fecha)::INT       AS dia_semana,   -- 1 = lunes
            date_trunc('month', i.fecha)::DATE       AS mes_inicio,
            normalizado.version_por_fecha(i.fecha)   AS version_catalogo,
            ti.nombre                                AS tipo_inspeccion,
            btrim(regexp_replace(ti.nombre, '\s*RE-?\s*INSPECTION$', '')) AS motivo,
            (ti.nombre ~ 'RE-?\s*INSPECTION$')       AS es_reinspeccion,
            r.nombre                                 AS resultado,
            (r.nombre IN ('PASS', 'PASS W/ CONDITIONS', 'FAIL'))           AS es_concluyente,
            CASE WHEN r.nombre = 'FAIL' THEN 1
                 WHEN r.nombre IN ('PASS', 'PASS W/ CONDITIONS') THEN 0 END AS falla,
            te.categoria                             AS categoria_establecimiento,
            te.nombre                                AS tipo_establecimiento,
            ri.nivel                                 AS riesgo_nivel,
            d.codigo_postal,
            COALESCE(v.num_violaciones, 0)           AS num_violaciones
    FROM normalizado.inspeccion i
    JOIN normalizado.establecimiento e            ON e.establecimiento_id = i.establecimiento_id
    LEFT JOIN normalizado.direccion d             ON d.direccion_id = e.direccion_id
    LEFT JOIN normalizado.tipo_inspeccion ti      ON ti.tipo_inspeccion_id = i.tipo_inspeccion_id
    LEFT JOIN normalizado.resultado r             ON r.resultado_id = i.resultado_id
    LEFT JOIN normalizado.tipo_establecimiento te ON te.tipo_establecimiento_id = i.tipo_establecimiento_id
    LEFT JOIN normalizado.riesgo ri               ON ri.riesgo_id = i.riesgo_id
    LEFT JOIN (SELECT inspeccion_id, COUNT(*)::INT AS num_violaciones
               FROM normalizado.inspeccion_violacion GROUP BY inspeccion_id) v
           ON v.inspeccion_id = i.inspeccion_id
    WHERE i.fecha IS NOT NULL
)
SELECT  b.*,
        ROW_NUMBER() OVER w                                   AS n_inspeccion,
        b.fecha - LAG(b.fecha)  OVER w                        AS dias_desde_previa,
        LEAD(b.fecha) OVER w - b.fecha                        AS dias_a_siguiente,
        LEAD(b.resultado)       OVER w                        AS resultado_siguiente,
        LEAD(b.es_reinspeccion) OVER w                        AS siguiente_es_reinspeccion
FROM base b
WINDOW w AS (PARTITION BY b.clave_negocio ORDER BY b.fecha, b.inspeccion_id);

CREATE UNIQUE INDEX ON analisis.mv_inspeccion_enriquecida (inspeccion_id);
CREATE INDEX ON analisis.mv_inspeccion_enriquecida (clave_negocio, fecha);
CREATE INDEX ON analisis.mv_inspeccion_enriquecida (anio);

COMMENT ON MATERIALIZED VIEW analisis.mv_inspeccion_enriquecida IS
    'Inspecciones con fecha y atributos enriquecidos. Refrescar con REFRESH MATERIALIZED VIEW tras cambiar datos.';

-- =============================================================================
-- Q01. Tendencia anual de la tasa de falla (pregunta 1)
--      Ventanas: LAG (cambio contra el anio anterior).
-- =============================================================================
CREATE VIEW analisis.q01_tendencia_anual AS
SELECT  anio,
        COUNT(*)                                             AS inspecciones,
        COUNT(*) FILTER (WHERE es_concluyente)               AS concluyentes,
        SUM(falla)                                           AS fallas,
        ROUND(100.0 * AVG(falla), 2)                         AS tasa_falla_pct,
        ROUND(100.0 * AVG(falla), 2)
          - LAG(ROUND(100.0 * AVG(falla), 2)) OVER (ORDER BY anio) AS cambio_vs_anio_anterior_pp,
        ROUND(AVG(num_violaciones) FILTER (WHERE es_concluyente), 2) AS violaciones_promedio,
        (anio = EXTRACT(YEAR FROM (SELECT MAX(fecha) FROM analisis.mv_inspeccion_enriquecida))) AS anio_incompleto
FROM analisis.mv_inspeccion_enriquecida
GROUP BY anio
ORDER BY anio;

-- =============================================================================
-- Q02. Tasa de falla por categoria de establecimiento y nivel de riesgo (pregunta 1)
--      Ventanas: RANK dentro de cada nivel de riesgo; tasa global con SUM() OVER ().
--      Solo combinaciones con al menos 100 inspecciones concluyentes.
-- =============================================================================
CREATE VIEW analisis.q02_falla_categoria_riesgo AS
WITH g AS (
    SELECT  COALESCE(categoria_establecimiento, '(sin tipo)') AS categoria_establecimiento,
            riesgo_nivel,
            COUNT(*)   AS concluyentes,
            SUM(falla) AS fallas
    FROM analisis.mv_inspeccion_enriquecida
    WHERE es_concluyente
    GROUP BY 1, 2
),
-- La tasa global se calcula con TODAS las inspecciones concluyentes, antes de
-- filtrar los grupos pequenos (asi coincide con Q01).
global AS (
    SELECT 100.0 * SUM(fallas) / SUM(concluyentes) AS tasa FROM g
)
SELECT  g.categoria_establecimiento,
        g.riesgo_nivel,
        g.concluyentes,
        g.fallas,
        ROUND(100.0 * g.fallas / g.concluyentes, 2)                               AS tasa_falla_pct,
        ROUND(global.tasa, 2)                                                     AS tasa_global_pct,
        ROUND(100.0 * g.fallas / g.concluyentes - global.tasa, 2)                 AS diferencia_vs_global_pp,
        RANK() OVER (PARTITION BY g.riesgo_nivel ORDER BY 1.0 * g.fallas / g.concluyentes DESC) AS rank_en_su_riesgo
FROM g CROSS JOIN global
WHERE g.concluyentes >= 100
ORDER BY g.riesgo_nivel NULLS LAST, rank_en_su_riesgo;
-- =============================================================================
-- Q03. Violaciones mas citadas por version de catalogo (pregunta 2)
--      Ventanas: participacion y participacion acumulada (Pareto), RANK.
-- =============================================================================
CREATE VIEW analisis.q03_top_violaciones AS
WITH c AS (
    SELECT  v.version_catalogo, v.codigo, v.descripcion,
            COUNT(*) AS citas,
            COUNT(DISTINCT iv.inspeccion_id) AS inspecciones
    FROM normalizado.inspeccion_violacion iv
    JOIN normalizado.violacion v ON v.violacion_id = iv.violacion_id
    GROUP BY v.version_catalogo, v.codigo, v.descripcion
),
r AS (
    SELECT  c.*,
            RANK() OVER (PARTITION BY version_catalogo ORDER BY citas DESC)                    AS rank_version,
            ROUND(100.0 * citas / SUM(citas) OVER (PARTITION BY version_catalogo), 2)          AS pct_citas,
            ROUND(100.0 * SUM(citas) OVER (PARTITION BY version_catalogo ORDER BY citas DESC, codigo
                                           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                  / SUM(citas) OVER (PARTITION BY version_catalogo), 2)                        AS pct_acumulado
    FROM c
)
SELECT version_catalogo, rank_version, codigo, left(descripcion, 90) AS descripcion,
       citas, inspecciones, pct_citas, pct_acumulado
FROM r
WHERE rank_version <= 15
ORDER BY version_catalogo, rank_version, codigo;

-- =============================================================================
-- Q04. Recurrencia: ¿fallar la inspeccion de rutina anterior predice fallar la
--      siguiente de rutina? (pregunta 3)
--      Se usan solo inspecciones de rutina (CANVASS, no reinspeccion) y
--      concluyentes; LAG sobre esa secuencia por negocio.
--      riesgo_relativo = tasa del grupo / tasa de las que siguen a un PASS.
-- =============================================================================
CREATE VIEW analisis.q04_recurrencia AS
WITH rutina AS (
    SELECT  clave_negocio, fecha, inspeccion_id, falla,
            LAG(falla) OVER (PARTITION BY clave_negocio ORDER BY fecha, inspeccion_id) AS falla_previa
    FROM analisis.mv_inspeccion_enriquecida
    WHERE motivo = 'CANVASS' AND NOT es_reinspeccion AND es_concluyente
),
g AS (
    SELECT  CASE falla_previa WHEN 1 THEN 'rutina anterior: FAIL'
                              WHEN 0 THEN 'rutina anterior: PASS / PASS W/ CONDITIONS'
                              ELSE 'primera rutina del negocio' END AS condicion,
            COUNT(*)   AS inspecciones,
            SUM(falla) AS fallas
    FROM rutina
    GROUP BY 1
)
SELECT  condicion, inspecciones, fallas,
        ROUND(100.0 * fallas / inspecciones, 2) AS tasa_falla_pct,
        -- intervalo de confianza al 95 % (aproximacion normal)
        ROUND(100.0 * (1.0 * fallas / inspecciones
              - 1.96 * sqrt((1.0 * fallas / inspecciones) * (1 - 1.0 * fallas / inspecciones) / inspecciones)), 2) AS ic95_inf_pct,
        ROUND(100.0 * (1.0 * fallas / inspecciones
              + 1.96 * sqrt((1.0 * fallas / inspecciones) * (1 - 1.0 * fallas / inspecciones) / inspecciones)), 2) AS ic95_sup_pct,
        ROUND((1.0 * fallas / inspecciones)
              / NULLIF(MAX(1.0 * fallas / inspecciones) FILTER
                       (WHERE condicion = 'rutina anterior: PASS / PASS W/ CONDITIONS') OVER (), 0), 2)
                                                AS riesgo_relativo
FROM g
ORDER BY condicion;

-- =============================================================================
-- Q05. ¿Que pasa despues de una falla? (pregunta 3)
--      Por anio: dias hasta la siguiente inspeccion del negocio (LEAD),
--      mediana y percentil 90, % reinspeccionado en <= 30 dias, y % cuya
--      siguiente inspeccion ya no es FAIL.
-- =============================================================================
CREATE VIEW analisis.q05_seguimiento_fallas AS
SELECT  anio,
        COUNT(*)                                                             AS fallas,
        COUNT(dias_a_siguiente)                                              AS con_inspeccion_siguiente,
        ROUND((percentile_cont(0.5) WITHIN GROUP (ORDER BY dias_a_siguiente))::NUMERIC, 1) AS mediana_dias_a_siguiente,
        ROUND((percentile_cont(0.9) WITHIN GROUP (ORDER BY dias_a_siguiente))::NUMERIC, 1) AS p90_dias_a_siguiente,
        ROUND(100.0 * COUNT(*) FILTER (WHERE dias_a_siguiente <= 30) / COUNT(*), 2)        AS pct_siguiente_en_30_dias,
        ROUND(100.0 * COUNT(*) FILTER (WHERE siguiente_es_reinspeccion) / NULLIF(COUNT(dias_a_siguiente), 0), 2)
                                                                             AS pct_siguiente_es_reinspeccion,
        ROUND(100.0 * COUNT(*) FILTER (WHERE resultado_siguiente IN ('PASS', 'PASS W/ CONDITIONS'))
              / NULLIF(COUNT(*) FILTER (WHERE resultado_siguiente IN ('PASS', 'PASS W/ CONDITIONS', 'FAIL')), 0), 2)
                                                                             AS pct_siguiente_aprueba
FROM analisis.mv_inspeccion_enriquecida
WHERE resultado = 'FAIL'
GROUP BY anio
ORDER BY anio;

-- =============================================================================
-- Q06. Tasa de falla por motivo de inspeccion (pregunta 4)
--      Ventanas: RANK por tasa; participacion en el total de inspecciones.
-- =============================================================================
CREATE VIEW analisis.q06_falla_por_motivo AS
WITH g AS (
    SELECT  motivo, es_reinspeccion,
            COUNT(*)   AS concluyentes,
            SUM(falla) AS fallas,
            AVG(num_violaciones) AS violaciones_promedio
    FROM analisis.mv_inspeccion_enriquecida
    WHERE es_concluyente
    GROUP BY motivo, es_reinspeccion
)
SELECT  motivo, es_reinspeccion, concluyentes, fallas,
        ROUND(100.0 * fallas / concluyentes, 2)                   AS tasa_falla_pct,
        ROUND(100.0 * (1.0 * fallas / concluyentes
              - 1.96 * sqrt((1.0 * fallas / concluyentes) * (1 - 1.0 * fallas / concluyentes) / concluyentes)), 2) AS ic95_inf_pct,
        ROUND(100.0 * (1.0 * fallas / concluyentes
              + 1.96 * sqrt((1.0 * fallas / concluyentes) * (1 - 1.0 * fallas / concluyentes) / concluyentes)), 2) AS ic95_sup_pct,
        ROUND(violaciones_promedio, 2)                            AS violaciones_promedio,
        ROUND(100.0 * concluyentes / SUM(concluyentes) OVER (), 2) AS pct_de_inspecciones,
        RANK() OVER (ORDER BY 1.0 * fallas / concluyentes DESC)   AS rank_tasa
FROM g
WHERE concluyentes >= 100
ORDER BY rank_tasa;

-- =============================================================================
-- Q07. Codigos postales: tasa de falla, cuartil y percentil (pregunta 1)
--      Ventanas: NTILE(4), PERCENT_RANK. Minimo 200 inspecciones concluyentes.
-- =============================================================================
CREATE VIEW analisis.q07_codigo_postal AS
WITH g AS (
    SELECT  codigo_postal,
            COUNT(*)                         AS concluyentes,
            SUM(falla)                       AS fallas,
            COUNT(DISTINCT clave_negocio)    AS negocios,
            AVG(num_violaciones)             AS violaciones_promedio
    FROM analisis.mv_inspeccion_enriquecida
    WHERE es_concluyente AND codigo_postal IS NOT NULL
    GROUP BY codigo_postal
    HAVING COUNT(*) >= 200
)
SELECT  codigo_postal, concluyentes, negocios, fallas,
        ROUND(100.0 * fallas / concluyentes, 2)                                AS tasa_falla_pct,
        ROUND(violaciones_promedio, 2)                                         AS violaciones_promedio,
        NTILE(4) OVER (ORDER BY 1.0 * fallas / concluyentes)                   AS cuartil_tasa,
        ROUND(PERCENT_RANK() OVER (ORDER BY 1.0 * fallas / concluyentes)::NUMERIC, 3) AS percentil
FROM g
ORDER BY tasa_falla_pct DESC;

-- =============================================================================
-- Q08. Serie mensual con promedio movil de 12 meses (pregunta 1)
--      Ventana: SUM() OVER (ROWS BETWEEN 11 PRECEDING AND CURRENT ROW).
--      El promedio movil se pondera por el numero de inspecciones.
-- =============================================================================
CREATE VIEW analisis.q08_tendencia_mensual AS
WITH m AS (
    SELECT  mes_inicio,
            COUNT(*)   AS concluyentes,
            SUM(falla) AS fallas
    FROM analisis.mv_inspeccion_enriquecida
    WHERE es_concluyente
    GROUP BY mes_inicio
)
SELECT  mes_inicio, concluyentes, fallas,
        ROUND(100.0 * fallas / concluyentes, 2) AS tasa_falla_pct,
        ROUND(100.0 * SUM(fallas) OVER w12 / SUM(concluyentes) OVER w12, 2) AS tasa_movil_12m_pct,
        COUNT(*) OVER w12 = 12                                              AS ventana_completa
FROM m
WINDOW w12 AS (ORDER BY mes_inicio ROWS BETWEEN 11 PRECEDING AND CURRENT ROW)
ORDER BY mes_inicio;

-- =============================================================================
-- Q09. Rachas de fallas consecutivas por negocio (pregunta 3)
--      Problema de "islas": ROW_NUMBER() - ROW_NUMBER() por resultado agrupa
--      fallas consecutivas. Se reporta la distribucion (no se nombran negocios).
-- =============================================================================
CREATE VIEW analisis.q09_rachas_fallas AS
WITH s AS (
    SELECT  clave_negocio, falla,
            ROW_NUMBER() OVER (PARTITION BY clave_negocio ORDER BY fecha, inspeccion_id)
          - ROW_NUMBER() OVER (PARTITION BY clave_negocio, falla ORDER BY fecha, inspeccion_id) AS isla
    FROM analisis.mv_inspeccion_enriquecida
    WHERE es_concluyente
),
rachas AS (
    SELECT clave_negocio, COUNT(*) AS largo
    FROM s WHERE falla = 1
    GROUP BY clave_negocio, isla
),
por_negocio AS (
    SELECT  n.clave_negocio, COALESCE(MAX(r.largo), 0) AS racha_max
    FROM (SELECT DISTINCT clave_negocio FROM s) n
    LEFT JOIN rachas r USING (clave_negocio)
    GROUP BY n.clave_negocio
)
SELECT  CASE WHEN racha_max >= 5 THEN '5+' ELSE racha_max::TEXT END AS racha_maxima_de_fallas,
        COUNT(*)                                                     AS negocios,
        ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)           AS pct_negocios,
        ROUND(100.0 * SUM(COUNT(*)) OVER (ORDER BY MIN(racha_max) ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
              / SUM(COUNT(*)) OVER (), 2)                            AS pct_acumulado
FROM por_negocio
GROUP BY 1
ORDER BY MIN(racha_max);

-- =============================================================================
-- Q10. Estacionalidad: tasa de falla por mes del anio y por dia de la semana
-- =============================================================================
CREATE VIEW analisis.q10_estacionalidad AS
SELECT 'mes' AS dimension, mes AS valor, COUNT(*) AS concluyentes,
       ROUND(100.0 * AVG(falla), 2) AS tasa_falla_pct,
       ROUND(100.0 * AVG(falla), 2) - ROUND(100.0 * SUM(SUM(falla)) OVER () / SUM(COUNT(*)) OVER (), 2) AS diferencia_vs_promedio_pp
FROM analisis.mv_inspeccion_enriquecida WHERE es_concluyente GROUP BY mes
UNION ALL
SELECT 'dia_semana', dia_semana, COUNT(*),
       ROUND(100.0 * AVG(falla), 2),
       ROUND(100.0 * AVG(falla), 2) - ROUND(100.0 * SUM(SUM(falla)) OVER () / SUM(COUNT(*)) OVER (), 2)
FROM analisis.mv_inspeccion_enriquecida WHERE es_concluyente GROUP BY dia_semana
ORDER BY 1, 2;

-- =============================================================================
-- Q11. Las 3 violaciones mas citadas en cada categoria de establecimiento
--      (catalogo vigente desde 2018-07-01). Ventana: ROW_NUMBER por categoria.
-- =============================================================================
CREATE VIEW analisis.q11_violaciones_por_categoria AS
WITH c AS (
    SELECT  COALESCE(e.categoria_establecimiento, '(sin tipo)') AS categoria_establecimiento,
            v.codigo, v.descripcion,
            COUNT(*) AS citas,
            COUNT(DISTINCT e.inspeccion_id) AS inspecciones
    FROM analisis.mv_inspeccion_enriquecida e
    JOIN normalizado.inspeccion_violacion iv ON iv.inspeccion_id = e.inspeccion_id
    JOIN normalizado.violacion v             ON v.violacion_id = iv.violacion_id
    WHERE e.version_catalogo = 'DESDE_2018_07'
    GROUP BY 1, 2, 3
),
t AS (
    SELECT  c.*,
            ROW_NUMBER() OVER (PARTITION BY categoria_establecimiento ORDER BY citas DESC, codigo) AS posicion,
            ROUND(100.0 * citas / SUM(citas) OVER (PARTITION BY categoria_establecimiento), 2)   AS pct_en_categoria
    FROM c
)
SELECT categoria_establecimiento, posicion, codigo, left(descripcion, 90) AS descripcion,
       citas, pct_en_categoria
FROM t
WHERE posicion <= 3
ORDER BY categoria_establecimiento, posicion;
-- =============================================================================
-- Descripciones e indice de las consultas
-- =============================================================================
COMMENT ON VIEW analisis.q01_tendencia_anual IS 'Q01 (P1). Tasa de falla por anio y cambio contra el anio anterior (LAG).';
COMMENT ON VIEW analisis.q02_falla_categoria_riesgo IS 'Q02 (P1). Tasa de falla por categoria de establecimiento y nivel de riesgo; RANK dentro de cada riesgo.';
COMMENT ON VIEW analisis.q03_top_violaciones IS 'Q03 (P2). 15 violaciones mas citadas por version del catalogo, con participacion acumulada (Pareto).';
COMMENT ON VIEW analisis.q04_recurrencia IS 'Q04 (P3). Tasa de falla en rutina segun el resultado de la rutina anterior; riesgo relativo e IC 95 %.';
COMMENT ON VIEW analisis.q05_seguimiento_fallas IS 'Q05 (P3). Despues de un FAIL: dias a la siguiente inspeccion y si aprueba (LEAD).';
COMMENT ON VIEW analisis.q06_falla_por_motivo IS 'Q06 (P4). Tasa de falla por motivo de inspeccion y reinspeccion, con IC 95 %.';
COMMENT ON VIEW analisis.q07_codigo_postal IS 'Q07 (P1). Tasa de falla por codigo postal (>= 200 inspecciones); cuartil (NTILE) y percentil.';
COMMENT ON VIEW analisis.q08_tendencia_mensual IS 'Q08 (P1). Tasa de falla mensual y promedio movil de 12 meses.';
COMMENT ON VIEW analisis.q09_rachas_fallas IS 'Q09 (P3). Negocios segun su racha maxima de fallas consecutivas (gaps and islands).';
COMMENT ON VIEW analisis.q10_estacionalidad IS 'Q10 (P1). Tasa de falla por mes del anio y por dia de la semana (1 = lunes).';
COMMENT ON VIEW analisis.q11_violaciones_por_categoria IS 'Q11 (P2). Las 3 violaciones mas citadas por categoria de establecimiento (catalogo desde 2018-07).';
CREATE VIEW analisis.indice AS
SELECT  c.relname              AS consulta,
        obj_description(c.oid) AS descripcion
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'analisis' AND c.relkind IN ('v', 'm') AND c.relname <> 'indice'
ORDER BY c.relname;
SELECT * FROM analisis.indice;
