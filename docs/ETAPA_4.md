# Etapa 4 — Análisis de resultados

> Resultados obtenidos con los datos descargados el **30 de noviembre de 2026** (319,105 inspecciones;
> 273,907 concluyentes). Las cifras se verificaron entre consultas: los totales de Q01, Q05 y Q10
> coinciden, y las 133,155 rutinas de Q04 son las mismas de Q06. Las tablas completas y las gráficas
> están en `resultados/etapa4/` (generadas con `02_reporte.py`).
>
> **Nota de DBeaver:** la cuadrícula muestra y copia solo las primeras 200 filas. Para tablas largas
> (Q08) usa **Export Data**, que exporta todas.

## Índice
1. [Objetivo y preguntas](#1-objetivo-y-preguntas)
2. [Archivos y ejecución](#2-archivos-y-ejecución)
3. [Atributos enriquecidos](#3-atributos-enriquecidos)
4. [Técnicas SQL por consulta](#4-técnicas-sql-por-consulta)
5. [Resultados](#5-resultados)
6. [Limitaciones](#6-limitaciones)
7. [Conclusiones](#7-conclusiones)

---

## 1. Objetivo y preguntas

**Objetivo (Etapa 1):** identificar qué características de un establecimiento y de su historial se
asocian con fallar una inspección sanitaria, y cuáles son las violaciones más frecuentes y
recurrentes, para apoyar la priorización de inspecciones.

| Pregunta | Consultas |
|---|---|
| P1. ¿Cómo varía la tasa de falla por tipo de establecimiento, riesgo, código postal y tiempo? | Q01, Q02, Q07, Q08, Q10 |
| P2. ¿Cuáles son las violaciones más frecuentes antes y después de julio de 2018? | Q03, Q11 |
| P3. ¿Los establecimientos que fallan tienden a volver a fallar? ¿Qué pasa después de una falla? | Q04, Q05, Q09 |
| P4. ¿Las inspecciones por queja fallan más que las de rutina? | Q06 |

**Medida principal — tasa de falla:** porcentaje de inspecciones con resultado `FAIL` entre las
**concluyentes** (`PASS`, `PASS W/ CONDITIONS`, `FAIL`). Se excluyen `OUT OF BUSINESS`, `NO ENTRY`,
`NOT READY` y similares porque en ellas no se evaluó el cumplimiento; incluirlas en el denominador
bajaría artificialmente la tasa.

---

## 2. Archivos y ejecución

```
etapa4/
├── 01_analisis.sql   # esquema "analisis": vista materializada enriquecida + vistas q01–q11 (DBeaver)
└── 02_reporte.py     # opcional: genera las gráficas PNG y reporte.md (Python)
resultados/etapa4/
├── csv/q01_tendencia_anual.csv … q11_violaciones_por_categoria.csv
├── graficas/*.png
└── reporte.md        # todas las tablas y gráficas, generado
```

**Requisito:** Etapa 3 completa (esquema `normalizado` cargado).

### Paso 1. Consultas (DBeaver)
Abre `etapa4/01_analisis.sql` y ejecútalo con **Alt+X** (menos de un minuto: calcula la vista
materializada). Al final muestra `analisis.indice` con la descripción de cada consulta.

**F5** en el navegador → `Schemas` → `analisis` → `Vistas` → doble clic en `q01_…` … `q11_…` →
pestaña **Data**. Para las tablas de este documento: clic derecho sobre la vista → **Export Data** →
**Markdown**. También se pueden consultar en el editor SQL:

```sql
SELECT * FROM analisis.q04_recurrencia;
```

### Paso 2. Gráficas y reporte (Python, opcional pero recomendado)
DBeaver muestra las tablas; las gráficas las genera `02_reporte.py`. Hay dos formas de darle los
datos:

**A) Directo de la base de datos (recomendada).** Desde la raíz del repositorio, en PowerShell:

```powershell
py -m pip install matplotlib "psycopg[binary]"
$env:DATABASE_URL = "postgresql://postgres:CONTRASENA@localhost:5435/comida_chicago"
py etapa4/02_reporte.py
```

(En Linux o macOS: `python3 -m pip …`, `export DATABASE_URL=…`, `python3 etapa4/02_reporte.py`.)
Ajusta usuario, contraseña, puerto y nombre de la base a los de tu conexión de DBeaver (clic derecho
sobre la conexión → *Edit Connection*).

**B) Desde CSV exportados con DBeaver.** Selecciona las 11 vistas `q01`–`q11` en el navegador → clic
derecho → **Export Data** → **CSV** → carpeta `resultados/etapa4/csv/`, patrón de nombre de archivo
`${table}` (para que se llamen `q01_tendencia_anual.csv`, etc.), delimitador `,`, encabezado arriba.
Después, sin definir `DATABASE_URL`:

```powershell
py -m pip install matplotlib
py etapa4/02_reporte.py
```

Si con la forma B alguna gráfica sale vacía, revisa que DBeaver no haya exportado los números con
separador de miles o coma decimal, o usa la forma A.

En ambos casos el resultado queda en `resultados/etapa4/`: `reporte.md` con todas las tablas y
gráficas, y las imágenes en `graficas/`, que este documento ya enlaza.

### Si cambian los datos
`01_analisis.sql` se puede volver a ejecutar en cualquier momento. Si se modifican datos del esquema
normalizado (por ejemplo, con la API de la Etapa 5) basta con refrescar la vista materializada:

```sql
REFRESH MATERIALIZED VIEW analisis.mv_inspeccion_enriquecida;
```

Si se vuelve a ejecutar `etapa3/02_esquema_normalizado.sql`, el esquema `analisis` se borra junto con
`normalizado`: hay que volver a ejecutar `01_analisis.sql`.

---

## 3. Atributos enriquecidos

`analisis.mv_inspeccion_enriquecida` tiene una fila por inspección con fecha y agrega atributos que
no existen en el conjunto original:

| Atributo | Cómo se obtiene | Para qué sirve |
|---|---|---|
| `clave_negocio` | `'L' \|\| numero_licencia`, o `'E' \|\| establecimiento_id` si no hay licencia | Seguir a un negocio en el tiempo aunque cambie de nombre (la licencia no determina el nombre, Etapa 3) |
| `anio`, `mes`, `dia_semana`, `mes_inicio` | `EXTRACT`, `date_trunc` sobre `fecha` | Series de tiempo y estacionalidad |
| `version_catalogo` | `normalizado.version_por_fecha(fecha)` | Comparar violaciones solo dentro del mismo catálogo |
| `motivo` | `tipo_inspeccion` sin el sufijo `RE-INSPECTION` (expresión regular) | Agrupar inspección original y reinspección |
| `es_reinspeccion` | `tipo_inspeccion ~ 'RE-?\s*INSPECTION$'` | Separar visitas de seguimiento |
| `es_concluyente`, `falla` | `CASE` sobre el resultado | Numerador y denominador de la tasa de falla (`AVG(falla)`) |
| `categoria_establecimiento` | Catálogo `tipo_establecimiento.categoria` | Comparar grupos homogéneos |
| `num_violaciones` | `COUNT(*)` del detalle por inspección | Intensidad del incumplimiento |
| `n_inspeccion` | `ROW_NUMBER() OVER (PARTITION BY clave_negocio ORDER BY fecha)` | Posición de la inspección en el historial |
| `dias_desde_previa` | `fecha − LAG(fecha) OVER (…)` | Frecuencia de inspección |
| `dias_a_siguiente`, `resultado_siguiente`, `siguiente_es_reinspeccion` | `LEAD(…) OVER (…)` | Qué ocurre después de una falla |

---

## 4. Técnicas SQL por consulta

| Consulta | Filtrado | Agrupamiento | Agregación | Funciones de ventana | Otros |
|---|---|---|---|---|---|
| mv_inspeccion_enriquecida | `WHERE fecha IS NOT NULL` | `GROUP BY` (num_violaciones) | `COUNT` | `ROW_NUMBER`, `LAG`, `LEAD` con `WINDOW` | CTE, expresiones regulares |
| Q01 | — | año | `COUNT`, `SUM`, `AVG`, `FILTER` | `LAG` | subconsulta escalar |
| Q02 | concluyentes, `n ≥ 100` | categoría × riesgo | `COUNT`, `SUM` | `RANK() OVER (PARTITION BY …)` | CTE, `CROSS JOIN` con la tasa global |
| Q03 | top 15 | versión × código | `COUNT`, `COUNT(DISTINCT)` | `RANK`, participación y acumulado con `ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW` | Pareto |
| Q04 | rutina, no reinspección, concluyentes | condición previa | `COUNT`, `SUM` | `LAG` por negocio, `MAX() FILTER … OVER ()` | IC 95 % |
| Q05 | solo `FAIL` | año | `percentile_cont`, `COUNT … FILTER` | (usa `LEAD` de la vista) | agregados de conjunto ordenado |
| Q06 | concluyentes, `n ≥ 100` | motivo × reinspección | `COUNT`, `SUM`, `AVG` | `RANK`, `SUM() OVER ()` | IC 95 % |
| Q07 | `n ≥ 200` (`HAVING`) | código postal | `COUNT`, `COUNT(DISTINCT)`, `AVG` | `NTILE(4)`, `PERCENT_RANK` | |
| Q08 | concluyentes | mes | `COUNT`, `SUM` | `SUM() OVER (ROWS BETWEEN 11 PRECEDING AND CURRENT ROW)` | promedio móvil ponderado |
| Q09 | concluyentes | negocio × isla | `COUNT`, `MAX` | diferencia de `ROW_NUMBER` (*gaps and islands*), acumulado | |
| Q10 | concluyentes | mes / día | `AVG`, `COUNT` | `SUM(SUM(…)) OVER ()` | `UNION ALL` |
| Q11 | catálogo 2018+ | categoría × código | `COUNT` | `ROW_NUMBER() OVER (PARTITION BY …)`, participación | |

---

## 5. Resultados

Las gráficas se ven aquí una vez generadas (`../resultados/etapa4/graficas/`). Las tablas completas
están en [`resultados/etapa4/reporte.md`](../resultados/etapa4/reporte.md).

### Q01. Tendencia anual de la tasa de falla — P1
![Q01](../resultados/etapa4/graficas/q01_tendencia_anual.png)

- **Cómo leer el resultado:** compara la tasa entre años completos (el último año se marca como
  incompleto). Revisa si hay un cambio de nivel alrededor de 2018: puede deberse al nuevo
  procedimiento de inspección y no a un cambio real en el cumplimiento. Revisa 2020 (pandemia): el
  número de inspecciones y su composición por motivo cambiaron.
- **Hallazgo:** la tasa de falla global es de **22.43 %** (61,426 FAIL de 273,907 inspecciones
  concluyentes). La serie tiene tres fases: un descenso de **25.91 %** en 2010 a **19.62 %** en 2013
  (el mínimo), un aumento gradual hasta **24.88 %** en 2022–2023 y un nuevo descenso a cerca de
  **21 %** en 2024–2026 (2026 incompleto, datos al 30 de noviembre). El volumen de inspecciones cae
  en 2018 (17,191; cambio de procedimiento) y en 2020–2021 (15,123 y 15,868; pandemia). A partir de
  2012 la proporción de inspecciones concluyentes baja de 94–96 % a 81–87 %, lo que limita la
  comparación directa con 2010–2011.
- **Relevancia para el objetivo:** establece la línea base (22.43 %) contra la que se comparan
  todos los grupos de las consultas siguientes.

### Q02. Tasa de falla por categoría y nivel de riesgo — P1
Tabla en `reporte.md` (Q02).

- **Cómo leer el resultado:** `diferencia_vs_global_pp` indica cuántos puntos porcentuales está cada
  combinación por encima o debajo de la tasa global; `rank_en_su_riesgo` ordena las categorías
  dentro del mismo nivel de riesgo, que es la comparación justa (el riesgo determina la frecuencia
  de inspección).

| Categoría | Riesgo 1 (alto) | Riesgo 2 | Riesgo 3 (bajo) |
|---|---|---|---|
| Tiendas / abarrotes | 21.82 % (12,069) | 28.09 % (10,130) | 28.91 % (11,514) |
| Restaurantes | 21.91 % (153,610) | 20.35 % (31,333) | 24.41 % (2,233) |
| Bares / tabernas | — | 30.23 % (129) | 37.11 % (1,579) |
| Sin tipo registrado | 49.34 % (377) | 53.99 % (163) | 56.67 % (180) |

Entre paréntesis: inspecciones concluyentes.

- **Hallazgo:** dentro del riesgo alto (nivel 1), las tasas de falla por categoría se concentran
  cerca del promedio global, entre 19.1 % (catering) y 24.4 % (panaderías); los restaurantes, el
  grupo más numeroso con 153,610 inspecciones concluyentes, tienen 21.91 %. Contra lo que sugiere
  su nombre, la categoría de riesgo **no ordena** la tasa de falla: en tiendas de abarrotes la tasa
  sube de 21.8 % (riesgo 1) a 28.1 % (riesgo 2) y 28.9 % (riesgo 3), y los bares de riesgo 3
  alcanzan 37.1 %. Esto es coherente con que el riesgo clasifica el peligro potencial del tipo de
  alimento y la frecuencia de inspección, no el desempeño del establecimiento. Las inspecciones sin
  tipo de establecimiento registrado fallan entre 49 % y 57 %, lo que se reporta como un problema de
  calidad de datos. Las tasas de grupos con menos de 300 inspecciones (p. ej., hospitales y
  mayoristas en riesgo 2) deben interpretarse con cautela.
- **Relevancia:** la categoría de riesgo sola no basta para priorizar: tiendas de abarrotes y bares
  de riesgo bajo fallan más que el promedio y podrían merecer más visitas de las que les asigna su
  categoría.

### Q03. Violaciones más citadas por catálogo — P2
![Q03](../resultados/etapa4/graficas/q03_top_violaciones.png)

- **Cómo leer el resultado:** `pct_acumulado` muestra cuántas violaciones concentran la mayoría de
  las citas (principio de Pareto). No compares códigos entre catálogos: el mismo número significa
  cosas distintas.
- **Hallazgo:** las violaciones más citadas en ambos catálogos son de **infraestructura y limpieza**,
  no de manejo de alimentos. Antes del 1 de julio de 2018, las siete más frecuentes (pisos, paredes y
  techos, limpieza de equipo, superficies, ventilación y plomería, orden del local e iluminación)
  concentran el 70.4 % de las citas; la temperatura de alimentos potencialmente peligrosos representa
  solo el 1.73 %. Desde 2018 el código 55 (instalaciones físicas) es el más citado (17.0 %), y los
  cinco códigos de instalaciones y superficies del top suman 41.6 %. El catálogo nuevo distribuye
  más las citas: los cinco y diez códigos principales cubren 42 % y 64 %, frente a 59 % y 80 % antes
  de 2018. Además, cinco violaciones de capacitación y procedimientos (alérgenos, protocolo ante
  vómito o diarrea, conocimiento del personal, capacitación de manipuladores y certificado sanitario)
  suman 16.7 % de las citas. Desde 2018 un mismo código puede citarse varias veces en una
  inspección; el código 55, por ejemplo, promedia 1.49 citas por inspección (86,741 citas en 58,312
  inspecciones), lo que justifica la llave `(inspeccion_id, orden)` del detalle (Etapa 3).
- **Relevancia:** la mayoría de los incumplimientos se resuelve con mantenimiento, limpieza y
  capacitación; campañas de capacitación podrían reducir una parte importante de las citas sin
  necesidad de más visitas.

### Q04. Recurrencia — P3
![Q04](../resultados/etapa4/graficas/q04_recurrencia.png)

- **Cómo leer el resultado:** `riesgo_relativo` compara la tasa de falla de una inspección de rutina
  cuando la rutina anterior falló contra cuando aprobó. Un valor mayor que 1 cuyo intervalo de
  confianza (`ic95_inf_pct`–`ic95_sup_pct`) no se traslapa con el de la otra condición indica
  recurrencia. Se usan solo rutinas (`CANVASS`) para no mezclar con reinspecciones, que ocurren
  justamente después de fallar.

| Condición | Inspecciones | Tasa de falla | IC 95 % | Riesgo relativo |
|---|---|---|---|---|
| Rutina anterior: FAIL | 22,826 | **30.11 %** | 29.52 – 30.71 | **1.49** |
| Rutina anterior: PASS / PASS W/ CONDITIONS | 83,532 | 20.22 % | 19.94 – 20.49 | 1.00 |
| Primera rutina registrada | 26,797 | 23.78 % | 23.27 – 24.28 | 1.18 |

- **Hallazgo:** en las 133,155 inspecciones de rutina analizadas, la tasa de falla cuando la rutina
  anterior del mismo negocio fue FAIL es de 30.11 % (IC 95 %: 29.52–30.71), frente a 20.22 % (IC
  95 %: 19.94–20.49) cuando fue aprobatoria: un riesgo relativo de 1.49. Los intervalos no se
  traslapan, por lo que la diferencia no es atribuible al azar. Las primeras rutinas registradas
  fallan 23.78 %; como los datos inician en 2010, este grupo mezcla negocios nuevos con negocios cuyo
  historial previo no está disponible. El resultado indica una asociación, no una relación causal:
  es consistente con que algunos establecimientos tengan problemas persistentes de cumplimiento.
- **Relevancia:** el historial es el mejor criterio de priorización encontrado: separa a los
  negocios por 10 puntos (30 % contra 20 %), mientras que la categoría de riesgo (Q02) no los
  distingue bien. Una política podría adelantar la siguiente rutina de quienes fallaron la anterior.

### Q05. Seguimiento después de una falla — P3
![Q05](../resultados/etapa4/graficas/q05_seguimiento_fallas.png)

- **Cómo leer el resultado:** mediana y percentil 90 de días hasta la siguiente inspección del mismo
  negocio; porcentaje reinspeccionado en 30 días o menos; porcentaje cuya siguiente inspección ya no
  es `FAIL`. Una falla sin inspección siguiente puede ser un cierre o simplemente el final del
  periodo observado (`con_inspeccion_siguiente`).
- **Hallazgo:** el 98.7 % de las 61,426 inspecciones FAIL tiene una inspección posterior del mismo
  negocio. La mediana de días hasta esa inspección es de 7 a 8 días en todos los años, mientras que
  el percentil 90 bajó de 59 días en 2010 a entre 13 y 22 días desde 2013. La proporción de fallas con
  seguimiento en 30 días o menos pasó de 77.8 % en 2010 a más de 91 % desde 2013, y desde 2015 entre
  95 % y 98 % de esos seguimientos son reinspecciones formales. Entre 85 % y 92 % de los negocios
  aprueban la inspección siguiente a una falla. Sin embargo, junto con Q04 (30.1 % de falla en la
  rutina posterior a una rutina fallida, contra 20.2 %), esto sugiere que la corrección lograda para
  aprobar la reinspección no siempre se sostiene. En 2026 la cobertura es menor (95.2 %) porque las
  fallas recientes aún no se reinspeccionan.
- **Relevancia:** el sistema de reinspección funciona bien a corto plazo; la oportunidad está en el
  seguimiento a mediano plazo de los negocios que fallaron.

### Q06. Tasa de falla por motivo de inspección — P4
![Q06](../resultados/etapa4/graficas/q06_falla_por_motivo.png)

- **Cómo leer el resultado:** compara `COMPLAINT` contra `CANVASS` (ambas sin reinspección) usando
  sus intervalos de confianza. Las inspecciones `LICENSE` evalúan negocios nuevos y las
  reinspecciones evalúan negocios que ya fallaron: no son comparables directamente con la rutina.

| Motivo | Inspecciones | Tasa de falla | IC 95 % | Violaciones promedio |
|---|---|---|---|---|
| COMPLAINT | 28,632 | **35.23 %** | 34.68 – 35.79 | 5.51 |
| LICENSE | 37,507 | 33.88 % | 33.41 – 34.36 | 2.89 |
| SUSPECTED FOOD POISONING | 1,012 | 26.19 % | 23.48 – 28.89 | 5.24 |
| CANVASS (rutina) | 133,155 | 22.63 % | 22.40 – 22.85 | 4.27 |
| Reinspecciones (CANVASS, COMPLAINT, LICENSE) | 60,548 | 8.77 % – 11.54 % | — | 1.51 – 3.03 |

- **Hallazgo:** las inspecciones originadas por queja fallan con más frecuencia que las de rutina:
  35.23 % (IC 95 %: 34.68–35.79) frente a 22.63 % (IC 95 %: 22.40–22.85), un riesgo relativo de 1.56,
  y además registran más violaciones en promedio (5.51 frente a 4.27). Las inspecciones de licencia
  fallan 33.88 %, pero con solo 2.89 violaciones promedio, lo que sugiere fallas por requisitos
  puntuales en negocios que inician operaciones. Las inspecciones por sospecha de intoxicación fallan
  26.19 %, apenas por encima de la rutina. Las reinspecciones tienen las tasas más bajas (8.8 % a
  11.5 %), consistente con Q05. Los operativos en bares (*Task Force*) superan el 50 %, aunque con
  muestras pequeñas (252 y 602). Se identificó además el tipo de inspección "OUT OF BUSINESS" (287
  casos), que corresponde a un resultado registrado como motivo: un error de captura del origen.
- **Relevancia:** las quejas ciudadanas son una señal de riesgo comparable al historial (riesgo
  relativo 1.56 frente a 1.49 en Q04); combinar ambas podría identificar a los negocios de mayor
  riesgo (verificarlo requiere una consulta adicional).

### Q07. Códigos postales — P1
![Q07](../resultados/etapa4/graficas/q07_codigo_postal.png)

- **Cómo leer el resultado:** `cuartil_tasa` = 4 es el 25 % de códigos postales con mayor tasa. Antes
  de concluir, revisa si esos códigos tienen una mezcla distinta de categorías o de motivos (por
  ejemplo, más quejas), lo que explicaría la diferencia sin que el cumplimiento sea peor
  (Consideraciones éticas, Etapa 1).

| Cuartil | Códigos postales | Inspecciones | Tasa de falla | Violaciones promedio* |
|---|---|---|---|---|
| 4 (más alta) | 14 | 56,878 | **27.3 %** | 4.08 |
| 3 | 15 | 79,747 | 24.1 % | 4.04 |
| 2 | 15 | 75,990 | 21.6 % | 3.62 |
| 1 (más baja) | 15 | 61,023 | **16.8 %** | 3.23 |

\* Promedio simple de los códigos postales del cuartil.

- **Hallazgo:** entre los 59 códigos postales con al menos 200 inspecciones concluyentes (99.9 % del
  total), la tasa de falla varía de 12.5 % a 30.8 %. El cuartil con tasas más altas falla 27.3 %,
  frente a 16.8 % del cuartil más bajo, y la tasa se correlaciona con el número promedio de
  violaciones por inspección (r = 0.73). Las tasas más bajas corresponden al centro de la ciudad
  (60601–60606, 60661) y a las zonas de aeropuertos (60666, 60638); las más altas, a códigos postales
  del sur y oeste de la ciudad. El 60827 tiene la tasa más alta (30.8 %), pero solo 234 inspecciones.
  Esta comparación no controla por tipo de establecimiento ni por motivo de inspección, que también
  se asocian con la tasa de falla (Q02, Q06); por ello las diferencias no deben interpretarse como un
  juicio sobre los negocios o las comunidades de cada zona.
- **Relevancia:** la ubicación ayuda a decidir dónde asignar inspectores, pero como criterio de
  priorización es más justo combinarla con el historial del propio negocio (Q04).

### Q08. Serie mensual y promedio móvil — P1
![Q08](../resultados/etapa4/graficas/q08_tendencia_mensual.png)

- **Cómo leer el resultado:** la línea gruesa (12 meses) elimina la estacionalidad; los primeros 11
  meses no tienen ventana completa (`ventana_completa = f`).
- **Hallazgo:** el promedio móvil de 12 meses de la tasa de falla pasa de 25.9 % (diciembre de
  2010) a un mínimo de 19.6 % (marzo de 2014), sube gradualmente hasta 25.4 % (octubre de 2023) y
  desciende a cerca de 21 % en 2025–2026. El cambio de procedimiento del 1 de julio de 2018 no
  produce un salto en la serie: el promedio móvil es 22.9 % en junio y 22.8 % en julio de 2018, y la
  tasa de los 12 meses siguientes (21.2 %) es 1.7 puntos menor que la de los 12 anteriores (22.9 %),
  un cambio gradual. Entre abril y agosto de 2020 el número mensual de inspecciones concluyentes cayó
  a unas 900–1,070 (contra 1,300–1,500 en años normales) y la tasa subió hasta 26.7 % en junio, lo que
  es consistente con una selección más dirigida de inspecciones durante la pandemia.
- **Relevancia:** las tasas de falla son razonablemente comparables antes y después de 2018, aunque
  los códigos de violación no lo sean.

### Q09. Rachas de fallas consecutivas — P3
![Q09](../resultados/etapa4/graficas/q09_rachas_fallas.png)

- **Cómo leer el resultado:** distribución de negocios según su racha más larga de inspecciones
  concluyentes `FAIL` seguidas. No se listan negocios por nombre (Consideraciones éticas).

| Racha máxima de fallas seguidas | Negocios | % del total |
|---|---|---|
| 0 (nunca falló) | 18,234 | 41.08 % |
| 1 | 21,110 | 47.56 % |
| 2 | 4,187 | 9.43 % |
| 3 | 668 | 1.51 % |
| 4 | 144 | 0.32 % |
| 5 o más | 39 | 0.09 % |

- **Hallazgo:** de los 44,382 negocios con inspecciones concluyentes, 58.9 % (26,148) falló al menos
  una vez entre 2010 y 2026, pero 80.7 % de ellos nunca acumuló dos fallas consecutivas. Las rachas se
  concentran en una minoría: 5,038 negocios (11.4 %) tuvieron al menos dos fallas seguidas, que en la
  mayoría de los casos corresponden a una falla seguida de una reinspección también fallida, y solo
  851 (1.9 %) llegaron a tres o más; 39 acumularon cinco o más. Junto con Q04, esto indica que la
  recurrencia está concentrada en un grupo reducido de establecimientos con problemas persistentes.
  Por consideraciones éticas no se identifican los negocios.
- **Relevancia:** la atención adicional (visitas más frecuentes, capacitación, sanciones
  escalonadas) rinde más si se concentra en ese 1.9 %.

### Q10. Estacionalidad — P1
Tabla en `reporte.md` (Q10). `dia_semana`: 1 = lunes … 7 = domingo.

- **Cómo leer el resultado:** `diferencia_vs_promedio_pp` por mes y por día; diferencias de menos de
  1 punto suelen ser ruido.

| Mes / día | Tasa de falla | IC 95 % | Diferencia vs. 22.43 % |
|---|---|---|---|
| Agosto (máximo) | 23.98 % | 23.44 – 24.52 | +1.55 pp |
| Diciembre (mínimo) | 19.90 % | 19.32 – 20.48 | −2.53 pp |
| Martes (máximo entre semana) | 23.13 % | 22.80 – 23.46 | +0.70 pp |
| Viernes (mínimo entre semana) | 21.44 % | 21.09 – 21.79 | −0.99 pp |

- **Hallazgo:** la tasa de falla tiene una estacionalidad anual significativa: es máxima en agosto
  (23.98 %) y se mantiene sobre el promedio entre julio y septiembre, mientras que diciembre presenta
  la tasa más baja (19.90 %), 2.5 puntos bajo el promedio, además del menor número de inspecciones
  (18,193); en la serie mensual (Q08), diciembre fue el mes más bajo del año en 10 de los 16 años
  completos. Por día de la semana las diferencias son estadísticamente significativas pero pequeñas:
  martes (23.13 %) y lunes (22.95 %) superan a viernes (21.44 %) y miércoles (21.86 %), con una
  diferencia máxima de 1.7 puntos. Las inspecciones en fin de semana son prácticamente inexistentes
  (127 en total), por lo que sus tasas no se interpretan.
- **Relevancia:** el mes sirve para planear (reforzar rutinas en julio–septiembre); el día de la
  semana no es un criterio útil para priorizar, porque su efecto es pequeño frente al historial (Q04)
  o la queja (Q06).

### Q11. Violaciones principales por categoría — P2
Tabla en `reporte.md` (Q11).

- **Cómo leer el resultado:** si las mismas tres violaciones dominan en todas las categorías, el
  problema es general; si cambian, las campañas de capacitación pueden dirigirse por tipo de negocio.
- **Hallazgo:** con el catálogo vigente desde 2018, el código 55 (instalaciones físicas instaladas,
  mantenidas y limpias) es la violación más citada en 12 de las 13 categorías, con entre 12.3 %
  (sin tipo) y 25.9 % (guarderías) de las citas de cada una. Restaurantes, tiendas de abarrotes y
  panaderías comparten el mismo perfil: instalaciones (55) y diseño y limpieza de superficies (47 y
  49). Hay perfiles distintos que sugieren acciones específicas: en **escuelas** el segundo lugar
  son los lavamanos adecuados y abastecidos (código 10, 13.7 %); en **bares** destacan la presencia de
  plagas (38, 11.5 %) y la falta de procedimientos ante vómito o diarrea (5, 10.9 %); y los **puestos
  móviles** son la única categoría donde no domina el código 55: sus tres principales (etiquetado,
  conocimiento del personal y plagas) tienen pesos similares, cerca de 9 % cada una. La presencia de
  plagas aparece entre las tres principales en bares, guarderías, mayoristas, móviles y "otro". Las
  categorías con pocas citas (café, mayoristas, sin tipo) se interpretan con cautela.
- **Relevancia:** la capacitación y las campañas pueden dirigirse por tipo de negocio: lavamanos en
  escuelas, control de plagas y protocolos sanitarios en bares, y etiquetado y capacitación del
  personal en puestos móviles.

---

## 6. Limitaciones

- **Asociación, no causalidad.** Las consultas describen diferencias entre grupos; no controlan por
  todas las variables a la vez (por ejemplo, Q07 no ajusta por categoría ni por motivo).
- **Sesgo de selección.** La frecuencia de inspección depende del riesgo y de las quejas: los grupos
  más vigilados tienen más oportunidades de fallar.
- **Cambio de procedimiento en 2018.** Afecta la comparabilidad de tasas y violaciones antes y después.
- **Intervalos de confianza aproximados.** Q04 y Q06 usan la aproximación normal, adecuada porque se
  exige un mínimo de 100 inspecciones por grupo; no corrigen por comparaciones múltiples.
- **Identidad del negocio.** `clave_negocio` usa la licencia; un negocio que cambia de licencia
  (traspaso) inicia un historial nuevo.
- **Decisiones de la Etapa 3.** Coordenadas y descripciones se tomaron por moda (ver ETAPA_3, sección 10).
- **Calidad del origen.** Desde 2012 entre 13 % y 19 % de las inspecciones no son concluyentes (frente a
  4–6 % en 2010–2011); existen inspecciones sin tipo de establecimiento (tasas de falla de 49–57 %) y un
  tipo de inspección "OUT OF BUSINESS" que en realidad es un resultado.
- **Periodo incompleto.** 2026 incluye datos hasta el 30 de noviembre; las fallas más recientes todavía
  no tienen reinspección (Q05).
- **Historial truncado.** Los datos inician en 2010: la "primera rutina registrada" de un negocio
  antiguo no es su primera inspección real (Q04).

## 7. Conclusiones

**P1. ¿Cómo varía la tasa de falla por tipo de establecimiento, riesgo, código postal y tiempo?**
La tasa global es de 22.43 %. En el tiempo bajó de 25.9 % (2010) a 19.6 % (2013), subió hasta 24.9 %
(2022–2023) y volvió a cerca de 21 % (Q01, Q08), con un pico estacional en agosto (24.0 %) y un mínimo
en diciembre (19.9 %) (Q10). La categoría de riesgo no ordena la tasa: tiendas de abarrotes y bares
de riesgo bajo fallan 28.9 % y 37.1 %, por encima de sus pares de riesgo alto (Q02). Por zona, el
cuartil de códigos postales con mayor tasa falla 27.3 % frente a 16.8 % del menor (Q07), sin ajustar
por tipo de negocio ni motivo de inspección.

**P2. ¿Cuáles son las violaciones más frecuentes antes y después de julio de 2018?** En ambos
catálogos dominan las violaciones de infraestructura y limpieza: 70.4 % de las citas antes de 2018 y
41.6 % (cinco códigos) después; el código 55 (instalaciones físicas) es el primero en 12 de 13
categorías (Q03, Q11). Desde 2018 ganan peso las violaciones de capacitación y procedimientos (16.7 %
de las citas). El cambio de catálogo no produjo un salto en la tasa de falla (Q08).

**P3. ¿Los establecimientos que fallan tienden a volver a fallar?** Sí, pero la persistencia se
concentra en pocos. Fallar la rutina anterior eleva la tasa de falla de la siguiente rutina de
20.2 % a 30.1 % (riesgo relativo 1.49; Q04). Casi todas las fallas se reinspeccionan en una mediana de
7–8 días y entre 85 % y 92 % aprueban (Q05), pero la mejora no siempre se sostiene. Solo 1.9 % de los
negocios acumuló tres o más fallas consecutivas (Q09).

**P4. ¿Las inspecciones por queja fallan más que las de rutina?** Sí: 35.2 % frente a 22.6 %
(riesgo relativo 1.56), con intervalos de confianza que no se traslapan y más violaciones por
inspección (5.5 frente a 4.3) (Q06).

**Recomendación.** Para priorizar inspecciones, los criterios con mayor capacidad de distinguir a los
negocios que fallan son el **historial del propio establecimiento** (Q04, Q09) y las **quejas
ciudadanas** (Q06), por encima de la categoría de riesgo actual (Q02) y del día de la semana (Q10). Se
propone: (1) adelantar la siguiente rutina de los negocios que fallaron la anterior y vigilar de cerca
al 1.9 % con fallas encadenadas; (2) atender con prioridad las quejas, en especial de negocios con
fallas previas; (3) reforzar las rutinas en julio–septiembre; y (4) complementar las inspecciones con
capacitación dirigida por tipo de negocio, ya que la mayoría de las violaciones son de mantenimiento,
limpieza y procedimientos (Q03, Q11).
