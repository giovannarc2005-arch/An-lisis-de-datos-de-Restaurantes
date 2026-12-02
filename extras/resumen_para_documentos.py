"""
resumen_para_documentos.py

Lee las vistas de los esquemas eda y etapa3 (resultados de las etapas 2 y 3) y
escribe todas sus tablas en formato Markdown en:
    resultados/resumen_documentos.md

Solo lee: no crea ni modifica nada en la base de datos.

Uso (PowerShell, desde la raiz del repositorio):
    $env:DATABASE_URL = "postgresql://USUARIO:CONTRASENA@localhost:5435/comida_chicago"
    py extras/resumen_para_documentos.py
Requiere: pip install "psycopg[binary]"
"""
import os
import sys
import time
from pathlib import Path

# (vista, limite de filas o None para todas)
VISTAS = [
    ("eda.s0_dimensiones", None),
    ("eda.s1a_valores_unicos", None),
    ("eda.s1b_ids_repetidos", None),
    ("eda.s2a_rango_fechas", None),
    ("eda.s2b_inspecciones_por_anio", None),
    ("eda.s3_estadisticas_numericas", None),
    ("eda.s4a_filas_identicas", None),
    ("eda.s4b_posibles_reportes_duplicados", None),
    ("eda.s4d_resumen_variantes", None),
    ("eda.s5a_location_vs_coordenadas", None),
    ("eda.s5b_columnas_casi_constantes", None),
    ("eda.s5c_aka_vs_dba", None),
    ("eda.s6a_dist_risk", None),
    ("eda.s6b_dist_results", None),
    ("eda.s6c_dist_inspection_type", 15),
    ("eda.s6d_dist_facility_type", 15),
    ("eda.s6e_dist_city", 15),
    ("eda.s6f_dist_state", 15),
    ("eda.s6g_dist_zip", 10),
    ("eda.s6h_dist_codigo_violacion", 10),
    ("eda.s7_nulos", None),
    ("eda.s8a_conversion_de_tipos", None),
    ("eda.s8b_coordenadas_fuera_de_rango", None),
    ("eda.s8c_chicago_fuera_de_il", 15),
    ("eda.s8d_resultado_vs_violaciones", None),
    ("eda.s8e_licencia_con_varios_valores", None),
    ("eda.s8f_direccion_con_varias_coordenadas", None),
    ("eda.s8g_codigos_por_periodo", None),
    ("eda.s8h_codigo_con_varias_descripciones", None),
    ("eda.s8i_risk_fuera_de_niveles", None),
    ("eda.s8j_registros_incompletos", None),
    ("eda.v1_conteo_filas", None),
    ("eda.v2_nulos_limpia", None),
    ("eda.v3_categorias_limpia", None),
    ("eda.v4_rangos_limpia", None),
    ("eda.v5_city_limpia", 15),
    ("eda.v6_risk_limpia", None),
    ("eda.v7_results_limpia", None),
    ("etapa3.d1_df_relacion_universal", None),
    ("etapa3.d2_fragmentos_sin_codigo", None),
    ("etapa3.d3_df_detalle_violaciones", None),
    ("etapa3.d4_codigos_varias_descripciones", 30),
    ("etapa3.d5_codigo_repetido_en_inspeccion", None),
    ("etapa3.d6_redundancia_1fn", None),
    ("etapa3.d7_dmv_sin_perdida", None),
    ("FILAS_NORMALIZADO", None),
    ("etapa3.v1_filas", None),
    ("etapa3.v2_reconstruccion", None),
    ("etapa3.v2b_inspecciones_sin_calle", None),
    ("etapa3.v3_coordenadas", None),
    ("etapa3.v4_violaciones", None),
    ("etapa3.v5_descripciones", None),
    ("etapa3.v6_comentarios", None),
    ("etapa3.v7_categorias_establecimiento", None),
    ("etapa3.v8_fnbc", None),
]

FILAS_NORMALIZADO = """
SELECT 'riesgo' AS tabla, COUNT(*) AS filas FROM normalizado.riesgo
UNION ALL SELECT 'tipo_establecimiento', COUNT(*) FROM normalizado.tipo_establecimiento
UNION ALL SELECT 'tipo_inspeccion', COUNT(*) FROM normalizado.tipo_inspeccion
UNION ALL SELECT 'resultado', COUNT(*) FROM normalizado.resultado
UNION ALL SELECT 'direccion', COUNT(*) FROM normalizado.direccion
UNION ALL SELECT 'establecimiento', COUNT(*) FROM normalizado.establecimiento
UNION ALL SELECT 'inspeccion', COUNT(*) FROM normalizado.inspeccion
UNION ALL SELECT 'violacion', COUNT(*) FROM normalizado.violacion
UNION ALL SELECT 'inspeccion_violacion', COUNT(*) FROM normalizado.inspeccion_violacion
UNION ALL SELECT 'staging.violaciones_no_cargadas', COUNT(*) FROM staging.violaciones_no_cargadas
"""


def celda(x) -> str:
    if x is None:
        return ""
    if isinstance(x, bool):
        return "true" if x else "false"
    return str(x).replace("|", "/").replace("\n", " ")


def main():
    dsn = os.environ.get("DATABASE_URL")
    if not dsn:
        sys.exit("Falta DATABASE_URL. Ejemplo (PowerShell):\n"
                 '  $env:DATABASE_URL = "postgresql://USUARIO:CONTRASENA@localhost:5435/comida_chicago"')
    import psycopg

    salida = Path("resultados") / "resumen_documentos.md"
    salida.parent.mkdir(parents=True, exist_ok=True)
    lineas = ["# Resumen de resultados para los documentos (etapas 2 y 3)", ""]

    with psycopg.connect(dsn, autocommit=True) as conn, conn.cursor() as cur:
        for i, (vista, limite) in enumerate(VISTAS, start=1):
            inicio = time.time()
            print(f"[{i:2}/{len(VISTAS)}] {vista} ...", end=" ", flush=True)
            if vista == "FILAS_NORMALIZADO":
                titulo, sql = "filas por tabla del esquema normalizado", FILAS_NORMALIZADO
            else:
                esquema, nombre = vista.split(".")
                titulo, sql = vista, f'SELECT * FROM "{esquema}"."{nombre}"'
            try:
                cur.execute(sql)
                columnas = [d.name for d in cur.description]
                filas = cur.fetchall()
            except psycopg.Error as ex:
                print("ERROR")
                lineas += [f"### {titulo}", f"ERROR: {str(ex).strip()}", ""]
                continue
            lineas.append(f"### {titulo}")
            lineas.append("| " + " | ".join(columnas) + " |")
            lineas.append("|" + "---|" * len(columnas))
            for fila in (filas if limite is None else filas[:limite]):
                lineas.append("| " + " | ".join(celda(x) for x in fila) + " |")
            if limite is not None and len(filas) > limite:
                lineas.append(f"(se muestran {limite} de {len(filas)} filas)")
            lineas.append("")
            print(f"ok ({time.time() - inicio:.1f} s)")

    salida.write_text("\n".join(lineas), encoding="utf-8")
    print(f"\nListo: {salida.resolve()}")


if __name__ == "__main__":
    main()
