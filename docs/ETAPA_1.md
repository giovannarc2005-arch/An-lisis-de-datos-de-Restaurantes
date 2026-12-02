# Etapa 1 — Selección del conjunto de datos

## Enlaces al conjunto de datos original

| Recurso | Enlace |
|---|---|
| Página del conjunto de datos (Chicago Data Portal) | https://data.cityofchicago.org/Health-Human-Services/Food-Inspections/4ijn-s7e5/about_data |
| Descarga directa en CSV | https://data.cityofchicago.org/api/views/4ijn-s7e5/rows.csv?accessType=DOWNLOAD |
| API (Socrata SODA, JSON) | https://data.cityofchicago.org/resource/4ijn-s7e5.json |
| Ficha en el catálogo federal (data.gov) | https://catalog.data.gov/dataset/food-inspections |
| Información del programa de inspecciones (CDPH) | https://www.chicago.gov/city/en/depts/cdph/provdrs/food_safety.html |

## Descripción del conjunto de datos

### Resumen
El conjunto de datos contiene un registro por cada inspección sanitaria realizada a restaurantes y
otros establecimientos que manejan alimentos en la ciudad de Chicago desde el **1 de enero de 2010**
hasta la fecha. Cada fila describe:

- **el establecimiento** inspeccionado (nombre legal, nombre comercial, número de licencia, tipo de
  establecimiento y categoría de riesgo),
- **su ubicación** (dirección, ciudad, estado, código postal y coordenadas),
- **la inspección** (identificador, fecha, tipo de inspección y resultado), y
- **las violaciones** al código sanitario encontradas, con los comentarios del inspector.

### Origen y autoría
Las inspecciones las realiza el personal del **Programa de Protección de Alimentos del Departamento
de Salud Pública de Chicago (Chicago Department of Public Health, CDPH)** con un procedimiento
estandarizado. Según la descripción del portal, un Profesional en Salud Ambiental con licencia del
Estado de Illinois revisa y aprueba los resultados antes de que se publiquen. El conjunto de datos lo
publica la Ciudad de Chicago en su portal de datos abiertos.

### Justificación
La Ciudad está obligada a vigilar que los alimentos que se venden, preparan o sirven al público sean
seguros. Las inspecciones permiten detectar prácticas que causan enfermedades transmitidas por
alimentos (temperaturas inadecuadas, manejo incorrecto, plagas, falta de agua caliente, etc.),
decidir si un negocio puede obtener o conservar su licencia y atender quejas ciudadanas. Publicar los
resultados promueve la transparencia y permite a la población tomar decisiones informadas.

### Disponibilidad y acceso
El archivo se aloja en el **Chicago Data Portal** (plataforma Socrata), con identificador `4ijn-s7e5`.
Es de acceso público y gratuito; se puede descargar en CSV, JSON, XML y otros formatos, o consultar por
API sin registro. También aparece listado en el catálogo federal **data.gov**.

### Periodicidad de actualización
El portal se actualiza de forma continua (diaria) conforme se aprueban nuevas inspecciones. La
frecuencia exacta y la fecha de la última actualización se consultan en la sección *About this
dataset* de la página del portal.

- Fecha de descarga del archivo: **2026-11-30** (la inspección más reciente del archivo es del 2026-11-27).

### Dimensiones

| Concepto | Valor | Cómo se obtuvo |
|---|---|---|
| Registros (filas) | **319,105** | vista `eda.s0_dimensiones` (Etapa 2) |
| Variables (columnas) | **17** | encabezado del CSV / vista `eda.s0_dimensiones` |

### Diccionario de datos

| # | Columna en el CSV | Columna en `staging` | Tipo original | Descripción |
|---|---|---|---|---|
| 1 | Inspection ID | `inspection_id` | Número | Identificador de la inspección asignado por CDPH. |
| 2 | DBA Name | `dba_name` | Texto | *Doing Business As*: nombre legal con el que está registrado el negocio. |
| 3 | AKA Name | `aka_name` | Texto | *Also Known As*: nombre con el que el público conoce al establecimiento (p. ej. la marca de una franquicia). |
| 4 | License # | `license_num` | Número | Número de licencia del establecimiento, asignado por el Departamento de Asuntos Comerciales y Protección al Consumidor (BACP). Identifica al establecimiento. |
| 5 | Facility Type | `facility_type` | Texto | Tipo de establecimiento: restaurante, tienda de abarrotes, escuela, guardería, panadería, cafetería, taberna, hospital, etc. |
| 6 | Risk | `risk` | Texto | Categoría de riesgo de que el establecimiento afecte la salud pública: `Risk 1 (High)`, `Risk 2 (Medium)`, `Risk 3 (Low)`. Determina la frecuencia de las inspecciones de rutina (el riesgo 1 se inspecciona más seguido). También aparece el valor `All`. |
| 7 | Address | `address` | Texto | Dirección (número y calle) del establecimiento. |
| 8 | City | `city` | Texto | Ciudad. |
| 9 | State | `state` | Texto | Estado (abreviatura de dos letras). |
| 10 | Zip | `zip` | Número | Código postal. |
| 11 | Inspection Date | `inspection_date` | Fecha | Fecha en que se realizó la inspección. |
| 12 | Inspection Type | `inspection_type` | Texto | Motivo de la inspección: *Canvass* (rutina, la más común, con frecuencia según el riesgo), *Consultation* (a petición del dueño antes de abrir), *Complaint* (por queja), *License* (requisito para obtener la licencia), *Suspected Food Poisoning* (sospecha de intoxicación), *Task Force* (operativos en bares y tabernas). Las reinspecciones se indican con el sufijo *Re-Inspection*. |
| 13 | Results | `results` | Texto | Resultado: *Pass* (sin violaciones prioritarias), *Pass w/ Conditions* (hubo violaciones prioritarias pero se corrigieron durante la inspección), *Fail* (violaciones que no se corrigieron en el momento; no implica necesariamente la suspensión de la licencia). También: *Out of Business*, *Business Not Located*, *No Entry*, *Not Ready*. |
| 14 | Violations | `violations` | Texto | Lista de violaciones encontradas, separadas por ` \| `. Cada una tiene la forma `<número>. <requisito incumplido> - Comments: <comentarios del inspector>`. |
| 15 | Latitude | `latitude` | Número | Latitud del establecimiento (geocodificada a partir de la dirección). |
| 16 | Longitude | `longitude` | Número | Longitud del establecimiento. |
| 17 | Location | `location` | Punto (texto) | Latitud y longitud combinadas en un solo campo, p. ej. `(41.88, -87.63)`. |

> **Cambio de procedimiento:** a partir del **1 de julio de 2018** CDPH modificó sus procedimientos de
> inspección y el catálogo de violaciones (numeración y descripciones distintas). Las violaciones de
> antes y después de esa fecha no son directamente comparables; la consulta 8g del EDA lo documenta.

### Variables cuantitativas
- `latitude`, `longitude`: coordenadas continuas.
- Atributo derivado `num_violaciones`: número de violaciones citadas por inspección (se calcula a
  partir de `violations`; ver EDA sección 3).
- `inspection_id` y `license_num` son numéricos en el archivo, pero son **identificadores**: no tiene
  sentido sumarlos ni promediarlos. `zip` también es numérico solo en apariencia: es una etiqueta
  geográfica.

### Variables cualitativas
- **Nominales:** `dba_name`, `aka_name`, `facility_type`, `address`, `city`, `state`, `zip`,
  `inspection_type`, `results`.
- **Ordinal:** `risk` (riesgo alto > medio > bajo).
- **Identificadores:** `inspection_id`, `license_num`.

### Texto no estructurado
- `violations`: texto libre largo que mezcla un código numérico, la descripción estandarizada del
  requisito y los comentarios del inspector redactados a mano. Para analizarlo hay que separarlo
  (cada violación será una fila en el esquema normalizado de la Etapa 3).
- `dba_name` y `aka_name` también se capturan libremente y presentan variantes de escritura.

### Series temporales
- `inspection_date`: fecha de cada inspección (desde 2010-01-01). Permite analizar tendencias por año,
  mes o día de la semana, y la secuencia de inspecciones de un mismo establecimiento (por ejemplo, el
  tiempo entre una inspección fallida y su reinspección).

### Visión estratégica
**Objetivo principal:** identificar qué características de un establecimiento y de su historial se
asocian con fallar una inspección sanitaria, y cuáles son las violaciones más frecuentes y
recurrentes, para apoyar la priorización de inspecciones.

Preguntas guía:
1. ¿Cómo varía la tasa de inspecciones fallidas por tipo de establecimiento, categoría de riesgo,
   código postal y año?
2. ¿Cuáles son las violaciones más frecuentes antes y después del cambio de julio de 2018?
3. ¿Los establecimientos que fallan una vez tienden a volver a fallar? ¿Cuánto tiempo pasa entre una
   falla y la reinspección?
4. ¿Las inspecciones por queja fallan más que las de rutina?

**Implementación:**
1. Cargar los datos crudos en tablas de *staging* y limpiarlos con SQL (Etapa 2).
2. Descomponer la tabla en entidades (Etapa 3). Entidades candidatas identificadas:
   **Establecimiento** (licencia y nombres), **Dirección** (calle, ciudad, estado, código postal,
   coordenadas), **Inspección** (id, fecha), **Tipo de inspección**, **Resultado**, **Riesgo**,
   **Tipo de establecimiento**, **Violación** (catálogo de códigos y descripciones) e
   **Inspección–Violación** (cada violación citada en una inspección con su comentario).
   El diseño final y su justificación están en [ETAPA_3.md](ETAPA_3.md).
3. Responder las preguntas con consultas SQL con agregaciones y funciones de ventana sobre el
   esquema normalizado (Etapa 4), y exponer las tablas mediante una API con FastAPI (Etapa 5).

### Consideraciones éticas
- **Sesgo de selección:** no todos los establecimientos se inspeccionan con la misma frecuencia. Los
  de riesgo alto se visitan más y las inspecciones por queja dependen de que alguien reporte, lo que
  puede sobrerrepresentar ciertas zonas o tipos de negocio. Una tasa de fallas alta puede reflejar
  más vigilancia y no necesariamente peores prácticas.
- **Sesgo del inspector y cambios de procedimiento:** el resultado depende del criterio del
  inspector y del momento de la visita; además, el cambio de julio de 2018 altera la comparabilidad
  en el tiempo.
- **Daño reputacional:** los datos identifican negocios con nombre y dirección. Un análisis que
  señale establecimientos o barrios concretos puede afectar a pequeños negocios por hechos ya
  corregidos. Los resultados se presentarán de forma agregada y con contexto.
- **Datos sensibles:** el conjunto no contiene datos personales de clientes. Sin embargo, los
  comentarios libres de los inspectores podrían mencionar a personas (empleados, encargados); no se
  publicarán extractos de comentarios que identifiquen a alguien.
- **Calidad de datos:** el propio portal advierte que puede haber reportes duplicados y que los
  resultados reflejan solo lo observado el día de la inspección. Se documentan estas limitaciones en
  el EDA.

### Cumplimiento de los requisitos del conjunto de datos

| Requisito | Cumplimiento |
|---|---|
| Datos públicos y reales | Datos oficiales de la Ciudad de Chicago (CDPH). |
| Al menos 5 entidades | Establecimiento, Dirección, Inspección, Violación e Inspección–Violación, más los catálogos Riesgo, Tipo de establecimiento, Tipo de inspección y Resultado (9 tablas). |
| Al menos 5,000 registros | 319,105 registros (ver Dimensiones). |
| Al menos 15 atributos | 17 columnas. |
| Datos no normalizados | Una sola tabla plana: los datos del establecimiento se repiten en cada inspección y varias violaciones se guardan en un solo campo de texto. |

## Repositorio en GitHub
- Autora: Giovanna del Rosario Rodríguez Carrillo (proyecto individual).
- Repositorio: <https://github.com/giovannarc2005-arch/An-lisis-de-datos-de-Restaurantes>
