#!/usr/bin/env python3
"""SeaCoreTP: nave di riferimento a 2 anelli della portacontainer su ThermoPower e TANDEM, regime e 7 scenari.

- Generatore: src/SeaCoreTP/Plant/LoopPWRShip.mo coincide con la trasformazione della nave SeaCore
  (scripts/tp_nave_anelli.py --controlla, TP-D-24).
- Tutti i controlli di test_loop_pwr_ship.py (bilanci globali e regolazioni a regime) e di test_scenarios.py (regime e 7
  scenari), con le stesse soglie, sugli scenari SeaCoreTP.Plant.Examples.ContainerShip, che hanno gli stessi nomi. Unica
  soglia diversa: la massa del primario a regime, 1e-4 invece di 1e-5. Il bilancio di massa di Flow1DFV (ThermoPower) deriva
  la densita' media di un volume solo rispetto alla sua entalpia di uscita: errore A l/2 drho/dh (dh_j - dh_{j+1}), limitato
  e senza deriva (A-TP-TH-04). Ricostruito dai risultati spiega 0.838 kg dei 0.834 osservati; il residuo, 0.02 kg, e' quello
  della nave SeaCore (TP-29).
- Confronto code-to-code con la nave SeaCore (simulazione in build/): stesso esito dello scram,
  potenza del reattore finale entro il 3 % della nominale, velocità finale entro 0,5 nodi, frequenza minima entro
  0,5 Hz (come test_tp_scenarios_ipwr.py), livello finale del GV 1 entro 10 cm; tabella dei segnali principali.

CrashStop e LoadChange si inizializzano con -noHomotopyOnFirstTry (A-TP-NUM-11; run.sh: SIM_FLAGS=-noHomotopyOnFirstTry):
con l'omotopia non partono. Gli altri sei partono con l'omotopia, come in SeaCore: senza, lo Scram si ferma a 2579,7 s
per l'oscillazione delle portate interne dei tubi del preriscaldatore (A-NUM-17), con l'omotopia arriva a 3000 s.

Uso: python3 scripts/test_tp_loop_pwr_ship.py   (SIM_RIUSA=1 riusa le simulazioni riuscite in build/)
"""
import subprocess
import sys
from pathlib import Path

sys.argv = sys.argv[:1]  # i test importati leggono la nave dagli argomenti: portacontainer
import test_loop_pwr_ship as regime  # noqa: E402
import test_scenarios as scenari  # noqa: E402
import test_tp_scenarios_ipwr as tp_ipwr  # noqa: E402
from sim import Verifiche, nave_da_argv, run_model  # noqa: E402
from test_tp_primary_same_bench import run_tp  # noqa: E402

PKG_TP = "SeaCoreTP.Plant.Examples.ContainerShip"
PKG_SC = "SeaCore.Plant.Examples.ContainerShip"
SCENARI = ("SteadyState", "LoadChange", "CrashStop", "HeavySea", "Scram", "PumpLoss", "TurbineTrip", "Blackout")
SEGNALI = [s for s in tp_ipwr.SEGNALI if "surriscaldamento" not in s[1]] + [("livello GV 1 [m]", "gv[1].livello", 1)]

SENZA_OMOTOPIA = ("CrashStop", "LoadChange")


def run_nave(model):
    """Scenario della nave: senza omotopia solo dove con l'omotopia non parte (A-TP-NUM-11)."""
    return run_tp(model) if model.rsplit(".", 1)[-1] in SENZA_OMOTOPIA else run_model(model)


class VerificheTP(Verifiche):
    """Stesse verifiche di SeaCore; sulla massa del primario la soglia dell'errore noto dei tubi ThermoPower (A-TP-TH-04)."""

    def check(self, nome, errore, tolleranza):
        super().check(nome, errore, 1e-4 if nome == "massa del primario costante [rel]" else tolleranza)


def scram(df):
    return float(df["primario.nocciolo.protezioni.t_trip"].iloc[-1] > 0)


def confronto(v, nome):
    tp, t = scenari.carica(nome)
    sc = run_model(f"SeaCore.Plant.Examples.ContainerShip.{nome}").rename(
        columns=lambda c: c.replace("impianto.", ""))
    s_tp, s_sc = t > 1500, sc["time"].to_numpy() > 1500
    print(f"{nome}: dopo 1500 s               SeaCoreTP min / max / fine     SeaCore min / max / fine")
    for lab, c, k in SEGNALI:
        if c not in tp or c not in sc:
            continue
        a, b = tp[c].to_numpy()[s_tp] * k, sc[c].to_numpy()[s_sc] * k
        print(f"      {lab:28s} {a.min():9.3f} {a.max():9.3f} {a[-1]:9.3f}   {b.min():9.3f} {b.max():9.3f} {b[-1]:9.3f}")
    for lab, errore, tolleranza in code_to_code(tp, sc):
        v.check(f"{nome}: {lab}", errore, tolleranza)
    a, b = tp_ipwr.tempo_simulazione(f"{PKG_TP}.{nome}"), tp_ipwr.tempo_simulazione(f"{PKG_SC}.{nome}")
    print(f"      costo: {a:.0f} s per {t[-1]:.0f} s simulati (SeaCore {b:.0f} s, rapporto {a / b:.2f})")


def code_to_code(tp, sc):
    """Le verifiche della nave iPWR (test_tp_scenarios_ipwr.code_to_code, con lo scram dal tempo di trip) e il livello
    finale del GV 1 entro 0,1 m; usate anche dal notebook seacoretp/01_comparison."""
    return tp_ipwr.code_to_code(tp, sc, scram) + [
        ("livello finale del GV 1 come SeaCore [m]", tp["gv[1].livello"].iloc[-1] - sc["gv[1].livello"].iloc[-1], 0.1)]


def main() -> int:
    v = VerificheTP()
    print("Generatore della nave")
    r = subprocess.run([sys.executable, str(Path(__file__).with_name("tp_nave_anelli.py")), "--controlla"],
                       capture_output=True, text=True)
    print("      " + r.stdout.strip())
    v.check("nave SeaCoreTP a 2 anelli generata dalla nave SeaCore", float(r.returncode != 0), 0)
    nome, dati, resto = nave_da_argv([])
    regime.nave_da_argv = lambda argv: (nome, {**dati, "pkg": PKG_TP}, resto)
    regime.Verifiche = scenari.Verifiche = lambda: v
    scenari.PKG = PKG_TP
    regime.run_model = scenari.run_model = run_nave
    print("\nControlli di test_loop_pwr_ship.py")
    regime.main()
    print("\nControlli di test_scenarios.py")
    scenari.main()
    print("\nConfronto con la nave SeaCore")
    for s in SCENARI:
        confronto(v, s)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
