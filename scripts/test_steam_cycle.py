#!/usr/bin/env python3
"""Valida il ciclo a vapore di un turbogeneratore (Secondary.Examples.SteamCycle e i sottosistemi).

Banchi dei sottosistemi (devono solo andare a regime senza errori): TestLineaTurbina, TestSistemaAlimento.
CicloVapore: vapore saturo a 5.47 MPa imposto, linea della turbina + sistema di alimento, ritorno ai GV;
il ciclo parte dai valori di start e va a regime; a 600 s la valvola di ammissione passa dal 90 al 70 %.

A regime (599 s e 1199 s):
- massa: alimento restituito ai GV = vapore prelevato;
- energia: (vapore - alimento) + pompe = potenza della turbina + calore al mare (i serbatoi sono a regime);
- rendimento netto (turbina - pompe)/(vapore - alimento) tra il 28 e il 34 %;
- alimento a circa 140 °C (preriscaldatore spillato allo scarico AP); titolo allo scarico BP > 0.85.
Al gradino: la pressione nella cassa segue la portata (legge del cono del corpo AP).

Uso: python3 scripts/test_steam_cycle.py
"""
import sys

import numpy as np

from sim import Verifiche, run_model

PKG = "SeaCore.Secondary.Examples"


def main() -> int:
    v = Verifiche()
    for m in ("TestTurbineLine", "TestFeedwaterSystem"):
        run_model(f"{PKG}.{m}")
        print(f"{m}: a regime senza errori")

    df = run_model(f"{PKG}.SteamCycle")
    t = df["time"].to_numpy()
    righe = {}
    for tt in (599.0, 1199.0):
        f = df.iloc[np.searchsorted(t, tt)]
        righe[tt] = f
        print(f"CicloVapore a {tt:.0f} s")
        v.check("alimento = vapore [rel]", f["alimento.valvolaAlimento.m_flow"] / f["linea.m_vapore"] - 1, 1e-4)
        ingresso = f["Q_ciclo"] + f["alimento.W_pompe"]
        uscita = f["linea.W"] + f["linea.mare.Q"]
        v.check("energia: vapore - alimento + pompe = turbina + mare [rel]", ingresso / uscita - 1, 2e-3)
        v.check("rendimento netto tra 28 e 34 %", float(not 0.28 < f["rendimento"] < 0.34), 0)
        T_alim = f["alimento.tubiPreriscaldatore.medium[5].T"] - 273.15
        v.check("alimento a circa 140 °C [K]", T_alim - 140, 5)
        v.check("titolo allo scarico BP > 0.85", float(f["linea.bp2.x_out"] <= 0.85), 0)
        print(f"      vapore {f['linea.m_vapore']:.2f} kg/s, turbina {f['linea.W'] / 1e6:.2f} MW (AP {f['linea.ap.W'] / 1e6:.2f}, "
              f"BP {(f['linea.bp1.W'] + f['linea.bp2.W']) / 1e6:.2f}), pompe {f['alimento.W_pompe'] / 1e6:.3f} MW, "
              f"mare {f['linea.mare.Q'] / 1e6:.1f} MW, rendimento {100 * f['rendimento']:.2f} %; alimento {T_alim:.1f} °C, "
              f"condensatore {f['linea.condensatore.medium.p'] / 1e3:.2f} kPa, titolo allo scarico {f['linea.bp2.x_out']:.3f}")

    print("Gradino di apertura 90 -> 70 % (legge del cono del corpo AP)")
    a, b = righe[599.0], righe[1199.0]
    r_m = b["linea.ap.m_flow"] / a["linea.ap.m_flow"]
    r_p = b["linea.cassa.medium.p"] / a["linea.cassa.medium.p"]
    print(f"      portata x{r_m:.4f}, pressione nella cassa x{r_p:.4f}")
    v.check("pressione nella cassa proporzionale alla portata [rel]", r_p / r_m - 1, 0.01)
    return v.esito()


if __name__ == "__main__":
    sys.exit(main())
