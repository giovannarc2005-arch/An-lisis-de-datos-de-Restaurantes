# Etapa 5 — API REST con FastAPI

API con operaciones CRUD (crear, leer, actualizar y borrar) sobre las **9 tablas** del esquema
normalizado de la Etapa 3.

## Índice
1. [Archivos](#1-archivos)
2. [Configurar el entorno de Python](#2-configurar-el-entorno-de-python)
3. [Ejecutar el servicio](#3-ejecutar-el-servicio)
4. [Recursos y operaciones](#4-recursos-y-operaciones)
5. [Consumir la API](#5-consumir-la-api)
6. [Errores](#6-errores)
7. [Prueba de humo](#7-prueba-de-humo)
8. [Diseño](#8-diseño)

---

## 1. Archivos

```
api/
├── requirements.txt     # fastapi, uvicorn, psycopg 3 (con pool), pydantic 2
├── prueba_crud.sh       # prueba de humo de todas las operaciones (sección 7)
└── app/
    ├── main.py          # aplicación FastAPI, registra un router por tabla, /salud
    ├── db.py            # pool de conexiones, ejecución de SQL y traducción de errores
    ├── tablas.py        # registro de tablas (llaves, modelos) y generador de SQL parametrizado
    ├── rutas.py         # genera las rutas CRUD de cada tabla
    └── esquemas.py      # modelos Pydantic (validación de entrada y salida)
```

## 2. Configurar el entorno de Python

Requisitos: Python 3.10 o superior y la base de datos cargada (Etapas 2 y 3).

**Linux / macOS**
```bash
cd api
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
export DATABASE_URL="postgresql://USUARIO:CONTRASENA@localhost:5432/food_inspections"
```

**Windows (PowerShell)**
```powershell
cd api
py -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
$env:DATABASE_URL = "postgresql://USUARIO:CONTRASENA@localhost:5432/food_inspections"
```

Variables de entorno:

| Variable | Valor por omisión | Descripción |
|---|---|---|
| `DATABASE_URL` | `postgresql://localhost:5432/food_inspections` | Cadena de conexión de PostgreSQL |
| `POOL_MAX` | `10` | Conexiones máximas del pool |

## 3. Ejecutar el servicio

Desde la carpeta `api/` con el entorno activado:

```bash
uvicorn app.main:app --reload
```

- Documentación interactiva (Swagger UI): <http://127.0.0.1:8000/docs>
- Documentación alternativa (ReDoc): <http://127.0.0.1:8000/redoc>
- Especificación OpenAPI: <http://127.0.0.1:8000/openapi.json>
- Comprobar la conexión a la base de datos: `GET /salud`

## 4. Recursos y operaciones

| Recurso | Tabla | Llave en la URL | ¿Quién genera la llave? |
|---|---|---|---|
| `/riesgos` | riesgo | `/{id}` | la base de datos |
| `/tipos-establecimiento` | tipo_establecimiento | `/{id}` | la base de datos |
| `/tipos-inspeccion` | tipo_inspeccion | `/{id}` | la base de datos |
| `/resultados` | resultado | `/{id}` | la base de datos |
| `/direcciones` | direccion | `/{id}` | la base de datos |
| `/establecimientos` | establecimiento | `/{id}` | la base de datos |
| `/inspecciones` | inspeccion | `/{id}` | el cliente (`inspeccion_id` de CDPH) |
| `/violaciones` | violacion | `/{id}` | la base de datos |
| `/inspecciones-violaciones` | inspeccion_violacion | `/{inspeccion_id}/{orden}` | el cliente |

Operaciones de cada recurso:

| Método | Ruta | Acción | Respuesta correcta |
|---|---|---|---|
| `GET` | `/recurso?limit=&offset=&<columna>=<valor>` | Listar con paginación (`limit` 1–1000, por omisión 100) y filtros de igualdad por cualquier columna. El total va en el encabezado `X-Total-Count`. | 200 |
| `GET` | `/recurso/{id}` | Obtener uno | 200 |
| `POST` | `/recurso` | Crear | 201 + registro creado |
| `PUT` | `/recurso/{id}` | Reemplazar todas las columnas que no son llave | 200 + registro |
| `PATCH` | `/recurso/{id}` | Cambiar solo las columnas enviadas | 200 + registro |
| `DELETE` | `/recurso/{id}` | Borrar | 204 |

La llave primaria nunca se modifica con `PUT` o `PATCH`; los modelos rechazan campos que no existen
(`extra = forbid`).

## 5. Consumir la API

**curl**

```bash
# Listar las 5 primeras inspecciones de un establecimiento (y ver el total)
curl -i "http://127.0.0.1:8000/inspecciones?establecimiento_id=10&limit=5"

# Obtener una inspección
curl http://127.0.0.1:8000/inspecciones/2609254

# Crear una dirección
curl -X POST http://127.0.0.1:8000/direcciones \
     -H "Content-Type: application/json" \
     -d '{"calle": "100 W RANDOLPH ST", "ciudad": "CHICAGO", "estado": "IL",
          "codigo_postal": "60601", "latitud": 41.8846, "longitud": -87.6324}'

# Cambiar solo el resultado de una inspección
curl -X PATCH http://127.0.0.1:8000/inspecciones/2609254 \
     -H "Content-Type: application/json" -d '{"resultado_id": 2}'

# Violaciones citadas en una inspección
curl "http://127.0.0.1:8000/inspecciones-violaciones?inspeccion_id=2609254"

# Borrar una violación citada
curl -X DELETE http://127.0.0.1:8000/inspecciones-violaciones/2609254/3
```

(Los identificadores de los ejemplos son ilustrativos; usa uno que exista en tu base.)

**Python**

```python
import requests

base = "http://127.0.0.1:8000"
r = requests.get(f"{base}/violaciones", params={"version_catalogo": "DESDE_2018_07", "limit": 10})
print(r.headers["X-Total-Count"], r.json())

nuevo = requests.post(f"{base}/tipos-inspeccion", json={"nombre": "PRUEBA"}).json()
requests.delete(f"{base}/tipos-inspeccion/{nuevo['tipo_inspeccion_id']}")
```

## 6. Errores

| Código | Cuándo | Origen |
|---|---|---|
| 400 | Filtro con un nombre de columna que no existe; `PUT`/`PATCH` sin campos | API |
| 404 | No existe un registro con esa llave | API |
| 409 | Llave o valor único repetido (SQLSTATE 23505); llave foránea inexistente o registro referenciado al borrar (23503) | PostgreSQL |
| 422 | Cuerpo o parámetro no válido (tipo, rango, patrón); restricción `CHECK` o disparador de versión de catálogo (23514); `NOT NULL` (23502); dato fuera de rango (22xxx) | Pydantic / PostgreSQL |

Ante cualquier error de la base de datos se hace `ROLLBACK`; nunca queda una operación a medias.
Los mensajes incluyen el texto de PostgreSQL, por ejemplo:

```json
{"detail": "La operación viola una llave foránea (registro referenciado o inexistente): update or delete on table \"establecimiento\" violates foreign key constraint ..."}
```

## 7. Prueba de humo

Con el servicio corriendo, en otra terminal (en Windows, usa **Git Bash**, que viene con Git e
incluye `bash` y `curl`):

```bash
cd api
bash prueba_crud.sh
```

Recorre los 9 recursos: crea registros encadenados (catálogos → dirección → establecimiento →
inspección → violación → detalle), los lee, filtra, actualiza con `PUT` y `PATCH`, comprueba los
errores esperados (409 por duplicado y por llave foránea, 422 por validación y por el disparador de
catálogo, 404 por inexistente) y al final borra todo lo que creó. Termina con
`Todas las pruebas pasaron.` o con el número de fallas.

Resultado de la ejecución: ⟨pegar la salida⟩

## 8. Diseño

- **Un generador de rutas para todas las tablas** (`rutas.py`) a partir de un registro
  (`tablas.py`): cada tabla declara su llave, si es generada por la base y sus modelos. Agregar una
  tabla es agregar una línea al registro.
- **SQL parametrizado.** Los nombres de tabla y columna salen del registro (constantes del código);
  los valores siempre van como parámetros `%s` de psycopg. Los filtros del usuario solo se aceptan si
  su nombre es una columna de la tabla y su valor se convierte al tipo de esa columna con Pydantic.
  No hay forma de inyectar SQL.
- **Validación en dos niveles.** Pydantic replica los `CHECK` del esquema (rangos de coordenadas,
  código postal, nivel de riesgo, versión del catálogo) para responder 422 con un mensaje claro; la
  base de datos sigue siendo la autoridad final (llaves, unicidad, disparadores).
- **Transacciones.** Cada petición usa una conexión del pool (`psycopg_pool`); las escrituras hacen
  `COMMIT` explícito al terminar bien y `ROLLBACK` ante cualquier error.
- **Integridad entre tablas.** La restricción "la violación debe ser del catálogo vigente en la
  fecha de la inspección" (Etapa 3, sección 7) se aplica también a la API porque la implementan
  disparadores en la base.
- **Vistas de análisis.** Después de modificar datos con la API, refrescar
  `analisis.mv_inspeccion_enriquecida` antes de volver a correr la Etapa 4.
