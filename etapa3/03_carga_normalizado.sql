-- =============================================================================
-- 03_carga_normalizado.sql  (Etapa 3)
-- Carga el esquema "normalizado" a partir de staging.inspecciones_limpias y
-- staging.violaciones_1fn (creada por 01_dependencias.sql).
--
-- Toda la carga es un solo bloque DO: PostgreSQL lo ejecuta como una sola
-- transaccion, asi que si algo falla no queda nada a medias (sin importar si
-- DBeaver esta en modo Auto-commit).
--
-- Como ejecutarlo en DBeaver: "Execute SQL Script" (Alt+X). Tarda alrededor de
-- un minuto. El avance aparece en el panel "Output" (mensajes NOTICE); al final
-- se muestra el numero de filas de cada tabla.
-- Requisitos: 01_dependencias.sql y 02_esquema_normalizado.sql.
-- =============================================================================

SET client_min_messages = notice;

DO $carga$
BEGIN
TRUNCATE normalizado.inspeccion_violacion, normalizado.violacion, normalizado.inspeccion,
         normalizado.establecimiento, normalizado.direccion, normalizado.riesgo,
         normalizado.tipo_establecimiento, normalizado.tipo_inspeccion, normalizado.resultado
         RESTART IDENTITY;
--
    RAISE NOTICE 'Paso 1: Catalogos';
-- -----------------------------------------------------------------------------
-- 1. Catalogos
-- -----------------------------------------------------------------------------
INSERT INTO normalizado.riesgo (descripcion, nivel)
SELECT DISTINCT risk, risk_nivel
FROM staging.inspecciones_limpias
WHERE risk IS NOT NULL
ORDER BY risk_nivel NULLS LAST, risk;
--
-- La categoria agrupa los tipos capturados libremente. Se aplica la PRIMERA
-- regla que coincide (p. ej. "RESTAURANT/BAR" -> RESTAURANTE). La lista de
-- tipos por categoria se revisa en 04_verificacion_normalizado.sql (V7).
INSERT INTO normalizado.tipo_establecimiento (nombre, categoria)
SELECT  t.facility_type,
        CASE
          WHEN t.facility_type ~ 'DAY ?CARE|CHILDREN|CHILD CARE|PRE-?SCHOOL|HEAD START'      THEN 'GUARDERIA'
          WHEN t.facility_type ~ 'SCHOOL|COLLEGE|UNIVERSITY|CHARTER'                         THEN 'ESCUELA'
          WHEN t.facility_type ~ 'HOSPITAL|LONG.?TERM|NURSING|ASSISTED LIVING|SENIOR|REHAB'  THEN 'HOSPITAL / CUIDADO'
          WHEN t.facility_type ~ 'MOBILE|FOOD TRUCK|\mCART\M|PUSH'                           THEN 'MOVIL'
          WHEN t.facility_type ~ 'CATER|BANQUET'                                             THEN 'CATERING / BANQUETES'
          WHEN t.facility_type ~ 'RESTAURANT|DINER'                                          THEN 'RESTAURANTE'
          WHEN t.facility_type ~ 'BAKERY|PASTRY|DONUT'                                       THEN 'PANADERIA'
          WHEN t.facility_type ~ 'COFFEE|CAFE|\mTEA\M'                                       THEN 'CAFE'
          WHEN t.facility_type ~ 'TAVERN|\mBAR\M|LOUNGE|LIQUOR|BREWERY|WINE'                 THEN 'BAR / TABERNA'
          WHEN t.facility_type ~ 'GROCERY|CONVENIENCE|MARKET|STORE|GAS STATION|\mDELI\M|MART' THEN 'TIENDA / ABARROTES'
          WHEN t.facility_type ~ 'WHOLESALE|WAREHOUSE|DISTRIBUT'                             THEN 'MAYORISTA'
          ELSE 'OTRO'
        END
FROM (SELECT DISTINCT facility_type FROM staging.inspecciones_limpias
      WHERE facility_type IS NOT NULL) t
ORDER BY 1;
--
INSERT INTO normalizado.tipo_inspeccion (nombre)
SELECT DISTINCT inspection_type FROM staging.inspecciones_limpias
WHERE inspection_type IS NOT NULL ORDER BY 1;
--
INSERT INTO normalizado.resultado (nombre)
SELECT DISTINCT results FROM staging.inspecciones_limpias
WHERE results IS NOT NULL ORDER BY 1;
--
    RAISE NOTICE 'Paso 2: Direcciones';
-- -----------------------------------------------------------------------------
-- 2. Direcciones. Para hacer valer (calle, ciudad, estado, cp) -> (lat, lon)
--    se elige el par de coordenadas mas frecuente de cada direccion (moda);
--    en empate, el menor. Las inspecciones sin calle no tienen direccion.
-- -----------------------------------------------------------------------------
INSERT INTO normalizado.direccion (calle, ciudad, estado, codigo_postal, latitud, longitud)
SELECT  address, city, state, zip,
        moda[1], moda[2]
FROM (
    SELECT  address, city, state, zip,
            mode() WITHIN GROUP (ORDER BY ARRAY[latitude, longitude])
                FILTER (WHERE latitude IS NOT NULL) AS moda
    FROM staging.inspecciones_limpias
    WHERE address IS NOT NULL
    GROUP BY address, city, state, zip
) d
ORDER BY address, city, state, zip;
--
    RAISE NOTICE 'Paso 3: Establecimientos: cada combinacion distinta de licencia, nombres y direccion';
-- -----------------------------------------------------------------------------
-- 3. Establecimientos: cada combinacion distinta de licencia, nombres y direccion.
-- -----------------------------------------------------------------------------
INSERT INTO normalizado.establecimiento (numero_licencia, nombre_dba, nombre_aka, direccion_id)
SELECT DISTINCT l.license_num, l.dba_name, l.aka_name, d.direccion_id
FROM staging.inspecciones_limpias l
LEFT JOIN normalizado.direccion d
       ON  d.calle = l.address
       AND COALESCE(d.ciudad, '')              = COALESCE(l.city, '')
       AND COALESCE(d.estado, '')              = COALESCE(l.state, '')
       AND COALESCE(d.codigo_postal::TEXT, '') = COALESCE(l.zip::TEXT, '')
ORDER BY 1, 2, 3, 4;
--
    RAISE NOTICE 'Paso 4: Inspecciones';
-- -----------------------------------------------------------------------------
-- 4. Inspecciones
--    Los joins comparan con COALESCE(columna, centinela) en lugar de
--    IS NOT DISTINCT FROM para que PostgreSQL pueda usar hash join (con
--    IS NOT DISTINCT FROM usa ciclos anidados: horas con 300 mil filas).
--    Los centinelas ('' y -1) no pueden aparecer en los datos: la Etapa 2
--    convierte '' en NULL y las llaves y licencias son positivas.
-- -----------------------------------------------------------------------------
INSERT INTO normalizado.inspeccion (inspeccion_id, establecimiento_id, fecha, tipo_inspeccion_id,
                                    resultado_id, tipo_establecimiento_id, riesgo_id)
SELECT  l.inspection_id,
        e.establecimiento_id,
        l.inspection_date,
        ti.tipo_inspeccion_id,
        r.resultado_id,
        te.tipo_establecimiento_id,
        ri.riesgo_id
FROM staging.inspecciones_limpias l
LEFT JOIN normalizado.direccion d
       ON  d.calle = l.address
       AND COALESCE(d.ciudad, '')              = COALESCE(l.city, '')
       AND COALESCE(d.estado, '')              = COALESCE(l.state, '')
       AND COALESCE(d.codigo_postal::TEXT, '') = COALESCE(l.zip::TEXT, '')
JOIN normalizado.establecimiento e
       ON  COALESCE(e.numero_licencia, -1) = COALESCE(l.license_num, -1)
       AND COALESCE(e.nombre_dba, '')      = COALESCE(l.dba_name, '')
       AND COALESCE(e.nombre_aka, '')      = COALESCE(l.aka_name, '')
       AND COALESCE(e.direccion_id, -1)    = COALESCE(d.direccion_id, -1)
LEFT JOIN normalizado.tipo_inspeccion      ti ON ti.nombre      = l.inspection_type
LEFT JOIN normalizado.resultado            r  ON r.nombre       = l.results
LEFT JOIN normalizado.tipo_establecimiento te ON te.nombre      = l.facility_type
LEFT JOIN normalizado.riesgo               ri ON ri.descripcion = l.risk;
--
    RAISE NOTICE 'Paso 5: Catalogo de violaciones: una descripcion por (version, codigo)';
-- -----------------------------------------------------------------------------
-- 5. Catalogo de violaciones: una descripcion por (version, codigo).
--    Si un codigo aparece con varias descripciones (D-VIOL-2), se usa la mas
--    frecuente; en empate, la primera alfabeticamente.
-- -----------------------------------------------------------------------------
INSERT INTO normalizado.violacion (version_catalogo, codigo, descripcion)
SELECT version_catalogo, codigo, descripcion
FROM (
    SELECT  version_catalogo, codigo, descripcion,
            ROW_NUMBER() OVER (PARTITION BY version_catalogo, codigo
                               ORDER BY COUNT(*) DESC, descripcion) AS rn
    FROM staging.violaciones_1fn
    WHERE orden > 0 AND codigo IS NOT NULL AND version_catalogo IS NOT NULL
      AND descripcion IS NOT NULL
    GROUP BY version_catalogo, codigo, descripcion
) t
WHERE rn = 1
ORDER BY version_catalogo, codigo;
--
    RAISE NOTICE 'Paso 6: Detalle inspeccion-violacion';
-- -----------------------------------------------------------------------------
-- 6. Detalle inspeccion-violacion
-- -----------------------------------------------------------------------------
INSERT INTO normalizado.inspeccion_violacion (inspeccion_id, orden, violacion_id, comentario)
SELECT  v.inspection_id, v.orden, c.violacion_id, v.comentario
FROM staging.violaciones_1fn v
JOIN normalizado.violacion c
  ON c.version_catalogo = v.version_catalogo AND c.codigo = v.codigo
WHERE v.orden > 0;
--
    RAISE NOTICE 'Paso 7: Auditoria: violaciones de staging que no se pudieron cargar';
-- -----------------------------------------------------------------------------
-- 7. Auditoria: violaciones de staging que no se pudieron cargar
-- -----------------------------------------------------------------------------
-- La tabla se crea una sola vez y despues solo se vacia: asi se puede volver a
-- ejecutar este script aunque existan vistas que la usan (etapa3.v4).
CREATE TABLE IF NOT EXISTS staging.violaciones_no_cargadas AS
SELECT v.*, ''::TEXT AS motivo FROM staging.violaciones_1fn v WITH NO DATA;
TRUNCATE staging.violaciones_no_cargadas;
INSERT INTO staging.violaciones_no_cargadas
SELECT  v.*,
        CASE WHEN v.orden = 0                 THEN 'texto antes de la primera violacion'
             WHEN v.version_catalogo IS NULL  THEN 'inspeccion sin fecha: version desconocida'
             WHEN v.codigo IS NULL            THEN 'sin codigo'
             ELSE 'otro' END
FROM staging.violaciones_1fn v
WHERE NOT EXISTS (SELECT 1 FROM normalizado.inspeccion_violacion iv
                  WHERE iv.inspeccion_id = v.inspection_id AND iv.orden = v.orden);
    RAISE NOTICE 'Carga terminada';
END
$carga$;

ANALYZE normalizado.riesgo, normalizado.tipo_establecimiento, normalizado.tipo_inspeccion,
        normalizado.resultado, normalizado.direccion, normalizado.establecimiento,
        normalizado.inspeccion, normalizado.violacion, normalizado.inspeccion_violacion;

SELECT 'riesgo' AS tabla, COUNT(*) AS filas FROM normalizado.riesgo
UNION ALL SELECT 'tipo_establecimiento', COUNT(*) FROM normalizado.tipo_establecimiento
UNION ALL SELECT 'tipo_inspeccion',      COUNT(*) FROM normalizado.tipo_inspeccion
UNION ALL SELECT 'resultado',            COUNT(*) FROM normalizado.resultado
UNION ALL SELECT 'direccion',            COUNT(*) FROM normalizado.direccion
UNION ALL SELECT 'establecimiento',      COUNT(*) FROM normalizado.establecimiento
UNION ALL SELECT 'inspeccion',           COUNT(*) FROM normalizado.inspeccion
UNION ALL SELECT 'violacion',            COUNT(*) FROM normalizado.violacion
UNION ALL SELECT 'inspeccion_violacion', COUNT(*) FROM normalizado.inspeccion_violacion
UNION ALL SELECT 'staging.violaciones_no_cargadas', COUNT(*) FROM staging.violaciones_no_cargadas;
