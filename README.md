# Inspecciones sanitarias de establecimientos de alimentos en Chicago

# **Proyecto final — Bases de Datos (COM-12101-002), Otoño 2026**

# Autora: **Giovanna del Rosario Rodríguez Carrillo**    
# **Clave única: 000224103**

Repositorio: <https://github.com/giovannarc2005-arch/An-lisis-de-datos-de-Restaurantes>

Conjunto de datos: [Food Inspections — City of Chicago Data Portal](https://data.cityofchicago.org/Health-Human-Services/Food-Inspections/4ijn-s7e5/about_data)
(inspecciones del Departamento de Salud Pública de Chicago desde 2010).

Objetivo: identificar qué características de un establecimiento y de su historial se asocian con
fallar una inspección sanitaria, y cuáles son las violaciones más frecuentes y recurrentes, para
apoyar la priorización de inspecciones.

## Documentación por etapa

| Etapa | Documento | Código |
|---|---|---|
| 1. Selección del conjunto de datos | [docs/ETAPA_1.md](docs/ETAPA_1.md) | — |
| 2. Limpieza y carga preliminar | [docs/ETAPA_2.md](docs/ETAPA_2.md) | [`etapa2/`](etapa2/) |
| 3. Normalización (hasta 4FN) | [docs/ETAPA_3.md](docs/ETAPA_3.md) | [`etapa3/`](etapa3/) |
| 4. Análisis de resultados | [docs/ETAPA_4.md](docs/ETAPA_4.md) | [`etapa4/`](etapa4/) |
| 5. API REST (FastAPI) | [docs/ETAPA_5.md](docs/ETAPA_5.md) | [`api/`](api/) |

## Estructura del repositorio

```
.
├── README.md
├── docs/                 # un documento por etapa
├── data/                 # CSV descargado (no se versiona, ver .gitignore)
├── etapa2/               # staging, carga, EDA, limpieza (SQL, DBeaver)
├── etapa3/               # dependencias, esquema 4FN, carga normalizada, verificación (SQL, DBeaver)
├── etapa4/               # consultas de análisis (SQL, DBeaver) y gráficas (Python)
├── api/                  # API CRUD con FastAPI
└── resultados/
    ├── etapa2/           # resultados del EDA exportados desde DBeaver
    ├── etapa3/           # resultados exportados desde DBeaver (opcional)
    └── etapa4/           # CSV, gráficas y reporte del análisis
```

## Replicar el proyecto completo

Las etapas 2, 3 y 4 se ejecutan en **DBeaver**: cada script SQL se abre y se corre con *Execute SQL
Script* (**Alt+X**), en el orden de su número. Los resultados quedan como vistas que se abren con
doble clic.

| Etapa | Herramienta | Orden |
|---|---|---|
| 2 | DBeaver | Descargar el CSV → `etapa2/01` → importar el CSV a `staging.carga_csv` con el asistente de DBeaver → `02` → `03` → `04` → `05`. Paso a paso en [docs/ETAPA_2.md](docs/ETAPA_2.md#pasos-para-la-carga-de-los-datos). Resultados: esquema `eda`. |
| 3 | DBeaver | `etapa3/01` → `02` → `03` → `04`. Ver [docs/ETAPA_3.md](docs/ETAPA_3.md#1-archivos-y-ejecución). Resultados: esquema `etapa3`. |
| 4 | DBeaver + Python | `etapa4/01_analisis.sql` en DBeaver (resultados: esquema `analisis`); gráficas con `py etapa4/02_reporte.py`. Ver [docs/ETAPA_4.md](docs/ETAPA_4.md#2-archivos-y-ejecución). |
| 5 | Python | Entorno virtual, `pip install -r api/requirements.txt`, `uvicorn app.main:app --reload`. Ver [docs/ETAPA_5.md](docs/ETAPA_5.md). |

Requisitos: PostgreSQL 15 o superior, DBeaver y Python 3.10+.

Todos los scripts se pueden volver a ejecutar: cada uno borra y recrea lo que le corresponde
(esquemas `staging`, `eda`, `etapa3`, `normalizado`, `analisis`). Si se vuelve a crear `staging`
(`etapa2/01`), hay que volver a importar el CSV.

## Cumplimiento de la rúbrica

| Requisito | Dónde se cumple |
|---|---|
| **Conjunto de datos:** real y público, ≥ 5 entidades, ≥ 5,000 registros, ≥ 15 atributos, no normalizado | ETAPA_1 — Cumplimiento de los requisitos |
| **E1.** Repositorio en GitHub con acceso para el profesor | ETAPA_1 — Repositorio en GitHub |
| **E1.** README con enlaces y las 13 preguntas de descripción | ETAPA_1 (todas las secciones) |
| **E2.** Scripts de limpieza y carga versionados | `etapa2/01`–`05` |
| **E2.** EDA: valores únicos, rango de fechas, estadísticas numéricas, duplicados categóricos, columnas redundantes, distribución categórica, nulos, inconsistencias | `etapa2/03_eda.sql` (vistas `eda.s1…` a `eda.s8…`); resultados en ETAPA_2 |
| **E2.** Descripción de cada script, pasos de carga y resultados del EDA | ETAPA_2 |
| **E3.** Descomposición intuitiva en entidades y diagrama ER | ETAPA_3 secciones 6 y 8 |
| **E3.** Dependencias funcionales y multivaluadas no triviales | ETAPA_3 secciones 4 y 5; `etapa3/01_dependencias.sql` |
| **E3.** Normalización hasta 4FN justificando cada paso | ETAPA_3 sección 6 (1FN → 2FN → 3FN → FNBC → 4FN) y 7 |
| **E3.** Scripts de creación y carga del esquema normalizado, documentados | `etapa3/02`–`04`; ETAPA_3 sección 1 |
| **E4.** Consultas con atributos enriquecidos, filtrado, agrupamiento, agregaciones y funciones de ventana | `etapa4/01_analisis.sql`; matriz de técnicas en ETAPA_4 sección 4 |
| **E4.** Resultados en tablas y gráficas con explicación | ETAPA_4 sección 5; `resultados/etapa4/` |
| **E5.** API REST con FastAPI y CRUD sobre las tablas normalizadas | `api/`; ETAPA_5 |
| **E5.** Pasos para configurar Python, ejecutar el servicio y consumir la API | ETAPA_5 secciones 2, 3 y 5 |
