"""
Registro de las tablas expuestas por la API y generador de SQL.

El SQL se arma solo con nombres de tabla y columna de este registro (constantes
del codigo, nunca texto del usuario) y siempre con parametros (%s) para los
valores, por lo que no hay riesgo de inyeccion SQL.
"""
from dataclasses import dataclass, field

from pydantic import BaseModel

from . import esquemas as e

ESQUEMA = "normalizado"


@dataclass(frozen=True)
class Tabla:
    nombre: str                    # tabla en PostgreSQL
    ruta: str                      # prefijo de la URL
    etiqueta: str                  # nombre en la documentacion (Swagger)
    llave: tuple[str, ...]         # columnas de la llave primaria
    llave_generada: bool           # True si la llave es IDENTITY
    crear: type[BaseModel]
    base: type[BaseModel]
    leer: type[BaseModel]
    parcial: type[BaseModel] = field(init=False)

    def __post_init__(self):
        object.__setattr__(self, "parcial",
                           e.parcial(self.base, self.base.__name__.replace("Base", "Parcial")))

    # ------------------------------------------------------------------ columnas
    @property
    def columnas(self) -> list[str]:
        """Columnas de la tabla: llave primero, despues las del modelo Base."""
        return list(self.llave) + [c for c in self.base.model_fields if c not in self.llave]

    @property
    def tabla_sql(self) -> str:
        return f'"{ESQUEMA}"."{self.nombre}"'

    def _lista(self, cols) -> str:
        return ", ".join(f'"{c}"' for c in cols)

    def _where_llave(self) -> str:
        return " AND ".join(f'"{c}" = %s' for c in self.llave)

    # ------------------------------------------------------------------ SQL
    def sql_listar(self, filtros: list[str]) -> str:
        where = ""
        if filtros:
            where = " WHERE " + " AND ".join(f'"{c}" = %s' for c in filtros)
        return (f"SELECT {self._lista(self.columnas)} FROM {self.tabla_sql}{where} "
                f"ORDER BY {self._lista(self.llave)} LIMIT %s OFFSET %s")

    def sql_contar(self, filtros: list[str]) -> str:
        where = ""
        if filtros:
            where = " WHERE " + " AND ".join(f'"{c}" = %s' for c in filtros)
        return f"SELECT COUNT(*) AS total FROM {self.tabla_sql}{where}"

    def sql_obtener(self) -> str:
        return (f"SELECT {self._lista(self.columnas)} FROM {self.tabla_sql} "
                f"WHERE {self._where_llave()}")

    def sql_insertar(self, cols: list[str]) -> str:
        marcas = ", ".join(["%s"] * len(cols))
        return (f"INSERT INTO {self.tabla_sql} ({self._lista(cols)}) VALUES ({marcas}) "
                f"RETURNING {self._lista(self.columnas)}")

    def sql_actualizar(self, cols: list[str]) -> str:
        asignaciones = ", ".join(f'"{c}" = %s' for c in cols)
        return (f"UPDATE {self.tabla_sql} SET {asignaciones} WHERE {self._where_llave()} "
                f"RETURNING {self._lista(self.columnas)}")

    def sql_borrar(self) -> str:
        return (f"DELETE FROM {self.tabla_sql} WHERE {self._where_llave()} "
                f"RETURNING {self._lista(self.llave)}")


TABLAS: list[Tabla] = [
    Tabla("riesgo", "riesgos", "Riesgos", ("riesgo_id",), True,
          e.RiesgoCrear, e.RiesgoBase, e.RiesgoLeer),
    Tabla("tipo_establecimiento", "tipos-establecimiento", "Tipos de establecimiento",
          ("tipo_establecimiento_id",), True,
          e.TipoEstablecimientoCrear, e.TipoEstablecimientoBase, e.TipoEstablecimientoLeer),
    Tabla("tipo_inspeccion", "tipos-inspeccion", "Tipos de inspección", ("tipo_inspeccion_id",), True,
          e.TipoInspeccionCrear, e.TipoInspeccionBase, e.TipoInspeccionLeer),
    Tabla("resultado", "resultados", "Resultados", ("resultado_id",), True,
          e.ResultadoCrear, e.ResultadoBase, e.ResultadoLeer),
    Tabla("direccion", "direcciones", "Direcciones", ("direccion_id",), True,
          e.DireccionCrear, e.DireccionBase, e.DireccionLeer),
    Tabla("establecimiento", "establecimientos", "Establecimientos", ("establecimiento_id",), True,
          e.EstablecimientoCrear, e.EstablecimientoBase, e.EstablecimientoLeer),
    Tabla("inspeccion", "inspecciones", "Inspecciones", ("inspeccion_id",), False,
          e.InspeccionCrear, e.InspeccionBase, e.InspeccionLeer),
    Tabla("violacion", "violaciones", "Catálogo de violaciones", ("violacion_id",), True,
          e.ViolacionCrear, e.ViolacionBase, e.ViolacionLeer),
    Tabla("inspeccion_violacion", "inspecciones-violaciones", "Violaciones por inspección",
          ("inspeccion_id", "orden"), False,
          e.InspeccionViolacionCrear, e.InspeccionViolacionBase, e.InspeccionViolacionLeer),
]
