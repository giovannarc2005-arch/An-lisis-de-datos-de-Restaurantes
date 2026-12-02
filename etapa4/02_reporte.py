"""
02_reporte.py  (Etapa 4)

Genera las graficas y un reporte en Markdown con los resultados de las vistas
analisis.q01 ... analisis.q11:
  * resultados/etapa4/csv/<vista>.csv
  * resultados/etapa4/graficas/<vista>.png
  * resultados/etapa4/reporte.md

Dos formas de obtener los datos:
  A) Directo de la base (recomendado): definir DATABASE_URL, p. ej.
       postgresql://postgres:contrasena@localhost:5432/food_inspections
     y ejecutar desde la raiz del repositorio:
       python etapa4/02_reporte.py
     Requiere: pip install matplotlib "psycopg[binary]"
  B) Desde CSV exportados con DBeaver a resultados/etapa4/csv/ con el nombre
     de la vista (q01_tendencia_anual.csv, ...). Sin DATABASE_URL el script
     usa esos archivos. Requiere: pip install matplotlib

Opcional: un primer argumento cambia la carpeta de salida (por omision
resultados/etapa4).
"""
import csv
import datetime
import decimal
import os
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

# Paleta (orden fijo de series) y tintas de texto/ejes
AZUL, NARANJA, AQUA = "#257de0", "#f47230", "#00b894"
TEXTO, TEXTO_SEC, REJILLA = "#191919", "#666666", "#e6e6e6"

plt.rcParams.update({
    "figure.dpi": 130,
    "font.size": 9,
    "axes.edgecolor": REJILLA,
    "axes.labelcolor": TEXTO_SEC,
    "axes.titlesize": 11,
    "axes.titleweight": "bold",
    "axes.titlecolor": TEXTO,
    "axes.titlelocation": "left",
    "axes.spines.top": False,
    "axes.spines.right": False,
    "axes.grid": True,
    "grid.color": REJILLA,
    "grid.linewidth": 0.8,
    "xtick.color": TEXTO_SEC,
    "ytick.color": TEXTO_SEC,
    "legend.frameon": False,
})


def leer(csv_dir: Path, nombre: str):
    ruta = csv_dir / f"{nombre}.csv"
    if not ruta.exists():
        return []
    with ruta.open(newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def exportar_desde_bd(dsn: str, csv_dir: Path):
    """Lee cada vista analisis.qNN directamente de PostgreSQL y la guarda como CSV."""
    import psycopg  # solo se necesita en este modo

    csv_dir.mkdir(parents=True, exist_ok=True)
    with psycopg.connect(dsn) as conn, conn.cursor() as cur:
        cur.execute("""SELECT table_name FROM information_schema.views
                       WHERE table_schema = 'analisis' AND table_name LIKE 'q%'
                       ORDER BY table_name""")
        vistas = [r[0] for r in cur.fetchall()]
        if not vistas:
            sys.exit("No hay vistas analisis.q*: ejecuta primero etapa4/01_analisis.sql")
        for v in vistas:
            cur.execute(f'SELECT * FROM analisis."{v}"')
            columnas = [d.name for d in cur.description]
            with (csv_dir / f"{v}.csv").open("w", newline="", encoding="utf-8") as f:
                w = csv.writer(f)
                w.writerow(columnas)
                for fila in cur.fetchall():
                    w.writerow([a_texto(x) for x in fila])
            print(f"   {v}.csv")


def a_texto(x):
    """Formato de psql: NULL -> vacio, booleanos -> t/f, numeros sin separadores."""
    if x is None:
        return ""
    if isinstance(x, bool):
        return "t" if x else "f"
    if isinstance(x, (datetime.date, datetime.datetime)):
        return x.isoformat()
    if isinstance(x, decimal.Decimal):
        return format(x, "f")
    return str(x)


def es_verdadero(x):
    return (x or "").strip().lower() in ("t", "true", "1", "yes", "si", "sí", "verdadero")


def num(x):
    try:
        return float(x)
    except (TypeError, ValueError):
        return None  # vacio o texto: el punto no se dibuja


def tabla_md(filas, max_filas=None):
    if not filas:
        return "_Sin datos._\n"
    cols = list(filas[0].keys())
    sub = filas if max_filas is None else filas[:max_filas]
    out = ["| " + " | ".join(cols) + " |", "|" + "---|" * len(cols)]
    for f in sub:
        out.append("| " + " | ".join((f[c] or "").replace("|", "\\|") for c in cols) + " |")
    if max_filas is not None and len(filas) > max_filas:
        out.append(f"\n_Se muestran {max_filas} de {len(filas)} filas; ver el CSV completo._")
    return "\n".join(out) + "\n"


def guardar(fig, ruta: Path):
    fig.tight_layout()
    fig.savefig(ruta, facecolor="white")
    plt.close(fig)


# --------------------------------------------------------------------------- graficas
def g01(filas, ruta):
    filas = [f for f in filas if num(f["tasa_falla_pct"]) is not None]
    if not filas:
        return False
    x = [int(f["anio"]) for f in filas]
    y = [num(f["tasa_falla_pct"]) for f in filas]
    fig, ax = plt.subplots(figsize=(7.5, 3.2))
    ax.plot(x, y, color=AZUL, linewidth=2, marker="o", markersize=4)
    for f, xi, yi in zip(filas, x, y):
        if es_verdadero(f["anio_incompleto"]):
            ax.annotate("año incompleto", (xi, yi), textcoords="offset points",
                        xytext=(0, 8), ha="center", color=TEXTO_SEC, fontsize=8)
    ax.set_title("Tasa de falla por año (% de inspecciones concluyentes)")
    ax.set_ylabel("% FAIL")
    ax.set_ylim(bottom=0)
    ax.set_xticks(x)
    ax.tick_params(axis="x", rotation=45)
    guardar(fig, ruta)
    return True


def g03(filas, ruta):
    versiones = sorted({f["version_catalogo"] for f in filas})
    if not versiones:
        return False
    fig, axes = plt.subplots(1, len(versiones), figsize=(9, 4.2), squeeze=False)
    for ax, v in zip(axes[0], versiones):
        sub = [f for f in filas if f["version_catalogo"] == v][:10][::-1]
        etiquetas = [f"#{f['codigo']}" for f in sub]
        ax.barh(etiquetas, [num(f["pct_citas"]) for f in sub], color=AZUL, height=0.6)
        ax.set_title(f"Top 10 violaciones · {v}", fontsize=10)
        ax.set_xlabel("% de las citas del catálogo")
        ax.grid(axis="y", visible=False)
    guardar(fig, ruta)
    return True


def barras_ic(filas, etiqueta, ruta, titulo):
    filas = [f for f in filas if num(f["tasa_falla_pct"]) is not None]
    if not filas:
        return False
    filas = filas[::-1]
    y = [etiqueta(f) for f in filas]
    t = [num(f["tasa_falla_pct"]) for f in filas]
    err = [[ti - num(f["ic95_inf_pct"]) for ti, f in zip(t, filas)],
           [num(f["ic95_sup_pct"]) - ti for ti, f in zip(t, filas)]]
    fig, ax = plt.subplots(figsize=(7.5, 0.45 * len(filas) + 1.2))
    ax.barh(y, t, color=AZUL, height=0.6)
    ax.errorbar(t, y, xerr=err, fmt="none", ecolor=TEXTO, elinewidth=1, capsize=3)
    ax.set_title(titulo)
    ax.set_xlabel("% FAIL (barra = intervalo de confianza 95 %)")
    ax.grid(axis="y", visible=False)
    guardar(fig, ruta)
    return True


def g07(filas, ruta):
    filas = [f for f in filas if num(f["tasa_falla_pct"]) is not None]
    if not filas:
        return False
    sel = filas[:10]  # vienen ordenadas de mayor a menor tasa
    sel = sel[::-1]
    fig, ax = plt.subplots(figsize=(7, 0.4 * len(sel) + 1.2))
    ax.barh([f["codigo_postal"] for f in sel], [num(f["tasa_falla_pct"]) for f in sel],
            color=AZUL, height=0.6)
    ax.set_title("Códigos postales con mayor tasa de falla (≥ 200 inspecciones)")
    ax.set_xlabel("% FAIL")
    ax.grid(axis="y", visible=False)
    guardar(fig, ruta)
    return True


def g08(filas, ruta):
    filas = [f for f in filas if num(f["tasa_falla_pct"]) is not None]
    if not filas:
        return False
    x = list(range(len(filas)))
    fig, ax = plt.subplots(figsize=(8, 3.2))
    ax.plot(x, [num(f["tasa_falla_pct"]) for f in filas], color="#b8b8b8", linewidth=1,
            label="mensual")
    ax.plot(x, [num(f["tasa_movil_12m_pct"]) for f in filas], color=AZUL, linewidth=2,
            label="promedio móvil 12 meses")
    paso = max(1, len(filas) // 12)
    ax.set_xticks(x[::paso])
    ax.set_xticklabels([f["mes_inicio"][:7] for f in filas][::paso], rotation=45)
    ax.set_title("Tasa de falla mensual y promedio móvil de 12 meses")
    ax.set_ylabel("% FAIL")
    ax.set_ylim(bottom=0)
    ax.legend(loc="lower left")
    guardar(fig, ruta)
    return True


def g09(filas, ruta):
    if not filas:
        return False
    fig, ax = plt.subplots(figsize=(6, 3))
    ax.bar([f["racha_maxima_de_fallas"] for f in filas], [num(f["pct_negocios"]) for f in filas],
           color=AZUL, width=0.6)
    ax.set_title("Negocios según su racha máxima de fallas consecutivas")
    ax.set_xlabel("racha máxima (inspecciones FAIL seguidas)")
    ax.set_ylabel("% de negocios")
    ax.grid(axis="x", visible=False)
    guardar(fig, ruta)
    return True


def g05(filas, ruta):
    filas = [f for f in filas if num(f["mediana_dias_a_siguiente"]) is not None]
    if not filas:
        return False
    x = [int(f["anio"]) for f in filas]
    fig, axes = plt.subplots(1, 2, figsize=(9, 3.2))
    axes[0].plot(x, [num(f["mediana_dias_a_siguiente"]) for f in filas], color=AZUL,
                 linewidth=2, marker="o", markersize=4)
    axes[0].set_title("Mediana de días hasta la siguiente inspección", fontsize=10)
    axes[0].set_ylim(bottom=0)
    axes[1].plot(x, [num(f["pct_siguiente_aprueba"]) for f in filas], color=AZUL,
                 linewidth=2, marker="o", markersize=4)
    axes[1].set_title("% cuya siguiente inspección aprueba", fontsize=10)
    axes[1].set_ylim(0, 100)
    for ax in axes:
        ax.set_xticks(x)
        ax.tick_params(axis="x", rotation=45)
    fig.suptitle("Después de una inspección FAIL", x=0.01, ha="left", fontweight="bold")
    guardar(fig, ruta)
    return True


# --------------------------------------------------------------------------- reporte
SECCIONES = [
    ("q01_tendencia_anual", "Q01. Tendencia anual de la tasa de falla", g01, None),
    ("q02_falla_categoria_riesgo", "Q02. Tasa de falla por categoría de establecimiento y nivel de riesgo", None, None),
    ("q03_top_violaciones", "Q03. Violaciones más citadas por versión del catálogo", g03, None),
    ("q04_recurrencia", "Q04. Recurrencia: resultado de la rutina anterior vs. tasa de falla", "q04", None),
    ("q05_seguimiento_fallas", "Q05. Seguimiento después de una falla", g05, None),
    ("q06_falla_por_motivo", "Q06. Tasa de falla por motivo de inspección", "q06", None),
    ("q07_codigo_postal", "Q07. Tasa de falla por código postal", g07, 30),
    ("q08_tendencia_mensual", "Q08. Serie mensual y promedio móvil de 12 meses", g08, 24),
    ("q09_rachas_fallas", "Q09. Rachas de fallas consecutivas", g09, None),
    ("q10_estacionalidad", "Q10. Estacionalidad (mes del año y día de la semana; 1 = lunes)", None, None),
    ("q11_violaciones_por_categoria", "Q11. Las 3 violaciones más citadas por categoría (catálogo desde 2018-07)", None, None),
]


def main():
    salida = Path(sys.argv[1] if len(sys.argv) > 1 else "resultados/etapa4")
    csv_dir = salida / "csv"
    graf_dir = salida / "graficas"
    graf_dir.mkdir(parents=True, exist_ok=True)

    dsn = os.environ.get("DATABASE_URL")
    if dsn:
        print("Leyendo las vistas analisis.q* de la base de datos...")
        exportar_desde_bd(dsn, csv_dir)
    elif not any(csv_dir.glob("q*.csv")):
        sys.exit(f"No hay DATABASE_URL ni archivos q*.csv en {csv_dir}. Ver docs/ETAPA_4.md.")
    else:
        print(f"Usando los CSV de {csv_dir}")

    md = ["# Resultados de la Etapa 4 (generado automáticamente)\n",
          "Generado por `etapa4/02_reporte.py` a partir de `resultados/etapa4/csv/`. "
          "La interpretación está en `docs/ETAPA_4.md`.\n"]
    for nombre, titulo, grafica, max_filas in SECCIONES:
        filas = leer(csv_dir, nombre)
        md.append(f"\n## {titulo}\n")
        png = graf_dir / f"{nombre}.png"
        hecho = False
        if grafica == "q04":
            hecho = barras_ic(filas, lambda f: f["condicion"], png,
                              "Tasa de falla en rutina según la rutina anterior")
        elif grafica == "q06":
            hecho = barras_ic(filas, lambda f: f["motivo"] + (" (reinsp.)" if es_verdadero(f["es_reinspeccion"]) else ""),
                              png, "Tasa de falla por motivo de inspección")
        elif callable(grafica):
            hecho = grafica(filas, png)
        if hecho:
            md.append(f"![{titulo}](graficas/{png.name})\n")
        md.append(tabla_md(filas, max_filas))
        md.append(f"CSV completo: `csv/{nombre}.csv`\n")

    (salida / "reporte.md").write_text("\n".join(md), encoding="utf-8")
    print(f"   {salida / 'reporte.md'}")


if __name__ == "__main__":
    main()
