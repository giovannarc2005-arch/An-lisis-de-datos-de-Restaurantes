# Etapa 2 — Limpieza y carga preliminar de datos

Toda la etapa se hace desde **DBeaver** conectado a PostgreSQL: los scripts son SQL estándar de
PostgreSQL (sin comandos de `psql`) y se ejecutan con *Execute SQL Script* (**Alt+X**).

## Índice
1. [Requisitos](#requisitos)
2. [Archivos de esta etapa](#archivos-de-esta-etapa)
3. [Descripción de los scripts](#descripción-de-los-scripts)
4. [Pasos para la carga de los datos](#pasos-para-la-carga-de-los-datos)
5. [Resultados del análisis exploratorio](#resultados-del-análisis-exploratorio)
6. [Limpieza aplicada](#limpieza-aplicada-04_limpiezasql)

## Requisitos
- PostgreSQL 15 o superior. La Etapa 2 funciona desde la versión 12; la 15 la exige la Etapa 3
  (`UNIQUE NULLS NOT DISTINCT`). Para ver la versión: `SELECT version();`
- DBeaver (Community Edition es suficiente) con una conexión a ese servidor.
- Unos 2 GB libres en disco (CSV + tablas de staging).

## Archivos de esta etapa
```
etapa2/
├── 01_crear_staging.sql     # esquema staging, tabla de importación, tabla cruda, funciones
├── 02_copiar_a_raw.sql      # copia lo importado a la tabla cruda + control de calidad de la carga
├── 03_eda.sql               # análisis exploratorio: crea una vista por consulta en el esquema eda
├── 04_limpieza.sql          # tabla limpia + auditoría de registros descartados
└── 05_verificacion.sql      # vistas de verificación de la limpieza (eda.v1 … eda.v7)
resultados/etapa2/           # aquí se guardan los resultados exportados desde DBeaver
```

## Descripción de los scripts

| Script | Qué hace | Qué se ve al terminar |
|---|---|---|
| `01_crear_staging.sql` | Borra y vuelve a crear el esquema `staging`. Crea `staging.carga_csv`, cuyas 17 columnas se llaman **exactamente** como el encabezado del CSV (`"Inspection ID"`, `"License #"`, …) para que el asistente de importación de DBeaver las asigne solo; `staging.food_inspections_raw`, con las mismas 17 columnas y nombres sin espacios; y cuatro funciones de conversión segura que devuelven `NULL` en vez de error: `limpia_texto` (quita espacios sobrantes y convierte `''` en `NULL`), `a_entero`, `a_numerico` y `a_fecha` (acepta `MM/DD/YYYY` y `YYYY-MM-DD`). Todo es `TEXT` para que ningún valor mal formado detenga la carga. | Nada (solo crea objetos). |
| `02_copiar_a_raw.sql` | Vacía `food_inspections_raw`, copia ahí todo lo importado en `carga_csv` y ejecuta un **control de calidad de la importación**: número de filas, encabezado importado como dato, y valores que delatan columnas desalineadas (ids que no son números, fechas que no son fechas, latitudes no numéricas, `Location` mal formada). | Tabla con cada control y su estado: `OK`, `AVISO` (menos del 0.1 % de filas; errores del origen que documenta el EDA) o `REVISAR` (la importación salió mal). |
| `03_eda.sql` | Crea el esquema `eda` con **una vista por consulta** del análisis exploratorio (32 vistas, `s0_…` a `s8j_…`) sobre los datos **sin limpiar**, y la vista `eda.indice`. Las vistas se recalculan al abrirlas, así que siempre corresponden a la carga actual. | `eda.indice`: lista de vistas con su descripción. |
| `04_limpieza.sql` | Crea `staging.inspecciones_limpias` (una fila por inspección, tipos correctos y texto normalizado, con `inspection_id` como llave primaria) y `staging.registros_descartados` (cada fila que no pasó, con el motivo y la fila original en JSON). Reglas en la sección [Limpieza aplicada](#limpieza-aplicada-04_limpiezasql). | Resumen: filas crudas, filas limpias y descartadas por motivo. |
| `05_verificacion.sql` | Crea las vistas `eda.v1_…` a `eda.v7_…` que comprueban la tabla limpia: cuadre de filas, nulos, categorías distintas, rangos, `city`, `risk` y `results` después de limpiar. | `eda.v1_conteo_filas`: `diferencia_debe_ser_0` debe ser 0. |

## Pasos para la carga de los datos

### Paso 1. Descargar el CSV
Desde la página del conjunto de datos, **Export → CSV**, o directamente:
<https://data.cityofchicago.org/api/views/4ijn-s7e5/rows.csv?accessType=DOWNLOAD>

Guárdalo en la carpeta `data/` del repositorio como `Food_Inspections.csv` (esa carpeta no se sube a
GitHub). Anota la **fecha de descarga** y el **número de filas que muestra el portal**; se usan en la
Etapa 1 y en el control de calidad del paso 5.

Abre el archivo con un editor de texto (no con Excel, que cambia formatos) y comprueba que la primera
línea tenga estas 17 columnas en este orden:

```
Inspection ID,DBA Name,AKA Name,License #,Facility Type,Risk,Address,City,State,Zip,Inspection Date,Inspection Type,Results,Violations,Latitude,Longitude,Location
```

Si el portal agrega columnas (p. ej. *Wards*, *Community Areas*), agrégalas al final de
`staging.carga_csv` y de `staging.food_inspections_raw` en `01_crear_staging.sql` y en el `INSERT` de
`02_copiar_a_raw.sql`.

### Paso 2. Crear la base de datos
En DBeaver: clic derecho sobre la conexión → **Create → Database**, nombre `food_inspections`.
Después, en la conexión, asegúrate de que el editor SQL use esa base (selector de base de datos en la
barra del editor).

### Paso 3. Ejecutar `01_crear_staging.sql`
**File → Open File…** → `etapa2/01_crear_staging.sql` → **Execute SQL Script (Alt+X)**. Al terminar,
refresca el navegador (F5) y verifica que existan `staging.carga_csv` y
`staging.food_inspections_raw`.

### Paso 4. Importar el CSV con el asistente de DBeaver
1. En el navegador, clic derecho sobre **`staging` → Tables → `carga_csv`** → **Import Data**.
2. Tipo de origen: **CSV** → *Next* → selecciona `data/Food_Inspections.csv`.
3. Configuración del importador:
   - *Encoding*: **UTF-8**
   - *Column delimiter*: **`,`**
   - *Header position*: **top** (la primera línea son los nombres de columna)
   - *Quote character*: **`"`**
   - Las demás opciones, con su valor por omisión. Como todas las columnas destino son `TEXT`, los
     formatos de fecha y número no importan: DBeaver no convierte nada.
4. Mapeo de tablas: destino **`carga_csv`**, *Mapping*: **existing**. Abre **Columns…** y verifica que
   las 17 columnas digan *existing*. Si alguna dice *new* o *skip*, elige a mano la columna destino
   con el mismo nombre.
5. Configuración de carga: marca **Truncate target table before load** (así reimportar no duplica
   filas). Deja el resto por omisión.
6. **Proceed**. Con unas 300 mil filas tarda algunos minutos.

Los nombres exactos de las opciones pueden variar un poco según la versión de DBeaver; lo importante
es el delimitador, las comillas, el encabezado y el vaciado previo.

> **Alternativa sin asistente** (más rápida; solo si PostgreSQL está instalado en la misma
> computadora que el archivo y tu usuario es superusuario o tiene el rol `pg_read_server_files`):
> ejecuta en DBeaver, con la ruta absoluta del archivo,
> ```sql
> TRUNCATE staging.carga_csv;
> COPY staging.carga_csv FROM 'C:/ruta/al/repositorio/data/Food_Inspections.csv'
>      WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
> ```
> En Windows usa `/` en la ruta. El archivo lo lee el **servidor**, no DBeaver.

### Paso 5. Ejecutar `02_copiar_a_raw.sql` y revisar el control de calidad
**Alt+X**. La pestaña de resultados muestra el control de calidad:

- *Filas importadas* debe coincidir con el total del portal (paso 1).
- Ningún control debe decir **REVISAR**. Si alguno lo dice, la importación leyó mal el archivo:
  vuelve al paso 4 (revisa delimitador, comillas y encabezado) o usa la alternativa con `COPY`.

Guarda esta tabla: clic derecho sobre la cuadrícula → **Export Data → Markdown** (o copia y pega)
para la sección [Resultados](#resultados-del-análisis-exploratorio).

### Paso 6. Ejecutar `03_eda.sql`
**Alt+X**. Solo crea las vistas (tarda segundos). Refresca el navegador (F5) y abre
**Schemas → `eda` → Views**. Doble clic en una vista → pestaña **Data** para ver el resultado. Las
vistas que recorren todas las columnas o usan expresiones regulares (`s1a`, `s4c`, `s8g`, `s8h`)
tardan algunos segundos.

Para pasar un resultado a este documento: clic derecho sobre la vista → **Export Data** → formato
**Markdown** → guardar en `resultados/etapa2/` → copiar la tabla aquí.

### Paso 7. Ejecutar `04_limpieza.sql`
**Alt+X**. Tarda menos de un minuto con unas 300 mil filas. Al final muestra cuántas filas quedaron
limpias y cuántas se descartaron por cada motivo (`staging.registros_descartados`).

### Paso 8. Ejecutar `05_verificacion.sql`
**Alt+X**. Muestra `eda.v1_conteo_filas`: `diferencia_debe_ser_0` **debe ser 0** (cada fila cruda
está en la tabla limpia o en la de descartados). Las vistas `eda.v2_…` a `eda.v7_…` se abren desde el
navegador igual que las del EDA.

> Todo el proceso se puede repetir desde cero: `01_crear_staging.sql` borra el esquema `staging` y
> `03_eda.sql` borra el esquema `eda`. Después de ejecutar `01` hay que volver a importar el CSV.

## Resultados del análisis exploratorio

Datos descargados el **30 de noviembre de 2026**. Cada consulta es una vista del esquema `eda`
(`etapa2/03_eda.sql`); entre paréntesis se indica la vista de donde sale cada tabla. El análisis se
hace sobre la tabla cruda, para documentar los problemas que justifican cada regla de limpieza.

> **Nota sobre los valores vacíos.** El asistente de importación de DBeaver guardó los campos vacíos
> del CSV como cadena vacía (`''`) y no como `NULL`. Por eso el EDA trata `''` como nulo (`eda.s7`) y
> los conteos de "valores que no se pueden convertir" de `eda.s8a` corresponden exactamente a esos
> campos vacíos (19 licencias, 42 códigos postales y 1,065 coordenadas), no a valores mal formados.
> La limpieza convierte `''` en `NULL`.

### Control de calidad de la importación (`02_copiar_a_raw.sql`)

| Control | Valor | Estado |
|---|---|---|
| Filas importadas | 319,105 | OK |
| Encabezado importado como si fuera una fila | 0 | OK |
| Inspection ID que no es número | 0 | OK |
| Inspection Date que no es fecha | 0 | OK |
| Latitude que no es número | 0 | OK |
| Location con formato inesperado | 0 | OK |

### Dimensiones (`eda.s0_dimensiones`)

| Filas | Columnas |
|---|---|
| 319,105 | 17 |

### Atributos con valores únicos (`eda.s1a_valores_unicos`, `eda.s1b_ids_repetidos`)
Para cada columna se cuenta el total de filas, los valores no nulos y los valores distintos. Una
columna es única si sus valores distintos son iguales al número de filas.

| Columna | Filas | No nulos | Distintos | ¿Única? |
|---|---|---|---|---|
| inspection_id | 319,105 | 319,105 | 319,105 | **sí** |
| violations | 319,105 | 228,926 | 226,888 | no |
| license_num | 319,105 | 319,086 | 49,424 | no |
| dba_name | 319,105 | 319,105 | 35,332 | no |
| aka_name | 319,105 | 316,680 | 33,622 | no |
| address | 319,105 | 319,102 | 20,556 | no |
| latitude / longitude / location | 319,105 | 318,040 | 19,002 | no |
| inspection_date | 319,105 | 319,105 | 4,257 | no |
| facility_type | 319,105 | 313,746 | 528 | no |
| zip | 319,105 | 319,063 | 141 | no |
| inspection_type | 319,105 | 319,104 | 110 | no |
| city | 319,105 | 318,921 | 96 | no |
| results | 319,105 | 319,105 | 7 | no |
| state | 319,105 | 319,029 | 7 | no |
| risk | 319,105 | 319,016 | 4 | no |

- `inspection_id` repetidos: **0** identificadores, **0** filas sobrantes (`eda.s1b_ids_repetidos`).
- **Interpretación:** `inspection_id` es la única columna con valores únicos y sin nulos, por lo que
  es la llave candidata de la tabla. `license_num` no es única (49,424 licencias para 319,105
  inspecciones: un establecimiento recibe en promedio unas 6.5 inspecciones). `latitude`,
  `longitude` y `location` tienen exactamente el mismo número de valores distintos (19,002), primer
  indicio de que `location` es redundante. Hay más direcciones (20,556) que pares de coordenadas
  (19,002): varias direcciones comparten coordenadas.

### Rango de fechas (`eda.s2a_rango_fechas`, `eda.s2b_inspecciones_por_anio`)

| Fecha mínima | Fecha máxima | Fechas no válidas | Fechas futuras |
|---|---|---|---|
| 2010-01-04 | 2026-11-27 | 0 | 0 |

| Año | Inspecciones | Año | Inspecciones | Año | Inspecciones |
|---|---|---|---|---|---|
| 2010 | 18,068 | 2016 | 22,818 | 2022 | 16,936 |
| 2011 | 18,747 | 2017 | 21,587 | 2023 | 18,261 |
| 2012 | 18,866 | 2018 | 17,191 | 2024 | 19,228 |
| 2013 | 20,947 | 2019 | 19,052 | 2025 | 19,205 |
| 2014 | 21,540 | 2020 | 15,123 | 2026* | 14,757 |
| 2015 | 20,911 | 2021 | 15,868 | | |

\* 2026 incompleto (hasta el 27 de noviembre). Las caídas de 2018 y 2020–2021 coinciden con el cambio
de procedimiento y con la pandemia (análisis en la Etapa 4).

### Estadísticas numéricas (`eda.s3_estadisticas_numericas`)

| Atributo | Mínimo | Máximo | Promedio | Desv. estándar | n |
|---|---|---|---|---|---|
| latitude | 41.644670 | 42.021064 | 41.880532 | 0.080836 | 318,040 |
| longitude | −87.906874 | −87.525094 | −87.676351 | 0.058456 | 318,040 |
| num_violaciones (derivado) | 0 | 40 | 3.24 | 3.39 | 319,105 |
| inspection_id (identificador) | 44,247 | 2,647,325 | — | — | 319,105 |
| license_num (identificador) | 0 | 9,999,999 | — | — | 319,086 |

- Todas las coordenadas están dentro de Chicago (el mínimo y máximo de latitud y longitud caen en
  los límites de la ciudad); no hay valores como `(0, 0)`.
- Cada inspección cita en promedio 3.24 violaciones (desviación estándar 3.39; máximo 40). La
  desviación mayor que el promedio indica una distribución muy sesgada: muchas inspecciones sin
  violaciones y pocas con muchas.
- Las estadísticas de los identificadores solo sirven para detectar atípicos: la licencia **0**
  (843 registros, ver `eda.s8a`) no es válida, y el máximo **9,999,999** tiene forma de valor de
  relleno; su promedio no tiene interpretación.

### Duplicados (`eda.s4a` a `eda.s4d`)
- Filas idénticas en todas las columnas: **0** grupos, **0** filas sobrantes (`eda.s4a_filas_identicas`).
- Posibles reportes duplicados (misma licencia, fecha, tipo y resultado con distinto
  `inspection_id`): **365** grupos con **799** filas (`eda.s4b_posibles_reportes_duplicados`), el
  0.25 % de la tabla. El portal advierte que puede haber reportes duplicados; como tienen
  identificador distinto no se eliminan (decisión en la Etapa 3, sección 10).
- Duplicados categóricos (el mismo valor escrito con distintas mayúsculas o espacios; detalle en
  `eda.s4c_variantes_categoricas`):

| Columna | Distintos originales | Distintos tras normalizar | Variantes eliminadas |
|---|---|---|---|
| address | 33,370 | 20,386 | 12,984 |
| aka_name | 33,623 | 33,094 | 529 |
| dba_name | 35,332 | 34,802 | 530 |
| facility_type | 529 | 473 | 56 |
| inspection_type | 111 | 98 | 13 |
| city | 97 | 91 | 6 |
| state | 8 | 7 | 1 |
| risk | 5 | 4 | 1 |
| results | 7 | 7 | 0 |

Los conteos originales incluyen la cadena vacía como un valor más. El caso más notable es `address`:
casi 13 mil variantes desaparecen al unificar mayúsculas y espacios, lo que muestra que la misma
dirección se capturó de formas distintas.

### Columnas redundantes (`eda.s5a` a `eda.s5c`)
- **`location`**: coincide con `latitude`/`longitude` en las **318,040** filas donde ambos existen
  (0 diferencias), y no hay filas con solo uno de los dos (`eda.s5a_location_vs_coordenadas`).
  **Decisión:** eliminar `location`; no aporta información.
- **`city` y `state`**: **99.82 %** de los registros son `CHICAGO` y **99.97 %** son `IL`
  (`eda.s5b_columnas_casi_constantes`). Aportan poca información, pero se conservan porque permiten
  detectar establecimientos fuera de la ciudad; en la Etapa 3 pasan a la entidad Dirección.
- **`aka_name`**: es igual a `dba_name` en **233,754** filas (73.3 %), distinta en **82,926**
  (26.0 %) y nula en **2,425** (`eda.s5c_aka_vs_dba`). Como difiere en una cuarta parte de los
  casos (franquicias, nombres comerciales), no es redundante y se conserva.

### Distribución categórica (`eda.s6a` a `eda.s6h`)

| `risk` | Registros | % |
|---|---|---|
| Risk 1 (High) | 237,710 | 74.49 |
| Risk 2 (Medium) | 56,509 | 17.71 |
| Risk 3 (Low) | 24,707 | 7.74 |
| All | 90 | 0.03 |
| (vacío) | 89 | 0.03 |

| `results` | Registros | % |
|---|---|---|
| Pass | 165,272 | 51.79 |
| Fail | 61,426 | 19.25 |
| Pass w/ Conditions | 47,209 | 14.79 |
| Out of Business | 26,065 | 8.17 |
| No Entry | 14,365 | 4.50 |
| Not Ready | 4,672 | 1.46 |
| Business Not Located | 96 | 0.03 |

- **`inspection_type`**: **111** valores distintos (98 tras normalizar). Los más frecuentes: Canvass
  (51.53 %), License (13.42 %), Canvass Re-Inspection (11.15 %), Complaint (9.53 %), License
  Re-Inspection (4.05 %) y Complaint Re-Inspection (4.01 %). Aparecen valores que no son motivos de
  inspección, como *Non-Inspection* (5,841) y *Out of Business* (284).
- **`facility_type`**: **529** valores distintos (473 tras normalizar), muy concentrados: Restaurant
  (67.89 %), Grocery Store (11.96 %), School (6.23 %) y Children's Services Facility (2.49 %); 5,359
  registros (1.68 %) no tienen tipo. La larga cola de valores capturados a mano justifica agruparlos
  en categorías en la Etapa 3.
- **`city`**: 97 valores. Además de `CHICAGO` (317,782) hay variantes de captura como `Chicago` (544),
  `chicago` (175), `CCHICAGO` (62), `CHicago` (22), `CHICAGOCHICAGO` (12), `CHICAGOO` (11) y
  `CHICAGO.` (10), y municipios vecinos como Schaumburg, Evanston y Oak Park (`eda.s6e_dist_city`).
- **`state`**: `IL` en 319,004 registros; 76 vacíos y 25 de otros estados (IN 13, CA 6, WI 3, NY, DC y
  CO 1 cada uno) (`eda.s6f_dist_state`).
- **`zip`**: 141 códigos postales; los más frecuentes son 60614 (11,827), 60647 (11,708) y 60657
  (10,849) (`eda.s6g_dist_zip`).
- **Códigos de violación** (`eda.s6h_dist_codigo_violacion`): 65 códigos distintos. Esta vista suma
  ambos catálogos, así que un mismo número mezcla dos violaciones distintas (por ejemplo, el 38 es
  ventilación y plomería antes de 2018 y plagas después); el análisis por catálogo está en la Etapa 4
  (Q03).

### Valores nulos (`eda.s7_nulos`)
Se considera nulo tanto `NULL` como la cadena vacía.

| Columna | Nulos | % |
|---|---|---|
| violations | 90,179 | 28.26 |
| facility_type | 5,359 | 1.68 |
| aka_name | 2,425 | 0.76 |
| latitude / longitude / location | 1,065 | 0.33 |
| city | 184 | 0.06 |
| risk | 89 | 0.03 |
| state | 76 | 0.02 |
| zip | 42 | 0.01 |
| license_num | 19 | 0.01 |
| address | 3 | 0.00 |
| inspection_type | 1 | 0.00 |
| inspection_id, dba_name, inspection_date, results | 0 | 0.00 |

El 28.26 % de `violations` vacío no es un faltante: corresponde a inspecciones sin violaciones citadas
(la mayoría con resultado *Pass*, *Out of Business* o *No Entry*, ver `eda.s8d`). Las columnas que
identifican la inspección (id, fecha, resultado y nombre) están completas.

### Inconsistencias (`eda.s8a` a `eda.s8j`)

| Revisión | Vista | Resultado |
|---|---|---|
| Valores que no se pueden convertir a su tipo | `eda.s8a_conversion_de_tipos` | 0 ids; 19 licencias, 42 códigos postales y 1,065 coordenadas, que son exactamente los campos vacíos (ver la nota al inicio) |
| `license_num = 0` (no es una licencia válida) | `eda.s8a_conversion_de_tipos` | **843** registros |
| Coordenadas fuera de la zona de Chicago | `eda.s8b_coordenadas_fuera_de_rango` | 0 |
| Ciudad Chicago con estado distinto de IL | `eda.s8c_chicago_fuera_de_il` | 50: 49 con estado vacío y 1 con `IN` |
| Resultado frente a violaciones | `eda.s8d_resultado_vs_violaciones` | **3,667** *Fail* sin violaciones (6.0 % de los *Fail*) y 961 *Pass w/ Conditions* sin violaciones; 44 *Out of Business*, 786 *No Entry* y 84 *Not Ready* con violaciones |
| Una licencia con varios nombres, tipos, direcciones o riesgos | `eda.s8e_licencia_con_varios_valores` | De 49,423 licencias: 1,256 con varios `dba_name`, 344 con varias direcciones, 277 con varios `risk` y 205 con varios `facility_type` |
| Una dirección con varias coordenadas | `eda.s8f_direccion_con_varias_coordenadas` | 0 |
| Códigos de violación antes y después del 1-jul-2018 | `eda.s8g_codigos_por_periodo` | Antes: 46 códigos (del 1 al 70), 522,001 citas. Desde: 64 códigos (del 1 al 64), 510,367 citas |
| Un mismo código con distintas descripciones | `eda.s8h_codigo_con_varias_descripciones` | 0 en ambos periodos |
| `risk` fuera de los niveles 1–3 | `eda.s8i_risk_fuera_de_niveles` | 90 `All` y 89 vacíos |
| Registros sin fecha válida, sin resultado o sin nombre | `eda.s8j_registros_incompletos` | 0 |

Hallazgos principales: la tabla está completa en sus campos clave y no tiene duplicados exactos; los
problemas de calidad son de **captura** (variantes de texto, licencias en 0, ciudades mal escritas)
y de **coherencia** entre resultado y violaciones. Una licencia no siempre conserva el mismo nombre o
dirección, lo que se analiza formalmente en la Etapa 3. El cambio de catálogo de 2018 se confirma: los
números de violación tienen rangos distintos antes y después, y un mismo número significa cosas
distintas en cada periodo (por ejemplo, el 38), por lo que no deben compararse entre periodos.

## Limpieza aplicada (`04_limpieza.sql`)

| # | Problema detectado en el EDA | Regla aplicada en `staging.inspecciones_limpias` | Efecto con los datos |
|---|---|---|---|
| 1 | Todo se cargó como texto | Se asignan tipos: `BIGINT` (ids, licencia), `DATE` (fecha), `NUMERIC` (coordenadas), `CHAR(5)` (zip). | Todas las filas convertidas |
| 2 | Variantes por mayúsculas y espacios; cadenas vacías (`eda.s4d`, `eda.s7`) | Se quitan espacios al inicio y al final, se colapsan espacios repetidos, `''` pasa a `NULL` y los campos de texto categóricos y los nombres se pasan a MAYÚSCULAS. | Ver tabla de `eda.s4d` |
| 3 | Licencias con valor 0 (`eda.s8a`) | `license_num = 0` pasa a `NULL`. | 843 licencias (más 19 vacías: 862 nulas) |
| 4 | Errores de captura en `city` (`eda.s6e`) | Las variantes que coinciden con `^C?C?H?CHICAGO(CHICAGO\|I\|\.\|,)?$` se corrigen a `CHICAGO`. Ciudades distintas, como `CHICAGO HEIGHTS`, no se modifican. | `city` pasa de 91 a 86 valores. Quedan `CHICAGOO` (11) y `312CHICAGO` (7), que la regla no cubre, e `INACTIVE` (8), que no es una ciudad: 26 registros (0.008 %) |
| 5 | Códigos postales vacíos o sin 5 dígitos (`eda.s8a`) | Se conservan solo los códigos de 5 dígitos; los demás pasan a `NULL`. | 42 vacíos → `NULL` |
| 6 | `risk` mezcla nivel y texto, e incluye `All` (`eda.s8i`) | Nueva columna `risk_nivel` (1, 2, 3); `All` y vacíos quedan con `risk_nivel = NULL`. Se conserva el texto normalizado. | 179 sin nivel (90 `ALL` + 89 vacíos) |
| 7 | `location` redundante (`eda.s5a`) | Se elimina; la regla también rellenaría `latitude/longitude` vacías a partir de `location`. | Columna eliminada; no hubo nada que rellenar |
| 8 | Coordenadas imposibles (`eda.s8b`) | Coordenadas fuera de lat 41.6–42.1 / lon −88.0 a −87.5 pasan a `NULL`. | Ninguna (0 fuera de rango) |
| 9 | Fechas no válidas o futuras (`eda.s2a`) | Pasan a `NULL`. | Ninguna |
| 10 | `inspection_id` nulo o repetido (`eda.s1b`, `eda.s4a`) | Se descartan las filas sin id; si un id se repite, se conserva la fila con más campos llenos. Lo descartado queda en `staging.registros_descartados`. `inspection_id` queda como llave primaria. | 0 descartadas |

Las reglas 7 a 10 no tuvieron efecto con esta descarga, pero se conservan porque protegen la carga
ante versiones futuras del archivo (el portal se actualiza a diario).

**Lo que no se hizo en esta etapa (se resuelve en la Etapa 3, ver [ETAPA_3.md](ETAPA_3.md)):**
agrupar los valores de `facility_type` en categorías, separar `violations` en filas y decidir qué
hacer con los posibles reportes duplicados con distinto `inspection_id`.

### Resultado de la limpieza (`05_verificacion.sql`)

| Filas en la tabla cruda | Filas en la tabla limpia | Filas descartadas | Diferencia (debe ser 0) |
|---|---|---|---|
| 319,105 | 319,105 | 0 | 0 |

Nulos después de la limpieza (`eda.v2_nulos_limpia`); solo se listan las columnas que cambian frente
a `eda.s7_nulos`:

| Columna | Nulos antes | Nulos después | Por qué cambia |
|---|---|---|---|
| license_num | 19 | 862 | Las 843 licencias con valor 0 pasan a `NULL` |
| risk_nivel (nueva) | — | 179 | `ALL` (90) y vacíos (89) no tienen nivel |
| location | 1,065 | — | Columna eliminada |

Valores distintos después de la limpieza (`eda.v3_categorias_limpia`): `facility_type` 473,
`inspection_type` 98, `risk` 4, `results` 7, `city` 86, `state` 7 y `zip` 141. Coinciden con la
columna "tras normalizar" de `eda.s4d`, salvo `city`, que baja de 91 a 86 por la regla 4. Las fechas y
coordenadas conservan exactamente los rangos del EDA (`eda.v4_rangos_limpia`).

**Mejora pendiente:** ampliar la regla 4 a `^(312)?C?C?H?CHICAGO(CHICAGO|I|O|\.|,)?$` para cubrir
`CHICAGOO` y `312CHICAGO`, y convertir `INACTIVE` en `NULL`. Afecta a 26 registros: no cambia los resultados
de la Etapa 4 y solo modificaría ligeramente algunos conteos de direcciones de la Etapa 3.
