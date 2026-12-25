"""TANDEM v1.1 e il suo ThermoPower 3.2: clone in build/tandem/ al commit fissato.

TANDEM non si committa: lo scarica questo modulo. Lo usano test_crosscheck_tandem.py (verifica code-to-code, V-23) e
scripts/run.sh per il package SeaCoreTP, che dipende da ThermoPower 3.2 di TANDEM (TP-D-03 in docs/SEACORETP.md).
I file di TANDEM e di ThermoPower non si modificano mai: prepara_tandem() si ferma se build/tandem/ ha modifiche
locali. Come SeaCoreTP usa le loro classi (involucri, ridichiarazioni, parametri, codice replicato) è registrato in
docs/SEACORETP.md.
Uso: python3 scripts/tandem.py   (scarica se serve, controlla che sia intatto e stampa il percorso di ThermoPower/package.mo)
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TD = ROOT / "build" / "tandem"
TD_URL = "https://gitlab.pam-retd.fr/tandem/tandem.git"
TD_COMMIT = "dc0fae77dca38d45265b3d7dcc3244e9bde1d898"  # release v1.1, 2025-04-01
THERMOPOWER = TD / "SupportingLibraries" / "ThermoPower" / "package.mo"  # ThermoPower 3.2, uses(Modelica 4.0.0)


def commit_attuale() -> str:
    r = subprocess.run(["git", "-C", str(TD), "rev-parse", "HEAD"], capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ""


def modifiche_locali() -> str:
    """File di build/tandem/ modificati, aggiunti o tolti rispetto a TD_COMMIT (git status --porcelain); vuoto se intatto."""
    r = subprocess.run(["git", "-C", str(TD), "status", "--porcelain"], capture_output=True, text=True, check=True)
    return r.stdout.strip()


def prepara_tandem() -> None:
    """Clona TANDEM in build/tandem/ (se manca), lo porta a TD_COMMIT e controlla che i suoi file siano intatti."""
    if not (TD / "TANDEM" / "package.mo").exists():
        subprocess.run(["git", "clone", "--no-checkout", TD_URL, str(TD)], check=True)
        # sempre, anche se HEAD e' gia' TD_COMMIT: --no-checkout lascia la cartella senza file
        subprocess.run(["git", "-C", str(TD), "checkout", "-q", TD_COMMIT], check=True)
    if commit_attuale() != TD_COMMIT:
        subprocess.run(["git", "-C", str(TD), "checkout", "-q", TD_COMMIT], check=True)
    if commit_attuale() != TD_COMMIT:
        sys.exit(f"TANDEM non è al commit {TD_COMMIT} in {TD}")
    if modifiche_locali():
        sys.exit(f"TANDEM/ThermoPower modificati in {TD} (vietato, docs/SEACORETP.md):\n{modifiche_locali()}")


if __name__ == "__main__":
    prepara_tandem()
    print(THERMOPOWER)
