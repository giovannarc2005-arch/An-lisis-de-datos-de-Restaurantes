"""
Generador de rutas CRUD para cada tabla del registro (app/tablas.py).

Para una tabla con ruta /recurso y llave simple se generan:
    GET    /recurso              listar (paginado y con filtros por columna)
    GET    /recurso/{id}         obtener uno
    POST   /recurso              crear              -> 201
    PUT    /recurso/{id}         reemplazar (todas las columnas no llave)
    PATCH  /recurso/{id}         actualizar parcialmente
    DELETE /recurso/{id}         borrar             -> 204
Para inspecciones-violaciones la llave es compuesta: /{inspeccion_id}/{orden}.
"""
import psycopg
from fastapi import APIRouter, Depends, HTTPException, Path, Query, Request, Response, status
from pydantic import BaseModel, TypeAdapter, ValidationError

from .db import ejecutar, obtener_conexion
from .tablas import Tabla

PARAMS_PAGINACION = {"limit", "offset"}


def crear_router(t: Tabla) -> APIRouter:
    router = APIRouter(prefix=f"/{t.ruta}", tags=[t.etiqueta])
    adaptadores = {c: TypeAdapter(t.leer.model_fields[c].annotation) for c in t.columnas}
    Leer, Crear, Base, Parcial = t.leer, t.crear, t.base, t.parcial

    # ---------------------------------------------------------------- operaciones
    def _listar(request: Request, response: Response, limit: int, offset: int,
                conn: psycopg.Connection):
        filtros, valores = [], []
        for nombre, valor in request.query_params.items():
            if nombre in PARAMS_PAGINACION:
                continue
            if nombre not in adaptadores:
                raise HTTPException(400, f"Filtro '{nombre}' no válido. Columnas: {', '.join(t.columnas)}")
            try:
                valores.append(adaptadores[nombre].validate_python(valor))
            except ValidationError as ex:
                raise HTTPException(422, f"Valor no válido para '{nombre}': {ex.errors()[0]['msg']}")
            filtros.append(nombre)
        total = ejecutar(conn, t.sql_contar(filtros), valores)["total"]
        response.headers["X-Total-Count"] = str(total)
        return ejecutar(conn, t.sql_listar(filtros), valores + [limit, offset], muchos=True)

    def _obtener(llave: list, conn: psycopg.Connection):
        fila = ejecutar(conn, t.sql_obtener(), llave)
        if fila is None:
            raise HTTPException(404, f"No existe {t.nombre} con llave {tuple(llave)}")
        return fila

    def _crear(datos: BaseModel, conn: psycopg.Connection):
        valores = datos.model_dump()
        cols = [c for c in t.columnas if c in valores]
        fila = ejecutar(conn, t.sql_insertar(cols), [valores[c] for c in cols])
        conn.commit()
        return fila

    def _actualizar(llave: list, datos: BaseModel, conn: psycopg.Connection, parcial: bool):
        valores = datos.model_dump(exclude_unset=parcial)
        if not valores:
            raise HTTPException(400, "El cuerpo no contiene campos para actualizar")
        cols = [c for c in t.columnas if c in valores]
        fila = ejecutar(conn, t.sql_actualizar(cols), [valores[c] for c in cols] + llave)
        if fila is None:
            conn.rollback()
            raise HTTPException(404, f"No existe {t.nombre} con llave {tuple(llave)}")
        conn.commit()
        return fila

    def _borrar(llave: list, conn: psycopg.Connection):
        fila = ejecutar(conn, t.sql_borrar(), llave)
        if fila is None:
            conn.rollback()
            raise HTTPException(404, f"No existe {t.nombre} con llave {tuple(llave)}")
        conn.commit()
        return Response(status_code=status.HTTP_204_NO_CONTENT)

    # ---------------------------------------------------------------- listar y crear
    @router.get("", response_model=list[Leer], summary=f"Listar {t.etiqueta.lower()}",
                description="Paginado con limit/offset. Cualquier columna sirve como filtro de igualdad "
                            "(p. ej. ?establecimiento_id=10). El total va en el encabezado X-Total-Count.")
    def listar(request: Request, response: Response,
               limit: int = Query(100, ge=1, le=1000), offset: int = Query(0, ge=0),
               conn: psycopg.Connection = Depends(obtener_conexion)):
        return _listar(request, response, limit, offset, conn)

    @router.post("", response_model=Leer, status_code=status.HTTP_201_CREATED,
                 summary=f"Crear en {t.etiqueta.lower()}")
    def crear(datos: Crear, conn: psycopg.Connection = Depends(obtener_conexion)):
        return _crear(datos, conn)

    # ---------------------------------------------------------------- por llave
    if len(t.llave) == 1:
        ruta = "/{id}"

        @router.get(ruta, response_model=Leer, summary="Obtener por llave")
        def obtener(id: int = Path(gt=0), conn: psycopg.Connection = Depends(obtener_conexion)):
            return _obtener([id], conn)

        @router.put(ruta, response_model=Leer, summary="Reemplazar (todas las columnas)")
        def reemplazar(datos: Base, id: int = Path(gt=0),
                       conn: psycopg.Connection = Depends(obtener_conexion)):
            return _actualizar([id], datos, conn, parcial=False)

        @router.patch(ruta, response_model=Leer, summary="Actualizar algunas columnas")
        def actualizar(datos: Parcial, id: int = Path(gt=0),
                       conn: psycopg.Connection = Depends(obtener_conexion)):
            return _actualizar([id], datos, conn, parcial=True)

        @router.delete(ruta, status_code=status.HTTP_204_NO_CONTENT, response_class=Response,
                       summary="Borrar")
        def borrar(id: int = Path(gt=0), conn: psycopg.Connection = Depends(obtener_conexion)):
            return _borrar([id], conn)

    elif t.llave == ("inspeccion_id", "orden"):
        ruta = "/{inspeccion_id}/{orden}"

        @router.get(ruta, response_model=Leer, summary="Obtener por llave")
        def obtener2(inspeccion_id: int = Path(gt=0), orden: int = Path(gt=0),
                     conn: psycopg.Connection = Depends(obtener_conexion)):
            return _obtener([inspeccion_id, orden], conn)

        @router.put(ruta, response_model=Leer, summary="Reemplazar (todas las columnas)")
        def reemplazar2(datos: Base, inspeccion_id: int = Path(gt=0), orden: int = Path(gt=0),
                        conn: psycopg.Connection = Depends(obtener_conexion)):
            return _actualizar([inspeccion_id, orden], datos, conn, parcial=False)

        @router.patch(ruta, response_model=Leer, summary="Actualizar algunas columnas")
        def actualizar2(datos: Parcial, inspeccion_id: int = Path(gt=0), orden: int = Path(gt=0),
                        conn: psycopg.Connection = Depends(obtener_conexion)):
            return _actualizar([inspeccion_id, orden], datos, conn, parcial=True)

        @router.delete(ruta, status_code=status.HTTP_204_NO_CONTENT, response_class=Response,
                       summary="Borrar")
        def borrar2(inspeccion_id: int = Path(gt=0), orden: int = Path(gt=0),
                    conn: psycopg.Connection = Depends(obtener_conexion)):
            return _borrar([inspeccion_id, orden], conn)
    else:
        raise ValueError(f"Llave no soportada para {t.nombre}: {t.llave}")

    return router
