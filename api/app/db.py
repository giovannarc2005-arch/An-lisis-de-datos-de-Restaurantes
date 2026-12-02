"""
Conexion a PostgreSQL mediante un pool de conexiones (psycopg 3).

La cadena de conexion se toma de la variable de entorno DATABASE_URL, p. ej.
    postgresql://usuario:contrasena@localhost:5432/food_inspections
"""
import os
from collections.abc import Iterator

import psycopg
from fastapi import HTTPException
from psycopg.rows import dict_row
from psycopg_pool import ConnectionPool

DATABASE_URL = os.environ.get("DATABASE_URL", "postgresql://localhost:5432/food_inspections")

pool = ConnectionPool(
    DATABASE_URL,
    min_size=1,
    max_size=int(os.environ.get("POOL_MAX", "10")),
    kwargs={"row_factory": dict_row},
    open=False,
)


def obtener_conexion() -> Iterator[psycopg.Connection]:
    """Dependencia de FastAPI: presta una conexion del pool por peticion."""
    with pool.connection() as conn:
        yield conn


# Codigos SQLSTATE de PostgreSQL -> codigo HTTP
_ERRORES = {
    "23505": (409, "Ya existe un registro con esa llave o con esos valores únicos"),
    "23503": (409, "La operación viola una llave foránea (registro referenciado o inexistente)"),
    "23514": (422, "La operación viola una restricción CHECK"),
    "23502": (422, "Falta un valor obligatorio (NOT NULL)"),
}


def traducir_error(ex: psycopg.Error) -> HTTPException:
    codigo, mensaje = _ERRORES.get(ex.sqlstate or "", (None, None))
    detalle = (ex.diag.message_primary if ex.diag else None) or str(ex)
    if ex.diag and ex.diag.message_detail:
        detalle += f" ({ex.diag.message_detail})"
    if codigo is None:
        if (ex.sqlstate or "").startswith("22"):  # errores de datos
            return HTTPException(422, f"Dato no válido: {detalle}")
        return HTTPException(500, f"Error de base de datos [{ex.sqlstate}]: {detalle}")
    return HTTPException(codigo, f"{mensaje}: {detalle}")


def ejecutar(conn: psycopg.Connection, sql: str, params: list, muchos: bool = False):
    """Ejecuta una sentencia; ante error de PostgreSQL hace ROLLBACK y lanza HTTPException."""
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchall() if muchos else cur.fetchone()
    except psycopg.Error as ex:
        conn.rollback()
        raise traducir_error(ex) from ex
