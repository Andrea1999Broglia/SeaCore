#!/usr/bin/env python3
"""Portability of SeaCore to Dymola (to_do §13 "Prova in Dymola"): pedantic check, translation and simulation of the
Examples in Dymola, and comparison of the trajectories with the OpenModelica results in build/.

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
  of the volumes (mb_flow, Hb_flow, dM_r), see ESCLUSE.

LICENZA for a model: Dymola refuses it as "too complex for the current license" (size limit of the licence, not a
portability result; counted apart, not as FAIL).
PASS for a model: check and simulation successful and normalised RMS error below --soglia (default 1e-2) for all the
compared variables. Summary in build/dymola/riepilogo.csv (rows of the models run replaced, the others kept), Dymola
logs and results in the Windows folder.

Usage: python3 scripts/test_dymola.py [filtro ...] [--navi] [--solo-check] [--soglia S] [--timeout T] [--riusa]
  filtro       substrings of the model names (all the examples if absent; the ships Plant.* and ControlsIPWR only
               with --navi)
  --solo-check pedantic check only (no simulation)
  --riusa      reuse the Dymola results already in the Windows folder (comparison only)
Requires Dymola 2025x on Windows with a valid licence (network licence: VPN connected).
"""
import pathlib
import re
import shutil
import subprocess
import sys
import time

import numpy as np
import pandas as pd
import scipy.io as sio

ROOT = pathlib.Path(__file__).resolve().parents[1]
DYMOLA = pathlib.Path("/mnt/c/Program Files/Dymola 2025x/bin64/Dymola.exe")
WIN_DIR = "C:/Users/andre/SeaCore_dymola"
WSL_DIR = pathlib.Path("/mnt/c/Users/andre/SeaCore_dymola")
OUT = ROOT / "build" / "dymola"
PESANTI = ("SeaCore.Plant.", "SeaCore.Controls.Examples.ControlsIPWR")
# Variables not compared: outflow enthalpies of the ports (meaningful only when the fluid leaves through them; at zero or
# entering flow each tool sets them differently) and net balances of the volumes (mb_flow, Hb_flow, dM_r: zero at
# steady state, the comparison would measure numerical noise)
ESCLUSE = re.compile(r"h_outflow|\bmb_flow|\bHb_flow|\bdM_r\b")
SCALA_MIN = 1e-4  # absolute floor of the normalisation scale (SI units): quantities that stay below it are noise


def esempi():
    """Examples with an experiment annotation: name -> dict(StartTime, StopTime, Tolerance, Interval)."""
    out = {}
    for f in sorted((ROOT / "src").rglob("Examples/**/*.mo")):
        t = f.read_text()
        if f.name == "package.mo" or re.search(r"^\s*partial\s+model", t, re.M):
            continue
        m = re.search(r"experiment\s*\(([^)]*)\)", t)
        if not m:
            continue
        exp = {k: float(v) for k, v in re.findall(r"(\w+)\s*=\s*([-+0-9.eE]+)", m.group(1))}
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
        f'ok = openModel("{WIN_DIR}/SeaCore/package.mo", changeDirectory=false);',
        'Modelica.Utilities.Streams.print("@@open " + String(ok));',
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
        # only the simulation executable is killed (Dymola then finishes the script); a Dymola window of the user stays
        subprocess.run(["taskkill.exe", "/F", "/IM", "dymosim.exe"], capture_output=True)
        scaduto = True
        time.sleep(20)
    return time.time() - t0, scaduto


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
    om = pd.read_csv(csv, usecols=lambda c: c.strip().strip('"') in set(comuni) | {"time"})
    om.columns = [c.strip().strip('"') for c in om.columns]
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
        y_tutto = om[c].to_numpy(dtype=float)
        yo = y_tutto[s]
        yd = np.interp(to[s], td[idx], dv[c][idx])
        # scale on the whole OpenModelica trajectory, events included (not on the compared samples only)
        scala = max(np.ptp(y_tutto), 1e-3*np.max(np.abs(y_tutto)), SCALA_MIN)
        e = np.abs(yd - yo)/scala
        righe.append((c, float(np.sqrt(np.mean(e**2))), float(e.max()), float(yo[-1]), float(yd[-1])))
    r = pd.DataFrame(righe, columns=["variabile", "rms", "max", "finale_om", "finale_dymola"]).sort_values(
        "rms", ascending=False)
    r.to_csv(OUT / f"{model}_confronto.csv", index=False)
    info = {"variabili": len(r), "oltre_soglia": int((r["rms"] > soglia).sum()),
            "rms_peggiore": float(r["rms"].iloc[0]) if len(r) else 0.0,
            "variabile_peggiore": r["variabile"].iloc[0] if len(r) else "",
            "t_finale": tf, "t_finale_om": float(to[-1]), "t_finale_dymola": float(td[-1]),
            "eventi": len(eventi), "campioni_esclusi": int((to <= tf + 1e-9).sum() - s.sum())}
    return info, ""


def salva_riepilogo(righe):
    """build/dymola/riepilogo.csv updated in place: the rows of the models just run replace the old ones, the others
    stay (a run on a subset must not lose the summary of the full run)."""
    f = OUT / "riepilogo.csv"
    nuovo = pd.DataFrame(righe)
    if f.exists():
        vecchio = pd.read_csv(f)
        nuovo = pd.concat([vecchio[~vecchio["modello"].isin(nuovo["modello"])], nuovo]).sort_values("modello")
    nuovo.to_csv(f, index=False)


def main() -> int:
    argv = sys.argv[1:]
    opz = {"--soglia": 1e-2, "--timeout": 7200.0}
    for k in opz:
        if k in argv:
            i = argv.index(k)
            opz[k] = float(argv[i + 1])
            argv = argv[:i] + argv[i + 2:]
    navi, solo_check, riusa = "--navi" in argv, "--solo-check" in argv, "--riusa" in argv
    filtri = [a for a in argv if not a.startswith("--")]
    OUT.mkdir(parents=True, exist_ok=True)
    modelli = {m: e for m, e in esempi().items()
               if (not filtri or any(f in m for f in filtri)) and (navi or not m.startswith(PESANTI))}
    if not riusa:
        if not DYMOLA.exists():
            print(f"FAIL: Dymola non trovato in {DYMOLA}")
            return 1
        subprocess.run(["rsync", "-a", "--delete", f"{ROOT}/src/SeaCore/", f"{WSL_DIR}/SeaCore/"], check=True)
    print(f"{len(modelli)} modelli; soglia RMS normalizzata {opz['--soglia']:g}")
    riepilogo, falliti, oltre_licenza = [], 0, 0
    for model, exp in modelli.items():
        stop_om, flags_om = run_om(model)
        stop = stop_om if stop_om is not None else exp.get("StopTime", 1.0)
        durata, scaduto = (0.0, False) if riusa else lancia(model, exp, stop, solo_check, opz["--timeout"])
        esiti, errori = leggi_log(model)
        ok_check, ok_sim = esiti.get("check") == "true", esiti.get("simulate") == "true"
        riga = {"modello": model, "check": ok_check, "simulazione": ok_sim if not solo_check else None,
                "durata_s": round(durata, 1), "scaduto": scaduto, "stopTime": stop, "errori": errori}
        nota = ""
        if not solo_check and ok_sim:
            if flags_om:
                nota = f"confronto saltato: CSV di OpenModelica con simflags {flags_om}"
            elif not (ROOT / "build" / f"{model}_res.csv").exists():
                nota = "confronto saltato: CSV di OpenModelica assente"
            else:
                info, nota = confronta(model, opz["--soglia"], stop)
                if info:
                    riga.update(info)
        riga["nota"] = nota
        passa = ok_check and (solo_check or (ok_sim and riga.get("oltre_soglia", 0) == 0))
        # model above the size limit of the Dymola licence: not a portability result, counted apart
        licenza = "too complex for the current license" in errori
        riga["esito"] = "PASS" if passa else "LICENZA" if licenza else "FAIL"
        falliti += riga["esito"] == "FAIL"
        oltre_licenza += licenza
        riepilogo.append(riga)
        dettaglio = (f"var {riga.get('variabili', '-')}, oltre soglia {riga.get('oltre_soglia', '-')}, "
                     f"peggiore {riga.get('variabile_peggiore', '-')} ({riga.get('rms_peggiore', float('nan')):.1e})"
                     if "variabili" in riga else nota or errori)
        print(f"  {riga['esito']:4s} {model:65s} check {ok_check!s:5s} sim {ok_sim!s:5s} {durata:6.0f} s  {dettaglio}",
              flush=True)
        salva_riepilogo(riepilogo)
    print(f"{'PASS' if falliti == 0 else 'FAIL'}: {len(modelli) - falliti - oltre_licenza}/{len(modelli)} PASS, "
          f"{falliti} FAIL, {oltre_licenza} oltre il limite della licenza Dymola (build/dymola/riepilogo.csv)")
    return 1 if falliti else 0


if __name__ == "__main__":
    sys.exit(main())
