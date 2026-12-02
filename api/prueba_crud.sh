#!/usr/bin/env bash
# =============================================================================
# prueba_crud.sh  (Etapa 5)
# Prueba de humo de la API: ejecuta CREATE, READ, UPDATE (PUT y PATCH) y
# DELETE sobre todas las tablas y comprueba los codigos HTTP. Al final borra
# todo lo que creo.
#
# Requisitos: la API corriendo (uvicorn app.main:app) y curl + python3.
# Uso:  bash prueba_crud.sh            (API en http://127.0.0.1:8000)
#       API=http://host:puerto bash prueba_crud.sh
# =============================================================================
set -euo pipefail
API="${API:-http://127.0.0.1:8000}"
FALLAS=0

# llamar METODO RUTA [JSON] -> deja el cuerpo en $CUERPO y el codigo en $CODIGO
llamar() {
    local metodo=$1 ruta=$2 datos=${3:-}
    local salida
    if [[ -n "${datos}" ]]; then
        salida=$(curl -s -w $'\n%{http_code}' -X "${metodo}" "${API}${ruta}" \
                 -H 'Content-Type: application/json' -d "${datos}")
    else
        salida=$(curl -s -w $'\n%{http_code}' -X "${metodo}" "${API}${ruta}")
    fi
    CODIGO=$(tail -n1 <<< "${salida}")
    CUERPO=$(sed '$d' <<< "${salida}")
}

esperar() {  # esperar CODIGO_ESPERADO "descripcion"
    if [[ "${CODIGO}" == "$1" ]]; then
        echo "  OK   ${CODIGO}  $2"
    else
        echo "  FALLA ${CODIGO} (esperado $1)  $2"
        echo "        ${CUERPO}"
        FALLAS=$((FALLAS + 1))
    fi
}

campo() {  # campo NOMBRE -> valor del campo en $CUERPO
    python3 -c "import json,sys; print(json.loads(sys.argv[1])['$1'])" "${CUERPO}"
}

echo "Salud";               llamar GET /salud;   esperar 200 "GET /salud"

echo "Catalogos (riesgo, tipo de establecimiento, tipo de inspeccion, resultado)"
llamar POST /riesgos '{"descripcion": "PRUEBA API RIESGO"}';               esperar 201 "POST /riesgos"
RIESGO=$(campo riesgo_id)
llamar GET "/riesgos/${RIESGO}";                                          esperar 200 "GET /riesgos/{id}"
llamar PATCH "/riesgos/${RIESGO}" '{"descripcion": "PRUEBA API RIESGO 2"}'; esperar 200 "PATCH /riesgos/{id}"
llamar POST /riesgos '{"descripcion": "PRUEBA API RIESGO 2"}';             esperar 409 "POST duplicado -> 409"
llamar POST /riesgos '{"descripcion": "X", "nivel": 7}';                   esperar 422 "nivel fuera de rango -> 422"
llamar POST /tipos-establecimiento '{"nombre": "PRUEBA API TIPO", "categoria": "OTRO"}'; esperar 201 "POST /tipos-establecimiento"
TIPO_EST=$(campo tipo_establecimiento_id)
llamar POST /tipos-inspeccion '{"nombre": "PRUEBA API INSPECCION"}';       esperar 201 "POST /tipos-inspeccion"
TIPO_INS=$(campo tipo_inspeccion_id)
llamar POST /resultados '{"nombre": "PRUEBA API RESULTADO"}';              esperar 201 "POST /resultados"
RESULTADO=$(campo resultado_id)

echo "Direccion y establecimiento"
llamar POST /direcciones '{"calle": "1 PRUEBA API ST", "ciudad": "CHICAGO", "estado": "IL", "codigo_postal": "60601", "latitud": 41.88, "longitud": -87.63}'
esperar 201 "POST /direcciones"
DIR=$(campo direccion_id)
llamar POST /direcciones '{"calle": "2 PRUEBA API ST", "codigo_postal": "ABC"}'; esperar 422 "codigo postal invalido -> 422"
llamar PUT "/direcciones/${DIR}" '{"calle": "1 PRUEBA API ST", "ciudad": "CHICAGO", "estado": "IL", "codigo_postal": "60602", "latitud": 41.89, "longitud": -87.62}'
esperar 200 "PUT /direcciones/{id}"
llamar POST /establecimientos "{\"numero_licencia\": 999999999, \"nombre_dba\": \"PRUEBA API\", \"direccion_id\": ${DIR}}"
esperar 201 "POST /establecimientos"
EST=$(campo establecimiento_id)
llamar POST /establecimientos '{"nombre_dba": "PRUEBA", "direccion_id": 2147483000}'; esperar 409 "llave foranea inexistente -> 409"

echo "Inspeccion, violacion e inspeccion-violacion"
llamar POST /inspecciones "{\"inspeccion_id\": 999999999, \"establecimiento_id\": ${EST}, \"fecha\": \"2024-05-01\", \"tipo_inspeccion_id\": ${TIPO_INS}, \"resultado_id\": ${RESULTADO}, \"tipo_establecimiento_id\": ${TIPO_EST}, \"riesgo_id\": ${RIESGO}}"
esperar 201 "POST /inspecciones"
llamar GET "/inspecciones?establecimiento_id=${EST}";                     esperar 200 "GET /inspecciones?establecimiento_id=..."
llamar POST /violaciones '{"version_catalogo": "DESDE_2018_07", "codigo": 999, "descripcion": "PRUEBA API"}'; esperar 201 "POST /violaciones"
VIOL=$(campo violacion_id)
llamar POST /violaciones '{"version_catalogo": "DESDE_2018_07", "codigo": 1000, "descripcion": "PRUEBA API 2"}'; esperar 201 "POST /violaciones (catalogo nuevo)"
VIOL2=$(campo violacion_id)
llamar POST /violaciones '{"version_catalogo": "ANTES_2018_07", "codigo": 999, "descripcion": "PRUEBA API VIEJA"}'; esperar 201 "POST /violaciones (catalogo anterior)"
VIOL_VIEJA=$(campo violacion_id)
llamar POST /inspecciones-violaciones "{\"inspeccion_id\": 999999999, \"orden\": 1, \"violacion_id\": ${VIOL}, \"comentario\": \"prueba\"}"
esperar 201 "POST /inspecciones-violaciones"
llamar POST /inspecciones-violaciones "{\"inspeccion_id\": 999999999, \"orden\": 2, \"violacion_id\": ${VIOL_VIEJA}}"
esperar 422 "violacion de otro catalogo -> 422 (disparador)"
llamar GET /inspecciones-violaciones/999999999/1;                          esperar 200 "GET /inspecciones-violaciones/{id}/{orden}"
llamar PATCH /inspecciones-violaciones/999999999/1 '{"comentario": "editado"}'; esperar 200 "PATCH /inspecciones-violaciones/{id}/{orden}"
llamar PUT /inspecciones-violaciones/999999999/1 "{\"violacion_id\": ${VIOL2}, \"comentario\": null}"; esperar 200 "PUT /inspecciones-violaciones/{id}/{orden}"
llamar DELETE "/establecimientos/${EST}";                                  esperar 409 "borrar establecimiento con inspecciones -> 409"
llamar GET /inspecciones/1;                                                esperar 404 "inspeccion inexistente -> 404"

echo "Limpieza (DELETE)"
llamar DELETE /inspecciones-violaciones/999999999/1;  esperar 204 "DELETE /inspecciones-violaciones/{id}/{orden}"
llamar DELETE /inspecciones/999999999;                esperar 204 "DELETE /inspecciones/{id}"
llamar DELETE "/violaciones/${VIOL}";                 esperar 204 "DELETE /violaciones/{id}"
llamar DELETE "/violaciones/${VIOL2}";                esperar 204 "DELETE /violaciones/{id}"
llamar DELETE "/violaciones/${VIOL_VIEJA}";           esperar 204 "DELETE /violaciones/{id}"
llamar DELETE "/establecimientos/${EST}";             esperar 204 "DELETE /establecimientos/{id}"
llamar DELETE "/direcciones/${DIR}";                  esperar 204 "DELETE /direcciones/{id}"
llamar DELETE "/resultados/${RESULTADO}";             esperar 204 "DELETE /resultados/{id}"
llamar DELETE "/tipos-inspeccion/${TIPO_INS}";        esperar 204 "DELETE /tipos-inspeccion/{id}"
llamar DELETE "/tipos-establecimiento/${TIPO_EST}";   esperar 204 "DELETE /tipos-establecimiento/{id}"
llamar DELETE "/riesgos/${RIESGO}";                   esperar 204 "DELETE /riesgos/{id}"
llamar GET "/riesgos/${RIESGO}";                      esperar 404 "GET despues de borrar -> 404"

echo
if [[ ${FALLAS} -eq 0 ]]; then echo "Todas las pruebas pasaron."; else echo "${FALLAS} prueba(s) fallaron."; exit 1; fi
