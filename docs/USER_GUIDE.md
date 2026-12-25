# SeaCore — User guide

`SeaCore` is a Modelica library for the dynamic simulation of the energy chain of a nuclear-powered ship, from the
reactor core to the propeller and the electrical loads: neutronics, thermal-hydraulics, two-phase flow, steam cycle,
ship grid, propulsion and controls. It depends on the **Modelica Standard Library (MSL) 4.0.0 only**.

The library has two variants, in separate packages with the same plants, scenarios and design data:

* **`SeaCore`**, the light one: its own components, with the MSL as the only dependency. Start here.
* **`SeaCoreTP`**, which extends ThermoPower 3.2 and TANDEM v1.1 to a moving ship. It is meant for users of those
  libraries and for checking a result with a second implementation. It needs SeaCore, ThermoPower and TANDEM.

This guide describes `SeaCore`. How the two differ, and what changes with `SeaCoreTP`, is in
[`docs/SEACORETP.md`](SEACORETP.md).

`SeaCore` contains two complete turbo-electric ships built from the same components:

* **`Plant.IPWRShip`** — an integral PWR (iPWR): core, chimney, two helical once-through steam-generator modules,
  four canned pumps and the pressuriser in one vessel; superheated steam; no steam-generator level.
* **`Plant.LoopPWRShip`** — a two-loop PWR: one pump and one recirculating U-tube steam generator per loop, pressuriser
  on a hot leg; saturated steam; three-element level control.

Both drive a single-shaft container ship (KCS geosim; the ship data are a record, `Propulsion.Data.Ship`, that also
allows two shafts), and both can carry an optional battery on the switchboard.

This guide is for users of the library. Every class (connectors, main parameters, states and governing equations) is
documented in [`docs/COMPONENT_REFERENCE.md`](COMPONENT_REFERENCE.md). The assumptions,
references and limitations are in `docs/ASSUMPTIONS.md`, `docs/REFERENCES.md` and `docs/LIMITATIONS.md`.

---

## 1. Requirements and installation

* **OpenModelica** ≥ 1.27 (developed with 1.27.1 on Ubuntu 24.04 under WSL2). The code follows the Modelica Language
  Specification 3.x and uses no tool-specific annotations. The example models also run in **Dymola 2025x** with the
  same results (`python3 scripts/test_dymola.py`, Windows with Dymola and its licence); the complete ships have been
  run only with OpenModelica.
* **MSL 4.0.0**: in `omc`, `installPackage(Modelica, "4.0.0")`.
* **Python 3** with `pandas`, `numpy`, `matplotlib` for the test scripts; Jupyter for the notebooks.

```bash
git clone https://github.com/Andrea1999Broglia/SeaCore.git
cd SeaCore
scripts/run.sh SeaCore.Examples.RCCircuit      # toolchain check: load, checkModel, simulate; CSV in build/
python3 scripts/test_neutronics.py                 # a test script: prints each check and PASS/FAIL
```

To use the library from your own model, load `src/SeaCore/package.mo` (in `omc`: `loadFile("src/SeaCore/package.mo")`;
in a GUI tool: open the file).

---

## 2. Running models

### 2.1 One model

```bash
scripts/run.sh <full.model.Name> [stopTime]
```

`run.sh` loads MSL 4.0.0 and the library, runs `checkModel`, refuses an unbalanced model, simulates with the settings of
the model's `experiment` annotation and writes `build/<model>_res.csv` and the log `build/run_<model>.log`. It exits
with a non-zero code on any load, check, balance, code-generation or simulation error, or if the CSV is missing.

Inspect a result:

```bash
python3 scripts/analizza.py build/<model>_res.csv                       # list of variables and summary
python3 scripts/analizza.py build/<model>_res.csv --plot P_termica,f --out build/plot.png
```

### 2.2 The ship scenarios

Each plant has eight scenarios in `Plant.Examples.ContainerShip`:
`SteadyState`, `LoadChange`, `CrashStop`, `HeavySea`, `Scram`, `PumpLoss`, `TurbineTrip`, `Blackout`, with the suffix
`IPWR` for the integral plant (e.g. `ContainerShip.CrashStopIPWR`). Each settles for 1500 s at the design speed and then
applies its event.

The iPWR ships run at about 0.1–0.7 times real time, the loop ships 10–16 times faster than real time. Run the
scenarios in parallel, then let the test scripts reuse the results:

```bash
for s in SteadyState LoadChange CrashStop HeavySea Scram PumpLoss TurbineTrip Blackout; do
  scripts/run.sh SeaCore.Plant.Examples.ContainerShip.${s}IPWR > build/${s}IPWR.out 2>&1 &
done
python3 scripts/progresso.py                                         # progress bars of the running simulations
SIM_RIUSA=1 python3 scripts/test_scenarios_ipwr.py --nave portacontainer
```

With `SIM_RIUSA=1` a test reuses `build/<model>_res.csv` only if the run finished successfully and **started after the
last change to `src/`**; otherwise it refuses to overwrite the file and asks for a new run. Do not edit `src/` while a
long run whose results you want to reuse is in progress.

### 2.3 Solver settings

* Default: DASSL, relative tolerance 1e-6. Natural circulation and low-flow scenarios use 1e-8.
* With omc 1.27, change tolerance and stop time on the executable with `-tolerance=` and `-stopTime=`; `-override=`
  works for model parameters but not for those two.
* The iPWR ship completes only within a tolerance window (DASSL 1e-5…1e-7 on the scram scenario): a looser tolerance is
  not cheaper, it stalls (see `docs/LIMITATIONS.md`, L-10).

---

## 3. Concepts

### 3.1 Packages

| Package | Content |
|---|---|
| `Environment` | `ShipMotion` (roll, pitch, heave, heel) and the effective gravity `gEff` |
| `ThermalHydraulics` | `Pipe` (1-D finite volumes in the ship frame, single and two phase, once-through option), `Volume`, `Pump`, `PlaneWall`, `HeatExchanger`, `Correlations` |
| `Reactor` | point kinetics, decay heat, xenon, samarium, fuel, feedback, rods, trip logic, `Core` |
| `Primary` | `Pressurizer`, two-loop `LoopPrimary`, `IntegralPrimary` |
| `SteamGenerator` | `UTubeSteamGenerator`, helical once-through modules (`HelicalSteamGenerator`, quasi-static `HelicalSteamGeneratorQS`), `PRHRS` |
| `Secondary` | turbine (Stodola–Baumann), steam line, condenser with sea water, feed system |
| `Electrical` | quasi-stationary switchboard: generators, loads, induction motor, emergency diesel, battery |
| `Propulsion` | propulsion motor, Wageningen B-series propeller in four quadrants, hull |
| `Controls` | regulators, protections, emergency logic, power management, rod withdrawal block, battery management |
| `Plant` | `IPWRShip`, `LoopPWRShip` and their scenarios |

Every sub-package has an `Examples` package with the test benches of its components; each has an `experiment`
annotation and runs as it is.

### 3.2 Connectors

Domains are coupled only through standard MSL connectors: `HeatPort` (neutron power → fuel, walls → fluids),
`FluidPort` (all circuits), rotational flanges (shafts), electrical pins (switchboard), `Modelica.Blocks` signals
(controls). MSL sources, sensors, valves and pumps can be connected directly to the library's components.

### 3.3 Ship frame and ship motion

The ship frame has **x forward, y to port, z up**, origin at the centre of rotation; positions are in metres. Every
model that contains `Pipe` or `Volume` needs, at its top level,

```modelica
inner SeaCore.Environment.ShipMotion nave;
```

`Pipe` and `Volume` read it as `outer` and add, in their momentum balance, the projection of the effective gravity
$\mathbf g_\mathrm{eff} = \mathbf g - \mathbf a_O - \dot{\boldsymbol\omega}\times\mathbf r - \boldsymbol\omega\times(\boldsymbol\omega\times\mathbf r)$
on each segment. In `Modelica.Fluid` gravity and elevations are parameters, so MSL pipes do not see the motion: use the
library's `Pipe` wherever hydrostatics matters.

`ShipMotion` parameters: `rollio_amp`, `rollio_T`, `rollio_fase` (roll); `beccheggio_amp`, `beccheggio_T`,
`beccheggio_fase` (pitch); `sussulto_amp`, `sussulto_T`, `sussulto_fase` (heave, as vertical acceleration);
`rollio0`, `beccheggio0` (static heel and trim); `use_input = true` to drive the motion from inputs.

### 3.4 Data records and media

Physical parameters live in records of each package's `Data` sub-package (e.g. `Primary.Data.IntegralPrimary`,
`SteamGenerator.Data.HelicalSteamGenerator`, `Propulsion.Data.ContainerShip`); `docs/ASSUMPTIONS.md` indexes every
parameter with its justification. Water and steam
are always `Modelica.Media.Water.StandardWater` (IF97), declared explicitly (`redeclare package Medium = ...`).

### 3.5 Names

Class and file names are in English. **Variables, parameters and instances are in Italian** (they are the columns of
the result files read by the tests and notebooks). The most frequent ones:

| Italian | English | Italian | English |
|---|---|---|---|
| `impianto` | plant (the ship instance in a scenario) | `nave` | ship (the `ShipMotion` instance) |
| `primario` | primary circuit | `nocciolo` | core |
| `gv[k]` | steam generator k | `pompa[k]` | pump k |
| `p_prz` | pressuriser pressure | `p_vapore` | steam pressure |
| `T_uscita` | outlet temperature | `T_media` | mean primary temperature |
| `P_termica` | reactor thermal power | `P_propulsione` | propulsion power |
| `f` | grid frequency | `v_nodi` | ship speed in knots |
| `portata` | mass flow | `apertura` | valve opening |
| `rollio`, `beccheggio`, `sussulto` | roll, pitch, heave | `attrito`, `scambio` | friction, heat transfer |
| `protezioni` | protections | `logica` (`emergenza`) | emergency logic |
| `usa…` (e.g. `usaBatteria`) | "use …" (on/off switch) | `inizializzazione` | initialisation mode |

The test scripts print their output in Italian too. Each check is a line
`[OK ] <name>: errore <value> (tolleranza <value>)`, where `errore` is the error against the reference and
`tolleranza` the tolerance (`[NO ]` marks a failed check); the last line is `PASS`, or
`FAIL (<n> controlli falliti)` with the number of failed checks. Other words of the output: `riuso` (reuse of an
existing result file, with `SIM_RIUSA=1`), `nave` (ship: `portacontainer`, the container ship),
`regime` (steady state), `scenario`.

---

## 4. Building models

### 4.1 A pipe in a moving ship

```modelica
model RollingColumn
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave(
    rollio_amp=Modelica.Units.Conversions.from_deg(20), rollio_T=10);
  SeaCore.ThermalHydraulics.Pipe colonna(redeclare package Medium = Medium,
    nNodi=4, r_a={5, 10, 10}, r_b={5, 10, 0}, A=0.01, dp_nom=1e4, m_flow_nom=10, m_flow_small=1,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione);
  Modelica.Fluid.Sources.Boundary_pT alto(redeclare package Medium = Medium, nPorts=1, p=15.5e6, T=573.15);
  Modelica.Fluid.Sources.MassFlowSource_T tappo(redeclare package Medium = Medium, nPorts=1, m_flow=0, T=573.15);
equation
  connect(alto.ports[1], colonna.port_a);
  connect(colonna.port_b, tappo.ports[1]);
  annotation (experiment(StopTime=30, Tolerance=1e-6, Interval=0.05));
end RollingColumn;
```

This is `ThermalHydraulics.Examples.TestColumnRolling`; `scripts/test_gravity.py` checks its pressure difference
against the analytical one.

Main options of `Pipe`:

| Parameter | Values | Meaning |
|---|---|---|
| `r_a`, `r_b` | positions [m] in the ship frame | ends of the pipe (the path length `L` may be longer) |
| `nNodi` | ≥ 1 | number of control volumes |
| `attrito` | `Types.FrictionModel.Nominale`, `.Darcy` | quadratic from `dp_nom`, or Darcy–Weisbach + Friedel + Ito (`D_spira` > 0 for a helical tube) |
| `attritoBifase` | `Types.TwoPhaseFrictionModel.FriedelIto` (default), `.Colombo` | two-phase correlation of the Darcy model: Friedel × Ito, or the helical-coil correlation of Colombo (coils only, `D_spira` > 0; closer to the SIET data in the range of the steam generator) |
| `scambio` | `Types.HeatTransferModel.Ideale`, `.Costante`, `.DittusBoelter`, `.Bifase` | heat transfer; `Bifase` = once-through set (Chen, dryout at `x_dryout`, Groeneveld) |
| `m_flow_small` | ≈1 % of nominal (10 % in stagnant branches) | regularisation around zero flow |
| `pressioneRelativa` | `true` in isolated, stagnant branches | pressure states relative to a reference (resolves Pa on 15 MPa) |
| `inizializzazione` | `Regime`, `RegimePressione`, `ValoriStart` | steady state, steady pressure with `h_start`, or start values |

### 4.2 A ship scenario

A scenario extends a ship and sets its events. The container-ship crash stop of the iPWR:

```modelica
model MyCrashStop
  extends Modelica.Icons.Example;
  SeaCore.Plant.IPWRShip impianto(dn=SeaCore.Propulsion.Data.ContainerShip(),
    usaPRHRS=false, scram_manuale=false, usaBloccoEstrazione=true, usaBypassTmedia=true);
  Modelica.Blocks.Sources.TimeTable telegrafo(table=[0, 1; 1500, 1; 1620, -0.7; 2400, -0.7]);
  Modelica.Blocks.Math.Gain w_rif(k=impianto.dn.w_nom);
equation
  connect(telegrafo.y, w_rif.u);
  connect(w_rif.y, impianto.w_asse_rif);
  annotation (experiment(StopTime=2400, Tolerance=1e-6, Interval=0.5));
end MyCrashStop;
```

The telegraph gives the shaft speed reference as a fraction of the nominal one. Other events are set by parameters of
the ship: `t_scatto_TG[2]` (manual trip of each turbogenerator), `t_perdita_pompa[k]` (loss of pump k), the scram time,
and `nave(...)` for the sea state (see `Plant.Examples.ContainerShip.HeavySeaIPWR`).

Main switches of the two ships:

| Parameter | Default | Effect |
|---|---|---|
| `dn` | `Propulsion.Data.ContainerShip()` | ship data (record `Propulsion.Data.Ship`) |
| `usaBloccoEstrazione` | `false` | rod withdrawal prohibit on a high start-up rate (on in the container-ship scenarios) |
| `usaBypassTmedia` | `false` | steam dump also on the excess of the mean temperature, with a pressure permissive |
| `usaLimitePressione` | `true` | propulsion limited between `p_limite_inizio` and `p_limite_zero` of steam pressure |
| `usaPRHRS`, `prhrsEquivalente` | `true`, `true` | passive residual heat removal of the iPWR (equivalent sink in the ship) |
| `usaBatteria` | `false` | battery on the switchboard (Section 4.3) |
| `usaAntiWindup` | `false` | back-calculation anti-windup of the rod controller on the command after the withdrawal prohibit (iPWR and loops) |
| `usaMismatch` | `false` | power-mismatch channel of the rod controller (steam flow − reactor power through a rate filter, iPWR) (example: `ContainerShip.CrashStopMismatchIPWR`, with `usaAntiWindup`) |

### 4.3 The optional battery

With `usaBatteria=true` the ship gets an `Electrical.Battery` (rating `P_batteria`, default 30 MW; energy
`E_batteria`, default 10 MWh; efficiency 0.95 per direction; state of charge kept between 10 and 90 %) and a
`Controls.BatteryManagement` that passes the load to the turbogenerators with a rate limit `dP_TG_max` (default
5 MW/min) and gives the difference to the battery. When the switch is off the components are removed and the model is
identical to the ship without battery. Bench: `Electrical.Examples.TestBattery`, checked by `scripts/test_battery.py`;
scenarios: `Plant.Examples.ContainerShip.CrashStopBatteryIPWR` and `CrashStopBattery`.

All these switches are off in the standard scenarios; the crash-stop variants with them on are
`Plant.Examples.ContainerShip.CrashStopBatteryIPWR`, `CrashStopBattery`, `CrashStopAntiWindupIPWR` and
`CrashStopMismatchIPWR`.

---

## 5. Verification

Every component has a test bench in `Examples` and a script `scripts/test_<name>.py` that runs it and compares the
result with an independent reference — a closed-form solution, the exact solution of a linearised system, an
independent re-implementation of a correlation, an MSL reference model, conservation, or experimental data — with an
explicit tolerance per check. The scripts are `scripts/test_*.py`; the
header of each one says what it checks.

```bash
scripts/test_all.sh            # the whole regression with a PASS/FAIL summary
scripts/test_all.sh grid       # only the scripts whose name matches
```

A new test follows the same pattern:

```python
from sim import Verifiche, run_model

def main() -> int:
    v = Verifiche()
    df = run_model("SeaCore.MyPackage.Examples.TestSomething")   # runs run.sh, returns the CSV as a DataFrame
    err = df["x"].iloc[-1] - expected_value
    v.check("final value of x [unit]", err, 1e-6)                     # name, error, tolerance
    return v.esito()                                                   # prints PASS/FAIL, returns the exit code
```

The reference must be independent of the model code; the tolerance follows from the reference (solver tolerance for
exact solutions, the known discretisation error, the scatter of measurements, zero for logical checks).

**Cross-check against ThermoPower.** `scripts/test_crosscheck_thermopower.py` runs the same benches (Chen correlation,
smooth-pipe friction, Stodola turbine, a boiling tube at 20 and 80 volumes) in `SeaCore` and in ThermoPower 3.1 and
compares the result files. The two libraries are never loaded together: ThermoPower is downloaded to `build/` and run in
a separate session with MSL 3.2.3 (`installPackage(Modelica, "3.2.3", exactMatch=true)`). Benches in
`scripts/confronto_thermopower/`.

**Comparison with a sea trial.** `scripts/test_savannah.py` compares the two-loop plant with test V-C1 of the 1962 sea
trials of NS Savannah (load rejection from 60 % with the rods held; digitised data and page images in
`scripts/dati_letteratura/savannah/`). The bench `SteamGenerator.Examples.LoopPrimarySteamFlowControl` imposes a steam
flow history through the admission valves with a PI flow controller (parameters `carico0`, `t_prova`, `profilo`); its
records `dfb` and `dxe` change the reactivity feedback and the xenon (variants `…Savannah` and `…SavannahNoXe`). It can
be reused for any prescribed steam-flow transient of the two-loop primary.

---

## 6. Reproducing the results

```bash
python3 scripts/risultati.py --elenco            # state of the data groups of the notebooks (ok / OBSOLETO / missing)
python3 scripts/risultati.py <group>|all         # regenerate the data (all: about 1 h, plus the long ship scenarios)
jupyter nbconvert --to notebook --execute notebooks/<nb>.ipynb --output-dir build/notebook_eseguiti
```

Each data group records the commit and a hash of the model code; a change in the model marks the groups that depend
on it as stale. The notebooks repeat the checks of the test scripts on the same data. Figures and LaTeX tables go to
`build/figure/`.

Notebooks: `notebooks/01_component_verification.ipynb` and `notebooks/ipwr/01_components.ipynb` (verification of
the components), `notebooks/softwarex.ipynb` (figures and checks of the SoftwareX paper),
`notebooks/crosscheck_tandem.ipynb` (code-to-code verification against TANDEM, data from
`scripts/test_crosscheck_tandem.py`).

---

## 7. Registers

| File | Content |
|---|---|
| `docs/COMPONENT_REFERENCE.md` | every class of the library: connectors, main parameters, states and governing equations |
| `docs/ASSUMPTIONS.md` | every assumption (`A-*`) with its type, the results that depend on it and its source; index of all parameters |
| `docs/REFERENCES.md` | the literature cited by the code and the documents (`REF-*`) |
| `docs/SEACORETP.md` | the ThermoPower and TANDEM variant: installation, contents, choices, assumptions, limitations, verification |
| `docs/LIMITATIONS.md` | results that contradict a test, physics or the design intent but follow from a declared assumption, with the options and the decision |

---

## 8. Practical notes

* **Initialisation.** Two-phase components start best from steady state or from consistent start values; the
  once-through modules of the ship start from their design-point profile.
* **Zero flow.** In closed or stagnant branches use `m_flow_small` of about 0.1·`m_flow_nom`, otherwise DASSL may
  stall; avoid `momentoDinamico=true` unless needed (acoustic modes make the simulation very slow).
* **Reactivity** is dimensionless (`unit="1"`); pcm and dollars only in comments and plots.
* **Graphics.** Icons, ports and diagrams are generated from the tables of `scripts/grafica.py` and
  `scripts/grafica_schemi.py`; the models open in OMEdit and Dymola.
* **External libraries.** `SeaCore` uses none. `SeaCoreTP` needs ThermoPower and TANDEM, which `scripts/tandem.py`
  downloads.

## 9. Citing and licence

Licence: BSD-3-Clause (`LICENSE.txt`). How to cite: see `README.md`.
