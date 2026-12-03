#!/usr/bin/env python3
"""Valida la nave completa a 2 anelli a regime (SteadyState, 3000 s alla velocità di progetto).

Il ciclo a vapore e i GV partono dai valori di start; il test guarda l'ultimo tratto (2500-3000 s).
- Bilancio di energia globale: P_reattore + pompe = turbine + calore al mare.
- Quadro: turbine = potenza elettrica + perdite dei generatori; potenza elettrica = carichi (hotel, ausiliari,
  propulsione), a meno della regolarizzazione dei carichi a potenza costante (2e-4).
- Massa: primario costante (esatto); ogni treno del ciclo a vapore costante a meno della coerenza IF97.
- Regolazioni a regime: 60 Hz, T media = 295 °C, p pressurizzatore = 15.5 MPa, livello GV = 1.5 m, velocità di
  progetto della nave (25 nodi la militare, 25.47 la portacontainer).
- Regime davvero raggiunto: derivate delle grandezze principali trascurabili nell'ultimo tratto.

Uso: python3 scripts/test_loop_pwr_ship.py [--nave portacontainer|militare]   (portacontainer di default:
     Plant.Examples.ContainerShip, 1 asse con 2 motori in tandem; militare: Plant.Examples; con SIM_RIUSA=1 riusa il CSV)
"""
import sys

import numpy as np

from sim import Verifiche, nave_da_argv, run_model


def main() -> int:
    nave, N, _ = nave_da_argv(sys.argv[1:])
    print(f"Nave: {nave}")
    v = Verifiche()
    df = run_model(f"{N['pkg']}.SteadyState")
    df.columns = [c.replace("impianto.", "") for c in df.columns]
    t = df["time"].to_numpy()
    f = df.iloc[-1]
    ult = t > 2500

    print("Bilanci a regime")
    ingresso = f["P_termica"] + f["W_pompe"]
    uscita = f["P_turbine"] + f["Q_mare"]
    v.check("energia: reattore + pompe = turbine + mare [rel]", ingresso / uscita - 1, 1e-3)
    v.check("quadro: turbine = elettrica + perdite [rel]", f["P_turbine"] / (f["P_elettrica"] + f["P_perdite_gen"]) - 1, 1e-4)
    v.check("quadro: elettrica = carichi [rel]", f["P_elettrica"] / f["P_carichi"] - 1, 5e-4)
    # IF97 in (p, h) vicino al punto critico (pressurizzatore): coerenza di circa 1e-6 su 3000 s
    v.check("massa del primario costante [rel]", np.ptp(df["primario.M_totale"]) / f["primario.M_totale"], 1e-5)
    for k in (1, 2):
        m = df[f"M_secondario[{k}]"].to_numpy()
        v.check(f"massa del treno {k} del ciclo a vapore [rel]", np.ptp(m) / m.mean(), 1e-4)

    print("Regolazioni a regime")
    v.check("frequenza 60 Hz [Hz]", f["f"] - 60, 0.01)
    v.check("T media = 295 °C [K]", f["T_media.y"] - 568.15, 0.2)
    v.check("pressione del pressurizzatore 15.5 MPa [MPa]", (f["primario.p_prz"] - 15.5e6) / 1e6, 0.02)
    for k in (1, 2):
        v.check(f"livello del GV {k} = 1.5 m [m]", f[f"gv[{k}].livello"] - 1.5, 0.05)
    v.check(f"velocità {N['v_nom']} nodi [nodi]", f["v_nodi"] - N["v_nom"], 0.2)

    print("Regime raggiunto (ultimi 500 s)")
    for nome, scala in [("P_termica", 180e6), ("P_turbine", 60e6), ("v_nodi", N["v_nom"])]:
        x = df[nome].to_numpy()[ult]
        v.check(f"{nome} fermo (variazione relativa)", np.ptp(x) / scala, 2e-3)

    print(f"      reattore {f['P_termica'] / 1e6:.1f} MW (n = {f['primario.nocciolo.n']:.3f}), turbine {f['P_turbine'] / 1e6:.2f} MW, "
          f"mare {f['Q_mare'] / 1e6:.1f} MW, elettrica {f['P_elettrica'] / 1e6:.2f} MW "
          f"(propulsione {f['P_propulsione'] / 1e6:.1f}, hotel {f['hotel.P_assorbita'] / 1e6:.1f}, ausiliari "
          f"{f['ausiliari.P_assorbita'] / 1e6:.2f}); rendimento elettrico {100 * f['P_elettrica'] / f['P_termica']:.1f} %; "
          f"vapore a {f['gv[1].p_vapore'] / 1e6:.2f} MPa; {f['v_nodi']:.2f} nodi")
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
