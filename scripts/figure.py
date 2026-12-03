"""Stile comune delle figure dei notebook (figure statiche per articoli).

- Palette categoriale validata (skill dataviz, tema chiaro), assegnata in ordine fisso: la serie k usa sempre SERIE[k].
- Soluzioni di riferimento (analitiche o di un altro modello) in nero tratteggiato: RIF.
- Un solo asse y per pannello: grandezze con scale diverse vanno in pannelli separati.
- salva(fig, gruppo, nome) scrive build/figure/<gruppo>/<nome>.pdf e .png.
"""
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
FIGURE = ROOT / "build" / "figure"

SERIE = ["#2a78d6", "#eb6834", "#1baf7a", "#eda100", "#e87ba4", "#008300", "#4a3aa7", "#e34948"]
RIF = dict(color="#0b0b0b", linestyle="--", linewidth=1.2)
TRATTI = ["-", "--", "-.", ":"]  # codifica secondaria per la stampa in bianco e nero
GRIGIO = "#8a8984"

plt.rcParams.update({
    "figure.dpi": 110, "savefig.dpi": 300, "savefig.bbox": "tight",
    "font.size": 9, "axes.titlesize": 9, "axes.labelsize": 9, "legend.fontsize": 8,
    "axes.grid": True, "grid.alpha": 0.25, "grid.linewidth": 0.6,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.edgecolor": "#52514e", "axes.labelcolor": "#0b0b0b", "xtick.color": "#52514e", "ytick.color": "#52514e",
    "lines.linewidth": 1.6, "lines.markersize": 5, "legend.frameon": False,
    "axes.prop_cycle": plt.cycler(color=SERIE),
})


def pannelli(righe=1, colonne=2, larghezza=7.0, altezza=2.6, **kw):
    """Figura a pannelli (larghezza 7 pollici = doppia colonna); restituisce (fig, assi appiattiti)."""
    fig, assi = plt.subplots(righe, colonne, figsize=(larghezza, altezza * righe), squeeze=False, **kw)
    return fig, list(assi.flat)


def lettere(assi):
    """Etichette (a), (b), ... in alto a sinistra di ogni pannello."""
    for k, a in enumerate(assi):
        a.text(-0.02, 1.02, f"({chr(97 + k)})", transform=a.transAxes, ha="right", va="bottom", fontweight="bold")


def salva(fig, gruppo: str, nome: str):
    """Salva la figura in PDF e PNG in build/figure/<gruppo>/ e restituisce il percorso del PDF."""
    cartella = FIGURE / gruppo
    cartella.mkdir(parents=True, exist_ok=True)
    fig.tight_layout()
    for est in ("pdf", "png"):
        fig.savefig(cartella / f"{nome}.{est}")
    return cartella / f"{nome}.pdf"


def tabella_latex(df, gruppo: str, nome: str, **kw) -> str:
    """Esporta un DataFrame in build/figure/<gruppo>/<nome>.tex e restituisce il testo."""
    cartella = FIGURE / gruppo
    cartella.mkdir(parents=True, exist_ok=True)
    testo = df.to_latex(index=False, escape=False, **kw)
    (cartella / f"{nome}.tex").write_text(testo)
    return testo


def tabella_md(df) -> str:
    """DataFrame -> tabella markdown (senza dipendenze esterne), per display(Markdown(...)) nei notebook."""
    def cella(v):
        return "" if v is None or (isinstance(v, float) and np.isnan(v)) else str(v).replace("|", "\\|").replace("\n", " ")
    righe = ["| " + " | ".join(map(str, df.columns)) + " |", "|" + "---|" * len(df.columns)]
    righe += ["| " + " | ".join(cella(v) for v in r) + " |" for r in df.itertuples(index=False)]
    return "\n".join(righe)


def testo_latex(s) -> str:
    """Testo markdown dei registri -> LaTeX semplice: grassetto e codice tolti, caratteri speciali protetti."""
    s = str(s).replace("**", "").replace("`", "").replace("*", "")
    for a, b in (("\\", "\\textbackslash{}"), ("&", "\\&"), ("%", "\\%"), ("_", "\\_"), ("#", "\\#")):
        s = s.replace(a, b)
    return s


def C(T):
    """Kelvin -> gradi Celsius."""
    return np.asarray(T) - 273.15
