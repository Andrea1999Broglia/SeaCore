#!/usr/bin/env python3
"""Grafica dei modelli (icone, posizioni delle porte, schema delle navi) per gli editor OMEdit e Dymola.

Inserisce nei .mo le annotazioni Icon, Placement, Diagram e Line delle tabelle qui sotto. Le annotazioni non cambiano le
equazioni: togliendole si ritorna al testo di partenza (lo script lo verifica prima di scrivere ogni file).

Uso:
    python3 scripts/grafica.py               # aggiunge la grafica dove manca (le classi gia' disegnate non si toccano)
    python3 scripts/grafica.py --rifai [Classe ...]   # riscrive dalla tabella (sovrascrive le modifiche fatte in OMEdit)
    python3 scripts/grafica.py --controlla   # PASS se ogni classe della tabella ha icona e porte posizionate
"""
# La nave SeaCoreTP e' generata da tp_nave_ipwr.py, che copia la grafica dalla nave SeaCore con togli() e trasferisci().
import os
import re
import sys
from pathlib import Path

from grafica_schemi import SCHEMI, ruota

SRC = Path(__file__).resolve().parent.parent / "src"
GRAFICHE = ("Placement", "Line", "Icon", "Diagram")

# ---------------------------------------------------------------- analisi del testo


def maschera(t: str) -> str:
    """Testo della stessa lunghezza con stringhe e commenti sostituiti da spazi."""
    out, i, n = list(t), 0, len(t)
    while i < n:
        if t.startswith("//", i):
            j = t.find("\n", i); j = n if j < 0 else j
        elif t.startswith("/*", i):
            j = t.find("*/", i); j = n if j < 0 else j + 2
        elif t[i] == '"':
            j = i + 1
            while t[j] != '"':
                j += 2 if t[j] == "\\" else 1
            j += 1
        else:
            i += 1
            continue
        for k in range(i, j):
            if out[k] != "\n":
                out[k] = " "
        i = j
    return "".join(out)


def chiusa(m: str, i: int) -> int:
    """Indice della parentesi che chiude quella in posizione i (testo mascherato)."""
    d = 0
    for j in range(i, len(m)):
        d += (m[j] in "([{") - (m[j] in ")]}")
        if d == 0:
            return j
    raise ValueError("parentesi non chiusa")


def istruzioni(m: str):
    """Intervalli (inizio, posizione del ;) delle istruzioni a profondita' 0."""
    d = s = 0
    for i, c in enumerate(m):
        if c in "([{":
            d += 1
        elif c in ")]}":
            d -= 1
        elif c == ";" and d == 0:
            yield s, i
            s = i + 1


PREFISSI = r"(?:(?:protected|public|equation|initial|replaceable|inner|outer|final|flow|input|output|discrete)\s+)*"


def nome_istanza(stmt: str) -> str | None:
    # il primo componente sta nella stessa istruzione dell'intestazione della classe ("model X ... Tipo istanza")
    stmt = re.sub(r"^\s*(?:partial\s+)?(?:model|block)\s+[A-Z]\w*\s+(?=[A-Z][\w.]*\s+[a-z])", " ", stmt)
    g = re.match(r"\s*" + PREFISSI + r"([A-Z]\w*(?:\.\w+)*)\s+([a-zA-Z_]\w*)\s*(?=[\[(;\s]|$)", stmt)
    if not g or g[2] in ("extends", "import") or re.match(r"\s*" + PREFISSI + r"(parameter|constant|model|package|function)\b", stmt):
        return None
    return g[2]


def chiave_connect(stmt: str) -> tuple[str, str] | None:
    g = re.search(r"\bconnect\s*\(", stmt)
    if not g:
        return None
    dentro = stmt[g.end():chiusa(stmt, g.end() - 1)]
    while "[" in dentro:
        dentro = re.sub(r"\[[^\[\]]*\]", "", dentro)
    a, b = dentro.split(",")
    return a.strip(), b.strip()


def annotazione(m: str, s: int, e: int) -> int | None:
    """Posizione della ( dell'annotation a profondita' 0 fra s ed e."""
    d = 0
    for i in range(s, e):
        if d == 0 and m.startswith("annotation", i) and not (m[i - 1].isalnum() or m[i - 1] == "_"):
            return m.index("(", i)
        d += (m[i] in "([{") - (m[i] in ")]}")
    return None


def voci(m: str, a: int) -> list[tuple[str, int, int]]:
    """Voci (nome, inizio, fine) dell'annotation che si apre in a."""
    out, d, s, z = [], 0, a + 1, chiusa(m, a)
    for i in range(a + 1, z + 1):
        if (m[i] == "," and d == 0) or i == z:
            g = re.match(r"\s*(\w+)", m[s:i])
            if g:
                out.append((g[1], s, i))
            s = i + 1
        d += (m[i] in "([{") - (m[i] in ")]}")
    return out


def estrai(t: str) -> tuple[str, dict]:
    """Testo senza grafica e grafica trovata: {nome istanza | (a, b) del connect | 'classe': [testi]}."""
    m, tagli, grafica = maschera(t), [], {}
    for s, e in istruzioni(m):
        a = annotazione(m, s, e)
        if a is None:
            continue
        vv = voci(m, a)
        gr = [v for v in vv if v[0] in GRAFICHE]
        if not gr:
            continue
        stmt = m[s:e]
        k = chiave_connect(stmt) or nome_istanza(stmt) or "classe"
        grafica.setdefault(k, []).append([t[x:y].strip() for _, x, y in gr])
        if len(gr) == len(vv):      # solo grafica: via tutta l'annotation con lo spazio che la precede
            i = m.rindex("annotation", s, a)
            while t[i - 1].isspace():
                i -= 1
            # la riga vuota prima dell'annotation di classe, aggiunta insieme a lei, sparisce con l'annotation
            tagli.append((i, chiusa(m, a) + 1 + (1 if k == "classe" else 0)))
        else:                       # la grafica e' sempre inserita per prima
            fine = gr[-1][2] + 1
            while t[fine].isspace():
                fine += 1
            tagli.append((a + 1, fine))
    for i, j in reversed(tagli):
        t = t[:i] + t[j:]
    return t, grafica


def togli(t: str) -> str:
    return estrai(t)[0]


def inserisci(t: str, grafica: dict) -> str:
    """Inverso di estrai: mette le annotazioni di grafica nel testo t, che non ne ha."""
    m, agg = maschera(t), []
    usate = {k: 0 for k in grafica}
    fine_classe = [x.start() for x in re.finditer(r"^end \w+;", m, re.M)][-1]
    for s, e in istruzioni(m):
        if s >= fine_classe or e >= fine_classe and not m[s:e].strip().startswith("end"):
            break
        stmt = m[s:e]
        k = chiave_connect(stmt) or nome_istanza(stmt)
        if k is None or k not in grafica or usate[k] >= len(grafica[k]):
            continue
        testo = ", ".join(grafica[k][usate[k]])
        usate[k] += 1
        a = annotazione(m, s, e)
        riga = t.rfind("\n", 0, m.rindex("connect", s, e) if isinstance(k, tuple) else re.search(r"\S", stmt).start() + s) + 1
        rientro = re.match(r" *", t[riga:])[0] + "  "
        agg.append((e, f"\n{rientro}annotation ({testo})") if a is None else (a + 1, testo + ", "))
    if "classe" in grafica:
        testo = ", ".join(grafica["classe"][0])
        usate["classe"] = 1
        a = None
        for s, e in istruzioni(m):
            if e < fine_classe and re.match(r"\s*(?:equation|algorithm)?\s*annotation\b", m[s:e]):
                a = annotazione(m, s, e)
        agg.append((fine_classe - 1, f"\n  annotation ({testo});") if a is None else (a + 1, testo + ",\n    "))
    manca = [k for k, n in usate.items() if n < len(grafica[k])]
    if manca:
        raise KeyError(f"elementi della tabella non trovati nel codice: {manca}")
    for i, x in sorted(agg, reverse=True):
        t = t[:i] + x + t[i:]
    return t


def trasferisci(da: str, a: str, equivalenti: dict[str, str] | None = None) -> str:
    """Grafica di `da` sugli elementi con lo stesso nome di `a` (equivalenti: porte rinominate, vecchia -> nuova)."""
    g = estrai(da)[1]
    for v, n in (equivalenti or {}).items():
        g = {(tuple(n if x == v else x for x in k) if isinstance(k, tuple) else k): x for k, x in g.items()}
    m = maschera(a)
    presenti: dict = {"classe": 1}
    for s, e in istruzioni(m):
        k = chiave_connect(m[s:e]) or nome_istanza(m[s:e])
        if k:
            presenti[k] = presenti.get(k, 0) + 1
    return inserisci(a, {k: x[:presenti[k]] for k, x in g.items() if k in presenti})


# ---------------------------------------------------------------- forme delle icone (coordinate -100 ... 100)

BLU, NERO, BIANCO, GRIGIO, ROSSO = (0, 0, 255), (0, 0, 0), (255, 255, 255), (192, 192, 192), (191, 0, 0)
ACQUA, VAPORE, CALDO, FREDDO, METALLO = (0, 127, 255), (170, 213, 255), (255, 127, 80), (85, 170, 255), (135, 135, 135)


def c(x):
    return "{" + ",".join(str(i) for i in x) + "}"


def ext(x1, y1, x2, y2):
    return f"extent={{{{{x1:g},{y1:g}}},{{{x2:g},{y2:g}}}}}"


def punti(p):
    return "points={" + ",".join(f"{{{x:g},{y:g}}}" for x, y in p) + "}"


def _pieno(linea, fondo, modo):
    s = f", lineColor={c(linea)}"
    return s + (f", fillColor={c(fondo)}, fillPattern=FillPattern.{modo}" if fondo else "")


def ret(x1, y1, x2, y2, linea=NERO, fondo=BIANCO, modo="Solid", r=0):
    return f"Rectangle({ext(x1, y1, x2, y2)}{_pieno(linea, fondo, modo)}{f', radius={r}' if r else ''})"


def ell(x1, y1, x2, y2, linea=NERO, fondo=BIANCO, modo="Solid"):
    return f"Ellipse({ext(x1, y1, x2, y2)}{_pieno(linea, fondo, modo)})"


def pol(p, linea=NERO, fondo=BIANCO, modo="Solid"):
    return f"Polygon({punti(p)}{_pieno(linea, fondo, modo)})"


def lin(p, colore=NERO, sp=0.5, morbida=False, stile=None, freccia=False):
    return (f"Line({punti(p)}, color={c(colore)}, thickness={sp:g}" + (", smooth=Smooth.Bezier" if morbida else "")
            + (f", pattern=LinePattern.{stile}" if stile else "") + (", arrow={Arrow.None,Arrow.Filled}" if freccia else "") + ")")


def txt(x1, y1, x2, y2, s, colore=NERO, corpo=0, grassetto=False):
    return (f'Text({ext(x1, y1, x2, y2)}, textColor={c(colore)}, textString="{s}"' + (f", fontSize={corpo}" if corpo else "")
            + (", textStyle={TextStyle.Bold}" if grassetto else "") + ")")


NOME_SOTTO = txt(-150, -110, 150, -150, "%name", BLU)
NOME_SOPRA = txt(-150, 150, 150, 110, "%name", BLU)


def onda(y, x1=-90, x2=90, n=6, h=8, colore=ACQUA, sp=0.5):
    d = (x2 - x1) / (2 * n)
    return lin([(x1 + i * d, y + (h if i % 2 else -h)) for i in range(2 * n + 1)], colore, sp, True)


def serpentina(x1, x2, y1, y2, n, colore=ACQUA, sp=0.75):
    """Tubo elicoidale visto di fianco, dal basso (y1) in alto (y2)."""
    d = (y2 - y1) / n
    p = [(x1, y1)]
    for i in range(n):
        p += [(x2 if i % 2 == 0 else x1, y1 + (i + 0.5) * d), (x2 if i % 2 == 0 else x1, y1 + (i + 1) * d)]
    return lin(p, colore, sp)


def blocco(sigla, *extra):
    return [ret(-100, -100, 100, 100, (0, 0, 127)), *extra, txt(-90, 40, 90, -40, sigla, (0, 0, 127)), NOME_SOPRA]


def macchina(sigla, fondo=(255, 255, 220)):
    return [ell(-80, 80, 80, -80, NERO, fondo), txt(-60, 45, 60, -45, sigla, NERO, grassetto=True)]


def turbina(x1, x2, h1, h2, y=0, fondo=GRIGIO):
    return pol([(x1, y + h1), (x2, y + h2), (x2, y - h2), (x1, y - h1), (x1, y + h1)], NERO, fondo)


TUBO = [ret(-100, 40, 100, -40, NERO, ACQUA, "HorizontalCylinder"), lin([(-55, 0), (55, 0)], BIANCO, 1, freccia=True), NOME_SOTTO]
VASO = [ret(-60, 95, 60, -95, NERO, (235, 240, 245), r=60)]
NOCCIOLO = [ret(-34, -30, 34, -78, NERO, (255, 235, 200)), *[ret(x, -32, x + 6, -76, CALDO, CALDO) for x in (-29, -15, -1, 13, 24)]]
ICONA_PRIMARIO = [ret(-80, 98, 80, -98, NERO, METALLO, r=70), ret(-72, 92, 72, -92, NERO, (225, 238, 255), r=64),
                  ret(-40, 88, 40, 64, NERO, VAPORE, r=12), lin([(-38, 74), (38, 74)], ACQUA),
                  lin([(-34, -30), (-22, 0), (-22, 52)], NERO), lin([(34, -30), (22, 0), (22, 52)], NERO),
                  serpentina(-66, -28, -10, 46, 6, ROSSO), serpentina(28, 66, -10, 46, 6, ROSSO), *NOCCIOLO,
                  lin([(0, -24), (0, 48)], ROSSO, 1, freccia=True)]
ICONA_ANELLI = [ret(-32, 60, 32, -70, NERO, METALLO, r=28), ret(-26, 54, 26, -64, NERO, (225, 238, 255), r=22),
                *[ret(x, -8, x + 5, -48, CALDO, CALDO) for x in (-19, -9, 1, 11)],
                *[f for s in (-1, 1) for f in (ret(min(s * 62, s * 92), 80, max(s * 62, s * 92), -20, NERO, (225, 238, 255), r=14),
                                               lin([(s * 32, 25), (s * 70, 25), (s * 70, 50)], ROSSO, 1),
                                               lin([(s * 84, 50), (s * 84, -50), (s * 32, -50)], ACQUA, 1),
                                               ell(s * 58 - 10, -40, s * 58 + 10, -60, NERO, BIANCO))]]
ICONA_OTSG = [ret(-70, 98, 70, -98, NERO, (255, 225, 210), r=40), serpentina(-48, 48, -74, -20, 4, ACQUA, 1),
              serpentina(-48, 48, -20, 30, 4, (128, 128, 255), 1), serpentina(-48, 48, 30, 74, 4, ROSSO, 1),
              lin([(0, -98), (-48, -74)], ACQUA, 1), lin([(-48, 74), (0, 98)], ROSSO, 1)]
ICONA_UTSG = [pol([(-40, -98), (40, -98), (40, 20), (65, 45), (65, 85), (40, 98), (-40, 98), (-65, 85), (-65, 45), (-40, 20), (-40, -98)],
                  NERO, (225, 238, 255)),
              lin([(-65, 50), (65, 50)], ACQUA, 0.75),
              *[lin([(-r, -98), (-r, -10), (-r * 0.6, 10 + r * 0.3), (r * 0.6, 10 + r * 0.3), (r, -10), (r, -98)], ROSSO, 0.75)
                for r in (30, 20, 10)], *[ell(x, y, x + 7, y - 7, ACQUA, BIANCO) for x, y in ((-50, 65), (-20, 78), (12, 68), (40, 76))]]
CAPSULA = [ret(-50, 98, 50, -98, NERO, VAPORE, r=50), ret(-49, 0, 49, -60, ACQUA, ACQUA), ret(-49, -20, 49, -97, ACQUA, ACQUA, r=48),
           *[lin([(x, -88), (x, -40)], ROSSO, 1) for x in (-20, 0, 20)],
           *[lin([(0, 88), (x, 55)], ACQUA) for x in (-25, 0, 25)], ret(-50, 98, 50, -98, NERO, None, r=50)]
SERBATOIO = [ret(-90, 80, 90, -80, NERO, VAPORE, r=40), ret(-89, -5, 89, -45, ACQUA, ACQUA), ret(-89, -5, 89, -79, ACQUA, ACQUA, r=38),
             ret(-90, 80, 90, -80, NERO, None, r=40)]
ICONA_LINEA = [ret(-100, 100, 100, -100, NERO, (250, 250, 250)), lin([(-100, 60), (-80, 60), (-80, 25)], ROSSO, 1),
               lin([(-85, 0), (100, 0)], METALLO, 2), turbina(-80, -25, 14, 34), turbina(5, 60, 18, 48),
               lin([(-25, 34), (-10, 34), (-10, 18), (5, 18)], (128, 128, 255), 1), ret(10, -62, 85, -88, NERO, FREDDO, r=8),
               lin([(60, -48), (60, -62)], (128, 128, 255), 1), onda(-75, 20, 75, 4, 5, BIANCO), NOME_SOTTO]
ICONA_ALIMENTO = [ret(-100, 100, 100, -100, NERO, (250, 250, 250)), ret(-45, 65, 55, 25, NERO, VAPORE, r=15),
                  ret(-44, 45, 54, 26, ACQUA, ACQUA, r=12), lin([(60, 100), (60, 80), (80, 80), (80, 45), (55, 45)], ACQUA, 1),
                  lin([(5, 25), (5, -50), (-85, -50), (-85, 0), (-100, 0)], ACQUA, 1),
                  ell(-11, -34, 21, -66, NERO, BIANCO), pol([(-11, -50), (10, -38), (10, -62), (-11, -50)], NERO, FREDDO),
                  ret(-72, -28, -28, -72, NERO, (255, 225, 210)), serpentina(-66, -34, -66, -34, 4, ACQUA), NOME_SOTTO]
SCAFO = [pol([(-95, 10), (95, 10), (70, -45), (-80, -45), (-95, 10)], NERO, (60, 80, 120)), ret(-82, 45, -55, 10, NERO, BIANCO),
         *[ret(x, 10 + h, x + 20, 10, NERO, f) for x, h, f in ((-48, 30, CALDO), (-27, 30, FREDDO), (-6, 20, (255, 200, 60)), (15, 30, CALDO),
                                                                (36, 20, FREDDO), (57, 12, (255, 200, 60)))], onda(-55, -100, 100, 8)]
ELICA = [*[ell(*q, NERO, (214, 170, 70)) for q in ((-18, 92, 18, 5), (-18, -5, 18, -92), (5, 18, 92, -18), (-92, 18, -5, -18))],
         ell(-18, 18, 18, -18, NERO, METALLO)]
COPPIA_N = lin([(0, -80), (0, -100)], BLU)

# ---------------------------------------------------------------- porte: nome -> (x, y, semilato x, semilato y, rotazione, tipo)
TIPI = {"fl": ACQUA, "q": ROSSO, "r": (0, 0, 127), "b": (255, 0, 255), "el": BLU, "rot": NERO, "tra": (0, 127, 0), "dht": (255, 127, 0)}


def fl(x, y):
    return (x, y, 10, 10, 0, "fl")


def fls(x, y, rot=0):       # porta fluida multipla, allungata
    return (x, y, 10, 40, rot, "fl")


def q(x, y):
    return (x, y, 10, 10, 0, "q")


def ing(x, y, tipo="r"):    # ingresso: il verso segue il lato dell'icona
    rot = 0 if x <= -100 else 180 if x >= 100 else -90 if y > 0 else 90
    return (x, y, 10, 10, rot, tipo)


def usc(x, y, tipo="r"):
    rot = 0 if x >= 100 else 180 if x <= -100 else 90 if y > 0 else -90
    return (x, y, 10, 10, rot, tipo)


def el(x, y):
    return (x, y, 10, 10, 0, "el")


def rot(x, y):
    return (x, y, 10, 10, 0, "rot")


PN = {"p": el(0, 100), "n": el(0, -100)}
PORTE_OT = {"heatPorts_primario": q(-100, 0), "port_alimento": fl(0, -100), "port_vapore": fl(0, 100)}
PORTE_LINEA = {"port_vapore": fl(-100, 60), "port_drenaggio": fl(-60, -100), "port_spillamento_pre": fl(-20, -100),
               "port_spillamento_dea": fl(20, -100), "port_condensa": fl(60, -100), "flange": rot(100, 0),
               "apertura": ing(-60, 110), "apertura_bypass": ing(-20, 110), "m_mare": ing(30, 110), "T_mare": ing(70, 110)}
PORTE_ALIMENTO = {"ports_drenaggi": (-60, 100, 5, 20, 90, "fl"), "port_spillamento_pre": fl(-20, 100), "port_spillamento_dea": fl(20, 100),
                  "port_condensa": fl(60, 100), "port_alimento": fl(-100, 0), "portata_richiesta": ing(110, 0)}
PORTE_PRIMARIO = {"Q_riscaldatori": ing(-110, 80), "apertura_spray": ing(-110, 40), "z_cmd": ing(-110, 0),
                  "scram_manuale": ing(-110, -40, "b"), "pompa_accesa": ing(-110, -80, "b"),
                  "heatPorts_gv1": q(100, 40), "heatPorts_gv2": q(100, -40)}
PORTE_PRZ = {"port_surge": fl(0, -100), "port_spray": fl(0, 100), "Q_riscaldatori": ing(-110, -60)}
PORTE_NAVE = {"w_asse_rif": ing(-110, 40), "scram_manuale": ing(-110, -40, "b")}


def nodi(*coppie):
    return dict(coppie)


CLASSI: dict[str, tuple[list, dict]] = {
    # termoidraulica
    "SeaCore.ThermalHydraulics.Pipe": (TUBO, {"port_a": fl(-100, 0), "port_b": fl(100, 0), "heatPorts": q(0, 50)}),
    "SeaCore.ThermalHydraulics.Pump": ([ret(-100, 14, 100, -14, NERO, ACQUA, "HorizontalCylinder"), ret(-8, 100, 8, 60, NERO, METALLO, "VerticalCylinder"),
                                        ell(-70, 70, 70, -70, NERO, (235, 240, 245), "Sphere"), pol([(-35, 45), (-35, -45), (55, 0), (-35, 45)], NERO, ACQUA), NOME_SOTTO],
                                       {"port_a": fl(-100, 0), "port_b": fl(100, 0), "flange": rot(0, 100)}),
    "SeaCore.ThermalHydraulics.PlaneWall": ([ret(-100, 40, 100, -40, NERO, METALLO, "Backward"), NOME_SOTTO], {"heatPorts_a": q(0, 50), "heatPorts_b": q(0, -50)}),
    "SeaCore.ThermalHydraulics.Volume": ([ell(-90, 90, 90, -90, NERO, ACQUA, "Sphere"), NOME_SOPRA], {"ports": fls(0, -100, 90), "heatPort": q(-100, 0)}),
    "SeaCore.ThermalHydraulics.HeatExchanger": ([ret(-100, 100, 100, -100, NERO, BIANCO), ret(-100, 80, 100, 40, NERO, CALDO, "HorizontalCylinder"),
                                                 ret(-100, 20, 100, -20, NERO, METALLO, "Backward"), ret(-100, -40, 100, -80, NERO, ACQUA, "HorizontalCylinder"),
                                                 lin([(-50, 60), (50, 60)], BIANCO, 1, freccia=True), lin([(50, -60), (-50, -60)], BIANCO, 1, freccia=True), NOME_SOTTO],
                                                {"port_a1": fl(-100, 60), "port_b1": fl(100, 60), "port_a2": fl(100, -60), "port_b2": fl(-100, -60)}),
    "SeaCore.Environment.ShipMotion": ([ret(-100, 100, 100, -100, NERO, BIANCO), *SCAFO, lin([(-50, 70), (0, 90), (50, 70)], ROSSO, 0.75, True, freccia=True), NOME_SOTTO],
                                       {"rollio_in": ing(-110, 60), "beccheggio_in": ing(-110, 0), "sussulto_in": ing(-110, -60)}),
    # reattore e primario
    "SeaCore.Reactor.Core": ([*VASO, *[ret(x, 40, x + 8, -60, CALDO, CALDO) for x in (-38, -21, -4, 13, 30)], *[lin([(x, 85), (x, 20)], NERO, 1.5) for x in (-25.5, 8.5)], NOME_SOTTO],
                             {"port_a": fl(0, -100), "port_b": fl(0, 100), "z_cmd": ing(-110, 60), "scram_manuale": ing(-110, -20, "b"), "P_termica": usc(110, 0)}),
    "SeaCore.Reactor.Components.PointKinetics": (blocco("Kinetics"), {"rho": ing(-110, 0), "n": usc(110, 0)}),
    "SeaCore.Reactor.Components.DecayHeat": (blocco("Decay heat"), {"n": ing(-110, 0), "q": usc(110, 0)}),
    "SeaCore.Reactor.Components.XenonIodine": (blocco("I / Xe"), {"n": ing(-110, 0), "rho_Xe": usc(110, 0)}),
    "SeaCore.Reactor.Components.SamariumPromethium": (blocco("Pm / Sm"), {"n": ing(-110, 0), "rho_Sm": usc(110, 0)}),
    "SeaCore.Reactor.Components.Feedbacks": (blocco("Feedback"), {"Tf": ing(-110, 50), "Tm": ing(-110, -50), "rho": usc(110, 0)}),
    "SeaCore.Reactor.Components.Fuel": ([ret(-80, 100, 80, -100, NERO, METALLO, r=20), *[ret(x, 88, x + 26, -88, CALDO, CALDO, r=6) for x in (-58, -13, 32)], NOME_SOTTO],
                                        {"P": ing(-110, 0), "heatPorts": q(100, 0), "T_media": usc(110, -60)}),
    "SeaCore.Reactor.Components.ControlRods": ([ret(-100, 100, 100, -100, (0, 0, 127)), *[ret(x, 90, x + 14, -20, NERO, (90, 90, 90)) for x in (-52, -7, 38)], ret(-60, 20, 60, -85, NERO, (255, 235, 200)),
                                                *[ret(x, 20, x + 14, -35, NERO, (90, 90, 90)) for x in (-52, -7, 38)], NOME_SOPRA],
                                               {"z_cmd": ing(-110, 0), "scram": ing(0, -110, "b"), "rho": usc(110, 0), "z": usc(110, 60)}),
    "SeaCore.Reactor.Components.ScramLogic": (blocco("Scram"), {"manuale": ing(-110, 0, "b"), "n": ing(-60, -110), "T_uscita": ing(0, -110), "portata": ing(60, -110), "scram": usc(110, 0, "b")}),
    "SeaCore.Primary.IntegralPrimary": ([*ICONA_PRIMARIO, NOME_SOTTO], PORTE_PRIMARIO),
    "SeaCore.Primary.LoopPrimary": ([*ICONA_ANELLI, NOME_SOTTO], PORTE_PRIMARIO),
    "SeaCore.Primary.Components.Pressurizer": ([*CAPSULA, NOME_SOTTO], PORTE_PRZ),
    "SeaCore.Primary.Components.LinearPressurizer": ([*CAPSULA, NOME_SOTTO], PORTE_PRZ),
    "SeaCore.Primary.Components.PressurizerInterface": ([*CAPSULA, NOME_SOTTO], PORTE_PRZ),
    "SeaCore.Primary.Components.Loop": ([lin([(0, 60), (0, 100)], ACQUA, 1), lin([(-100, 60), (60, 60), (60, -60), (-100, -60)], ACQUA, 3), ret(35, 45, 85, -35, NERO, (225, 238, 255), r=20),
                                         lin([(50, -30), (50, 25), (70, 25), (70, -30)], ROSSO, 1), ell(-45, -38, 1, -82, NERO, BIANCO),
                                         pol([(-45, -60), (-12, -44), (-12, -76), (-45, -60)], NERO, ACQUA), NOME_SOTTO],
                                        {"port_a": fl(-100, 60), "port_b": fl(-100, -60), "port_surge": fl(0, 100), "heatPorts_gv": q(100, 0), "pompa_accesa": ing(-20, -110, "b")}),
    "SeaCore.Primary.Components.IdealSG": ([ret(-80, 100, 80, -100, NERO, (225, 238, 255), r=30), txt(-60, 30, 60, -30, "T sec"), NOME_SOTTO], {"heatPorts": q(-100, 0), "T_sec": ing(110, 0)}),
    "SeaCore.Primary.Components.SimpleInductionMotor": ([ret(-70, 60, 70, -60, NERO, (0, 128, 255), "HorizontalCylinder"), ret(70, 10, 100, -10, NERO, METALLO, "HorizontalCylinder"), txt(-50, 35, 50, -35, "M", BIANCO, grassetto=True), NOME_SOTTO],
                                                        {"acceso": ing(-110, 0, "b"), "flange": rot(100, 0)}),
    # generatori di vapore
    "SeaCore.SteamGenerator.Interfaces.OnceThroughModule": ([*ICONA_OTSG, NOME_SOTTO], PORTE_OT),
    "SeaCore.SteamGenerator.UTubeSteamGenerator": ([*ICONA_UTSG, NOME_SOTTO], PORTE_OT),
    "SeaCore.SteamGenerator.Components.SecondarySide": ([lin([(0, -100), (0, 100)], ACQUA, 1), *SERBATOIO, NOME_SOTTO], {"port_alimento": fl(-100, 0), "port_vapore": fl(0, 100), "heatPorts": q(0, -100)}),
    "SeaCore.SteamGenerator.PRHRS": ([lin([(0, 60), (0, 100)], ROSSO, 1), ret(-90, 60, 90, -90, NERO, FREDDO), onda(60), serpentina(-50, 50, -70, 40, 6, ROSSO, 1), NOME_SOTTO],
                                     {"port_vapore": fl(0, 100), "port_ritorno": fl(100, -60), "attivo": ing(-110, 0, "b"), "aperto": usc(110, 40, "b"), "M_circuito": usc(110, 0)}),
    "SeaCore.SteamGenerator.EquivalentPRHRS": ([lin([(0, 60), (0, 100)], ROSSO, 1), ret(-90, 60, 90, -90, NERO, FREDDO), onda(60), serpentina(-50, 50, -70, 40, 6, ROSSO, 1), NOME_SOTTO],
                                               {"ports": q(0, 100), "attivo": ing(-110, 0, "b"), "aperto": usc(110, 40, "b"), "M_circuito": usc(110, -40)}),
    # secondario
    "SeaCore.Secondary.Components.StodolaTurbine": ([lin([(60, 0), (100, 0)], METALLO, 3), turbina(-60, 60, 30, 80), lin([(-100, 80), (-60, 80), (-60, 30)], ROSSO, 1),
                                                     lin([(60, -80), (100, -80)], (128, 128, 255), 1), NOME_SOTTO], {"port_a": fl(-100, 80), "port_b": fl(100, -80), "flange": rot(100, 0)}),
    "SeaCore.Secondary.Components.TwoPhaseTank": ([*SERBATOIO, txt(-150, -120, 150, -160, "%name", BLU)],
                                                  {"ports": fls(-40, 90, 90), "ports_vapore": fls(50, 90, 90), "port_liquido": fl(0, -90), "heatPort": q(-100, 0)}),
    "SeaCore.Secondary.Components.SeawaterCooling": ([lin([(0, 70), (0, 100)], ROSSO, 1), ret(-100, 70, 100, -100, NERO, FREDDO), *[onda(y, colore=BIANCO, sp=1) for y in (30, -15, -60)], NOME_SOTTO],
                                                     {"port": q(0, 100), "m_flow": ing(-110, 40), "T_mare": ing(-110, -40)}),
    "SeaCore.Secondary.Components.TurbineLine": (ICONA_LINEA, PORTE_LINEA),
    "SeaCore.Secondary.Components.FeedwaterSystem": (ICONA_ALIMENTO, PORTE_ALIMENTO),
    # elettrico
    "SeaCore.Electrical.Components.Generator": ([lin([(-100, 0), (-80, 0)], METALLO, 3), lin([(70, 40), (100, 40)], BLU), COPPIA_N, *macchina("G"), NOME_SOPRA],
                                                {"flange": rot(-100, 0), "p": el(100, 40), "n": el(0, -100)}),
    "SeaCore.Electrical.Components.InductionMotor": ([lin([(80, 0), (100, 0)], METALLO, 3), lin([(0, 80), (0, 100)], BLU), COPPIA_N, *macchina("M")],
                                                     {**PN, "flange": rot(100, 0), "acceso": ing(-110, 0, "b")}),
    "SeaCore.Electrical.Components.EmergencyDiesel": ([lin([(0, 80), (0, 100)], BLU), COPPIA_N, *macchina("DG", (255, 225, 170)), NOME_SOTTO], {**PN, "avvio": ing(110, 0, "b")}),
    "SeaCore.Electrical.Components.Battery": ([lin([(0, 60), (0, 100)], BLU), lin([(0, -60), (0, -100)], BLU), ret(-80, 60, 80, -60, NERO, (215, 240, 205), r=10),
                                               *[ret(x, 35, x + 25, -35, (0, 127, 0), (0, 170, 80)) for x in (-60, -25, 10)], lin([(52, 0), (70, 0)]), lin([(61, 9), (61, -9)]), NOME_SOTTO],
                                              {**PN, "P_rif": ing(110, 60), "P_rete": usc(110, 10), "SOC": usc(110, -40)}),
    "SeaCore.Electrical.Components.PowerLoad": ([lin([(0, 60), (0, 100)], BLU), lin([(0, -60), (0, -100)], BLU), ret(-60, 60, 60, -60, NERO, (255, 245, 225)), txt(-45, 35, 45, -35, "P", grassetto=True), NOME_SOTTO],
                                                {**PN, "P_in": ing(110, 0)}),
    # propulsione
    "SeaCore.Propulsion.Components.PropulsionMotor": ([ret(-100, 75, -40, -75, NERO, (230, 230, 250)), lin([(-100, -75), (-40, 75)], NERO), lin([(80, 0), (100, 0)], METALLO, 3),
                                                       ell(-40, 60, 80, -60, NERO, (0, 128, 255)), txt(-15, 35, 55, -35, "M", BIANCO, grassetto=True), NOME_SOTTO],
                                                      {"p": el(-100, 50), "n": el(-100, -50), "asse": rot(100, 0), "w_rif": ing(-60, 110), "limite": ing(0, 110), "tau_rif": ing(40, 110),
                                                       "tau_richiesta": usc(80, 110)}),
    "SeaCore.Propulsion.Components.Propeller": ([*ELICA, NOME_SOTTO], {"asse": rot(-100, 0), "scafo": (100, 0, 10, 10, 0, "tra")}),
    "SeaCore.Propulsion.Components.Hull": ([*SCAFO, NOME_SOTTO], {"flange": (-100, 0, 10, 10, 0, "tra")}),
    # regolazioni e protezioni
    "SeaCore.Controls.TGSpeedController": (blocco("TG speed"), {"w": ing(-110, 50), "correzione": ing(-110, -50), "apertura": usc(110, 0)}),
    "SeaCore.Controls.FrequencyController": (blocco("f"), {"w": ing(-110, 0), "correzione": usc(110, 0)}),
    "SeaCore.Controls.EmergencyLogic": (blocco("Logic"), {"scram": ing(-110, 50, "b"), "f": ing(-110, -50), "scatto_turbine": usc(110, 60, "b"), "emergenza": usc(110, 0, "b"), "avvio_diesel": usc(110, -60, "b")}),
    "SeaCore.Controls.BatteryManagement": (blocco("Levelling"), {"P_carichi": ing(-110, -60), "SOC": ing(-110, 0), "P_rete": ing(-110, 60), "P_rif": usc(110, 0)}),
    "SeaCore.Controls.PIAntiWindup": (blocco("PI aw"), {"e": ing(-110, 0), "y_applicato": ing(0, -110), "y": usc(110, 0)}),
    "SeaCore.Controls.MeanTemperatureController": (blocco("T mean"), {"T_media": ing(-110, 80), "correzione": ing(-110, 48), "carico": ing(-110, 16), "vapore": ing(-110, -16),
                                                                      "potenza": ing(-110, -48), "z_applicato": ing(-110, -80), "z_cmd": usc(110, 0)}),
    "SeaCore.Controls.SuperheatController": (blocco("Superheat"), {"surriscaldamento": ing(-110, 0), "dT_rif": usc(110, 0)}),
    "SeaCore.Controls.Protections": (blocco("Scram"), {"p_prz": ing(-110, 60), "livello_gv": ing(-110, 0), "scatto_turbine": ing(-110, -60, "b"), "scram": usc(110, 0, "b")}),
    "SeaCore.Controls.ProtectionsIPWR": (blocco("Scram"), {"p_prz": ing(-110, 75), "surriscaldamento_gv": ing(-110, 25), "scatto_turbine": ing(-110, -25, "b"), "inibito": ing(-110, -75, "b"), "scram": usc(110, 0, "b")}),
    "SeaCore.Controls.FeedwaterControllerOT": (blocco("Feedwater"), {"p_vapore": ing(-110, 80), "portata_richiesta": ing(-110, 48), "potenza_disponibile": ing(-110, 16),
                                                                     "surriscaldamento": ing(-110, -16), "errore_Tmedia": ing(-110, -48), "seguiPotenza": ing(-110, -80, "b"), "portata_alimento": usc(110, 0)}),
    "SeaCore.Controls.SGLevelController": (blocco("SG level"), {"livello": ing(-110, 50), "portata_vapore": ing(-110, -50), "portata_alimento": usc(110, 0)}),
    "SeaCore.Controls.RodWithdrawalBlock": (blocco("Rod block"), {"z_cmd_in": ing(-110, 0), "n": ing(-40, 110), "z": ing(40, 110), "z_cmd": usc(110, 0)}),
    "SeaCore.Controls.PressureController": (blocco("PRZ p"), {"p": ing(-110, 0), "Q_riscaldatori": usc(110, 50), "apertura_spray": usc(110, -50)}),
    # SeaCoreTP
    "SeaCoreTP.ThermalHydraulics.ShipFlow1DFV": (TUBO, {"infl": fl(-100, 0), "outfl": fl(100, 0), "wall": (0, 50, 40, 10, 0, "dht")}),
    "SeaCoreTP.ThermalHydraulics.ShipFlow1DFV2ph": ([*TUBO, *[ell(x, y, x + 12, y - 12, BIANCO, BIANCO) for x, y in ((-70, 30), (-30, 34), (15, 30), (40, -14), (65, 32), (-45, -14))]],
                                                    {"infl": fl(-100, 0), "outfl": fl(100, 0), "wall": (0, 50, 40, 10, 0, "dht")}),
    "SeaCoreTP.ThermalHydraulics.ShipFlow1DFEM": (TUBO, {"infl": fl(-100, 0), "outfl": fl(100, 0), "wall": (0, 50, 40, 10, 0, "dht")}),
    "SeaCoreTP.Interfaces.HeatPortsDHTNodes": ([ret(-100, 40, 100, -40, NERO, (255, 235, 215)), txt(-90, 25, 90, -25, "MSL / TP"), txt(-150, -70, 150, -110, "%name", BLU)], {"heatPorts": q(0, 50), "DHT_port": (0, -50, 40, 10, 0, "dht")}),
    "SeaCoreTP.ThermalHydraulics.ShipHeader": ([ell(-90, 90, 90, -90, NERO, ACQUA, "Sphere"), txt(-40, 30, 40, -30, "TP", BIANCO), NOME_SOPRA], {"ports": (0, -100, 40, 10, 0, "fl")}),
    "SeaCoreTP.ThermalHydraulics.StaticHead": ([ret(-100, 30, 100, -30, NERO, (225, 238, 255)), txt(-60, 22, 60, -22, "ρ g H"), NOME_SOTTO], {"flangeA": fl(-100, 0), "flangeB": fl(100, 0), "dp": ing(0, 60)}),
    "SeaCoreTP.Interfaces.HeatPortsDHTVolumes": ([ret(-100, 40, 100, -40, NERO, (255, 235, 215)), txt(-90, 25, 90, -25, "MSL / TP"), txt(-150, -70, 150, -110, "%name", BLU)], {"heatPorts": q(0, 50), "DHT_port": (0, -50, 40, 10, 0, "dht")}),
    "SeaCoreTP.Reactor.Core": ([*VASO, *[ret(x, 40, x + 8, -60, CALDO, CALDO) for x in (-38, -21, -4, 13, 30)], *[lin([(x, 85), (x, 20)], NERO, 1.5) for x in (-25.5, 8.5)], NOME_SOTTO],
                               {"port_a": fl(0, -100), "port_b": fl(0, 100), "z_cmd": ing(-110, 60), "scram_manuale": ing(-110, -20, "b"), "rho_esterna_pcm": ing(-110, 20), "P_termica": usc(110, 0)}),
    "SeaCoreTP.Reactor.Components.FuelPower": (blocco("P fuel"), {"cinetica": (0, 100, 10, 10, 0, "r"), "combustibile": (0, -100, 10, 10, 0, "r"), "P_combustibile": ing(-110, 0), "P_fissione": usc(110, 0)}),
    "SeaCoreTP.Reactor.Components.CoolantChannel": (TUBO, {"coolant": (60, -50, 10, 10, 0, "r")}),
    "SeaCoreTP.Primary.IntegralPrimary": ([*ICONA_PRIMARIO, NOME_SOTTO], PORTE_PRIMARIO),
    "SeaCoreTP.Primary.LoopPrimary": ([*ICONA_ANELLI, NOME_SOTTO], PORTE_PRIMARIO),
    "SeaCoreTP.SteamGenerator.UTubeSteamGenerator": ([*ICONA_UTSG, NOME_SOTTO], PORTE_OT),
    "SeaCoreTP.Secondary.TurbineLine": (ICONA_LINEA, PORTE_LINEA),
    "SeaCoreTP.Secondary.FeedwaterSystem": (ICONA_ALIMENTO, PORTE_ALIMENTO),
}

# ---------------------------------------------------------------- schema delle navi: istanza -> (x, y, semilato x, semilato y); semilati negativi = specchiata
MSL = {"Inertia": {"flange_a": rot(-100, 0), "flange_b": rot(100, 0)}, "Ground": {"p": el(0, 100)}, "IdealOpeningSwitch": {"p": el(-100, 0), "n": el(100, 0)},
       "FirstOrder": {"u": ing(-120, 0), "y": usc(110, 0)}, "SlewRateLimiter": {"u": ing(-120, 0), "y": usc(110, 0)},
       "Or": {"u1": ing(-120, 0, "b"), "u2": ing(-120, -80, "b"), "y": usc(110, 0, "b")}, "RealExpression": {"y": usc(110, 0)}, "Constant": {"y": usc(110, 0)},
       "BooleanExpression": {"y": usc(110, 0, "b")}, "BooleanConstant": {"y": usc(110, 0, "b")},
       **{k: {"port_a": fl(-100, 0), "port_b": fl(100, 0), "opening": ing(0, 80)} for k in ("ValveLinear", "ValveIncompressible", "ValveCompressible")},
       "PrescribedHeatFlow": {"Q_flow": ing(-100, 0), "port": q(100, 0)}, "LimPID": {"u_s": ing(-120, 0), "u_m": ing(0, -120), "y": usc(110, 0)}, "Gain": {"u": ing(-120, 0), "y": usc(110, 0)},
       "RotationalEMF": {**{"p": el(0, 100), "n": el(0, -100)}, "flange": rot(100, 0), "support": rot(-100, 0)}, "Resistor": {"p": el(-100, 0), "n": el(100, 0)}, "Fixed": {"flange": rot(0, 0)},
       "ThermalConductor": {"port_a": q(-100, 0), "port_b": q(100, 0)}, "PrescribedTemperature": {"T": ing(-120, 0), "port": q(100, 0)}, "HeatCapacitor": {"port": q(0, -100)},
       "Mass": {"flange_a": (-100, 0, 10, 10, 0, "tra"), "flange_b": (100, 0, 10, 10, 0, "tra")}, "Force": {"flange": (100, 0, 10, 10, 0, "tra")},
       "Feedback": {"u1": ing(-80, 0), "u2": ing(0, -80), "y": usc(90, 0)}, "TransferFunction": {"u": ing(-120, 0), "y": usc(110, 0)},
       "Torque": {"flange": rot(100, 0)}, "IdealClosingSwitch": {"p": el(-100, 0), "n": el(100, 0)}}
_valvola = {"inlet": fl(-100, 0), "outlet": fl(100, 0), "theta": ing(0, 80)}
MSL |= {"PressDrop": {"inlet": fl(-100, 0), "outlet": fl(100, 0)}, "ValveLiq": _valvola, "ValveVap": _valvola,
        "SteamTurbineStodola": {"inlet": fl(-80, 80), "outlet": fl(80, 80), "shaft_a": rot(-66, 0), "shaft_b": rot(64, 0)},
        "MetalTubeFV": {"int": (0, 30, 40, 10, 0, "dht"), "ext": (0, -31, 40, 11, 0, "dht")},
        "NeutronicKinetics": {"CRin": ing(-90, 70), "coolant": (-90, -90, 10, 10, 0, "r"), "fuel": (0, -90, 10, 10, 0, "r"), "S_ext": ing(-90, 10)},
        "CoolantChannel": {"infl": fl(-100, 0), "outfl": fl(100, 0), "wall": (0, 50, 40, 10, 0, "dht"), "coolant": (60, -50, 10, 10, 0, "r")}, "FuelPower": CLASSI["SeaCoreTP.Reactor.Components.FuelPower"][1]}
MSL |= {"StaticHead": {"flangeA": fl(-100, 0), "flangeB": fl(100, 0)}, "Header": {"inlet": fl(-101, 0), "outlet": fl(100, 0)},
        **{k: {"infl": fl(-100, 0), "outfl": fl(100, 0), "wall": (0, 50, 40, 10, 0, "dht")} for k in ("Flow1DFV", "Flow1DFV2ph", "Flow1DFEM")}}
MSL["BaseClasses.Fuel"] = {"coolant": (-119, 0, 7, 50, 0, "dht"), "fission": (0, 118, 10, 10, 0, "r")}
BUS, MASSA = -60, -130      # quote del quadro e del ritorno comune nello schema
POSTI_COMUNI = {
    "system": (-535, 230, 12, 12), "nave": (-495, 230, 16, 16), "primario": (-300, 10, 50, 60), "gv": (-150, 0, 35, 50),
    "linea": (-40, 30, 50, 50), "alimento": (-40, -110, 50, 45), "m_mare": (-55, 165, 8, 8), "T_mare": (-55, 195, 8, 8),
    "rotore": (40, 30, 15, 15), "gen": (90, 30, 20, 20), "interruttoreTG": (133, 38, 10, 10), "massa": (440, -142, 8, 8),
    "hotel": (195, -100, 15, 15), "ausiliari": (245, -100, 15, 15), "diesel": (295, -100, 15, 15), "batteria": (345, -100, 15, 15),
    "gestioneBatteria": (400, -100, 15, 15), "P_da_livellare": (350, -170, 12, 8), "P_hotel_attuale": (193, -170, 12, 8),
    "P_ausiliari": (243, -170, 12, 8), "logica": (293, -170, 13, 13), "motore": (230, 30, 20, 20), "asse": (285, 30, 12, 12),
    "elica": (325, 30, 14, 14), "scafo": (395, 30, 35, 35), "chiusuraRapida": (60, 165, -9, 9), "comandoArresto": (95, 165, -10, 8),
    "regVelocita": (20, 120, -14, 14), "regFrequenza": (75, 113, -14, 14), "gestionePotenza": (270, 105, -14, 9),
    "rampaTG": (270, 145, -9, 9), "limiteTG": (315, 145, -12, 8), "rampaEmergenza": (270, 180, -9, 9), "comandoEmergenza": (315, 180, -12, 8),
    "regBarre": (-230, 150, -24, 24), "bloccoEstrazione": (-300, 150, -14, 14), "T_media": (-155, 205, -12, 8),
    "regPressione": (-430, 46, 22, 22), "scram": (-425, -14, 11, 11), "pompe": (-420, -38, 12, 7), "protezioni": (-490, -70, 18, 18),
    "scattoTurbine": (-540, -60, 8, 8)}
POSTI = {
    "IPWRShip": {**POSTI_COMUNI, "scattoTurbine": (-540, -56, 8, 8), "collettore": (-185, -110, 10, 10, 90), "mfiv": (-115, -110, -10, -10), "comandoMFIV": (-185, -170, 12, 8),
                 "manovraMFIV": (-145, -170, 9, 9), "prhrsEq": (-225, -120, 14, 14), "prhrs": (-225, -170, 14, 14), "segnalePRHRS": (-284, -125, 12, 8),
                 "regAlimento": (50, -110, -20, 20), "erroreTmedia": (45, -170, 12, 8), "regSurriscaldamento": (-155, 168, -13, 13), "surriscaldamento": (-110, 168, -12, 8),
                 "vaporeRel": (-155, 138, -12, 7), "potenzaRel": (-155, 118, -12, 7), "tgScattato": (-540, -84, 8, 8)},
    "LoopPWRShip": {**POSTI_COMUNI, "regLivello": (50, -110, -18, 18), "filtroCarico": (-155, 155, -10, 10), "caricoTurbine": (-110, 155, -12, 8),
                    "scattoTurbine": (-540, -81, 8, 8)}}
ORDINE_LOOP = {"T_media": (-155, 190, -12, 8)}
POSTI["LoopPWRShip"].update(ORDINE_LOOP)
NAVE_INGRESSI = {"w_asse_rif": (218, 235, 10, 10, -90), "scram_manuale": (-495, -14, 10, 10, 0)}
# percorsi: tratti ('x', quota) orizzontali fino a x, ('y', quota) verticali fino a y; senza voce: gomito a meta'
_quadro = [("y", BUS), ("x", 195)]
VIA = {
    ("interruttoreTG.n", "hotel.p"): [("x", 155), ("y", BUS), ("x", 195)], ("motore.p", "hotel.p"): [("x", 180), ("y", BUS), ("x", 195)],
    ("gen.n", "massa.p"): [("y", MASSA), ("x", 440)], ("motore.n", "massa.p"): [("x", 168), ("y", MASSA), ("x", 440)],
    **{(f"{k}.p", "hotel.p"): _quadro for k in ("diesel", "ausiliari", "batteria")},
    **{(f"{k}.n", "massa.p"): [("y", MASSA), ("x", 440)] for k in ("diesel", "ausiliari", "batteria", "hotel")},
    ("P_hotel_attuale.y", "hotel.P_in"): [("x", 219)], ("P_ausiliari.y", "ausiliari.P_in"): [("x", 269)], ("logica.avvio_diesel", "diesel.avvio"): [("x", 319)],
    ("P_da_livellare.y", "gestioneBatteria.P_carichi"): [("x", 376)], ("gestioneBatteria.P_rif", "batteria.P_rif"): [("x", 425), ("y", -76), ("x", 368)],
    ("motore.tau_richiesta", "motore.tau_rif"): [("y", 60), ("x", 238)], ("gestionePotenza.y", "motore.limite"): [("x", 230)], ("w_asse_rif", "motore.w_rif"): [],
    ("m_mare.y", "linea.m_mare"): [("x", -25)], ("T_mare.y", "linea.T_mare"): [("x", -5)], ("gv.port_vapore", "linea.port_vapore"): [("y", 60)],
    ("linea.port_condensa", "alimento.port_condensa"): [], ("regFrequenza.correzione", "regVelocita.correzione"): [],
    ("primario.heatPorts_gv1", "gv.heatPorts_primario"): [("x", -215)], ("primario.heatPorts_gv2", "gv.heatPorts_primario"): [("x", -215)],
    ("gv.heatPorts_primario", "primario.heatPorts_gv1"): [("x", -215)], ("gv.heatPorts_primario", "primario.heatPorts_gv2"): [("x", -215)],
    ("primario.heatPorts_gv1", "prhrsEq.ports"): [("x", -225)], ("primario.heatPorts_gv2", "prhrsEq.ports"): [("x", -225)],
    ("bloccoEstrazione.z_cmd", "primario.z_cmd"): [("x", -375)], ("regBarre.z_cmd", "primario.z_cmd"): [("x", -270), ("y", 180), ("x", -375)],
    ("bloccoEstrazione.z_cmd", "regBarre.z_applicato"): [("x", -325), ("y", 112), ("x", -196)], ("regBarre.z_cmd", "regBarre.z_applicato"): [("x", -262), ("y", 118), ("x", -199)],
    ("T_media.y", "regBarre.T_media"): [("x", -184)], ("regSurriscaldamento.dT_rif", "regBarre.correzione"): [("x", -178)],
    ("vaporeRel.y", "regBarre.vapore"): [("x", -178)], ("potenzaRel.y", "regBarre.potenza"): [("x", -186)], ("filtroCarico.y", "regBarre.carico"): [("x", -180)],
    ("scram.y", "primario.scram_manuale"): [], ("protezioni.scram", "scram.u2"): [("x", -452)], ("pompe.y", "primario.pompa_accesa"): [],
    ("collettore.ports", "gv.port_alimento"): [("x", -150)], ("mfiv.port_b", "collettore.ports"): [], ("alimento.port_alimento", "mfiv.port_a"): [],
    ("alimento.port_alimento", "gv.port_alimento"): [("x", -150)], ("manovraMFIV.y", "mfiv.opening"): [("x", -115)],
    ("gv.port_vapore", "prhrs.port_vapore"): [("y", 60), ("x", -200), ("y", -140), ("x", -225)], ("prhrs.port_ritorno", "collettore.ports"): [("x", -165)],
    ("segnalePRHRS.y", "prhrs.attivo"): [("x", -255)], ("erroreTmedia.y", "regAlimento.errore_Tmedia"): [("x", 80)],
    ("regLivello.portata_alimento", "alimento.portata_richiesta"): [], ("comandoArresto.y", "chiusuraRapida.u"): []}


def _schema_sfondo(nave):
    """Riquadri dei sottosistemi, quadro e segnali definiti da equazioni (tratteggiati)."""
    def zona(x1, y1, x2, y2, s, f):
        return [f"Rectangle({ext(x1, y1, x2, y2)}, lineColor={c(f)}, fillColor={c(f)}, fillPattern=FillPattern.Solid, radius=8)",
                txt(x1 + 6, y1 - 3, x1 + 6 + 5 * len(s), y1 - 14, s, (70, 70, 70), grassetto=True)]
    trat = [([(6, 120), (-70, 120), (-70, 91)], "r")]
    if nave == "IPWRShip":
        trat.append(([(28, -110), (21, -110)], "r"))
    ipwr = nave == "IPWRShip"
    return [*zona(-555, 92, -245, -85 if ipwr else -95, "Reactor and primary" if ipwr else "Reactor and two loops", (255, 240, 230)),
            *zona(-200 if ipwr else -240, 92, 12, -195, "SGs and steam cycle (x2)", (232, 243, 255)),
            *(zona(-305, -90, -205, -195, "Decay heat", (232, 243, 255)) if ipwr else []),
            *zona(148, -38, 452, -195, "Switchboard and loads", (238, 238, 252)), *zona(20, 92, 142, -38, "Turbogenerators (x2)", (238, 238, 252)),
            *zona(20, -44, 142, -195, "Feedwater control (x2)", (246, 246, 246)), *zona(162, 92, 452, -18, "Propulsion", (233, 246, 233)),
            *zona(-395, 250, -85, 100, "Reactor control", (246, 246, 246)), *zona(-78, 250, 142, 100, "Turbine control", (246, 246, 246)),
            *zona(244, 218, 452, 94, "Power management", (246, 246, 246)),
            lin([(150, BUS), (350, BUS)], BLU, 2), *[lin(p, TIPI[k], 0.25, stile="Dash") for p, k in trat]]


ICONA_NAVE = [ret(-100, 100, 100, -100, NERO, BIANCO), *SCAFO, ell(-10, -8, 14, -32, NERO, (255, 240, 120))]
NAVI = {"SeaCore.Plant.IPWRShip": [*ICONA_NAVE, txt(-90, 90, 90, 60, "iPWR"), NOME_SOTTO], "SeaCore.Plant.LoopPWRShip": [*ICONA_NAVE, txt(-90, 90, 90, 60, "2-loop PWR"), NOME_SOTTO]}


def placement(x, y, hx, hy, r=0, icona=None):
    def tr(x, y, hx, hy, r):
        return f"{ext(-hx, -hy, hx, hy)}, rotation={r}, origin={{{x:g},{y:g}}}" if r else ext(x - hx, y - hy, x + hx, y + hy)
    s = f"transformation({tr(x, y, hx, hy, r)})"
    return f"Placement({s}" + (f", iconTransformation({tr(*icona)})" if icona else "") + ")"


def percorso(a, b, via):
    """Spezzata ortogonale da a a b con i tratti via; l'ultimo tratto arriva a b cambiando prima la direzione lasciata libera."""
    p = [a]
    if via is None:
        via = [] if abs(a[0] - b[0]) < 1e-6 or abs(a[1] - b[1]) < 1e-6 else [("x", (a[0] + b[0]) / 2)]
    for asse, v in via:
        p.append((v, p[-1][1]) if asse == "x" else (p[-1][0], v))
    u = p[-1]
    if abs(u[0] - b[0]) > 1e-6 and abs(u[1] - b[1]) > 1e-6:
        p.append((u[0], b[1]) if via and via[-1][0] == "x" else (b[0], u[1]))
    p.append(b)
    q_ = [p[0]]
    for z in p[1:]:
        if abs(z[0] - q_[-1][0]) > 1e-6 or abs(z[1] - q_[-1][1]) > 1e-6:
            q_.append(z)
    return q_


def tipo_istanze(t):
    m, out = maschera(t), {}
    for s, e in istruzioni(m):
        n = nome_istanza(m[s:e])
        if n:
            out[n] = re.match(r"\s*" + PREFISSI + r"([\w.]+)", m[s:e])[1]
    return out


def grafica_nave(classe, t):
    corta = classe.split(".")[-1]
    posti, tipi = POSTI[corta], tipo_istanze(t)
    g = {k: [[placement(*v)]] for k, v in posti.items() if k in tipi}
    for k, v in NAVE_INGRESSI.items():
        g[k] = [[placement(*v, icona=PORTE_NAVE[k][:5])]]

    def porta(ref):
        if "." not in ref:
            return NAVE_INGRESSI[ref][:2], TIPI[PORTE_NAVE[ref][5]]
        n, pt = ref.split(".")
        tp = tipi[n]
        porte = PORTE_OT if tp == "SGModule" else CLASSI[tp][1] if tp in CLASSI else MSL[tp.split(".")[-1]]
        x, y, *_, k = porte[pt]
        cx, cy, hx, hy, *r = posti[n]
        x, y = x * hx / 100, y * hy / 100
        if r and r[0] == 90:
            x, y = -y, x
        return (round(cx + x, 2), round(cy + y, 2)), TIPI[k]
    m = maschera(t)
    for s, e in istruzioni(m):
        k = chiave_connect(m[s:e])
        if k is None or any(r.split(".")[0].endswith("_int") for r in k):
            continue
        (a, col), (b, _) = porta(k[0]), porta(k[1])
        g.setdefault(k, []).append([lin(percorso(a, b, VIA.get(k)), col, 0.5 if col in (ACQUA, ROSSO, BLU, NERO) else 0.25)])
    g["classe"] = [[f"Icon(coordinateSystem(preserveAspectRatio=true, {ext(-100, -100, 100, 100)}), graphics={{" + ",\n      ".join(NAVI[classe]) + "})",
                    f"\n    Diagram(coordinateSystem(preserveAspectRatio=true, {ext(-560, -200, 460, 255)}), graphics={{" + ",\n      ".join(_schema_sfondo(corta)) + "})"]]
    return g


def porte_tipo(tp):
    """Porte di una classe usata in uno schema: tabella delle icone, poi quella delle librerie esterne."""
    if tp in CLASSI:
        return CLASSI[tp][1]
    return MSL.get(".".join(tp.split(".")[-2:])) or MSL[tp.split(".")[-1]]


def collegamenti(classe, t):
    """Collegamenti disegnati nello schema interno: [(chiave, punti, colore)]."""
    d, tipi, m, out = SCHEMI[classe], tipo_istanze(t), maschera(t), []
    proprie = CLASSI[classe][1] if classe in CLASSI else PORTE_OT

    def porta(ref):
        if "." not in ref:
            k = proprie[ref][5] if ref in proprie else "r"
            x, y, *_ = d.get("porte", {}).get(ref, proprie.get(ref))
            return (x, y), TIPI[k]
        n, pt = ref.split(".")
        x, y, *_, k = porte_tipo(tipi[n])[pt]
        cx, cy, hx, hy, *rr = d["posti"][n]
        x, y = ruota(x * hx / 100, y * hy / 100, rr[0] if rr else 0)
        return (round(cx + x, 2), round(cy + y, 2)), TIPI[k]

    def via(k):
        for a in (k[0], k[0].split(".")[0] + ".*"):
            for b in (k[1], k[1].split(".")[0] + ".*"):
                if (a, b) in d["via"]:
                    return d["via"][a, b]
        return None
    for s, e in istruzioni(m):
        k = chiave_connect(m[s:e])
        if k and not d.get("icona"):        # componenti elementari: solo connettori condizionali, non disegnati
            (a, col), (b, _) = porta(k[0]), porta(k[1])
            out.append((k, percorso(a, b, via(k)), col))
    return out


def grafica_schema(classe, t):
    """Schema interno di un componente composto: posizioni delle istanze, porte sul bordo, collegamenti e riquadri."""
    d, tipi = SCHEMI[classe], tipo_istanze(t)
    g = {k: [[placement(*v)]] for k, v in d["posti"].items() if k in tipi}
    proprie = CLASSI[classe][1] if classe in CLASSI else {}
    for k, (x, y, *r) in d.get("porte", {}).items():
        if k in proprie:
            g[k] = [[placement(x, y, *proprie[k][2:4], r[0] if r else 0 if proprie[k][5] in "rb" else proprie[k][4], icona=proprie[k][:5])]]
        elif k in tipi:         # connettore interno
            g[k] = [[placement(x, y, r[1], r[1], r[0])]]
    for k, p, col in collegamenti(classe, t):
        g.setdefault(k, []).append([lin(p, col, 0.5 if col in (ACQUA, ROSSO, BLU, NERO) else 0.25)])
    forme = []
    for x1, y1, x2, y2, s, f in d.get("zone", []):
        forme.append(ret(x1, y1, x2, y2, f, f, r=8))
        if s:
            forme.append(txt(x1 + 4, y1 - 2, x1 + 4 + 5 * len(s), y1 - 13, s, (70, 70, 70), grassetto=True))
    if d.get("icona"):
        forme += [x for x in CLASSI[classe][0] if "%name" not in x]
    forme += [ell(x - 8, y + 8, x + 8, y - 8, (0, 0, 127)) for x, y in d.get("cerchi", [])] + [txt(x - 6, y + 7, x + 6, y - 7, "+", (0, 0, 127)) for x, y in d.get("cerchi", [])]
    forme += [txt(x1, y1, x2, y2, s, (0, 0, 127) if grassetto else NERO, grassetto=grassetto)[:-1] + ", horizontalAlignment=TextAlignment.Left)" for x1, y1, x2, y2, s, grassetto in d.get("righe", [])]
    forme += [txt(*z) for z in d.get("testi", [])] + [lin(p, TIPI["r"], 0.25, stile="Dash") for p in d.get("tratteggi", [])]
    g["classe"] = [[f"Diagram(coordinateSystem(preserveAspectRatio=true, {ext(*d['bordi'])})" + (f", graphics={{" + ",\n      ".join(forme) + "}" if forme else "") + ")"]]
    return g


def grafica_classe(classe, t=""):
    g = {}
    if classe in CLASSI:
        forme, porte = CLASSI[classe]
        g = {k: [[placement(*v[:5])]] for k, v in porte.items()}
        g["classe"] = [[f"Icon(coordinateSystem(preserveAspectRatio=true, {ext(-100, -100, 100, 100)}), graphics={{" + ",\n      ".join(forme) + "})"]]
    if classe in SCHEMI:
        s = grafica_schema(classe, t)
        if g:
            s["classe"][0][0] = "\n    " + s["classe"][0][0]
            s["classe"] = [g["classe"][0] + s["classe"][0]]
        g |= s
    return g


def main() -> int:
    arg = sys.argv[1:]
    rifai, controlla = "--rifai" in arg, "--controlla" in arg
    scelte = [a for a in arg if not a.startswith("--")]
    errori = scritti = 0
    classi = [k for k in dict.fromkeys([*CLASSI, *SCHEMI, *NAVI]) if (SRC / (k.replace(".", "/") + ".mo")).exists()]
    for classe in classi:
        if scelte and classe.split(".")[-1] not in scelte and classe not in scelte:
            continue
        f = SRC / (classe.replace(".", "/") + ".mo")
        t = f.read_text()
        base, gia = estrai(t)
        g = grafica_nave(classe, base) if classe in NAVI else grafica_classe(classe, base)
        if controlla:
            manca = [k for k in g if k not in gia]
            if manca:
                errori += 1
                print(f"{classe}: senza grafica {manca}")
            continue
        if gia and not rifai:
            continue
        nuovo = inserisci(base, g)
        if togli(nuovo) != base:
            raise SystemExit(f"{classe}: togliendo la grafica non si ritorna al testo di partenza")
        if nuovo != t:
            data = f.stat()         # il codice non cambia: la data resta, cosi' SIM_RIUSA non scarta le simulazioni
            f.write_text(nuovo)
            os.utime(f, ns=(data.st_atime_ns, data.st_mtime_ns))
            scritti += 1
    if controlla:
        print("FAIL" if errori else f"PASS: grafica presente in {len(classi)} classi")
        return 1 if errori else 0
    print(f"{scritti} file scritti")
    return 0


if __name__ == "__main__":
    sys.exit(main())
