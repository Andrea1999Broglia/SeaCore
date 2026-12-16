"""Schemi interni dei componenti composti (primari, anello, nocciolo, GV, linea della turbina, alimento, generatore, diesel).

Tabella usata da grafica.py: per ogni classe i bordi dello schema, la posizione delle istanze e delle porte e, dove il gomito
a meta' non basta, il percorso dei collegamenti. Anteprima senza OMEdit: python3 scripts/grafica_schemi.py [cartella]   (PNG in build/figure/schemi/).

Istanza: (x, y, semilato x, semilato y[, rotazione]); semilato negativo = specchiata. Porta: (x, y[, rotazione]).
Percorso: tratti ('x', quota) orizzontali fino a x e ('y', quota) verticali fino a y. Il punto di collegamento di un volume e' sul
bordo: il volume sta di fianco al nodo in cui si incontrano i tubi.
"""
from math import cos, radians, sin

V = 11      # semilato dei volumi (nodi)


def nodo(x, y, lato):
    """Volume di fianco al nodo (x, y): lato = da che parte sta il volume (s sopra, g sotto, d destra, i sinistra)."""
    dx, dy, r = {"s": (0, V, 0), "g": (0, -V, 180), "d": (V, 0, -90), "i": (-V, 0, 90)}[lato]
    return (x + dx, y + dy, V, V, r)


def ruota(x, y, r):
    a = radians(r)
    return x * cos(a) - y * sin(a), x * sin(a) + y * cos(a)


_IPWR = {
    "bordi": (-220, -220, 220, 220),
    "posti": {"plenumInf": nodo(-60, -175, "i"), "nocciolo": (-60, -115, 24, 28), "camino": (-60, -30, 34, 14, 90), "plenumSup": nodo(-60, 50, "i"),
              "piastra": (-60, 85, 14, 10, 90), "pressurizzatore": (-60, 140, 22, 30), "valvolaSpray": (35, 115, 9, 9, 90),
              "gv": (120, 10, 34, 16, -90), "aspirazione": (120, -60, 16, 11, -90), "collettoreAsp": nodo(120, -100, "d"), "pompa": (80, -100, -15, -15),
              "motore": (80, -150, 14, 14, 90), "collettoreMand": nodo(35, -100, "i"), "downcomer": (35, -140, 18, 11, -90)},
    "porte": {"Q_riscaldatori": (-230, 122), "apertura_spray": (100, 230, -90), "z_cmd": (-230, -98.2), "scram_manuale": (-230, -120.6), "pompa_accesa": (80, -230, 90),
              "heatPorts_gv1": (220, 45), "heatPorts_gv2": (220, -25)},
    "via": {("collettoreMand.*", "valvolaSpray.*"): [], ("valvolaSpray.*", "pressurizzatore.port_spray"): [("y", 190), ("x", -60)], ("plenumSup.*", "gv.port_a"): [("x", 120)],
            ("downcomer.*", "plenumInf.*"): [("y", -175)], ("apertura_spray", "valvolaSpray.*"): [("y", 115)], ("collettoreMand.*", "downcomer.*"): [],
            ("heatPorts_gv1", "gv.heatPorts"): [("x", 180)], ("heatPorts_gv2", "gv.heatPorts"): [("x", 180)]},
    "zone": [(-120, 205, 160, -205, "Reactor vessel (integral)", (255, 240, 230))]}

_ANELLI = {
    "bordi": (-220, -200, 220, 220),
    "posti": {"plenumSup": nodo(0, 44, "s"), "nocciolo": (0, -70, 22, 26), "plenumInf": nodo(0, -140, "i"), "anelloIngresso": nodo(45, -4, "s"), "downcomer": (45, -75, 30, 12, -90),
              "anello1": (135, 20, 40, 40), "anello2": (-135, 20, -40, 40), "surgeLine": (135, 95, 16, 10, 90), "pressurizzatore": (135, 150, -20, 27),
              "valvolaSpray": (72, 105, 9, 9, 90)},
    "porte": {"Q_riscaldatori": (230, 134, 180), "apertura_spray": (25, 230, -90), "z_cmd": (-230, -54.4), "scram_manuale": (-230, -75.2), "pompa_accesa": (0, -210, 90),
              "heatPorts_gv1": (220, 20), "heatPorts_gv2": (-220, 20)},
    "via": {("anelloIngresso.*", "valvolaSpray.*"): [("x", 72)], ("valvolaSpray.*", "pressurizzatore.port_spray"): [("y", 198), ("x", 135)], ("plenumInf.*", "nocciolo.port_a"): [],
            ("downcomer.*", "plenumInf.*"): [("y", -140)], ("plenumSup.*", "anello1.port_a"): [], ("plenumSup.*", "anello2.port_a"): [], ("apertura_spray", "valvolaSpray.*"): [("y", 105)],
            ("pompa_accesa", "anello1.pompa_accesa"): [("y", -180), ("x", 127)], ("pompa_accesa", "anello2.pompa_accesa"): [("y", -180), ("x", -127)]},
    "zone": [(-58, 80, 82, -168, "Vessel", (255, 240, 230))]}

_ANELLO = {
    "bordi": (-220, -180, 220, 180),
    "posti": {"gambaCalda1": (-140, 50, 24, 12), "giunzione": nodo(-70, 50, "g"), "gambaCalda2": (0, 50, 24, 12), "gvSalita": (70, 100, 26, -12, 90), "gvDiscesa": (120, 100, 26, 12, -90),
              "gambaFredda1": (80, -70, -24, 12), "pompa": (0, -70, -20, -20), "motore": (0, -130, 14, 14, 90), "gambaFredda2": (-90, -70, -24, 12)},
    "porte": {"port_a": (-220, 50), "port_b": (-220, -70), "port_surge": (-70, 180), "heatPorts_gv": (220, 100), "pompa_accesa": (0, -190, 90)},
    "via": {("gambaCalda2.port_b", "gvSalita.port_a"): [("x", 70)], ("gvSalita.port_b", "gvDiscesa.port_a"): [("y", 142), ("x", 120)], ("gvDiscesa.port_b", "gambaFredda1.port_a"): [("y", -70)],
            ("giunzione.ports", "port_surge"): [], ("heatPorts_gv", "gvSalita.heatPorts"): [("x", 180), ("y", 158), ("x", 95), ("y", 100)], ("heatPorts_gv", "gvDiscesa.heatPorts"): []},
    "zone": [(50, 172, 165, 60, "SG tubes", (232, 243, 255))]}

_LINEA = {
    "bordi": (-220, -200, 220, 200),
    "posti": {"valvola": (-165, 100, 11, 11), "cassa": nodo(-130, 100, "s"), "ap": (-92, 60, 24, 24), "separatore": (-35, 0, 22, 18), "bp1": (30, 60, 22, 22), "crossover": nodo(68, 30, "g"),
              "bp2": (118, 60, 24, 24), "spillamentoPre": (0, -70, 10, 10, -90), "aperto": (30, -70, -8, 8), "spillamentoDea": (68, -70, 10, -10, -90), "bypass": (0, 150, 11, 11),
              "condensatore": (145, -70, -26, 20), "mare": (192, -118, -14, 14)},
    "porte": {"port_vapore": (-220, 100), "apertura": (-165, 210, -90), "apertura_bypass": (0, 210, -90), "flange": (220, 60), "m_mare": (230, -95, 180), "T_mare": (230, -140, 180),
              "port_drenaggio": (-35, -200), "port_spillamento_pre": (0, -200), "port_spillamento_dea": (68, -200), "port_condensa": (145, -200)},
    "via": {("port_vapore", "bypass.*"): [("x", -195), ("y", 150)], ("bypass.*", "condensatore.ports"): [("x", 180), ("y", -30), ("x", 155.4)], ("cassa.*", "ap.*"): [("x", -120)],
            ("ap.*", "separatore.ports"): [("x", -43.8)], ("separatore.ports_vapore", "bp1.*"): [("y", 77.6)], ("separatore.ports_vapore", "spillamentoPre.*"): [("y", 28), ("x", 0)],
            ("bp1.*", "crossover.*"): [("x", 68)], ("crossover.*", "bp2.*"): [("y", 79.2)], ("crossover.*", "spillamentoDea.*"): [("x", 92), ("y", -30), ("x", 68)],
            ("aperto.y", "spillamentoPre.*"): [], ("aperto.y", "spillamentoDea.*"): [("y", -90), ("x", 45), ("y", -70)], ("bp2.*", "condensatore.ports"): [("y", -10), ("x", 155.4)],
            ("condensatore.heatPort", "mare.port"): [("x", 192)], ("ap.flange", "flange"): [], ("bp1.flange", "flange"): [], ("bp2.flange", "flange"): []},
    "zone": [(-120, 92, 150, 34, "", (246, 246, 246))]}

_ALIMENTO = {
    "bordi": (-220, -200, 220, 200),
    "posti": {"pompaCondensa": (140, 80, -16, 16), "motoreCondensa": (140, 125, 13, 13, -90), "valvolaCondensa": (90, 80, -10, 10), "aperturaCondensa": (90, 120, 14, 9, -90),
              "degasatore": (36, 10, 34, 26), "pompaAlimento": (-5, -60, -16, -16), "motoreAlimento": (-5, -108, 13, 13, 90), "motoriAccesi": (60, -135, -8, 8),
              "tubiPreriscaldatore": (-95, -60, -26, 14), "mantello": (-95, 30, 28, 20), "ricircolo": (-30, -28, 9, 9), "valvolaAlimento": (-165, -60, -10, -10),
              "pidAlimento": (-120, -125, -12, 12), "portataRichiestaRel": (-60, -125, -9, 9), "portataMisurataRel": (-80, -165, -14, 9)},
    "porte": {"port_condensa": (180, 200), "port_spillamento_dea": (22.4, 200), "ports_drenaggi": (-20, 200), "port_spillamento_pre": (-106.2, 200), "port_alimento": (-220, -60),
              "portata_richiesta": (230, -180, 180)},
    "via": {("port_condensa", "pompaCondensa.port_a"): [("y", 80)], ("valvolaCondensa.*", "degasatore.ports"): [("x", 22.4)], ("ports_drenaggi", "degasatore.ports"): [("y", 100), ("x", 22.4)],
            ("mantello.port_liquido", "degasatore.ports"): [("y", -8), ("x", -30), ("y", 60), ("x", 22.4)], ("degasatore.port_liquido", "pompaAlimento.port_a"): [("y", -60)],
            ("pompaAlimento.port_b", "tubiPreriscaldatore.port_a"): [], ("pompaAlimento.port_b", "ricircolo.*"): [("x", -50), ("y", -28)], ("ricircolo.*", "degasatore.ports"): [("x", -12), ("y", 60), ("x", 22.4)],
            ("tubiPreriscaldatore.heatPorts", "mantello.heatPort"): [("y", -30), ("x", -145), ("y", 30)], ("motoriAccesi.y", "motoreCondensa.acceso"): [("y", -155), ("x", 200), ("y", 150), ("x", 140)],
            ("motoriAccesi.y", "motoreAlimento.acceso"): [("x", -5)], ("portata_richiesta", "portataRichiestaRel.u"): [("x", -35), ("y", -125)],
            ("portataMisurataRel.y", "pidAlimento.u_m"): [("x", -120)], ("pidAlimento.y", "valvolaAlimento.*"): [("x", -165)]},
    "zone": [(-155, 62, -50, -85, "Feedwater heater", (232, 243, 255))]}

_NOCCIOLO = {
    "bordi": (-220, -200, 220, 200),
    "posti": {"refrigerante": (140, 0, 60, 20, 90), "combustibile": (60, 0, 22, 22), "riscaldamentoDiretto": (60, 70, 13, 13), "decadimento": (0, 40, 16, 16), "cinetica": (-65, 40, 18, 18),
              "xeno": (-65, 100, -15, 15), "samarioPromezio": (-65, 150, -15, 15), "retroazioni": (-65, -25, -16, 16), "barre": (-140, -90, 17, 17), "protezioni": (-140, -150, 17, 17)},
    "porte": {"port_a": (140, -200), "port_b": (140, 200), "z_cmd": (-230, -90), "scram_manuale": (-230, -150), "P_termica": (230, 40), "rho_Sm": (-115, 150, 180, 5)},
    "via": {("cinetica.n", "samarioPromezio.n"): [("x", -30), ("y", 150)], ("cinetica.n", "xeno.n"): [("x", -30), ("y", 100)], ("riscaldamentoDiretto.port", "refrigerante.heatPorts"): [("x", 105), ("y", 0)],
            ("protezioni.scram", "barre.scram"): [("x", -112), ("y", -118), ("x", -140)], ("cinetica.n", "decadimento.n"): []},
    # segnali scritti come equazioni: reattivita' totale, potenza, temperature delle retroazioni, grandezze delle protezioni
    "tratteggi": [[(-81, 100), (-100, 100), (-100, 40), (-85, 40)], [(-110, 150), (-100, 150), (-100, 100)], [(-83, -25), (-100, -25), (-100, 40)], [(-121, -90), (-100, -90), (-100, -25)],
                  [(18, 40), (28, 40), (28, 0), (36, 0)], [(28, 40), (28, 70), (47, 70)], [(28, 40), (200, 40), (220, 40)], [(84, -13), (94, -13), (94, -30), (-47, -30)],
                  [(130, -172), (-140, -172), (-140, -169)]],
    "zone": [(-110, 185, 22, -55, "Neutronics", (232, 240, 255)), (30, 100, 175, -100, "Fuel and coolant", (255, 240, 230)), (-175, -48, -90, -185, "Rods and scram", (246, 246, 246))]}


_B100 = (-100, -100, 100, 100)
_TUBI = {("port_alimento", "tubi.*"): [("y", -80), ("x", 30)], ("tubi.*", "port_vapore"): [("y", 80), ("x", 0)]}
SCHEMI = {
    "SeaCore.Primary.IntegralPrimary": _IPWR, "SeaCore.Primary.LoopPrimary": _ANELLI, "SeaCore.Primary.Components.Loop": _ANELLO, "SeaCore.Reactor.Core": _NOCCIOLO,
    "SeaCore.Secondary.Components.TurbineLine": _LINEA, "SeaCore.Secondary.Components.FeedwaterSystem": _ALIMENTO,
    "SeaCore.SteamGenerator.HelicalSteamGenerator": {"bordi": _B100, "posti": {"parete": (-35, 0, 45, 25, 90), "tubi": (30, 0, 60, 22, 90)}, "via": _TUBI},
    "SeaCore.SteamGenerator.HelicalSteamGeneratorQS": {
        "bordi": _B100, "posti": {"nave": (-78, 78, 11, 11), "parete": (-40, 0, 45, 25, 90), "verso_fluido": (10, 0, -12, 12)}, "via": {},
        "zone": [(30, 70, 90, -70, "", (232, 243, 255))], "testi": [(32, 35, 88, -35, "quasi-static\\nmarch\\n(equations)")], "tratteggi": [[(0, -90), (0, -80), (60, -80), (60, -70)], [(60, 70), (60, 80), (0, 80), (0, 90)], [(30, 0), (22, 0)]]},
    "SeaCore.SteamGenerator.UTubeSteamGenerator": {"bordi": _B100, "posti": {"parete": (-45, 0, 35, 22, 90), "secondario": (30, 10, 38, 42)},
                                                   "via": {("parete.heatPorts_b", "secondario.heatPorts"): [("x", -25), ("y", -55), ("x", 30)], ("port_alimento", "secondario.port_alimento"): [("y", -75), ("x", -15), ("y", 10)],
                                                           ("secondario.port_vapore", "port_vapore"): [("y", 75), ("x", 0)]}},
    "SeaCore.Electrical.Components.Generator": {"bordi": _B100, "posti": {"statore": (-45, -35, 9, 9), "emf": (0, 0, -25, 25), "perdite": (45, 40, 14, 14)},
                                                "via": {("emf.support", "statore.flange"): [("x", 45), ("y", -35)], ("emf.p", "perdite.p"): [("y", 40)]}},
    "SeaCore.Electrical.Components.EmergencyDiesel": {"bordi": _B100, "posti": {"motore": (-75, 0, 14, 14), "rotore": (-40, 0, 14, 14), "gen": (0, 0, 22, 22), "interruttore": (0, 60, 12, 12, 90)},
                                                      "via": {("gen.p", "interruttore.p"): [("x", 40), ("y", 35), ("x", 0)]}},
}


def anteprima(src, uscita) -> None:
    """PNG degli schemi (riquadri al posto delle icone), per sistemare le posizioni senza aprire OMEdit."""
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    import grafica as g
    uscita.mkdir(parents=True, exist_ok=True)
    for k, d in SCHEMI.items():
        f = src / (k.replace(".", "/") + ".mo")
        if not f.exists():
            continue
        t = g.togli(f.read_text())
        x1, y1, x2, y2 = d["bordi"]
        fig, ax = plt.subplots(figsize=(11, 11 * (y2 - y1) / (x2 - x1)))
        for a, b, e, h, s, c in d.get("zone", []):
            ax.add_patch(plt.Rectangle((a, h), e - a, b - h, fc=[v / 255 for v in c]))
            ax.text(a + 4, b - 10, s, weight="bold", size=8)
        for p in d.get("tratteggi", []):
            ax.plot(*zip(*p), "b--", lw=0.7)
        for _, p, c in g.collegamenti(k, t):
            ax.plot(*zip(*p), color=[v / 255 for v in c], lw=1.4)
        tipi = g.tipo_istanze(t)
        for n, (x, y, hx, hy, *r) in d["posti"].items():
            if n not in tipi:
                print(k, "istanza assente:", n)
                continue
            if r and r[0] % 180:
                hx, hy = hy, hx
            ax.add_patch(plt.Rectangle((x - abs(hx), y - abs(hy)), 2 * abs(hx), 2 * abs(hy), fc="white", ec="k", lw=0.8, alpha=0.75))
            ax.text(x, y, n, ha="center", va="center", size=6)
        proprie = g.CLASSI[k][1] if k in g.CLASSI else g.PORTE_OT
        for n, (x, y, *r) in ({a: b[:2] for a, b in proprie.items()} | d.get("porte", {})).items():
            ax.plot(x, y, "s", ms=6, color=[v / 255 for v in g.TIPI[proprie[n][5] if n in proprie else "r"]])
            ax.text(x, y + 6, n, ha="center", size=6)
        senza = [n for n, tp in tipi.items() if n not in d["posti"] and n not in d.get("porte", {}) and n not in proprie and ("." in tp and not tp.startswith(("SI.", "Medium.")))]
        if senza:
            print(k, "senza posizione:", senza)
        ax.set(xlim=(x1 - 25, x2 + 25), ylim=(y1 - 25, y2 + 25), aspect="equal", title=k)
        fig.savefig(uscita / f"{k}.png", dpi=80, bbox_inches="tight")
        plt.close(fig)


if __name__ == "__main__":
    import sys
    from pathlib import Path
    R = Path(__file__).resolve().parent.parent
    anteprima(Path(sys.argv[1]) if sys.argv[1:] else R / "src", R / "build/figure/schemi")
