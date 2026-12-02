"""
API REST (FastAPI) con operaciones CRUD sobre las tablas del esquema normalizado
de Food Inspections (Chicago).

Ejecutar (desde la carpeta api/):
    uvicorn app.main:app --reload
Documentacion interactiva: http://127.0.0.1:8000/docs
"""
from contextlib import asynccontextmanager

import psycopg
from fastapi import Depends, FastAPI

from .db import ejecutar, obtener_conexion, pool
from .rutas import crear_router
from .tablas import TABLAS


@asynccontextmanager
async def ciclo_de_vida(app: FastAPI):
    pool.open(wait=True, timeout=10)
    yield
    pool.close()


app = FastAPI(
    title="Food Inspections Chicago — API",
    description="CRUD sobre el esquema normalizado (4FN) del proyecto final de Bases de Datos.",
    version="1.0.0",
    lifespan=ciclo_de_vida,
)

for tabla in TABLAS:
    app.include_router(crear_router(tabla))


@app.get("/", tags=["General"], summary="Recursos disponibles")
def raiz():
    return {"recursos": [f"/{t.ruta}" for t in TABLAS], "documentacion": "/docs"}


@app.get("/salud", tags=["General"], summary="Verifica la conexión a la base de datos")
def salud(conn: psycopg.Connection = Depends(obtener_conexion)):
    fila = ejecutar(conn, "SELECT current_database() AS base_de_datos, version() AS version", [])
    return {"estado": "ok", **fila}
