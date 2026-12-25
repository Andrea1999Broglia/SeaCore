#!/usr/bin/env python3
"""Portability of SeaCore to Dymola: pedantic check, translation and simulation of the
Examples in Dymola, and comparison of the trajectories with the OpenModelica results in build/.

With --tp the same for the Examples of SeaCoreTP (user's rule of 2026-12-12: every SeaCoreTP model is at least
tried in Dymola, the outcome recorded even when it fails): ThermoPower 3.2 and TANDEM v1.1 from build/tandem/ (checked
by scripts/tandem.py), SeaCore and SeaCoreTP are copied to the Windows folder and opened in this order, as run.sh loads
them in omc. An OpenModelica run whose only simflag is -noHomotopyOnFirstTry (A-TP-NUM-08, -11: initialisation path
only) is compared like the others.

For each example (models in the Examples sub-packages with an experiment annotation):
- the library in src/SeaCore is copied to a Windows folder (Dymola compiles on the Windows file system);
- one Dymola process per model (headless, /nowindow) with Advanced.PedanticModelica = true runs checkModel and
  simulateModel with the start/stop time, tolerance and output interval of the experiment annotation, DASSL as in omc
  (simulateModel without arguments would use stopTime = 1, not the annotation); if the OpenModelica run in build/ used a
  reduced stopTime (run_<model>.mos) the same stopTime is used, if it used simflags (-override) the comparison is skipped;
- the Dymola result (.mat, binTrans) is compared with build/<model>_res.csv on all the variables with the same name:
  Dymola interpolated on the OpenModelica time grid, error normalised with the excursion of the variable
  (scale = max(ptp, 1e-3 |y|max, 1e-4 in SI units)); the RMS over time is the measure, the maximum is reported (it is dominated by
  the events, which the two solvers locate at slightly different times); the samples within 1.5 output intervals of
  an event (times duplicated in either file) are excluded; not compared: h_outflow of the ports and the net balances
  of the volumes (mb_flow, Hb_flow, dM_r, dE_dt, dM_dt), see ESCLUSE.

LICENZA for a model: Dymola refuses it as "too complex for the current license" (size limit of the licence, not a
portability result; counted apart, not as FAIL).
PASS for a model: check and simulation successful and normalised RMS error below --soglia (default 1e-2) for all the
compared variables. Summary in build/dymola/riepilogo.csv (rows of the models run replaced, the others kept), Dymola
logs and results in the Windows folder.

SCADUTO for a model: the simulation did not end within --timeout; only its dymosim is killed and the partial result is
compared up to the time reached (t_raggiunto in the summary). Counted apart; the script fails as for a FAIL.

Usage: python3 scripts/test_dymola.py [filtro ...] [--tp] [--navi] [--solo-check] [--soglia S] [--timeout T] [--stop S]
                                      [--paralleli N] [--senza-confronto] [--riusa]
  filtro       substrings of the model names (all the examples if absent; the ships Plant.* and ControlsIPWR only
               with --navi); a filter ending in $ matches the end of the name
               (ContainerShip.Scram$: not ScramIPWR)
  --tp         the Examples of SeaCoreTP instead of those of SeaCore
  --solo-check pedantic check only (no simulation)
  --stop S     stopTime at most S s (a first stretch of the slow ships: initialisation and the start compared)
  --paralleli N  N Dymola processes at a time (default 1; the network licence allowed at least 2)
  --senza-confronto  Dymola runs only, comparison left to a later --riusa (outcome SIMULATO: e.g. while the
               OpenModelica results are being regenerated, or to spare memory when the ship CSVs are large)
  --riusa      reuse the Dymola results already in the Windows folder (comparison only)
Requires Dymola 2025x on Windows with a valid licence (network licence: VPN connected).
"""
import concurrent.futures
import pathlib
import re
import shutil
import subprocess
import sys
import time
import warnings

import numpy as np
import pandas as pd
import scipy.io as sio

ROOT = pathlib.Path(__file__).resolve().parents[1]
DYMOLA = pathlib.Path("/mnt/c/Program Files/Dymola 2025x/bin64/Dymola.exe")
WIN_DIR = "C:/Users/andre/SeaCore_dymola"
WSL_DIR = pathlib.Path("/mnt/c/Users/andre/SeaCore_dymola")
OUT = ROOT / "build" / "dymola"
PESANTI = ("SeaCore.Plant.", "SeaCore.Controls.Examples.ControlsIPWR", "SeaCoreTP.Plant.")
# Libraries opened before each model, in order (as the loadFile lines of run.sh): name of the folder in WIN_DIR
LIBRERIE = {"SeaCore": ["SeaCore"], "SeaCoreTP": ["ThermoPower", "TANDEM", "SeaCore", "SeaCoreTP"]}
# simflags of the OpenModelica run that change only the initialisation path, not the model: comparison kept
FLAGS_SOLO_INIZIALIZZAZIONE = {"-noHomotopyOnFirstTry"}
# Variables not compared: outflow enthalpies of the ports (meaningful only when the fluid leaves through them; at zero or
# entering flow each tool sets them differently) and net balances of the volumes (mb_flow, Hb_flow, dM_r, and dE_dt,
# dM_dt of the SeaCoreTP/ThermoPower volumes: zero at steady state, the comparison would measure numerical noise)
ESCLUSE = re.compile(r"h_outflow|\bmb_flow|\bHb_flow|\bdM_r\b|\bdE_dt\b|\bdM_dt\b")
SCALA_MIN = 1e-4  # absolute floor of the normalisation scale (SI units): quantities that stay below it are noise


def annotazione_experiment(f):
    """experiment annotation of the model in f, or the one inherited from a base model in the same folder (as omc and
    Dymola do: e.g. LoopPrimarySteamFlowControlSavannah); None if absent."""
    t = f.read_text()
    m = re.search(r"experiment\s*\(([^)]*)\)", t)
    if m:
        return m.group(1)
    for base in re.findall(r"^\s*extends\s+([\w.]+)", t, re.M):
        g = f.with_name(base.split(".")[-1] + ".mo")
        if g != f and g.exists() and (e := annotazione_experiment(g)):
            return e
    return None


def esempi():
    """Examples with an experiment annotation (own or inherited): name -> dict(StartTime, StopTime, Tolerance, Interval)."""
    out = {}
    for f in sorted((ROOT / "src").rglob("Examples/**/*.mo")):
        t = f.read_text()
        if f.name == "package.mo" or re.search(r"^\s*partial\s+model", t, re.M):
            continue
        e = annotazione_experiment(f)
        if e is None:
            continue
        exp = {k: float(v) for k, v in re.findall(r"(\w+)\s*=\s*([-+0-9.eE]+)", e)}
        out[".".join(f.relative_to(ROOT / "src").with_suffix("").parts)] = exp
    return out


def run_om(model):
    """stopTime and simflags of the OpenModelica run that produced build/<model>_res.csv (None if absent)."""
    mos = ROOT / "build" / f"run_{model}.mos"
    if not mos.exists():
        return None, None
    t = mos.read_text()
    s = re.search(r"stopTime=([-+0-9.eE]+)", t)
    f = re.search(r'simflags="([^"]*)"', t)
    return (float(s.group(1)) if s else None), (f.group(1) if f else None)


def script_dymola(model, exp, stop, solo_check):
    d = f"{WIN_DIR}/risultati/{model}"
    righe = [
        "Advanced.TranslationInCommandLog = true;",
        "Advanced.PedanticModelica = true;",
        f'cd("{d}");',
    ]
    if model.startswith("SeaCoreTP."):
        # TANDEM declares reactivity types with displayUnit "pcm", "pcm/K", "pcm/m" and "pcm/(kg/m3)", unknown to
        # Dymola: the pedantic check stops on them. They are defined here, as a user would in displayunit.mos
        righe += [f'defineUnitConversion("{u}", "pcm{s}", 1e5);'
                  for u, s in (("1", ""), ("1/K", "/K"), ("1/m", "/m"), ("1/(kg/m3)", "/(kg/m3)"))]
    for lib in LIBRERIE[model.split(".")[0]]:
        righe += [f'ok = openModel("{WIN_DIR}/{lib}/package.mo", changeDirectory=false);',
                  f'Modelica.Utilities.Streams.print("@@open_{lib} " + String(ok));']
    righe += [
        f'ok = checkModel("{model}");',
        'Modelica.Utilities.Streams.print("@@check " + String(ok));',
    ]
    if not solo_check:
        start = exp.get("StartTime", 0.0)
        tol = exp.get("Tolerance", 1e-6)
        intervallo = exp.get("Interval", (stop - start)/500)
        righe += [
            f'ok = simulateModel("{model}", startTime={start}, stopTime={stop}, outputInterval={intervallo}, '
            f'tolerance={tol}, method="Dassl", resultFile="res");',
            'Modelica.Utilities.Streams.print("@@simulate " + String(ok));',
        ]
    righe += [f'savelog("{d}/log.txt");', "exit();"]
    return "\n".join(righe) + "\n"


def lancia(model, exp, stop, solo_check, timeout):
    wd = WSL_DIR / "risultati" / model
    if wd.exists():
        shutil.rmtree(wd)
    wd.mkdir(parents=True)
    (wd / "script.mos").write_text(script_dymola(model, exp, stop, solo_check))
    t0 = time.time()
    try:
        subprocess.run([str(DYMOLA), "/nowindow", f"{WIN_DIR}/risultati/{model}/script.mos".replace("/", "\\")],
                       cwd=WSL_DIR, timeout=timeout, capture_output=True)
        scaduto = False
    except subprocess.TimeoutExpired:
        # only the simulation executable of this model is killed (Dymola then finishes the script and writes the log):
        # a Dymola window of the user and the simulations of other models running in parallel stay
        ferma_dymosim(model)
        scaduto = True
        time.sleep(20)
    return time.time() - t0, scaduto


def ferma_dymosim(model):
    """Kill the dymosim.exe running from the folder of this model (identified by its executable path)."""
    cartella = f"{WIN_DIR}/risultati/{model}/".replace("/", "\\")
    comando = ("Get-CimInstance Win32_Process -Filter \"Name='dymosim.exe'\" | "
               f"Where-Object {{ $_.ExecutablePath -like '{cartella}*' }} | "
               "ForEach-Object { Stop-Process -Id $_.ProcessId -Force }")
    subprocess.run(["powershell.exe", "-NoProfile", "-Command", comando], cwd=WSL_DIR, capture_output=True,
                   timeout=120)


def tempo_raggiunto(model):
    """Last simulated time written by Dymola in the log (None if absent)."""
    f = WSL_DIR / "risultati" / model / "log.txt"
    t = re.findall(r"Simulating: Time = ([-+0-9.eE]+) of", f.read_text(errors="replace")) if f.exists() else []
    return float(t[-1]) if t else None


def leggi_log(model):
    f = WSL_DIR / "risultati" / model / "log.txt"
    if not f.exists():
        return {}, "log assente"
    t = f.read_text(errors="replace")
    esiti = dict(re.findall(r"^@@(\w+) (\w+)", t, re.M))
    errori = [r.strip() for r in t.splitlines() if re.search(r"\bError\b|ERROR|failed", r)]
    return esiti, " | ".join(errori[:3])


def leggi_mat(f):
    """Dymola result (binTrans, version 1.1): dict name -> (array over time | constant), time vector."""
    m = sio.loadmat(f, chars_as_strings=False)
    nomi = ["".join(c).rstrip("\x00 ").strip() for c in np.asarray(m["name"]).T]
    info = np.asarray(m["dataInfo"])
    if info.shape[0] != len(nomi):
        info = info.T
    d1, d2 = np.asarray(m["data_1"]), np.asarray(m["data_2"])
    # binTrans (Dymola default): data_1 and data_2 are stored one variable per row; transposed here to one time point
    # per row (deciding from the shapes fails when a model has more variables than time points)
    if "binTrans" in "".join(np.asarray(m["Aclass"]).ravel().astype(str)):
        d1, d2 = d1.T, d2.T
    t = d2[:, 0]
    var = {}
    for nome, (mat, col) in zip(nomi, info[:, :2]):
        mat, col = int(mat), int(col)
        segno, j = (1 if col >= 0 else -1), abs(col) - 1
        if mat == 2:
            var[nome] = segno*d2[:, j]
        elif mat == 1:
            var[nome] = segno*d1[0, j]
        elif mat == 0:
            var[nome] = t
    return var, t


def confronta(model, soglia, stop):
    mat = WSL_DIR / "risultati" / model / "res.mat"
    csv = ROOT / "build" / f"{model}_res.csv"
    if not mat.exists():
        return None, "risultato Dymola assente"
    dv, td = leggi_mat(mat)
    cols = [c.strip().strip('"') for c in pd.read_csv(csv, nrows=0).columns]
    comuni = [c for c in cols if c in dv and c != "time" and np.ndim(dv[c]) == 1 and not ESCLUSE.search(c)]
    # the OpenModelica file is read in chunks: only the rows up to the end of the Dymola result are kept (a ship CSV
    # is 0.5-2 GB, a Dymola run of the first 60 s needs a few rows), the scale is accumulated on the whole trajectory
    insieme = set(comuni) | {"time"}
    pezzi, mn, mx, t_ultimo_om = [], None, None, None
    for ch in pd.read_csv(csv, usecols=lambda c: c.strip().strip('"') in insieme, chunksize=2000):
        ch.columns = [c.strip().strip('"') for c in ch.columns]
        v = ch[comuni].to_numpy(dtype=float)
        a, b = v.min(axis=0), v.max(axis=0)
        mn, mx = (a, b) if mn is None else (np.minimum(mn, a), np.maximum(mx, b))
        t_ultimo_om = float(ch["time"].iloc[-1])
        pezzi.append(ch[ch["time"] <= td[-1] + 1e-9])
    om = pd.concat(pezzi)
    escursione = dict(zip(comuni, mx - mn))
    massimo = dict(zip(comuni, np.maximum(np.abs(mn), np.abs(mx))))
    # events: times duplicated in either file (both tools store the values before and after the event)
    t_om = om["time"].to_numpy()
    eventi = np.union1d(t_om[1:][np.diff(t_om) == 0], td[1:][np.diff(td) == 0])
    om = om.drop_duplicates("time", keep="last")
    to = om["time"].to_numpy()
    tf = min(to[-1], td[-1])
    s = to <= tf + 1e-9
    # samples within 1.5 output intervals of an event are excluded: a discontinuity sampled at slightly different
    # times would weigh a whole excursion on one sample, independently of the model
    dt = np.median(np.diff(to)) if len(to) > 1 else 0.0
    if len(eventi):
        vicino = np.abs(to[:, None] - eventi[None, :]).min(axis=1) <= 1.5*dt
        s = s & ~vicino
    # Dymola keeps both values at an event (duplicate times): the last one, as for omc
    _, ultimo = np.unique(td[::-1], return_index=True)
    idx = len(td) - 1 - ultimo
    righe = []
    for c in comuni:
        yo = om[c].to_numpy(dtype=float)[s]
        yd = np.interp(to[s], td[idx], dv[c][idx])
        # scale on the whole OpenModelica trajectory, events included (not on the compared samples only)
        scala = max(escursione[c], 1e-3*massimo[c], SCALA_MIN)
        e = np.abs(yd - yo)/scala
        righe.append((c, float(np.sqrt(np.mean(e**2))), float(e.max()), float(yo[-1]), float(yd[-1])))
    r = pd.DataFrame(righe, columns=["variabile", "rms", "max", "finale_om", "finale_dymola"]).sort_values(
        "rms", ascending=False)
    r.to_csv(OUT / f"{model}_confronto.csv", index=False)
    info = {"variabili": len(r), "oltre_soglia": int((r["rms"] > soglia).sum()),
            "rms_peggiore": float(r["rms"].iloc[0]) if len(r) else 0.0,
            "variabile_peggiore": r["variabile"].iloc[0] if len(r) else "",
            "t_finale": tf, "t_finale_om": t_ultimo_om, "t_finale_dymola": float(td[-1]),
            "eventi": len(eventi), "campioni_esclusi": int((to <= tf + 1e-9).sum() - s.sum())}
    return info, ""


def salva_riepilogo(righe):
    """build/dymola/riepilogo.csv updated in place: the rows of the models just run replace the old ones, the others
    stay (a run on a subset must not lose the summary of the full run)."""
    f = OUT / "riepilogo.csv"
    nuovo = pd.DataFrame(righe)
    if f.exists():
        vecchio = pd.read_csv(f)
        vecchio = vecchio[~vecchio["modello"].isin(nuovo["modello"])]
        with warnings.catch_warnings():  # columns all-NA in one of the two (e.g. t_raggiunto of older rows)
            warnings.simplefilter("ignore", FutureWarning)
            nuovo = (pd.concat([vecchio, nuovo]) if len(vecchio) else nuovo).sort_values("modello")
    nuovo.to_csv(f, index=False)


def esegui(model, exp, opz, solo_check, riusa, senza_confronto=False):
    """Dymola run (or reuse) and comparison of one model: the row of the summary."""
    stop_om, flags_om = run_om(model)
    stop = stop_om if stop_om is not None else exp.get("StopTime", 1.0)
    if opz["--stop"] is not None:
        stop = min(stop, opz["--stop"])
    durata, scaduto = (0.0, False) if riusa else lancia(model, exp, stop, solo_check, opz["--timeout"])
    esiti, errori = leggi_log(model)
    ok_check, ok_sim = esiti.get("check") == "true", esiti.get("simulate") == "true"
    t_raggiunto = tempo_raggiunto(model)
    riga = {"modello": model, "check": ok_check, "simulazione": ok_sim if not solo_check else None,
            "durata_s": round(durata, 1), "scaduto": scaduto, "stopTime": stop, "t_raggiunto": t_raggiunto,
            "errori": errori}
    nota = ""
    # a run stopped by --timeout is compared up to the time it reached (partial result, outcome SCADUTO)
    if senza_confronto:
        nota = "confronto rinviato (--senza-confronto): rifarlo con --riusa"
    elif not solo_check and (ok_sim or scaduto):
        if flags_om and set(flags_om.split()) - FLAGS_SOLO_INIZIALIZZAZIONE:
            nota = f"confronto saltato: CSV di OpenModelica con simflags {flags_om}"
        elif not (ROOT / "build" / f"{model}_res.csv").exists():
            nota = "confronto saltato: CSV di OpenModelica assente"
        else:
            try:
                info, nota = confronta(model, opz["--soglia"], stop)
            except Exception as e:  # partial result file not readable
                info, nota = None, f"confronto fallito: {e}"
            if info:
                riga.update(info)
    riga["nota"] = nota
    passa = ok_check and (solo_check or (ok_sim and not senza_confronto and riga.get("oltre_soglia", 0) == 0))
    # model above the size limit of the Dymola licence: not a portability result, counted apart
    licenza = "too complex for the current license" in errori
    riga["esito"] = ("PASS" if passa else "LICENZA" if licenza else "SCADUTO" if scaduto and ok_check
                     else "SIMULATO" if ok_sim and senza_confronto else "FAIL")
    return riga


def main() -> int:
    argv = sys.argv[1:]
    opz = {"--soglia": 1e-2, "--timeout": 7200.0, "--stop": None, "--paralleli": 1}
    for k in opz:
        if k in argv:
            i = argv.index(k)
            opz[k] = float(argv[i + 1])
            argv = argv[:i] + argv[i + 2:]
    navi, solo_check, riusa, tp = "--navi" in argv, "--solo-check" in argv, "--riusa" in argv, "--tp" in argv
    senza_confronto = "--senza-confronto" in argv
    filtri = [a for a in argv if not a.startswith("--")]
    ignote = [a for a in argv if a.startswith("-")
              and a not in ("--navi", "--solo-check", "--riusa", "--tp", "--senza-confronto")]
    if ignote:  # --help included: an unknown option must not start the run of all the examples
        print(__doc__ if ignote == ["--help"] else f"FAIL: opzioni sconosciute {ignote} (uso: --help)")
        return 0 if ignote == ["--help"] else 1
    OUT.mkdir(parents=True, exist_ok=True)
    pkg = "SeaCoreTP" if tp else "SeaCore"
    modelli = {m: e for m, e in esempi().items()
               if m.split(".")[0] == pkg
               and (not filtri or any(m.endswith(f[:-1]) if f.endswith("$") else f in m for f in filtri))
               and (navi or not m.startswith(PESANTI))}
    if not riusa:
        if not DYMOLA.exists():
            print(f"FAIL: Dymola non trovato in {DYMOLA}")
            return 1
        sorgenti = {"SeaCore": ROOT / "src/SeaCore", "SeaCoreTP": ROOT / "src/SeaCoreTP"}
        if tp:
            r = subprocess.run([sys.executable, str(ROOT / "scripts/tandem.py")], capture_output=True, text=True)
            if r.returncode != 0:
                print("FAIL: TANDEM/ThermoPower non scaricati o modificati (scripts/tandem.py)\n" + r.stdout + r.stderr)
                return 1
            thermopower = pathlib.Path(r.stdout.strip().splitlines()[-1]).parent
            sorgenti |= {"ThermoPower": thermopower, "TANDEM": thermopower.parents[1] / "TANDEM"}
        for lib in LIBRERIE[pkg]:
            subprocess.run(["rsync", "-a", "--delete", f"{sorgenti[lib]}/", f"{WSL_DIR}/{lib}/"], check=True)
    print(f"{len(modelli)} modelli; soglia RMS normalizzata {opz['--soglia']:g}"
          + (f"; stopTime al massimo {opz['--stop']:g} s" if opz["--stop"] is not None else "")
          + (f"; {int(opz['--paralleli'])} Dymola in parallelo" if opz["--paralleli"] > 1 else ""), flush=True)
    riepilogo = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, int(opz["--paralleli"]))) as pool:
        futuri = [pool.submit(esegui, m, e, opz, solo_check, riusa, senza_confronto) for m, e in modelli.items()]
        for fut in concurrent.futures.as_completed(futuri):
            riga = fut.result()
            riepilogo.append(riga)
            dettaglio = (f"var {riga.get('variabili', '-')}, oltre soglia {riga.get('oltre_soglia', '-')}, "
                         f"peggiore {riga.get('variabile_peggiore', '-')} ({riga.get('rms_peggiore', float('nan')):.1e})"
                         if "variabili" in riga else riga["errori"] if not riga["simulazione"] and riga["errori"]
                         else riga["nota"] or riga["errori"])
            if riga["scaduto"]:
                dettaglio = f"scaduto a t = {riga['t_raggiunto']} di {riga['stopTime']:g} s; " + dettaglio
            print(f"  {riga['esito']:4s} {riga['modello']:65s} check {riga['check']!s:5s} "
                  f"sim {riga['simulazione']!s:5s} {riga['durata_s']:6.0f} s  {dettaglio}", flush=True)
            salva_riepilogo(riepilogo)
    conta = {k: sum(r["esito"] == k for r in riepilogo) for k in ("PASS", "FAIL", "SCADUTO", "LICENZA", "SIMULATO")}
    print(f"{'PASS' if conta['FAIL'] + conta['SCADUTO'] == 0 else 'FAIL'}: {conta['PASS']}/{len(modelli)} PASS, "
          f"{conta['FAIL']} FAIL, {conta['SCADUTO']} scaduti (confrontati fino al tempo raggiunto), "
          f"{conta['LICENZA']} oltre il limite della licenza Dymola"
          + (f", {conta['SIMULATO']} simulati senza confronto" if senza_confronto else "") + " (build/dymola/riepilogo.csv)")
    return 1 if conta["FAIL"] + conta["SCADUTO"] else 0


if __name__ == "__main__":
    sys.exit(main())
