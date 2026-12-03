"""Helper comune per i test: simula un modello con run.sh e restituisce il CSV come DataFrame.

Con la variabile d'ambiente SIM_RIUSA=1 una simulazione già riuscita in build/ (log di run.sh con la simulazione
terminata con successo, senza stopTime ridotto, e run partito dopo l'ultima modifica di src/) viene riusata invece di rifarla: serve per le prove lunghe (scenari della nave
completa), lanciate prima in parallelo. Se il CSV c'è ma non è riusabile, con SIM_RIUSA=1 il test fallisce invece di
rifare la simulazione, per non sovrascrivere un risultato lungo.
"""
import os
import subprocess
import sys
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parent.parent

# Navi dei test di scenario (opzione --nave): package degli scenari e soglie che dipendono dalla nave.
# - v_nom: velocità di progetto [nodi] (Propulsion.Data.NavalShip / ContainerShip);
# - v_meta: banda di velocità con metà propulsione (scatto di un TG): 0.68-0.88 v_nom, attorno a v_nom 0.5^(1/3);
# - v_scram: velocità massima a fine prova dopo lo scram (1800 s senza propulsione). Militare: 5 nodi (abbrivio
#   libero v0/(1 + t/tau), tau = m (1 + m_agg)/(k v0) = 127 s: 1.7 nodi). Portacontainer: tau = 495 s, 5.5 nodi in
#   abbrivio libero; 7 nodi lasciano il margine della rampa di 30 s della propulsione in emergenza.
# - emergenza_blackout: nel blackout la frequenza scende sotto 58 Hz e la logica dichiara l'emergenza (militare, hotel
#   6 MW); nella portacontainer il diesel da 8 MW regge da solo hotel 2.5 MW + ausiliari sopra 58 Hz: niente emergenza,
#   si controlla invece che il diesel regga i carichi sopra 58 Hz con la propulsione nulla (decisione del 2026-10-09).
# t_meta: istante di lettura del piano a metà carico in LoadChange, poco prima del ritorno (portacontainer: ritorno a
# 2400 s invece di 3000 s, prima che la portata di surge del pressurizzatore si annulli, C-07); crash_esito_riportato: nel
# crash stop dell'iPWR scram ed esito si riportano e non si verificano (portacontainer: R-CS-8)
NAVI = {
    "militare": {"pkg": "SeaCore.Plant.Examples", "v_nom": 25.0, "v_meta": (17.0, 22.0), "v_scram": 5.0,
                 "emergenza_blackout": True, "limitatore_crash": True,
                 "t_meta": 2990, "crash_esito_riportato": False},
    "portacontainer": {"pkg": "SeaCore.Plant.Examples.ContainerShip", "v_nom": 25.47, "v_meta": (17.3, 22.4),
                       "v_scram": 7.0, "emergenza_blackout": False, "limitatore_crash": False,
                       "t_meta": 2390, "crash_esito_riportato": True},
}


def nave_da_argv(argv: list[str]) -> tuple[str, dict, list[str]]:
    """Legge --nave NOME (portacontainer di default) dagli argomenti; restituisce nome, dati della nave e argomenti
    restanti. La nave militare a 2 assi resta raggiungibile con --nave militare."""
    nome = "portacontainer"
    if "--nave" in argv:
        i = argv.index("--nave")
        nome, argv = argv[i + 1], argv[:i] + argv[i + 2:]
    if nome not in NAVI:
        sys.exit(f"FAIL: nave sconosciuta {nome} (note: {', '.join(NAVI)})")
    return nome, NAVI[nome], argv


def riusabile(model: str) -> bool:
    """True se build/ contiene una simulazione riuscita di model, partita dopo l'ultima modifica di src/."""
    csv, log, mos = (ROOT / "build" / f"{model}_res.csv", ROOT / "build" / f"run_{model}.log",
                     ROOT / "build" / f"run_{model}.mos")
    if not (csv.exists() and log.exists() and mos.exists()):
        return False
    # simulazione completa (niente stopTime ridotto da riga di comando) e terminata con successo
    if "stopTime=" in mos.read_text() or "The simulation finished successfully" not in log.read_text(errors="replace"):
        return False
    # il run deve essere partito (.mos scritto da run.sh prima di compilare) dopo l'ultima modifica di src/: un run lungo
    # partito prima di una modifica e finito dopo ha il CSV più recente di src/, ma è compilato dal codice vecchio
    ultimo_src = max(p.stat().st_mtime for p in (ROOT / "src").rglob("*") if p.is_file())
    return mos.stat().st_mtime > ultimo_src


def run_model(model: str, stop_time: float | None = None) -> pd.DataFrame:
    """Lancia scripts/run.sh; se fallisce stampa la coda del log ed esce con codice 1 (SIM_RIUSA=1: vedi sopra)."""
    if stop_time is None and os.environ.get("SIM_RIUSA") == "1":
        if riusabile(model):
            print(f"      (riuso build/{model}_res.csv)")
            df = pd.read_csv(ROOT / "build" / f"{model}_res.csv")
            df.columns = [c.strip().strip('"') for c in df.columns]
            return df
        if (ROOT / "build" / f"{model}_res.csv").exists():
            # un nuovo run sovrascriverebbe il CSV (magari di ore di simulazione, incompleta o obsoleta): si rilancia a mano
            print(f"FAIL: SIM_RIUSA=1 ma build/{model}_res.csv non è riusabile (simulazione incompleta, fallita o più "
                  f"vecchia di src/); non lo sovrascrivo: rilancia a mano scripts/run.sh {model}")
            sys.exit(1)
    cmd = [str(ROOT / "scripts" / "run.sh"), model]
    if stop_time is not None:
        cmd.append(str(stop_time))
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stdout[-3000:], r.stderr[-3000:], sep="\n")
        print(f"FAIL: run.sh non è riuscito per {model}")
        sys.exit(1)
    df = pd.read_csv(ROOT / "build" / f"{model}_res.csv")
    df.columns = [c.strip().strip('"') for c in df.columns]
    return df


class Verifiche:
    """Raccoglie i controlli e stampa l'esito finale PASS/FAIL."""

    def __init__(self) -> None:
        self.falliti = 0

    def check(self, nome: str, errore: float, tolleranza: float) -> None:
        ok = abs(errore) <= tolleranza
        self.falliti += not ok
        print(f"  [{'OK ' if ok else 'NO '}] {nome}: errore {errore:.3e} (tolleranza {tolleranza:.1e})")

    def esito(self) -> int:
        print("PASS" if self.falliti == 0 else f"FAIL ({self.falliti} controlli falliti)")
        return 0 if self.falliti == 0 else 1
