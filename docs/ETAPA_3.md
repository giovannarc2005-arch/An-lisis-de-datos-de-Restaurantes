# Etapa 3 — Normalización

> Resultados con los datos descargados el 30 de noviembre de 2026 (319,105 inspecciones), tomados de
> las vistas del esquema `etapa3`. Ninguna decisión de diseño depende de estos números, pero sí su
> efecto, que se reporta en las secciones 10 y 11.

## Índice
1. [Archivos y ejecución](#1-archivos-y-ejecución)
2. [Punto de partida: la relación universal](#2-punto-de-partida-la-relación-universal)
3. [Método para identificar dependencias](#3-método-para-identificar-dependencias)
4. [Dependencias funcionales](#4-dependencias-funcionales)
5. [Dependencias multivaluadas](#5-dependencias-multivaluadas)
6. [Normalización paso a paso hasta 4FN](#6-normalización-paso-a-paso-hasta-4fn)
7. [Propiedades de la descomposición](#7-propiedades-de-la-descomposición)
8. [Diagrama entidad-relación](#8-diagrama-entidad-relación)
9. [Diccionario del esquema normalizado](#9-diccionario-del-esquema-normalizado)
10. [Decisiones sobre los datos y su efecto](#10-decisiones-sobre-los-datos-y-su-efecto)
11. [Verificación de la carga](#11-verificación-de-la-carga)
12. [Anomalías que elimina el diseño](#12-anomalías-que-elimina-el-diseño)

---

## 1. Archivos y ejecución

Toda la etapa se ejecuta desde **DBeaver**, igual que la Etapa 2: cada script es SQL estándar de
PostgreSQL y se corre con *Execute SQL Script* (**Alt+X**). Los resultados de las pruebas quedan como
**vistas** del esquema `etapa3`, que se abren con doble clic y se exportan a Markdown para este
documento.

```
etapa3/
├── 01_dependencias.sql             # pruebas de DF y DMV (vistas etapa3.d1–d7); crea staging.violaciones_1fn
├── 02_esquema_normalizado.sql      # DDL del esquema "normalizado" (tablas, llaves, CHECK, disparadores)
├── 03_carga_normalizado.sql        # carga desde staging en un solo bloque atómico
└── 04_verificacion_normalizado.sql # reconstrucción sin pérdida y FNBC (vistas etapa3.v1–v8)
```

**Requisitos:** Etapa 2 completa (`staging.inspecciones_limpias`) y PostgreSQL 15 o superior
(`02_esquema_normalizado.sql` se detiene con un mensaje claro si el servidor es anterior).

### Pasos en DBeaver

| Paso | Script (Alt+X) | Tiempo aprox.* | Qué se ve al terminar |
|---|---|---|---|
| 1 | `01_dependencias.sql` | < 1 min | `etapa3.indice`: lista de vistas d1–d7 con su descripción |
| 2 | `02_esquema_normalizado.sql` | segundos | Nada (crea el esquema `normalizado`) |
| 3 | `03_carga_normalizado.sql` | < 1 min | Filas por tabla. El avance (`Paso 1` … `Paso 7`) aparece en el panel **Output** de DBeaver |
| 4 | `04_verificacion_normalizado.sql` | segundos | `etapa3.indice` con las vistas d1–d7 y v1–v8 |

\* Medido con 312 mil filas en PostgreSQL 16.

Después de cada paso: **F5** en el navegador → `Schemas` → `etapa3` → `Vistas` → doble clic en una
vista → pestaña **Data**. Las vistas `d1`, `d3` y `v8` ejecutan varias pruebas al abrirse y tardan
algunos segundos. Para pasar un resultado a este documento: clic derecho sobre la vista →
**Export Data** → **Markdown**.

Todos los scripts se pueden volver a ejecutar. `01` borra y recrea el esquema `etapa3`; `02` borra y
recrea `normalizado` (y con él las vistas de la Etapa 4, que hay que volver a crear con
`etapa4/01_analisis.sql`); `03` vacía y vuelve a llenar las tablas.

### Qué hace cada script

| Script | Qué hace |
|---|---|
| `01_dependencias.sql` | Crea la vista `staging.v_relacion_universal` (tabla limpia + `version_catalogo`) y la función `staging.probar_df(tabla, X[], Y[])`, que cuenta cuántos valores de X se asocian con más de un valor de Y. Separa `violations` en filas (`staging.violaciones_1fn`, la relación en 1FN). Crea las vistas de prueba: `d1_df_relacion_universal` (DF candidatas, sección 4), `d2_fragmentos_sin_codigo`, `d3_df_detalle_violaciones`, `d4_codigos_varias_descripciones`, `d5_codigo_repetido_en_inspeccion` (detalle de violaciones) y `d6_redundancia_1fn`, `d7_dmv_sin_perdida` (DMV, sección 5). |
| `02_esquema_normalizado.sql` | Verifica la versión del servidor y crea el esquema `normalizado` con 9 tablas, llaves primarias, llaves candidatas (`UNIQUE`), llaves foráneas, `CHECK`, índices y dos disparadores que mantienen la restricción entre tablas de la sección 7. |
| `03_carga_normalizado.sql` | Llena las tablas en orden de dependencia (catálogos → dirección → establecimiento → inspección → catálogo de violaciones → detalle). Toda la carga es **un solo bloque `DO`**: PostgreSQL la ejecuta como una transacción, así que si algo falla no queda nada a medias, sin importar el modo de *auto-commit* de DBeaver. Deja en `staging.violaciones_no_cargadas` lo que no se pudo cargar y el motivo. |
| `04_verificacion_normalizado.sql` | Crea `normalizado.v_inspeccion_completa` (reconstrucción por *joins*) y las vistas `v1_filas`, `v2_reconstruccion`, `v2b_inspecciones_sin_calle`, `v3_coordenadas`, `v4_violaciones`, `v5_descripciones`, `v6_comentarios`, `v7_categorias_establecimiento` y `v8_fnbc` (sección 11). |

---

## 2. Punto de partida: la relación universal

Después de la Etapa 2 los datos están en una sola tabla, `staging.inspecciones_limpias`. En notación
relacional (abreviaturas entre paréntesis):

```
R( inspection_id (ID), dba_name (DBA), aka_name (AKA), license_num (LIC),
   facility_type (FT), risk (RK), risk_nivel (RN), address (ADR), city (CIU),
   state (EDO), zip (CP), inspection_date (FEC), inspection_type (TI),
   results (RES), violations (VIOL), latitude (LAT), longitude (LON) )
```

A esta relación se le agrega un atributo derivado que el dominio exige para interpretar las
violaciones:

- `version_catalogo (VER)` = `ANTES_2018_07` si `FEC < 2018-07-01`, `DESDE_2018_07` en otro caso.
  CDPH cambió su catálogo de violaciones el 1 de julio de 2018: el mismo número de violación
  significa cosas distintas antes y después (ver prueba de `codigo -> descripcion`, sección 4.2).

`R` **no está en 1FN**: `VIOL` contiene una lista de violaciones, cada una con código, descripción y
comentario.

---

## 3. Método para identificar dependencias

Una dependencia funcional (DF) `X → Y` es una **restricción del dominio**: debe cumplirse en *todas*
las instancias válidas, no solo en la que se descargó. Por eso cada DF candidata se evalúa en dos
pasos:

1. **Semántica.** ¿Tiene sentido en el dominio de las inspecciones sanitarias que X determine Y?
2. **Refutación empírica.** `staging.probar_df` cuenta los valores de X asociados con más de un valor
   de Y. Si hay alguno, **los datos refutan la DF** y no se puede declarar. Si no hay ninguno, los
   datos *no la refutan*, pero eso no la prueba: se decide por la semántica.

Hay un tercer caso, que el diseño trata explícitamente: una DF que **sí es una regla del dominio**
pero que los datos violan por errores de captura. Para esas DF se define una regla de resolución
reproducible (por ejemplo, el valor más frecuente) y se reporta cuántas filas afecta (sección 10).

Los valores nulos en X se excluyen de cada prueba (no se agrupa por un determinante desconocido); en Y,
`NULL` cuenta como un valor más.

---

## 4. Dependencias funcionales

### 4.1 DF que se declaran (forman parte del diseño)

| ID | Dependencia | Justificación semántica | Prueba (vista `etapa3.…`) | Grupos que la violan |
|---|---|---|---|---|
| DF1 | `ID → DBA, AKA, LIC, FT, RK, ADR, CIU, EDO, CP, FEC, TI, RES, VIOL, LAT, LON` | `inspection_id` identifica un reporte de inspección; después de la Etapa 2 es llave primaria. | `d1`, fila 1 | **0** de 319,105 |
| DF2 | `RK → RN` | El nivel se deriva del texto de la categoría (`RISK 1 (HIGH)` → 1). | `d1` | **0** de 4 (por construcción) |
| DF3 | `FEC → VER` | La versión del catálogo es función de la fecha (corte 2018-07-01). | `d1` | **0** de 4,257 (por construcción) |
| DF4 | `ADR, CIU, EDO, CP → LAT, LON` | Las coordenadas son la geocodificación de la dirección: una dirección tiene una sola ubicación. | `d1` | **0** de 20,380: los datos la cumplen; la regla de la moda (sección 10.1) no tuvo que aplicarse |
| DF5 | `FT → CAT` | `CAT` (categoría de establecimiento) es un atributo nuevo definido como función de `FT` (reglas por palabra clave, `03_carga_normalizado.sql`). | `v7` | 0 (por construcción) |
| DF6 | `VER, CODIGO → DESCRIPCION` | En cada catálogo oficial cada número de violación tiene un único texto. | `d3`, fila 3; lista en `d4` | **0** de 110: los datos la cumplen; la regla de la moda (sección 10.2) no tuvo que aplicarse |
| DF7 | `ID, ORDEN → CODIGO, DESCRIPCION, COMENTARIO` | `ORDEN` es la posición de la violación en el reporte; identifica cada violación citada. | `d3`, fila 1 | **0** de 1,032,368 |

`CODIGO`, `DESCRIPCION`, `COMENTARIO` y `ORDEN` aparecen al pasar a 1FN (sección 6.1).

### 4.2 DF candidatas que se rechazan

Los conteos salen de `etapa3.d1_df_relacion_universal` (y de `d3`/`d5` para las dos últimas filas).

| Dependencia candidata | Razón semántica para rechazarla | Grupos que la violan |
|---|---|---|
| `LIC → DBA` | Un negocio puede cambiar su nombre legal sin cambiar de licencia, y el nombre se captura libremente (variantes de escritura). | 1,256 de 49,423 licencias (2.54 %) |
| `LIC → AKA` | El nombre comercial cambia con más facilidad que el legal (franquicias, rebranding). | 1,302 (2.63 %) |
| `LIC → ADR, CIU, EDO, CP` | Captura inconsistente de la dirección para la misma licencia (abreviaturas, números). | 352 (0.71 %) |
| `LIC → FT` y `LIC → RK` | El tipo y el riesgo los reasigna CDPH con el tiempo; son la clasificación **vigente el día de la inspección**, no un atributo fijo del negocio. | 408 (0.83 %) y 293 (0.59 %) |
| `DBA, ADR → LIC` | Un traspaso de propiedad genera una licencia nueva en el mismo local con el mismo nombre. | 7,585 de 40,707 combinaciones (18.63 %) |
| `LAT, LON → ADR` | Varios locales (p. ej. en un centro comercial o un aeropuerto) comparten coordenadas. | 1,086 de 19,002 pares (5.72 %) |
| `ADR → CP` | La misma calle y número pueden existir en ciudades distintas. | 51 de 20,386 direcciones (0.25 %) |
| `CP → CIU`, `CP → EDO` | Un código postal de EE. UU. puede cubrir varias ciudades; además hay errores de captura de estado. | 30 de 141 códigos postales (21.28 %) y 1 (0.71 %) |
| `LIC, FEC, TI → RES` | Un establecimiento puede recibir dos inspecciones del mismo tipo el mismo día (reportes separados). | 818 de 316,620 (0.26 %) |
| `CODIGO → DESCRIPCION` | Falsa: el catálogo cambió en 2018, así que el mismo código tiene dos textos. Por eso DF6 incluye `VER`. | 45 de 65 códigos (69.23 %) (`d3`) |
| `ID, CODIGO → COMENTARIO` | Un inspector podría citar el mismo código dos veces con comentarios distintos; por eso la llave del detalle usa `ORDEN` y no `CODIGO`. | 51,819 de 966,548 pares (5.36 %) (`d3`); 51,935 pares inspección-código repetidos (`d5`) |

Todas las DF rechazadas tienen contraejemplos en los datos: la semántica y la evidencia coinciden.
Aunque alguna hubiera salido en 0, seguiría rechazada: que una instancia no contenga contraejemplos
no convierte una regla falsa del dominio en verdadera.

Dos resultados merecen comentario. `LIC → DBA` falla solo en el 2.5 % de las licencias: casi siempre
una licencia conserva su nombre, pero no siempre, y bastan esas 1,256 licencias para que no sea una
DF. `DBA, ADR → LIC` falla en el 18.6 % de las combinaciones: es común que el mismo nombre en el mismo
local aparezca con más de una licencia (traspasos y renovaciones), lo que justifica no usar el nombre
y la dirección como identificador del negocio.

`(VER, DESCRIPCION) → CODIGO` se cumple en los datos (0 de 110 grupos, `d3`): cada descripción
corresponde a un solo código. Semánticamente también es razonable (cada texto oficial corresponde a
una violación), así que `(version_catalogo, descripcion)` es **otra llave candidata** de `violacion`.
Esto no afecta la FNBC, porque su determinante es superllave.

---

## 5. Dependencias multivaluadas

Al pasar a 1FN (sección 6.1) cada inspección se repite una vez por violación citada:

```
R1( ID, ORDEN, DBA, AKA, LIC, FT, RK, RN, ADR, CIU, EDO, CP, FEC, VER, TI, RES, LAT, LON,
    CODIGO, DESCRIPCION, COMENTARIO )          llave: (ID, ORDEN)
```

En `R1` se cumple la DMV no trivial

```
DMV1:  ID ↠ { ORDEN, CODIGO, DESCRIPCION, COMENTARIO }
```

El conjunto de violaciones de una inspección es independiente del resto de sus atributos: para un
mismo `ID`, cualquier combinación de "datos de la inspección" con "una de sus violaciones" está en
`R1`. Es no trivial porque `{ORDEN, CODIGO, DESCRIPCION, COMENTARIO}` no está contenido en `{ID}` y
su unión con `{ID}` no es todo `R1`; y `ID` no es superllave de `R1`, así que `R1` **viola la 4FN**.

Precisión formal: DMV1 está **implicada por DF1**. Toda DF es una DMV (`ID → resto` implica
`ID ↠ resto`), y por la regla de complementación `ID ↠ R1 − resto − {ID}`, que es DMV1. Esto
significa que en este conjunto de datos no hay dos atributos multivaluados independientes entre sí
dentro de una inspección (solo hay uno, `VIOL`); la violación de 4FN se elimina con la misma
descomposición que corrige la 2FN. Habría una DMV "pura" si, por ejemplo, una inspección registrara
varios inspectores y varias violaciones sin relación entre ellos.

Pruebas (vistas del esquema `etapa3`):

| Prueba | Qué muestra | Resultado |
|---|---|---|
| `d6_redundancia_1fn` | Filas de `R1` frente a inspecciones: cuántas veces se repite en promedio cada inspección | 3.52 veces: 1,122,547 filas de `R1` (1,032,368 violaciones citadas + 90,179 inspecciones sin violaciones) para 319,105 inspecciones |
| `d7_dmv_sin_perdida` | El *join* natural de las proyecciones `(ID, atributos)` y `(ID, violación)` reconstruye exactamente `R1` (descomposición sin pérdida según DMV1) | **true**: 1,032,368 filas en ambos casos |
| `d2_fragmentos_sin_codigo` | Fragmentos de `VIOL` que no empiezan con un código (comentarios que contienen ` \| `, se vuelven a unir) | 0 |

---

## 6. Normalización paso a paso hasta 4FN

Convención: **negritas** = llave primaria; _cursiva_ = llave foránea.

### 6.1 Primera forma normal

`VIOL` no es atómico. Se separa en una fila por violación (`staging.violaciones_1fn`):
`ORDEN` (posición), `CODIGO` (número antes del punto), `DESCRIPCION` (texto hasta ` - Comments:`) y
`COMENTARIO` (texto después). El resultado es `R1` (sección 5) con llave `(ID, ORDEN)`.

Problema visible ya en 1FN: una inspección **sin violaciones** no se puede representar en `R1`,
porque `ORDEN` es parte de la llave y no puede ser nulo (anomalía de inserción). Los siguientes pasos
la eliminan.

### 6.2 Segunda forma normal

En `R1` la llave es `(ID, ORDEN)` y DF1 hace que los atributos de la inspección dependan solo de `ID`
(**dependencia parcial**). Se descompone:

```
INSPECCION_2FN( **ID**, DBA, AKA, LIC, FT, RK, RN, ADR, CIU, EDO, CP, FEC, VER, TI, RES, LAT, LON )
DETALLE_2FN( **ID, ORDEN**, CODIGO, DESCRIPCION, COMENTARIO )
```

En `DETALLE_2FN` no hay dependencias parciales: `CODIGO`, `DESCRIPCION` y `COMENTARIO` dependen de
la llave completa (DF7).

### 6.3 Tercera forma normal

Se eliminan las **dependencias transitivas** (atributo no primo que depende de otro no primo):

| Relación | Transitividad | Descomposición |
|---|---|---|
| `INSPECCION_2FN` | `ID → RK → RN` (DF2) | `RIESGO(**descripcion**, nivel)` |
| `INSPECCION_2FN` | `ID → FT → CAT` (DF5) | `TIPO_ESTABLECIMIENTO(**nombre**, categoria)` |
| `INSPECCION_2FN` | `ID → (ADR, CIU, EDO, CP) → (LAT, LON)` (DF4) | `DIRECCION(**calle, ciudad, estado, codigo_postal**, latitud, longitud)` |
| `INSPECCION_2FN` | `ID → FEC → VER` (DF3) | `VER` no se almacena en `inspeccion`: es derivable de `fecha` (función `normalizado.version_por_fecha`). |
| `DETALLE_2FN` | `(ID, ORDEN) → CODIGO` y, como `ID → FEC → VER`, `(ID, CODIGO) → DESCRIPCION` (DF6): `DESCRIPCION` depende de un conjunto que no es llave | `VIOLACION(**version_catalogo, codigo**, descripcion)`; el detalle guarda solo la referencia y el comentario |

### 6.4 Forma normal de Boyce-Codd y decisiones de modelado

Después de 3FN se revisa que **todo determinante sea superllave** en cada relación, y se toman cuatro
decisiones de modelado que no exige ninguna DF pero que sí mejoran la integridad:

1. **Llaves sustitutas** (`IDENTITY`) en catálogos, dirección y violación. La llave natural se
   conserva como `UNIQUE`; así existen las DF `id → natural` y `natural → id`, ambas con
   determinante llave candidata, y la FNBC se mantiene.
2. **ESTABLECIMIENTO.** Los atributos `LIC, DBA, AKA` y la dirección se repiten en cada inspección del
   mismo negocio, pero la sección 4.2 muestra que **ninguno determina a los otros**. Por eso no se
   puede crear una tabla "licencia" con nombre y dirección (violaría las DF reales). Se modela el
   establecimiento como **la combinación** `(numero_licencia, nombre_dba, nombre_aka, direccion_id)`,
   que es su llave candidata (`UNIQUE NULLS NOT DISTINCT`), con `establecimiento_id` como sustituta.
   Cada inspección apunta a la combinación observada ese día; el historial de un negocio se
   recupera agrupando por licencia (así lo hace la Etapa 4).
3. **Tipo y riesgo por inspección.** Como `LIC → FT` y `LIC → RK` no se cumplen, `tipo_establecimiento_id`
   y `riesgo_id` se guardan en `inspeccion` (la clasificación vigente en esa fecha) y no en
   `establecimiento`.
4. **Catálogos `TIPO_INSPECCION` y `RESULTADO`.** No los exige una DF (cada uno tiene un solo
   atributo); se crean para restringir el dominio con llaves foráneas y evitar variantes nuevas de
   texto libre.

Revisión de FNBC por relación (determinantes de todas las DF no triviales):

| Relación | Llaves candidatas | Determinantes | ¿FNBC? |
|---|---|---|---|
| riesgo | `riesgo_id`, `descripcion`, `nivel`* | los mismos | Sí |
| tipo_establecimiento | `tipo_establecimiento_id`, `nombre` | los mismos | Sí |
| tipo_inspeccion | `tipo_inspeccion_id`, `nombre` | los mismos | Sí |
| resultado | `resultado_id`, `nombre` | los mismos | Sí |
| direccion | `direccion_id`, `(calle, ciudad, estado, codigo_postal)` | los mismos (`LAT, LON → ADR`, `ADR → CP`, `CP → CIU` rechazadas) | Sí |
| establecimiento | `establecimiento_id`, `(numero_licencia, nombre_dba, nombre_aka, direccion_id)` | los mismos (`LIC → …` y `DBA, ADR → LIC` rechazadas) | Sí |
| inspeccion | `inspeccion_id` | `inspeccion_id` (`LIC, FEC, TI → RES` rechazada) | Sí |
| violacion | `violacion_id`, `(version_catalogo, codigo)` | los mismos | Sí |
| inspeccion_violacion | `(inspeccion_id, orden)` | `(inspeccion_id, orden)` | Sí |

\* `nivel` es único entre los valores no nulos (`NULL` solo para la categoría `ALL`).

La vista `etapa3.v8_fnbc` repite las pruebas de las DF rechazadas **sobre las
tablas finales**, para mostrar que no reaparecen determinantes que no sean superllave.

### 6.5 Cuarta forma normal

Una relación está en 4FN si para toda DMV no trivial `X ↠ Y` el determinante `X` es superllave.

- La única DMV no trivial del dominio, DMV1, quedó separada en 6.2: en `inspeccion_violacion`,
  `inspeccion_id ↠ {orden, violacion_id, comentario}` es **trivial** (su unión con `inspeccion_id`
  es toda la relación).
- Ninguna otra relación tiene atributos multivaluados: cada una guarda un solo hecho por fila y todas
  sus DMV son consecuencia de DF cuyo determinante es llave (FNBC).

Por lo tanto **el esquema final está en 4FN**.

### 6.6 Esquema final

```
riesgo(**riesgo_id**, descripcion, nivel)
tipo_establecimiento(**tipo_establecimiento_id**, nombre, categoria)
tipo_inspeccion(**tipo_inspeccion_id**, nombre)
resultado(**resultado_id**, nombre)
direccion(**direccion_id**, calle, ciudad, estado, codigo_postal, latitud, longitud)
establecimiento(**establecimiento_id**, numero_licencia, nombre_dba, nombre_aka, _direccion_id_)
inspeccion(**inspeccion_id**, _establecimiento_id_, fecha, _tipo_inspeccion_id_, _resultado_id_,
           _tipo_establecimiento_id_, _riesgo_id_)
violacion(**violacion_id**, version_catalogo, codigo, descripcion)
inspeccion_violacion(**_inspeccion_id_, orden**, _violacion_id_, comentario)
```

---

## 7. Propiedades de la descomposición

**Sin pérdida (lossless join).** Cada paso divide una relación en dos cuyos atributos comunes son
llave de una de ellas:

| Descomposición | Atributos comunes | Son llave de |
|---|---|---|
| R1 → INSPECCION_2FN, DETALLE_2FN | `ID` | INSPECCION_2FN |
| → RIESGO | `RK` (`descripcion`) | RIESGO |
| → TIPO_ESTABLECIMIENTO | `FT` (`nombre`) | TIPO_ESTABLECIMIENTO |
| → DIRECCION | `ADR, CIU, EDO, CP` | DIRECCION |
| → VIOLACION | `VER, CODIGO` | VIOLACION |
| → ESTABLECIMIENTO | `LIC, DBA, AKA, direccion_id` | ESTABLECIMIENTO |

Además se comprueba con datos: la vista `normalizado.v_inspeccion_completa` reconstruye la tabla
limpia y `etapa3.v2_reconstruccion` cuenta 0 diferencias por atributo (sección 11).

**Preservación de dependencias.** DF1 se conserva en `inspeccion` (con sus llaves foráneas), DF2 en
`riesgo`, DF4 en `direccion`, DF5 en `tipo_establecimiento`, DF6 en `violacion` (`UNIQUE
(version_catalogo, codigo)`) y DF7 en `inspeccion_violacion`. DF3 (`fecha → version_catalogo`)
relaciona dos tablas (`inspeccion.fecha` y `violacion.version_catalogo` a través del detalle) y no se
puede expresar con una llave; se garantiza con dos disparadores:

- `inspeccion_violacion_version_trg`: rechaza asociar a una inspección una violación de otro catálogo.
- `inspeccion_fecha_trg`: rechaza cambiar la fecha de una inspección con violaciones si el cambio la
  mueve al otro catálogo.

---

## 8. Diagrama entidad-relación

```mermaid
erDiagram
    DIRECCION ||--o{ ESTABLECIMIENTO : "ubica"
    ESTABLECIMIENTO ||--o{ INSPECCION : "recibe"
    TIPO_INSPECCION |o--o{ INSPECCION : "motiva"
    RESULTADO |o--o{ INSPECCION : "califica"
    TIPO_ESTABLECIMIENTO |o--o{ INSPECCION : "clasifica"
    RIESGO |o--o{ INSPECCION : "asigna"
    INSPECCION ||--o{ INSPECCION_VIOLACION : "cita"
    VIOLACION ||--o{ INSPECCION_VIOLACION : "se cita en"

    DIRECCION {
        int direccion_id PK
        text calle UK "UK compuesta con ciudad, estado, codigo_postal"
        text ciudad UK
        text estado UK
        char codigo_postal UK
        numeric latitud
        numeric longitud
    }
    ESTABLECIMIENTO {
        int establecimiento_id PK
        bigint numero_licencia UK "UK compuesta"
        text nombre_dba UK
        text nombre_aka UK
        int direccion_id FK
    }
    INSPECCION {
        bigint inspeccion_id PK "id de CDPH"
        int establecimiento_id FK
        date fecha
        int tipo_inspeccion_id FK
        smallint resultado_id FK
        int tipo_establecimiento_id FK
        smallint riesgo_id FK
    }
    TIPO_INSPECCION {
        int tipo_inspeccion_id PK
        text nombre UK
    }
    RESULTADO {
        smallint resultado_id PK
        text nombre UK
    }
    TIPO_ESTABLECIMIENTO {
        int tipo_establecimiento_id PK
        text nombre UK
        text categoria
    }
    RIESGO {
        smallint riesgo_id PK
        text descripcion UK
        smallint nivel UK
    }
    VIOLACION {
        int violacion_id PK
        text version_catalogo UK "UK compuesta con codigo"
        smallint codigo UK
        text descripcion
    }
    INSPECCION_VIOLACION {
        bigint inspeccion_id PK, FK
        smallint orden PK
        int violacion_id FK
        text comentario
    }
```

Cardinalidades: un establecimiento puede tener una dirección o ninguna (inspecciones sin calle); una
inspección pertenece a exactamente un establecimiento y puede no tener tipo, resultado, tipo de
establecimiento o riesgo (nulos en el origen); una inspección tiene cero o más violaciones citadas y
cada cita es de exactamente una violación del catálogo.

---

## 9. Diccionario del esquema normalizado

| Tabla | Columna | Tipo | Restricciones | Origen en la tabla limpia |
|---|---|---|---|---|
| riesgo | riesgo_id | smallint | PK, identity | — |
| | descripcion | text | NOT NULL, UNIQUE | `risk` |
| | nivel | smallint | UNIQUE, CHECK 1–3 | `risk_nivel` |
| tipo_establecimiento | tipo_establecimiento_id | integer | PK, identity | — |
| | nombre | text | NOT NULL, UNIQUE | `facility_type` |
| | categoria | text | NOT NULL | derivada de `facility_type` |
| tipo_inspeccion | tipo_inspeccion_id | integer | PK, identity | — |
| | nombre | text | NOT NULL, UNIQUE | `inspection_type` |
| resultado | resultado_id | smallint | PK, identity | — |
| | nombre | text | NOT NULL, UNIQUE | `results` |
| direccion | direccion_id | integer | PK, identity | — |
| | calle | text | NOT NULL; UNIQUE NULLS NOT DISTINCT (calle, ciudad, estado, codigo_postal) | `address` |
| | ciudad | text | | `city` |
| | estado | text | | `state` |
| | codigo_postal | char(5) | CHECK 5 dígitos | `zip` |
| | latitud | numeric | CHECK 41.6–42.1; nula si y solo si longitud es nula | moda de `latitude` |
| | longitud | numeric | CHECK −88.0 a −87.5 | moda de `longitude` |
| establecimiento | establecimiento_id | integer | PK, identity | — |
| | numero_licencia | bigint | CHECK > 0; UNIQUE NULLS NOT DISTINCT (numero_licencia, nombre_dba, nombre_aka, direccion_id) | `license_num` |
| | nombre_dba | text | | `dba_name` |
| | nombre_aka | text | | `aka_name` |
| | direccion_id | integer | FK → direccion | — |
| inspeccion | inspeccion_id | bigint | PK (llave natural de CDPH) | `inspection_id` |
| | establecimiento_id | integer | NOT NULL, FK → establecimiento | — |
| | fecha | date | | `inspection_date` |
| | tipo_inspeccion_id | integer | FK → tipo_inspeccion | — |
| | resultado_id | smallint | FK → resultado | — |
| | tipo_establecimiento_id | integer | FK → tipo_establecimiento | — |
| | riesgo_id | smallint | FK → riesgo | — |
| violacion | violacion_id | integer | PK, identity | — |
| | version_catalogo | text | NOT NULL, CHECK en ('ANTES_2018_07', 'DESDE_2018_07'); UNIQUE (version_catalogo, codigo) | derivada de `inspection_date` |
| | codigo | smallint | NOT NULL, CHECK > 0 | número en `violations` |
| | descripcion | text | NOT NULL | texto en `violations` (moda) |
| inspeccion_violacion | inspeccion_id | bigint | PK, FK → inspeccion (ON DELETE CASCADE) | — |
| | orden | smallint | PK, CHECK > 0 | posición en `violations` |
| | violacion_id | integer | NOT NULL, FK → violacion | — |
| | comentario | text | | texto después de `- Comments:` |

Política de llaves foráneas: `ON DELETE RESTRICT` en todas, salvo `inspeccion_violacion →
inspeccion` (`CASCADE`: el detalle no existe sin su inspección). `ON UPDATE CASCADE` en todas.

---

## 10. Decisiones sobre los datos y su efecto

| # | Situación | Decisión | Efecto (dónde se mide) |
|---|---|---|---|
| 10.1 | Una dirección con varias coordenadas (viola DF4) | Se guarda el par más frecuente (moda); en empate, el menor. | **0** inspecciones con coordenadas distintas; diferencia máxima 0 (`etapa3.v3_coordenadas`). Cada dirección tenía una sola ubicación |
| 10.2 | Un código con varias descripciones en el mismo catálogo (viola DF6) | Se guarda la descripción más frecuente; en empate, la primera alfabéticamente. Los comentarios no se tocan. | **0** citas cambiadas (`etapa3.v5_descripciones`); `etapa3.d4_codigos_varias_descripciones` está vacía |
| 10.3 | Inspecciones sin calle | No se crea dirección; `establecimiento.direccion_id` queda nulo. Si tenían ciudad, estado o CP, esos datos no tienen dónde guardarse. | **3** inspecciones, las 3 con ciudad, estado o CP que no quedan registrados (`etapa3.v2b_inspecciones_sin_calle`) |
| 10.4 | Inspecciones sin fecha | Se cargan, pero sus violaciones no, porque no se sabe a qué catálogo pertenecen. | **0**: no hay inspecciones sin fecha (`etapa3.v4_violaciones`) |
| 10.5 | Texto antes de la primera violación | No se carga (no tiene código). | **0** fragmentos (`etapa3.d2_fragmentos_sin_codigo`) |
| 10.6 | Posibles reportes duplicados (misma licencia, fecha, tipo y resultado con distinto id) | Se conservan: tienen `inspection_id` distinto y no hay forma de probar que son el mismo evento. La Etapa 4 puede excluirlos con la misma condición si se quiere un análisis conservador. | **365** grupos con 799 inspecciones (0.25 %) (`eda.s4b_posibles_reportes_duplicados`) |
| 10.7 | Variantes de `facility_type` | Se conservan tal como vienen (`nombre`) y se agrupan en `categoria` con reglas por palabra clave; la primera regla que coincide gana. | 473 tipos en 12 categorías. `OTRO` reúne 198 tipos pero solo 2,935 inspecciones (0.92 %). Algunos están mal escritos y deberían ir en otra categoría (p. ej. `1023 CHILDERN'S SERVICES FACILITY`, guardería con error de ortografía) (`etapa3.v7_categorias_establecimiento`) |

---

## 11. Verificación de la carga

Filas por tabla: resultado final de `03_carga_normalizado.sql`. Verificaciones: vistas `etapa3.v1` a `etapa3.v8`.

| Tabla | Filas |
|---|---|
| riesgo | 4 |
| tipo_establecimiento | 473 |
| tipo_inspeccion | 98 |
| resultado | 7 |
| direccion | 20,449 |
| establecimiento | 51,656 |
| inspeccion | 319,105 |
| violacion | 110 |
| inspeccion_violacion | 1,032,368 |

| Verificación | Esperado | Obtenido |
|---|---|---|
| `v1_filas`: inspecciones normalizadas = filas de la tabla limpia | igual | 319,105 = 319,105 ✔ |
| `v2_reconstruccion`: diferencias por atributo al reconstruir con *joins* | 0 en todas las columnas | 0 en las 13 columnas ✔ |
| `v4_violaciones`: violaciones cargadas + no cargadas = filas en 1FN | igual | 1,032,368 + 0 = 1,032,368 ✔ |
| `v6_comentarios`: comentarios distintos al original | 0 | 0 ✔ |
| `v8_fnbc`: DF rechazadas sobre las tablas finales | > 0 grupos que violan, o justificación semántica | Ver tabla siguiente ✔ |

Además: `v3_coordenadas` y `v5_descripciones` en 0 (las reglas de la moda no cambiaron nada) y
`staging.violaciones_no_cargadas` vacía.

**Pruebas de FNBC en las tablas finales (`etapa3.v8_fnbc`).** Ninguna de las DF con determinante que
no es superllave se cumple en los datos:

| Tabla | DF candidata | Grupos que la violan |
|---|---|---|
| direccion | `latitud, longitud → calle` | 1,086 de 19,002 (5.72 %) |
| direccion | `codigo_postal → ciudad` | 30 de 141 (21.28 %) |
| direccion | `calle → codigo_postal` | 51 de 20,386 (0.25 %) |
| establecimiento | `numero_licencia → nombre_dba` | 1,256 de 49,423 (2.54 %) |
| establecimiento | `numero_licencia → direccion_id` | 352 de 49,423 (0.71 %) |
| establecimiento | `nombre_dba, direccion_id → numero_licencia` | 7,585 de 40,712 (18.63 %) |
| establecimiento | `direccion_id → nombre_dba` | 8,854 de 20,449 (43.30 %) |
| inspeccion | `establecimiento_id, fecha → resultado_id` | 853 de 317,878 (0.27 %) |
| inspeccion | `establecimiento_id → tipo_establecimiento_id` | 70 de 51,656 (0.14 %) |
| inspeccion | `establecimiento_id → riesgo_id` | 31 de 51,656 (0.06 %) |
| inspeccion_violacion | `inspeccion_id, violacion_id → comentario` | 51,819 de 966,548 (5.36 %) |
| violacion | `descripcion → codigo` | 0 de 110 (es llave candidata, ver sección 4.2) |

Las filas de `inspeccion` confirman la decisión 3 de la sección 6.4: aun dentro de un mismo
establecimiento, el tipo (70 casos) y el riesgo (31 casos) cambian con el tiempo, así que pertenecen a
la inspección y no al establecimiento.

---

## 12. Anomalías que elimina el diseño

| Anomalía en la tabla original | Ejemplo | En el esquema normalizado |
|---|---|---|
| Actualización | Corregir la geocodificación de una dirección obliga a cambiar todas las inspecciones de esa dirección (y si se olvida una, la dirección queda con dos ubicaciones). | Se cambia una fila de `direccion`. |
| Actualización | Corregir el texto de una violación del catálogo implica reescribir el campo `violations` de miles de inspecciones. | Se cambia una fila de `violacion`. |
| Inserción | No se puede registrar una violación del catálogo que todavía no se ha citado, ni un tipo de inspección nuevo sin una inspección. | Se insertan en `violacion` o `tipo_inspeccion`. |
| Inserción (1FN) | Una inspección sin violaciones no cabe en `R1`. | Se inserta en `inspeccion` sin filas en el detalle. |
| Borrado | Borrar la última inspección de un tipo poco común hace desaparecer ese tipo. | El catálogo conserva el tipo. |
| Consistencia | Nada impide escribir `Restaurant` y `RESTAURANT`, o citar un código del catálogo equivocado. | Llaves foráneas a catálogos y disparadores de versión. |
