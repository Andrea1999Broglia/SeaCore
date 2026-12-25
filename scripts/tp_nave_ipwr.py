#!/usr/bin/env python3
"""Genera la nave SeaCoreTP (F6, TP-D-19) da SeaCore.Plant.IPWRShip.

src/SeaCoreTP/Plant/IPWRShip.mo e' la nave SeaCore con la termoidraulica di SeaCoreTP: primario F3, modulo GV quasi-statico
di SeaCore (TP-D-23; i moduli ThermoPower di F4 sono varianti), ciclo F5, MFIV ThermoPower ValveLiq (MT-21), solo il PRHRS equivalente; rete,
propulsione, regolazioni e logiche restano quelle di SeaCore. Ogni sostituzione deve trovare il testo una sola volta:
se la nave SeaCore cambia in un punto toccato qui, lo script si ferma e va aggiornato.

Uso:
    python3 scripts/tp_nave_ipwr.py              # rigenera il file
    python3 scripts/tp_nave_ipwr.py --controlla  # PASS se il file e' allineato alla nave SeaCore (lo chiama test_tp_ship_ipwr.py)
"""
import sys
from pathlib import Path

from grafica import togli, trasferisci

RADICE = Path(__file__).resolve().parent.parent
SORGENTE = RADICE / "src/SeaCore/Plant/IPWRShip.mo"
DESTINAZIONE = RADICE / "src/SeaCoreTP/Plant/IPWRShip.mo"
originale = SORGENTE.read_text()
s = togli(originale)      # icona, posizioni e linee si ricopiano alla fine (scripts/grafica.py)
def rep(old,new,count=1):
    global s
    n=s.count(old); assert n==count,(old,n); s=s.replace(old,new)
rep("within SeaCore.Plant;","within SeaCoreTP.Plant;")
rep('"Complete turbo-electric ship with the iPWR: 180 MWt, integral primary, 2 once-through SGs, 2 TGs, switchboard, 1 or 2 shafts, controls without level"',
    '"SeaCoreTP ship with the iPWR: thermal hydraulics on ThermoPower and TANDEM (SeaCoreTP primary, SG modules and steam cycle), grid, propulsion and controls of SeaCore.Plant.IPWRShip"')
rep("""  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator dgv =
    SeaCore.SteamGenerator.Data.HelicalSteamGenerator();""",
"""  parameter SeaCore.SteamGenerator.Data.HelicalSteamGenerator dgv =
    SeaCore.SteamGenerator.Data.HelicalSteamGenerator()
    "SG data and start profile of the modules: with the ThermoPower correlations pass
    SeaCoreTP.SteamGenerator.Data.HelicalSteamGeneratorTP() (A-TP-SG-06)";""")
rep("replaceable package Medium = Modelica.Media.Water.StandardWater;","replaceable package Medium = ThermoPower.Water.StandardWater;")
rep("  inner Modelica.Fluid.System system;\n",
    "  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState)\n"
    "    \"ThermoPower system object: primary and SG modules at steady state; the steam cycle from the start values (A-TP-ARC-04)\";\n")
rep("""  SeaCore.Primary.IntegralPrimary primario(redeclare package Medium = Medium, dp=dp, dgv=dgv,
    scambioGV=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, nocciolo(cinetica(S=S_neutroni)));""",
"""  SeaCoreTP.Primary.IntegralPrimary primario(redeclare package Medium = Medium, dp=dp, dgv=dgv,
    gv(each scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter), nocciolo(S_neutroni=S_neutroni),
    pompa(phi(each fixed=true)))
    "SeaCoreTP integral primary (F3), Dittus-Boelter on the shell side of the SG sectors as in SeaCore";""")
rep("""    "Once-through SG module: quasi-static with 80 sub-nodes (default, A-SG-12) or finite volume (reference)\"""",
"""    "Once-through SG module: the quasi-static one of SeaCore (default, TP-D-23: the ThermoPower two-phase tube does not hold an
    isolated SG, L-TP-16) or, where the feed flow does not stop, the ThermoPower modules SeaCoreTP.SteamGenerator.HelicalSteamGenerator
    and HelicalSteamGeneratorSC (F4) with inizializzazione=ThermoPower.Choices.Init.Options.fixedState (A-TP-NUM-09)\"""")
i=s.index("  parameter Boolean prhrsEquivalente = true"); j=s.index("  SeaCore.ThermalHydraulics.Volume collettore[2]")
s=s[:i]+"""  final parameter Boolean prhrsEquivalente = true
    "Always true in SeaCoreTP: PRHRS as a heat sink on the primary side (the fluid PRHRS of SeaCore uses MSL valves, A-TP-ARC-04)"
    annotation (Evaluate=true);
  parameter Boolean usaPRHRS = true
    "true: PRHRS in the two modules (scenarios with a possible scram); false: no PRHRS, the ship runs faster (A-NUM-13)"
    annotation (Evaluate=true);
"""+s[j:]
rep("""  Modelica.Fluid.Valves.ValveLinear mfiv[2](redeclare each package Medium = Medium, each dp_nominal=2e4,
    each m_flow_nominal=dgv.m_vapore) "Main feedwater isolation valves (closed with the PRHRS)";""",
"""  ThermoPower.Water.ValveLiq mfiv[2](redeclare each package Medium = Medium,
    each CvData=ThermoPower.Choices.Valve.CvTypes.OpPoint, each wnom=dgv.m_vapore, each dpnom=2e4,
    each pnom=dgv.p_vapore + 3e5, each rhonom=Medium.density_pT(dgv.p_vapore + 3e5, dgv.T_alimento))
    "Main feedwater isolation valves (closed with the PRHRS): ThermoPower valve, 20 kPa at the nominal flow as the SeaCore one
    (quadratic instead of linear in the pressure drop, MT-21); no check valve, as in the SeaCore ship: the reverse flow from
    the isolated SG goes through the SeaCore SG module and heater tubes, which accept it (TP-D-26)";""")
rep("""  SeaCore.Secondary.Components.TurbineLine linea[2](redeclare each package Medium = Medium, each ds=ds,
    cassa(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    crossover(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    separatore(each regimeIniziale=false), condensatore(each regimeIniziale=false));
  SeaCore.Secondary.Components.FeedwaterSystem alimento[2](redeclare each package Medium = Medium, each ds=ds,
    degasatore(each regimeIniziale=false), mantello(each regimeIniziale=false),
    tubiPreriscaldatore(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),""",
"""  SeaCoreTP.Secondary.TurbineLine linea[2](redeclare each package Medium = Medium, each ds=ds,
    cassa(collettore(each initOpt=ThermoPower.Choices.Init.Options.fixedState)),
    crossover(collettore(each initOpt=ThermoPower.Choices.Init.Options.fixedState)),
    separatore(each regimeIniziale=false), condensatore(each regimeIniziale=false)) "SeaCoreTP turbine lines (F5)";
  SeaCoreTP.Secondary.FeedwaterSystem alimento[2](redeclare each package Medium = Medium, each ds=ds,
    degasatore(each regimeIniziale=false), mantello(each regimeIniziale=false),
    tubiPreriscaldatore(each inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),""")
rep("linea[k].valvola.m_flow","linea[k].valvola.w",3)
rep("linea[k].bypass.m_flow","linea[k].bypass.w",1)
rep("linea[k].cassa.M + linea[k].separatore.M + linea[k].crossover.M","linea[k].cassa.collettore.M + linea[k].separatore.M + linea[k].crossover.collettore.M")
rep("""    connect(gv[k].port_vapore, prhrs[k].port_vapore);
    connect(prhrs[k].port_ritorno, collettore[k].ports[2]);
    connect(segnalePRHRS.y, prhrs[k].attivo);
    connect(prhrs[k].aperto, isolato_int[k]);
    connect(prhrs[k].M_circuito, M_prhrs_int[k]);
""","")
rep("each nPorts=3,","each nPorts=2,")
rep("connect(collettore[k].ports[3], gv[k].port_alimento);","connect(collettore[k].ports[2], gv[k].port_alimento);")
rep("connect(alimento[k].port_alimento, mfiv[k].port_a);","connect(alimento[k].port_alimento, mfiv[k].inlet);")
rep("connect(mfiv[k].port_b, collettore[k].ports[1]);","connect(mfiv[k].outlet, collettore[k].ports[1]);")
rep("connect(manovraMFIV[k].y, mfiv[k].opening);","connect(manovraMFIV[k].y, mfiv[k].theta);")
# angoli degli alberi: partenza a zero esplicita (12 condizioni iniziali che omc altrimenti sceglie da solo)
rep("each w(start=dr.w_TG, fixed=true))","each w(start=dr.w_TG, fixed=true), each phi(fixed=true))")
rep("asse[dn.nAssi](each J=dn.J_asse,","asse[dn.nAssi](each phi(fixed=true), each J=dn.J_asse,")
rep("diesel(dr=dr, inParallelo=true)","diesel(dr=dr, inParallelo=true, rotore(phi(fixed=true)))")
rep("pompaCondensa(each inizializzazione","pompaCondensa(phi(each fixed=true), each inizializzazione")
rep("pompaAlimento(each inizializzazione","pompaAlimento(phi(each fixed=true), each inizializzazione")
s = s.replace("  annotation (Documentation(info=\"<html>\n", """  annotation (Documentation(info="<html>
<p><b>SeaCoreTP (F6, TP-D-19).</b> Generated by <code>scripts/tp_nave_ipwr.py</code> from
<code>SeaCore.Plant.IPWRShip</code>: same grid, propulsion, controls and logic; thermal hydraulics of SeaCoreTP
(primary F3, steam cycle F5, MFIV <code>ValveLiq</code>, equivalent PRHRS only) and the quasi-static SG module of SeaCore
(TP-D-23); the ThermoPower SG modules of F4 are variants (scenarios <code>*IPWRTP</code>, <code>*IPWRSC</code>). Do not edit by hand: change the script or the SeaCore ship and regenerate. The description below is that
of the SeaCore ship.</p>
""", 1)
s = trasferisci(originale, s, {"mfiv.port_a": "mfiv.inlet", "mfiv.port_b": "mfiv.outlet", "mfiv.opening": "mfiv.theta"})
nuovo = "// Generated by scripts/tp_nave_ipwr.py from SeaCore/Plant/IPWRShip.mo: do not edit by hand (TP-D-19).\n" + s
if "--controlla" in sys.argv:
    if DESTINAZIONE.read_text() != nuovo:
        print("FAIL: src/SeaCoreTP/Plant/IPWRShip.mo non corrisponde alla nave SeaCore: rilanciare scripts/tp_nave_ipwr.py")
        sys.exit(1)
    print("PASS: nave SeaCoreTP allineata alla nave SeaCore")
else:
    DESTINAZIONE.write_text(nuovo)
    print(f"scritto {DESTINAZIONE.relative_to(RADICE)}")
