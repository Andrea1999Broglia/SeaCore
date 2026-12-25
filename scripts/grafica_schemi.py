"""Schemi interni dei componenti composti (primari, anello, nocciolo, GV, linea della turbina, alimento, generatore, diesel).

Tabella usata da grafica.py: per ogni classe i bordi dello schema, la posizione delle istanze e delle porte e, dove il gomito
a meta' non basta, il percorso dei collegamenti. Anteprima senza OMEdit: python3 scripts/grafica_schemi.py [cartella]   (PNG in build/figure/schemi/).

I componenti elementari (tubo, pompa, pressurizzatore...) non contengono istanze: il loro schema e' l'icona ingrandita con le
porte al solito posto e, a destra, le equazioni principali (FOGLI; le equazioni sono quelle del codice e di docs/COMPONENT_REFERENCE.md).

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
# SteamTurbineStodola di ThermoPower: ingresso e uscita in alto
_LINEA_TP = {**_LINEA, "via": {**_LINEA["via"], ("ap.*", "separatore.ports"): [("x", -43.8)], ("bp1.*", "crossover.*"): [("x", 68)], ("crossover.*", "bp2.*"): [("x", 84), ("y", 79.2)],
                               ("bp2.*", "condensatore.ports"): [("x", 155.4)], ("separatore.ports_vapore", "bp1.*"): [("y", 77.6)],
                               **{(f"{t}.shaft_b", "flange"): [] for t in ("ap", "bp1", "bp2")}}}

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

_NOCCIOLO_TP = {
    "bordi": (-220, -200, 220, 200),
    "posti": {"system": (-200, 180, 9, 9), "canale": (150, 0, 60, 20, 90), "combustibile": (60, -20, -26, 26), "potenza": (60, 50, 12, 12), "cinetica": (60, 115, -28, 28),
              "riscaldamentoDiretto": (50, -100, 12, 12), "adattatoreDiretto": (100, -100, 14, 14, 90), "decadimento": (-10, 50, 15, 15), "samarioPromezio": (-65, 130, -15, 15),
              "segnale_n": (-15, 130, -14, 9), "sorgente": (112, 117.8, -8, 8), "barre": (-140, -90, 17, 17), "protezioni": (-140, -150, 17, 17)},
    "porte": {"port_a": (150, -200), "port_b": (150, 200), "z_cmd": (-230, -90), "scram_manuale": (-230, -150), "rho_esterna_pcm": (-230, 60), "P_termica": (230, 50),
              "rho_Sm": (-115, 130, 180, 5), "rho_est": (-115, 60, 0, 5)},
    "via": {("adattatoreDiretto.DHT_port", "canale.wall"): [("x", 125), ("y", 0)], ("combustibile.coolant", "canale.wall"): [("x", 115), ("y", 0)], ("canale.coolant", "cinetica.coolant"): [("x", 180), ("y", 89.8)],
            ("protezioni.scram", "barre.scram"): [("x", -112), ("y", -118), ("x", -140)]},
    "tratteggi": [[(6, 50), (46, 50)], [(-110, 130), (-100, 130), (-100, 95), (18, 95), (18, 100), (28, 100)], [(-110, 60), (-100, 60), (-100, 95)], [(-121, -90), (-100, -90), (-100, 60)],
                  [(20, 50), (20, -100), (37, -100)], [(20, 70), (205, 70), (205, 50), (220, 50)], [(20, 50), (20, 70)], [(140, -172), (-140, -172), (-140, -169)]],
    "zone": [(-110, 160, 98, 30, "Neutronics", (232, 240, 255)), (30, 22, 190, -125, "Fuel and coolant", (255, 240, 230)), (-175, -48, -90, -185, "Rods and scram", (246, 246, 246))]}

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
SCHEMI |= {
    "SeaCoreTP.Primary.IntegralPrimary": {**_IPWR, "posti": {**_IPWR["posti"], "system": (-200, 200, 9, 9), "nave": (-170, 200, 9, 9)}},
    "SeaCoreTP.Primary.LoopPrimary": {**_ANELLI, "posti": {**_ANELLI["posti"], "system": (-200, 200, 9, 9), "nave": (-170, 200, 9, 9)}},
    "SeaCoreTP.Reactor.Core": _NOCCIOLO_TP,
    "SeaCoreTP.Secondary.TurbineLine": {**_LINEA_TP, "posti": {**_LINEA["posti"], "system": (-200, -180, 9, 9)}},
    "SeaCoreTP.Secondary.FeedwaterSystem": {**_ALIMENTO, "posti": {**_ALIMENTO["posti"], "system": (-200, 180, 9, 9)}},
    "SeaCoreTP.SteamGenerator.HelicalSteamGenerator": {"bordi": _B100, "posti": {"system": (-85, 85, 8, 8), "adattatore": (-72, 0, 20, 10, 90), "parete": (-28, 0, 40, -26, 90), "tubi": (30, 0, 60, 22, 90)}, "via": _TUBI},
    "SeaCoreTP.SteamGenerator.UTubeSteamGenerator": {
        "bordi": _B100, "posti": {"adattatoreInt": (-76, 0, 18, 9, 90), "parete": (-45, 0, 32, 18, 90), "adattatoreEst": (-15, 0, 18, 9, -90), "secondario": (45, 10, 32, 42)},
        "via": {("adattatoreEst.heatPorts", "secondario.heatPorts"): [("y", -55), ("x", 45)], ("port_alimento", "secondario.port_alimento"): [("y", -75), ("x", 6), ("y", 10)],
                ("secondario.port_vapore", "port_vapore"): [("y", 75), ("x", 0)]}},
}


# ---------------------------------------------------------------- secondo livello: regolatori e componenti con pochi blocchi
_GRIGIO, _AZZURRO = (246, 246, 246), (232, 243, 255)
SCHEMI |= {
    "SeaCore.Controls.SGLevelController": {
        "bordi": _B100, "posti": {"rif": (-60, 45, 8, 8), "pid": (-15, 45, 14, 14)}, "cerchi": [(50, 0)],
        "via": {("livello", "pid.u_m"): [("x", -85), ("y", 20), ("x", -15)]}, "tratteggi": [[(1, 45), (50, 45), (50, 8)], [(-100, -50), (50, -50), (50, -8)], [(58, 0), (100, 0)]],
        "testi": [(-95, -66, 95, -80, "feedwater = max(0, steam flow + PI(level error))")]},
    "SeaCore.Controls.SuperheatController": {
        "bordi": _B100, "posti": {"rif": (-55, 35, 8, 8), "pid": (15, 0, 18, 18)}, "via": {("surriscaldamento", "pid.u_m"): [("x", -85), ("y", -45), ("x", 15)], ("rif.y", "pid.u_s"): [("x", -25)]},
        "testi": [(-95, -66, 95, -80, "low superheat raises the mean-temperature reference")]},
    "SeaCore.Controls.FeedwaterControllerOT": {
        "bordi": _B100, "posti": {"rif": (-62, 78, 7, 7), "pid": (-25, 78, 12, 12)},
        "porte": {"surriscaldamento_int": (-30, -16, 0, 4), "errore_Tmedia_int": (-30, -48, 0, 4), "seguiPotenza_int": (-30, -80, 0, 4)},
        "via": {("p_vapore", "pid.u_m"): [("x", -85), ("y", 58), ("x", -25)]}, "zone": [(20, 92, 82, -92, "", _AZZURRO)],
        "testi": [(22, 40, 80, 28, "demand + PI"), (22, 16, 80, 4, "limited by"), (22, 2, 80, -10, "core power"), (22, -14, 80, -26, "and superheat")],
        "tratteggi": [[(-12, 78), (20, 78)], [(-100, 48), (20, 48)], [(-100, 16), (20, 16)], [(-26, -16), (20, -16)], [(-26, -48), (20, -48)], [(-26, -80), (20, -80)], [(82, 0), (100, 0)]]},
    "SeaCore.Controls.MeanTemperatureController": {
        "bordi": _B100, "posti": {"mismatch": (-72, -16, 8, 8), "filtroMismatch": (-46, -16, 8, 8), "pid": (40, 34, 13, 13), "errore": (0, -42, 9, 7), "aw": (40, -42, 13, 13)},
        "porte": {"correzione_int": (-75, 48, 0, 4), "carico_int": (-75, 16, 0, 4), "mismatch_int": (-25, -16, 0, 4)}, "cerchi": [(0, 34)],
        "via": {("T_media", "pid.u_m"): [("x", -90), ("y", 62), ("x", 14), ("y", 8), ("x", 40)], ("potenza", "mismatch.u2"): [("x", -72)], ("z_applicato", "aw.y_applicato"): [("x", 40)],
                ("pid.y", "z_cmd"): [("x", 75)], ("aw.y", "z_cmd"): [("x", 75)]},
        "tratteggi": [[(-71, 48), (-40, 48), (-40, 36), (-8, 36)], [(-71, 16), (-40, 16), (-40, 32), (-8, 32)], [(-21, -16), (0, -16), (0, 26)], [(8, 34), (24, 34)]],
        "testi": [(-38, 60, 10, 50, "reference")]},
    "SeaCore.Primary.Components.IdealSG": {"bordi": _B100, "posti": {"conduttanza": (-30, 0, 18, 18), "secondario": (40, 0, -18, 18)}, "via": {},
                                           "testi": [(-70, -40, 70, -54, "Q_i = UA/n (T_i - T_sec)")]},
    "SeaCore.Propulsion.Components.Hull": {"bordi": _B100, "posti": {"massa": (-25, 0, 25, 18), "resistenza": (45, 0, -20, 16)}, "via": {},
                                           "testi": [(-95, -45, 95, -59, "m (1 + m_a) dv/dt = thrust - R"), (-95, -63, 95, -77, "R = k v |v|")]},
    "SeaCore.SteamGenerator.EquivalentPRHRS": {
        "bordi": _B100, "posti": {"comando": (-60, 0, 14, 9), "manovra": (-20, 0, 11, 11)}, "via": {}, "zone": [(20, 25, 70, -25, "", _AZZURRO)],
        "testi": [(22, 8, 68, -6, "G/n (T_i - T_sea)"), (-95, -50, 95, -64, "opening delayed after the signal, then first-order valves")],
        "tratteggi": [[(-7, 0), (20, 0)], [(45, 25), (45, 60), (0, 60), (0, 90)], [(-100, 0), (-76, 0)]]},
    "SeaCore.SteamGenerator.PRHRS": {
        "bordi": _B100, "posti": {"lineaVapore": (25, 82, 16, 7), "scambiatore": (55, 45, 20, 9, -90), "lineaRitorno": (55, -8, 15, 7, -90), "valvola": (55, -40, 8, -8, -90), "comando": (-60, -40, 13, 8),
                                   "manovra": (-20, -40, 10, 10), "pareteVasca": (72, 45, 7, 7), "vasca": (88, 62, 10, 10)},
        "via": {("port_vapore", "lineaVapore.port_a"): [("y", 82)], ("lineaVapore.port_b", "scambiatore.port_a"): [("x", 55)], ("valvola.port_b", "port_ritorno"): [("y", -60)],
                ("pareteVasca.port_b", "vasca.port"): [("x", 88)]},
        "zone": [(42, 76, 99, 20, "", (215, 235, 255))], "tratteggi": [[(-9, -40), (47, -40)], [(-100, 0), (-85, 0), (-85, -40), (-74, -40)]]},
    "SeaCore.ThermalHydraulics.HeatExchanger": {"bordi": _B100, "posti": {"lato1": (0, 60, 45, -20), "parete": (0, 0, 45, 22), "lato2": (0, -60, -45, 20)}, "via": {}},
}
_TUBO_NAVE = {"bordi": _B100, "posti": {"system": (-85, 85, 8, 8), "testaIngresso": (-60, 0, 15, 15), "tubo": (0, 0, 32, 32), "testaUscita": (60, 0, 15, 15)}, "via": {},
              "testi": [(-98, -40, 98, -53, "ThermoPower pipe unchanged, with H = 0"), (-98, -57, 98, -70, "static head of g_eff(r) in series (TP-D-08)")]}
SCHEMI |= {
    **{f"SeaCoreTP.ThermalHydraulics.{n}": _TUBO_NAVE for n in ("ShipFlow1DFV", "ShipFlow1DFV2ph", "ShipFlow1DFEM")},
    "SeaCoreTP.ThermalHydraulics.ShipHeader": {
        "bordi": _B100, "posti": {"testa": (0, -55, 15, 15, 90), "collettore": (0, 20, 32, 32)},
        "via": {("testa.flangeB", "collettore.inlet"): [("y", -25), ("x", -50), ("y", 20)], ("testa.flangeB", "collettore.outlet"): [("y", -25), ("x", 50), ("y", 20)]},
        "testi": [(-98, 82, 98, 69, "ThermoPower header unchanged, with H = 0")]},
}

# ---------------------------------------------------------------- componenti elementari: classe -> (titolo, equazioni)
FOGLI = {
    "SeaCore.ThermalHydraulics.Pipe": ("Finite volumes, staggered grid (N volumes, N + 1 flow segments)", [
        "dM_i/dt = m_i - m_(i+1)", "dU_i/dt = H_i - H_(i+1) + Q_i     (upwind enthalpy)", "p_(i-1) - p_i = Δp_friction - ρ g_eff(r)·Δr", "Q_i = α A/N (T_wall,i - T_i)",
        "friction: nominal or Darcy;  α: constant, Dittus-Boelter", "or two-phase (boiling, dryout, post-dryout)"]),
    "SeaCore.ThermalHydraulics.Pump": ("Centrifugal pump, affinity laws", [
        "Δp = Δp_nom ρ/ρ_nom [H0 α|α| - (H0 - 1) ν|ν|]", "τ = τ_nom ρ/ρ_nom [C0 α|α| + (1 - C0) α ν]", "J dω/dt = τ_flange - τ", "Δh = τ ω / m", "α = ω/ω_nom,   ν = Q/Q_nom"]),
    "SeaCore.ThermalHydraulics.Volume": ("Perfectly mixed volume with N ports", [
        "dM/dt = Σ m_k", "dU/dt = Σ m_k h_k + Q", "p_k = p + ρ g_eff·(r_k - r)", "T_heatPort = T"]),
    "SeaCore.ThermalHydraulics.PlaneWall": ("Thin wall with N nodes along the path", [
        "C/N dT_i/dt = Q_a,i + Q_b,i", "Q_a,i = 2 G/N (T_a,i - T_i)", "Q_b,i = 2 G/N (T_b,i - T_i)", "C = ρ c A s,   G = λ A/s"]),
    "SeaCore.Primary.Components.Pressurizer": ("Two regions at the same pressure, not in equilibrium", [
        "dM_l/dt = w_surge + w_cond - w_flash", "dM_v/dt = w_spray + w_flash - w_cond", "dU_l/dt, dU_v/dt: one energy balance per region", "w_flash = M_l (h_l - h_ls)+ / [(h_vs - h_ls) τ_ev]",
        "w_cond = M_v (h_vs - h_v)+ / [(h_vs - h_ls) τ_cond]", "p_surge = p + ρ_l g_eff level"]),
    "SeaCore.Primary.Components.LinearPressurizer": ("Two regions, water properties linearised at p_start", [
        "same balances as Pressurizer", "ρ, h_ls, h_vs linear in p - p_start and h - h_sat", "valid about 13-17 MPa"]),
    "SeaCore.Primary.Components.SimpleInductionMotor": ("Linear torque-speed curve near synchronism", [
        "τ = k (ω_sync - ω) if on, otherwise 0", "ω_sync = ω_nom/(1 - s_nom)", "k = τ_nom/(ω_sync - ω_nom)", "P_el = τ ω_sync"]),
    "SeaCore.Secondary.Components.TwoPhaseTank": ("Liquid and vapour in equilibrium", [
        "dM/dt = Σ m,   dU/dt = Σ m h + Q", "level = M (1 - x)/(ρ_l A)", "outlets: liquid min(h, h_l), vapour max(h, h_v)", "optional steam trap: m = k (level - level_trap)+"]),
    "SeaCore.Secondary.Components.SeawaterCooling": ("Condenser tubes, effectiveness-NTU", [
        "Q = m cp (T_cond - T_sea) [1 - exp(-NTU)]", "NTU = UA/(m cp)"]),
    "SeaCore.Secondary.Components.StodolaTurbine": ("Turbine section", [
        "m = K √(ρ_in/p_in) √(p_in² - p_out²)", "h_out = h_in - η (h_in - h_is)", "η = η_dry [1 - a (y_in + y_is)/2]     (Baumann)", "W = m (h_in - h_out),   τ = W/ω"]),
    "SeaCore.SteamGenerator.Components.SecondarySide": ("Lumped recirculating boiler (Åström-Bell)", [
        "states: p, water volume, riser quality x, steam in the dome", "global mass:  q_feed - q_steam", "global energy:  Q + q_feed h_feed - q_steam h_s", "recirculation from the riser void fraction and g_eff",
        "boiling: Thom correlation plus a linear term", "level of the water and bubbles in the dome"]),
    "SeaCore.Electrical.Components.Battery": ("Energy storage with converter", [
        "P = P_ref, limited by ±P_max and by the SOC range", "E_nom dSOC/dt = -P/η  (discharge),  -P η  (charge)", "i = P v/(v² + v_small²)"]),
    "SeaCore.Electrical.Components.PowerLoad": ("Constant-power load", ["i = P v/(v² + v_small²)"]),
    "SeaCore.Electrical.Components.InductionMotor": ("Induction motor on the switchboard", [
        "τ = k (ω_sync - ω) if on, otherwise 0", "ω_sync = ω_sync,nom v/V_nom", "P_el = τ ω_sync"]),
    "SeaCore.Propulsion.Components.PropulsionMotor": ("Speed-controlled motor with converter", [
        "τ_u = Kp (ω_ref - ω + ξ)     or the torque of the master", "τ = τ_u limited to ±τ_lim", "τ_lim: maximum torque, power limit, supply voltage", "P_el = τ ω/η   (motoring)"]),
    "SeaCore.Propulsion.Components.Propeller": ("Wageningen B-series in four quadrants", [
        "V_a = (1 - w) v", "(T, Q) = f(n, V_a, D, P/D, EAR, Z)", "shaft torque = Q", "thrust on the hull = (1 - t) T"]),
    "SeaCore.Environment.ShipMotion": ("Imposed roll, pitch and heave", [
        "g_eff(r) = g0 - dω/dt × r - ω × (ω × r)", "read by every pipe, volume and pressurizer"]),
    "SeaCore.Reactor.Components.PointKinetics": ("Point kinetics, G precursor groups", [
        "dn/dt = (ρ - β)/Λ n + Σ β_i/Λ c_i + S", "dc_i/dt = λ_i (n - c_i)"]),
    "SeaCore.Reactor.Components.DecayHeat": ("Prompt power plus decay-heat groups", [
        "dH_j/dt = λ_j (E_j n - H_j)", "q = (1 - Σ E_j) n + Σ H_j"]),
    "SeaCore.Reactor.Components.XenonIodine": ("I-135 / Xe-135", [
        "dI/dt = γ_I Σ_f φ - λ_I I", "dX/dt = γ_X Σ_f φ + λ_I I - λ_X X - σ_X φ X", "ρ_Xe = -σ_X X/(ν Σ_f)"]),
    "SeaCore.Reactor.Components.SamariumPromethium": ("Pm-149 / Sm-149", [
        "dPm/dt = γ_Pm Σ_f φ - λ_Pm Pm", "dSm/dt = λ_Pm Pm - σ_Sm φ Sm", "ρ_Sm = -σ_Sm Sm/(ν Σ_f)"]),
    "SeaCore.Reactor.Components.Fuel": ("Lumped fuel, gap and cladding, N axial nodes", [
        "C/N dT_i/dt = f_i P + Q_i", "Q_i = UA/N (T_coolant,i - T_i)", "T_mean = Σ f_i T_i"]),
    "SeaCore.Reactor.Components.Feedbacks": ("Doppler and moderator", [
        "ρ_M = α_M (T_m - T_m,ref)", "ρ_D = α_D (T_f - T_f,ref)     (or in √T_f)", "ρ = ρ_D + ρ_M"]),
    "SeaCore.Reactor.Components.ControlRods": ("Rate-limited rods, S-shaped worth", [
        "|dz/dt| ≤ v_max towards z_cmd", "scram: dz/dt = -v_scram after the release delay", "ρ = W [z - sin(2πz)/(2π)]"]),
    "SeaCore.Reactor.Components.ScramLogic": ("Latching trip", [
        "high power:  n > n_max", "high outlet temperature:  T > T_max", "low flow:  m/m_nom < minimum", "or manual"]),
    "SeaCore.Controls.PIAntiWindup": ("PI with back-calculation", [
        "y = k e + I, limited to [yMin, yMax]", "dI/dt = k/Ti e + (y_applied - k e - I)/T_t"]),
    "SeaCore.Controls.PressureController": ("Pressurizer pressure", [
        "heaters = Q0 + k_h (p_ref - p), limited to [0, Q_max]", "spray = k_s (p - p_ref - band), limited to [0, 1]"]),
    "SeaCore.Controls.TGSpeedController": ("Turbine governor with droop", [
        "opening = a0 + b (ω_ref - ω)/(droop ω_ref) + correction", "limited to [0.02, 1]"]),
    "SeaCore.Controls.FrequencyController": ("Secondary frequency control", [
        "dx/dt = k (ω_ref - ω)/(ω_ref Ti)", "correction = x, limited to ±0.5"]),
    "SeaCore.Controls.Protections": ("Scram signals of the two-loop plant", [
        "pressurizer pressure out of range", "low level in a steam generator", "turbine trip", "each after a delay"]),
    "SeaCore.Controls.ProtectionsIPWR": ("Scram signals of the iPWR", [
        "pressurizer pressure out of range", "low superheat in a module in service", "turbine trip", "each after a delay"]),
    "SeaCore.Controls.RodWithdrawalBlock": ("Rod withdrawal prohibit", [
        "block if the filtered start-up rate > limit,", "until it falls below the release value", "blocked: z_cmd = min(z_cmd, z)"]),
    "SeaCore.Controls.EmergencyLogic": ("Emergency sequence", [
        "turbine trip = scram + delay", "emergency = turbine trip or low frequency", "diesel start = emergency"]),
    "SeaCore.Controls.BatteryManagement": ("Load levelling", [
        "P_TG follows the load with a limited rate", "P_ref = measured load - P_TG", "anti-windup on the power really delivered"]),
}
FOGLI |= {
    "SeaCoreTP.ThermalHydraulics.StaticHead": ("Massless element", ["p_A - p_B = dp", "flow and enthalpy pass unchanged"]),
    "SeaCoreTP.Interfaces.HeatPortsDHTVolumes": ("MSL heat ports to a ThermoPower terminal", ["T_i equal, Q_i + Q_port,i = 0", "one port per volume"]),
    "SeaCoreTP.Reactor.Components.FuelPower": ("Between TANDEM kinetics and TANDEM fuel", [
        "P_fission from the kinetics", "fuel power from outside (decay heat included)", "Doppler temperature from the fuel to the kinetics"]),
}
_P = (150, 470)     # bordi del riquadro delle equazioni
for _k, (_t, _e) in FOGLI.items():
    SCHEMI[_k] = {"bordi": (-140, -140, 490, 140), "posti": {}, "via": {}, "icona": True, "zone": [(_P[0] - 10, 96, _P[1] + 10, 60 - 22 * len(_e), "", _GRIGIO)],
                  "righe": [(_P[0], 88, _P[1], 72, _t, True), *((_P[0], 58 - 22 * i, _P[1], 42 - 22 * i, x, False) for i, x in enumerate(_e))]}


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
        for x, y in d.get("cerchi", []):
            ax.add_patch(plt.Circle((x, y), 8, fc="white", ec="b"))
        for a, b, e, h, s in d.get("testi", []):
            ax.text((a + e) / 2, (b + h) / 2, s, ha="center", va="center", size=8)
        for a, b, e, h, s, gr in d.get("righe", []):
            ax.text(a, (b + h) / 2, s, va="center", size=9, weight="bold" if gr else "normal")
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
