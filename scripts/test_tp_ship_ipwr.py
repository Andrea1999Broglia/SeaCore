#!/usr/bin/env python3
"""SeaCoreTP: nave iPWR della portacontainer su ThermoPower, a regime, contro la nave SeaCore.

- Generatore: src/SeaCoreTP/Plant/IPWRShip.mo coincide con la trasformazione della nave SeaCore
  (scripts/tp_nave_ipwr.py --controlla, TP-D-19).
- Linea della turbina con vapore surriscaldato (dati SecondaryIPWR, 38 K, apertura 0.53 come la nave SeaCore a regime):
  SeaCoreTP contro SeaCore sullo stesso banco (TestTurbineLineIPWR / TestTurbineLineIPWRSeaCore).
- Regime della nave (SteadyStateIPWR, modulo GV quasi-statico di SeaCore come nella nave SeaCore, TP-D-23): le verifiche di regime di test_scenarios_ipwr.py (niente scram, bilancio reattore + pompe = GV, circa
  180 MW, velocità di progetto, vapore al riferimento, surriscaldamento 15-45 K) e il confronto code-to-code con la nave
  SeaCore a 3000 s (simulazione in build/); massa d'acqua di ogni treno del ciclo.
- Stesso confronto con i moduli GV sul tubo bifase di ThermoPower: correlazioni ThermoPower (SteadyStateIPWRTP, partenza dal
  loro profilo, A-TP-SG-06) e di SeaCore (SteadyStateIPWRSC).

Le tre navi impiegano ore (circa 0,3 volte il tempo reale): lanciarle in parallelo con scripts/run.sh, poi SIM_RIUSA=1.

Uso: python3 scripts/test_tp_ship_ipwr.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import re
import subprocess
import sys
from pathlib import Path

sys.argv = sys.argv[:1]  # test_scenarios_ipwr legge la nave dagli argomenti: portacontainer
import test_scenarios_ipwr as scenari  # noqa: E402
from sim import ROOT, Verifiche, run_model  # noqa: E402

PKG_TP = "SeaCoreTP.Plant.Examples.ContainerShip"


def generatore(v):
    r = subprocess.run([sys.executable, str(Path(__file__).with_name("tp_nave_ipwr.py")), "--controlla"],
                       capture_output=True, text=True)
    print("      " + r.stdout.strip())
    v.check("nave SeaCoreTP generata dalla nave SeaCore", float(r.returncode != 0), 0)


def linea_turbina(v):
    tp = run_model("SeaCoreTP.Secondary.Examples.TestTurbineLineIPWR").iloc[-1]
    sc = run_model("SeaCoreTP.Secondary.Examples.TestTurbineLineIPWRSeaCore").iloc[-1]
    for nome, a, b, tol in (("portata di vapore", "linea.m_vapore", "linea.m_vapore", 2e-3),
                            ("potenza della turbina", "linea.W", "linea.W", 5e-3)):
        print(f"      {nome}: SeaCoreTP {tp[b]:.5g}, SeaCore {sc[a]:.5g} ({(tp[b] / sc[a] - 1) * 100:+.3f} %)")
        v.check(f"vapore surriscaldato, {nome} come SeaCore [rel]", tp[b] / sc[a] - 1, tol)


def tempo_simulazione(modello):
    log = ROOT / "build" / f"run_{modello}.log"
    m = re.search(r"timeSimulation = ([0-9.eE+-]+)", log.read_text(errors="replace")) if log.exists() else None
    return float(m.group(1)) if m else float("nan")


def controlli_regime(df, sc, toll_T):
    """Verifiche di regime di SeaCore sulla nave SeaCoreTP e confronto con la nave SeaCore a fine prova (nome, errore,
    tolleranza); toll_T: scarto ammesso sulle temperature del nocciolo. Usate anche dal notebook seacoretp/01_comparison."""
    f, fs = df.iloc[-1], sc.iloc[-1]
    P = f["P_termica"] + f["primario.W_pompe"]
    Qgv = f["primario.Q_gv[1]"] + f["primario.Q_gv[2]"]
    c = [("niente scram", scenari.scram(df), 0), ("reattore + pompe = GV [rel]", P / Qgv - 1, 2e-3),
         ("reattore circa 180 MW [rel]", f["P_termica"] / 180e6 - 1, 0.08),
         (f"{scenari.NAVE['v_nom']:g} nodi [nodi]", f["v_nodi"] - scenari.NAVE["v_nom"], 0.5),
         ("vapore al riferimento [MPa]", (f["gv[1].p_vapore"] - 5.5e6) / 1e6, 0.05),
         ("surriscaldamento tra 15 e 45 K", float(not 15 < f["gv[1].surriscaldamento"] < 45), 0)]
    for k in (1, 2):
        M = df[f"M_secondario[{k}]"].to_numpy()
        c.append((f"massa del treno {k} del ciclo costante [rel]", M[-1] / M[0] - 1, 2e-3))
    c += [("potenza del reattore come SeaCore [rel]", f["P_termica"] / fs["P_termica"] - 1, 0.02),
          ("potenza elettrica come SeaCore [rel]", f["P_elettrica"] / fs["P_elettrica"] - 1, 0.01)]
    c += [(f"{x.split('.')[-1]} come SeaCore [K]", f[x] - fs[x], toll_T)
          for x in ("primario.nocciolo.T_ingresso", "primario.nocciolo.T_uscita")]
    return c


def confronto(v, nome, etichetta, toll_T):
    """Regime della nave SeaCoreTP (test_scenarios_ipwr.regime) e confronto con la nave SeaCore a fine prova."""
    scenari.PKG = PKG_TP
    df, t = scenari.carica(nome)
    print(f"      {etichetta}")
    sc = run_model("SeaCore.Plant.Examples.ContainerShip.SteadyStateIPWR").rename(
        columns=lambda c: c.replace("impianto.", ""))
    f, fs = df.iloc[-1], sc.iloc[-1]
    righe = (("reattore [MW]", "P_termica", 1e-6), ("TG [MW]", "P_elettrica", 1e-6), ("velocità [nodi]", "v_nodi", 1),
             ("vapore [MPa]", "gv[1].p_vapore", 1e-6), ("surriscaldamento [K]", "gv[1].surriscaldamento", 1),
             ("vapore a una turbina [kg/s]", "linea[1].m_vapore", 1),
             ("ingresso nocciolo [K]", "primario.nocciolo.T_ingresso", 1),
             ("uscita nocciolo [K]", "primario.nocciolo.T_uscita", 1), ("barre", "regBarre.z_cmd", 1),
             ("pressurizzatore [MPa]", "primario.pressurizzatore.p", 1e-6))
    for lab, c, s in righe:
        print(f"      {lab:28s} SeaCoreTP {f[c] * s:10.4f}  SeaCore {fs[c] * s:10.4f}  differenza {(f[c] - fs[c]) * s:+.4f}")
    for lab, errore, tolleranza in controlli_regime(df, sc, toll_T):
        v.check(f"{nome}: {lab}", errore, tolleranza)
    tp_s = tempo_simulazione(f"{PKG_TP}.{nome}")
    sc_s = tempo_simulazione("SeaCore.Plant.Examples.ContainerShip.SteadyStateIPWR")
    print(f"      costo: {tp_s:.0f} s per {t[-1]:.0f} s simulati (SeaCore {sc_s:.0f} s, rapporto {tp_s / sc_s:.2f})")


def main() -> int:
    v = Verifiche()
    print("Generatore della nave")
    generatore(v)
    print("Linea della turbina con vapore surriscaldato")
    linea_turbina(v)
    print("SteadyStateIPWR (modulo GV quasi-statico di SeaCore)")
    confronto(v, "SteadyStateIPWR", "stesso modulo GV nelle due navi (TP-D-23)", 1.0)
    print("SteadyStateIPWRTP (moduli GV ThermoPower, correlazioni ThermoPower)")
    # F4 (TP-13): con le correlazioni ThermoPower il nocciolo è circa 2,5 K più freddo di SeaCore a portata fissa
    confronto(v, "SteadyStateIPWRTP", "partenza dal profilo di regime del modulo ThermoPower (A-TP-SG-06)", 3.0)
    print("SteadyStateIPWRSC (moduli GV ThermoPower, correlazioni SeaCore)")
    confronto(v, "SteadyStateIPWRSC", "partenza dal profilo di regime del modulo SeaCore", 1.0)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
