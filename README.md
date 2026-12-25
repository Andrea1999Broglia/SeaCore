<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo/seacore_logo_dark.svg">
    <img src="docs/logo/seacore_logo_light.svg" alt="SeaCore" width="560">
  </picture>
</p>

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24785682.svg)](https://doi.org/10.5281/zenodo.24785682)

**An open, verified Modelica library for the energy chain of nuclear-powered ships**, from reactor kinetics to the
propeller and the electrical loads: neutronics, core, primary circuit, steam generators, steam cycle, ship grid,
propulsion and hull, with their controls and protections.

* **Two variants of the same plants**: `SeaCore`, light, on the **Modelica Standard Library 4.0.0 only**; `SeaCoreTP`,
  which extends the established **ThermoPower** library and the more recent **TANDEM** to a moving ship
  ([which one to use](#two-variants-which-one-to-use)). Both without tool-specific annotations, in SI units.
* **Ship motion everywhere**: every pipe and volume sees the effective gravity of the moving ship (roll, pitch, heave),
  not a constant gravity with fixed elevations.
* **Two complete turbo-electric ships** built from the same components: an integral PWR (iPWR) with helical
  once-through steam generators, and a two-loop PWR with recirculating U-tube steam generators; 180 MWt, two
  turbogenerators, a container ship scaled from the KCS hull.
* **Eight scenarios** per plant: steady state, load change, crash stop, heavy sea, scram, pump loss, turbogenerator trip,
  blackout, each with pass criteria common to both plants.
* **Executable verification**: every component and both ships are checked by test scripts against exact and
  closed-form solutions, MSL reference models, conservation, two other Modelica libraries (ThermoPower, TANDEM),
  full-scale steam-generator experiments (SIET) and a sea trial (NS *Savannah*).

## Two variants: which one to use

| | `SeaCore` | `SeaCoreTP` |
|---|---|---|
| Thermal-hydraulics and core | written for this library, on the MSL connectors and media | ThermoPower 3.2 and TANDEM v1.1 components, with SeaCore ones where the flow reverses or stops, or where the physics is missing |
| Must be loaded | MSL 4.0.0 | MSL 4.0.0, ThermoPower, TANDEM and `SeaCore` |
| Reactor core | lumped fuel, one axial node by default | TANDEM fuel, 10 axial × 5 radial nodes |
| Equations, two-loop / iPWR ship at steady state | 4862 / 10 170 | 6608 / 11 695 |
| Ship motion, propulsion, grid, battery, controls | SeaCore | the same SeaCore classes |
| Plants, scenarios, design data, main result variables | common to both | common to both |

* **Start with `SeaCore`** to run the ships, to learn the library or to modify its equations: one dependency, a smaller
  model, all the code in one place.
* **Choose `SeaCoreTP`** if you already work with ThermoPower or TANDEM, if you want their components on a ship that
  rolls, pitches and heaves, or if you want to check a result with a second implementation. It uses the two libraries
  without editing their files.

`SeaCore` is the lighter variant, not always the faster one: in our OpenModelica runs the two-loop ship took less time
in `SeaCoreTP`, the iPWR ship usually less in `SeaCore`. The variants are not fully independent either, since they share
the classes listed in [`docs/SEACORETP.md`](docs/SEACORETP.md), section 2.

## Requirements

* A Modelica tool: developed and tested with **OpenModelica ≥ 1.27** (Linux); the example models also run in Dymola
  2025x with the same results.
* **MSL 4.0.0**: in `omc`, `installPackage(Modelica, "4.0.0")`.
* **Python 3** with `numpy`, `pandas`, `matplotlib`, `scipy` for the test scripts, and Jupyter for the notebooks.
* For `SeaCoreTP` only: **ThermoPower 3.2 and TANDEM v1.1**, downloaded by `scripts/tandem.py` (git needed). They are not
  part of this repository and keep their own licences.

## Quick start

```bash
git clone https://github.com/Andrea1999Broglia/SeaCore.git
cd SeaCore
scripts/run.sh SeaCore.Examples.RCCircuit                           # toolchain check: load, check, simulate
python3 scripts/test_neutronics.py                                  # a test script: each check, then PASS/FAIL
scripts/run.sh SeaCore.Plant.Examples.ContainerShip.Scram           # a complete ship (two-loop PWR): manual scram
```

`scripts/run.sh` loads the MSL and the library, runs `checkModel`, refuses an unbalanced model, simulates with the
settings of the model's `experiment` annotation and writes `build/<model>_res.csv`; it fails on any error or
assertion. To use the library from your own model, load `src/SeaCore/package.mo`.

The same commands work for `SeaCoreTP`; the first run downloads TANDEM:

```bash
scripts/run.sh SeaCoreTP.Plant.Examples.ContainerShip.Scram         # the same scenario on ThermoPower and TANDEM
```

The iPWR ship runs at about 0.1–0.7 times real time: run its scenarios in parallel and let the tests reuse the results
(see the user guide, section 2.2).

## Repository layout

| Path | Content |
|---|---|
| `src/SeaCore/` | the library: `Environment`, `ThermalHydraulics`, `Reactor`, `Primary`, `SteamGenerator`, `Secondary`, `Electrical`, `Propulsion`, `Controls`, `Plant`; test benches and scenarios in the `Examples` sub-packages |
| `src/SeaCoreTP/` | the variant on ThermoPower and TANDEM; it needs `SeaCore`, from which it takes ship motion, propulsion, grid, controls and some thermal-hydraulic components |
| `scripts/` | `run.sh`, the test scripts `test_*.py` with their references, `test_all.sh` (regression), the data pipeline `risultati.py`, the cross-checks with ThermoPower and TANDEM |
| `scripts/dati_letteratura/` | digitised literature data used by the benchmarks, with source, figure, extraction method and uncertainty |
| `notebooks/` | Jupyter notebooks of the component verification (`01_component_verification`, `ipwr/01_components`), of the SoftwareX paper (`softwarex`) and of the code-to-code verification against TANDEM (`crosscheck_tandem`): figures, discussion and the checks of the tests repeated on the plotted data |
| `docs/` | user guide, component reference, assumptions, limitations, references |

## Verification

```bash
scripts/test_all.sh            # every test script, with a PASS/FAIL summary
```

Each `scripts/test_<name>.py` runs its models and calls `check(name, error, tolerance)` for every quantity against a
reference independent of the model code; it ends with PASS only if every check passes. Some tests take hours (complete
iPWR ships): their headers say how to run them in parallel and reuse the results. The scripts `test_tp_*.py` verify
`SeaCoreTP`.

## Documentation

* [`docs/USER_GUIDE.md`](docs/USER_GUIDE.md): installation, running models and scenarios, concepts, building models,
  verification, reproducing the results, glossary of the variable names.
* [`docs/COMPONENT_REFERENCE.md`](docs/COMPONENT_REFERENCE.md): every class of the library.
* [`docs/SEACORETP.md`](docs/SEACORETP.md): the ThermoPower and TANDEM variant: how it differs from `SeaCore`,
  installation, design choices, limitations, verification.
* [`docs/ASSUMPTIONS.md`](docs/ASSUMPTIONS.md), [`docs/LIMITATIONS.md`](docs/LIMITATIONS.md),
  [`docs/REFERENCES.md`](docs/REFERENCES.md): modelling assumptions with their sources, known limitations, literature.

Class names, comments and documentation are in English. Variables, parameters and instances keep their Italian names,
which are the columns of the result files; the user guide has a glossary.

## Licence

BSD-3-Clause, see [`LICENSE.txt`](LICENSE.txt).

## How to cite

Please cite the archived release of the version you used:

> A. Broglia, *SeaCore v1.1.0*, Zenodo, 2026. https://doi.org/10.5281/zenodo.24785682

This DOI always resolves to the latest release; the Zenodo page also gives the DOI of each version. `SeaCoreTP` is included
from v1.1.0. An article describing the library
is in preparation.
