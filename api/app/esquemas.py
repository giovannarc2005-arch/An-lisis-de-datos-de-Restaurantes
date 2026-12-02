"""
Modelos Pydantic de cada tabla del esquema "normalizado".

Por cada tabla hay tres modelos:
  * <Tabla>Base    : columnas que no son llave primaria (cuerpo de PUT).
  * <Tabla>Crear   : cuerpo de POST. Incluye la llave primaria solo cuando es
                     natural (inspeccion_id, o (inspeccion_id, orden)); las llaves
                     sustitutas (IDENTITY) las genera la base de datos.
  * <Tabla>Leer    : respuesta; todas las columnas.
El modelo de PATCH (<Tabla>Parcial) se deriva de Base con todos los campos
opcionales y las mismas restricciones (ver `parcial`).

Las restricciones replican los CHECK del esquema (etapa3/02_esquema_normalizado.sql)
para devolver 422 con un mensaje claro antes de llegar a la base de datos.
"""
from datetime import date
from typing import Annotated, Literal, Optional

from pydantic import BaseModel, ConfigDict, Field, create_model

# ---------------------------------------------------------------- tipos comunes
Texto = Annotated[str, Field(min_length=1, max_length=500)]
TextoLargo = Annotated[str, Field(min_length=1, max_length=100000)]
IdEntero = Annotated[int, Field(gt=0)]
NivelRiesgo = Annotated[int, Field(ge=1, le=3)]
CodigoPostal = Annotated[str, Field(pattern=r"^[0-9]{5}$")]
Latitud = Annotated[float, Field(ge=41.6, le=42.1)]
Longitud = Annotated[float, Field(ge=-88.0, le=-87.5)]
VersionCatalogo = Literal["ANTES_2018_07", "DESDE_2018_07"]


class Modelo(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


def parcial(modelo: type[BaseModel], nombre: str) -> type[BaseModel]:
    """Copia de `modelo` con todos los campos opcionales (para PATCH)."""
    campos = {}
    for n, f in modelo.model_fields.items():
        t = Optional[f.annotation]
        if f.metadata:
            t = Annotated[(t, *f.metadata)]
        campos[n] = (t, None)
    return create_model(nombre, __base__=Modelo, **campos)


# ---------------------------------------------------------------- riesgo
class RiesgoBase(Modelo):
    descripcion: Texto
    nivel: Optional[NivelRiesgo] = None


class RiesgoCrear(RiesgoBase):
    pass


class RiesgoLeer(RiesgoBase):
    riesgo_id: int


# ---------------------------------------------------------------- tipo_establecimiento
class TipoEstablecimientoBase(Modelo):
    nombre: Texto
    categoria: Texto


class TipoEstablecimientoCrear(TipoEstablecimientoBase):
    pass


class TipoEstablecimientoLeer(TipoEstablecimientoBase):
    tipo_establecimiento_id: int


# ---------------------------------------------------------------- tipo_inspeccion
class TipoInspeccionBase(Modelo):
    nombre: Texto


class TipoInspeccionCrear(TipoInspeccionBase):
    pass


class TipoInspeccionLeer(TipoInspeccionBase):
    tipo_inspeccion_id: int


# ---------------------------------------------------------------- resultado
class ResultadoBase(Modelo):
    nombre: Texto


class ResultadoCrear(ResultadoBase):
    pass


class ResultadoLeer(ResultadoBase):
    resultado_id: int


# ---------------------------------------------------------------- direccion
class DireccionBase(Modelo):
    calle: Texto
    ciudad: Optional[Texto] = None
    estado: Optional[Texto] = None
    codigo_postal: Optional[CodigoPostal] = None
    latitud: Optional[Latitud] = None
    longitud: Optional[Longitud] = None


class DireccionCrear(DireccionBase):
    pass


class DireccionLeer(DireccionBase):
    direccion_id: int


# ---------------------------------------------------------------- establecimiento
class EstablecimientoBase(Modelo):
    numero_licencia: Optional[IdEntero] = None
    nombre_dba: Optional[Texto] = None
    nombre_aka: Optional[Texto] = None
    direccion_id: Optional[IdEntero] = None


class EstablecimientoCrear(EstablecimientoBase):
    pass


class EstablecimientoLeer(EstablecimientoBase):
    establecimiento_id: int


# ---------------------------------------------------------------- inspeccion
class InspeccionBase(Modelo):
    establecimiento_id: IdEntero
    fecha: Optional[date] = None
    tipo_inspeccion_id: Optional[IdEntero] = None
    resultado_id: Optional[IdEntero] = None
    tipo_establecimiento_id: Optional[IdEntero] = None
    riesgo_id: Optional[IdEntero] = None


class InspeccionCrear(InspeccionBase):
    inspeccion_id: IdEntero  # llave natural asignada por CDPH


class InspeccionLeer(InspeccionBase):
    inspeccion_id: int


# ---------------------------------------------------------------- violacion
class ViolacionBase(Modelo):
    version_catalogo: VersionCatalogo
    codigo: IdEntero
    descripcion: Texto


class ViolacionCrear(ViolacionBase):
    pass


class ViolacionLeer(ViolacionBase):
    violacion_id: int


# ---------------------------------------------------------------- inspeccion_violacion
class InspeccionViolacionBase(Modelo):
    violacion_id: IdEntero
    comentario: Optional[TextoLargo] = None


class InspeccionViolacionCrear(InspeccionViolacionBase):
    inspeccion_id: IdEntero
    orden: Annotated[int, Field(gt=0, le=32767)]


class InspeccionViolacionLeer(InspeccionViolacionBase):
    inspeccion_id: int
    orden: int
