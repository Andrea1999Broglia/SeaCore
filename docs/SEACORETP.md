# SeaCoreTP: the ThermoPower and TANDEM variant of SeaCore

`SeaCoreTP` is a second implementation of the plants of `SeaCore`. The core, the reactor vessel, the turbine line and
the valves are built on **ThermoPower 3.2** and **TANDEM v1.1** instead of SeaCore's own components, which need only the
Modelica Standard Library (MSL). Ship motion, propulsion, grid, battery, controls and protections are those of SeaCore,
reused through the dependency.

The two variants are separate packages with the same plants, scenario names, design data and main result variables.

* **`SeaCore` is the light variant.** Its components are written for this library, and the MSL is the only dependency.
  Use it to run the ships, to learn the library or to modify its equations.
* **`SeaCoreTP` extends existing libraries.** ThermoPower is an established open library for thermal power plants;
  TANDEM, built in part on it, models small modular reactors in hybrid energy systems. SeaCoreTP adds what a ship needs:
  the effective gravity in roll, pitch and heave, and components that keep working when the flow reverses or stops. Use
  it if you already work with these libraries, or to check a result with a second implementation.

Three points to know before choosing:

* **SeaCoreTP is not standalone.** It needs SeaCore as well as ThermoPower and TANDEM.
* **Lighter does not mean faster.** SeaCoreTP has more equations (6608 against 4862 for the two-loop ship at steady
  state, 11 695 against 10 170 for the iPWR ship). In our OpenModelica 1.27.1 runs its two-loop ship still took less time
  than the SeaCore one in all eight scenarios, and its iPWR ship more time in all but the blackout. The runs shared the
  machine with others, so this is an indication and not a benchmark.
* **Agreement between the variants is not a fully independent check.** They share the classes marked SeaCore in
  section 2, among them the steam-generator module of the default iPWR ship.

This page is the register of the variant. It defines every ID used in the code and in the tests: design choices
(`TP-D-*`), assumptions (`A-TP-*`), departures from the unchanged use of ThermoPower and TANDEM (`MT-*`), limitations
(`L-TP-*`) and verification results (`TP-*`). The assumptions shared with SeaCore are in
[`ASSUMPTIONS.md`](ASSUMPTIONS.md).

## 1. Installation and use

ThermoPower and TANDEM are **not** distributed with this repository. The scripts download TANDEM v1.1, which contains
ThermoPower 3.2, at a fixed commit into `build/tandem/`, and stop if its files have been modified.

```bash
python3 scripts/tandem.py                                                    # download (git and network needed), check
scripts/run.sh SeaCoreTP.ThermalHydraulics.Examples.TestConnectors           # quick check of the four libraries
scripts/run.sh SeaCoreTP.Plant.Examples.ContainerShip.Scram                  # two-loop ship, manual scram
python3 scripts/test_tp_infrastructure.py                                    # a test script
```

`run.sh` loads the MSL 4.0.0, ThermoPower, TANDEM and SeaCore before SeaCoreTP. To do the same by hand in `omc`:

```modelica
loadModel(Modelica, {"4.0.0"});
loadFile("build/tandem/SupportingLibraries/ThermoPower/package.mo", uses=false);
loadFile("build/tandem/TANDEM/package.mo", uses=false);   // uses=false: TANDEM declares libraries not needed here
loadFile("src/SeaCore/package.mo", uses=false);
loadFile("src/SeaCoreTP/package.mo");
```

In Dymola open the same files in the same order (`python3 scripts/test_dymola.py --tp` does it, see L-TP-18).

Some benches must be started without the global homotopy (A-TP-NUM-08, A-TP-NUM-11). The test scripts pass the flag;
by hand: `SIM_FLAGS=-noHomotopyOnFirstTry scripts/run.sh <model>`.

**Licences.** SeaCoreTP is distributed with SeaCore under BSD-3-Clause and contains no ThermoPower or TANDEM file. The
libraries keep their own licences: Modelica License 2 for ThermoPower (Politecnico di Milano), a 3-clause BSD licence
with an added paragraph on enhancements for TANDEM. One formula of ThermoPower, the average density of a two-phase
volume, is re-implemented in a function (MT-13).

## 2. What comes from where

| Part | iPWR ship (`Plant.IPWRShip`) | Two-loop ship (`Plant.LoopPWRShip`) |
|---|---|---|
| Core | TANDEM fuel, kinetics and channel, with the features of the SeaCore core | same |
| Vessel | ThermoPower chimney, downcomer, lower plenum, plate, spray valve; SeaCore upper plenum, suctions, discharge header | ThermoPower headers, downcomer, spray valve |
| Pumps, pressurizer | SeaCore | SeaCore, with the SeaCore loops |
| Steam generators | SeaCore quasi-static helical module; ThermoPower modules as variants | ThermoPower tube wall, SeaCore secondary side |
| Turbine line | ThermoPower turbine sections, valves and headers; SeaCore separator and condenser | same |
| Feedwater | ThermoPower valves; SeaCore pumps, heater and deaerator | same |
| Ship motion, propulsion, grid, controls, protections | SeaCore | SeaCore |

The two ships are generated from the SeaCore ships by `scripts/tp_nave_ipwr.py` and `scripts/tp_nave_anelli.py`. Do not
edit them by hand: change the SeaCore ship and run the scripts again (`--controlla` checks the alignment).

`Plant.Examples.ContainerShip` has the eight scenarios of each plant with the SeaCore names (`Scram`, `ScramIPWR`, …).
The iPWR also has variants with the steam-generator modules built on the ThermoPower two-phase pipe:

* suffix `TP`, ThermoPower correlations: `SteadyState`, `LoadChange`, `CrashStop`, `HeavySea`;
* suffix `SC`, SeaCore heat-transfer correlations: the same four, `TurbineTrip` and `Blackout`.

The variants exist only where the feedwater of the module does not stop (L-TP-16).

## 3. Design choices

| ID | Choice |
|---|---|
| TP-D-02 | Base library ThermoPower: it uses `Modelica.Media` and a connector with the same fields as the MSL `FluidPort` |
| TP-D-03 | ThermoPower 3.2 as distributed with TANDEM v1.1, on the MSL 4.0.0 (REF-127, REF-136) |
| TP-D-04 | ThermoPower and TANDEM components are adapted only for the effective gravity of the ship and for compatibility with the design point and the interfaces of SeaCore. Their files are never edited |
| TP-D-05 | Core: the TANDEM fuel, kinetics and channel, unchanged, plus the features of the SeaCore core that TANDEM lacks. Same switches and signal interface as `SeaCore.Reactor.Core` |
| TP-D-06 | Ship components reused from SeaCore, not rewritten |
| TP-D-07 | Two plants, as in SeaCore: iPWR and two-loop reference |
| TP-D-08 | Effective gravity by a massless static head in series with the unchanged ThermoPower pipe, which has `H = 0` (`ShipFlow1DFV`, `ShipFlow1DFV2ph`, `ShipHeader`) |
| TP-D-10 | TANDEM is a dependency, not copied |
| TP-D-11 | Pressurizer: the two-region model of SeaCore (L-TP-10) |
| TP-D-12 | Steam-generator sectors and pump suctions of the iPWR primary: SeaCore `Pipe` and `Volume`, because their flow reverses in roll (L-TP-02, L-TP-04) |
| TP-D-13 | Where a ThermoPower component does not work in ship conditions, the SeaCore one takes its place: pumps, upper plenum, discharge header (L-TP-01, L-TP-04) |
| TP-D-14 | Helical module on the ThermoPower two-phase pipe, with ThermoPower correlations by default and a variant with the SeaCore heat transfer |
| TP-D-15 | Components are modified only from outside (wrappers, parameters, replaceable submodels) or added from SeaCore. The criterion is the role in the circuit: SeaCore where the flow reverses or vanishes, or where the physics is missing |
| TP-D-16 | Turbine: ThermoPower `SteamTurbineStodola`, unchanged, with constant efficiency (L-TP-14) |
| TP-D-17 | Condensate and feedwater pumps: SeaCore, because they stop in some scenarios (L-TP-01) |
| TP-D-18 | Two-phase vessels of the secondary: SeaCore `TwoPhaseTank` (L-TP-15) |
| TP-D-19 | iPWR ship generated from the SeaCore ship by a script |
| TP-D-20 | Ship scenarios also with the SeaCore correlations in the ThermoPower modules (suffix `SC`) |
| TP-D-21 | Feedwater-heater tubes: SeaCore `Pipe`, because their flow goes to zero after a scram |
| TP-D-22 | The default ship must complete all the scenarios |
| TP-D-23 | Steam generator of the default iPWR ship: the SeaCore quasi-static module. The ThermoPower modules are variants |
| TP-D-24 | Two-loop plant: ThermoPower in the vessel, where the net flow of each flange keeps its sign; SeaCore in the loops, where it reverses |
| TP-D-25 | U-tube steam generator: ThermoPower tube wall, SeaCore Åström-Bell secondary side (L-TP-17) |
| TP-D-26 | Main feedwater isolation valves without check valve, as in the SeaCore ship |

## 4. Assumptions

| ID | Assumption | SeaCore counterpart |
|---|---|---|
| A-TP-ARC-01 | Signal interface of `SeaCore.Reactor.Core` | |
| A-TP-ARC-02 | ThermoPower flanges connect directly to SeaCore fluid ports | |
| A-TP-ARC-03 | SeaCore heat ports meet the ThermoPower wall terminals through `Interfaces.HeatPortsDHTVolumes`, one port per volume | |
| A-TP-ARC-04 | ThermoPower and MSL fluid components do not share a scope, since both need an outer `system` of a different type. Models declare `inner ThermoPower.System system` | |
| A-TP-ARC-05 | `uses(...)` declares the MSL and ThermoPower. SeaCore and TANDEM have no version annotation and must be loaded first | |
| A-TP-ARC-06 | An MSL reference inside a bench is wrapped in a sub-model with its own `system` | |
| A-TP-NEU-01 | Point kinetics of TANDEM with the SeaCore data, started at equilibrium | A-NEU-01 |
| A-TP-NEU-02 | Decay heat added from SeaCore (ANS-73, 11 groups) | A-NEU-05 |
| A-TP-NEU-03 | Iodine and xenon of TANDEM with the SeaCore data; quasi-static option added | A-NEU-06 |
| A-TP-NEU-04 | Samarium added from SeaCore, off by default | A-NEU-06 |
| A-TP-NEU-05 | Doppler on the effective (Rowlands) fuel temperature of TANDEM, moderator on the mean of the channel nodes, SeaCore coefficients, references at the initial temperatures; Doppler in √T optional | A-NEU-04 |
| A-TP-NEU-06 | Rods of SeaCore with the TANDEM worth curve or the SeaCore S-curve. At mid-stroke the TANDEM differential worth is 21 % lower | A-NEU-07 |
| A-TP-NEU-07 | Initial criticality by a constant balancing reactivity | A-NEU-08 |
| A-TP-NEU-08 | Fission cross section set so that the nominal flux, and with it the xenon worth, equals the SeaCore one | A-NEU-06 |
| A-TP-CTL-01 | Scram logic of SeaCore, same thresholds | |
| A-TP-COR-01 | TANDEM fuel: 10 axial × 5 radial nodes, gap, cladding, temperature-dependent properties | A-COR-01, A-COR-02, A-COR-05 |
| A-TP-COR-02 | Cosine axial power shape of TANDEM with the SeaCore extrapolated height | A-COR-04 |
| A-TP-COR-03 | Rod geometry of the TANDEM E-SMR core (REF-136), number of rods from the SeaCore flow area. A hypothesis: no source for a marine core geometry | |
| A-TP-COR-04 | Direct heating of the coolant (2.6 %) enters through the channel wall | A-COR-03 |
| A-TP-TH-01 | TANDEM coolant channel inside `ShipFlow1DFV` | A-TH-07 |
| A-TP-TH-02 | Channel friction from the SeaCore pressure drop at the operating point; Dittus-Boelter heat transfer | |
| A-TP-TH-03 | A ThermoPower header has two flanges. A port whose flow reverses against the others on its flange carries the header enthalpy instead of its own | |
| A-TP-TH-04 | The mass of a ThermoPower pipe is not exactly the integral of its boundary flows; the error is bounded and does not drift (0.8 kg of 20 t in the two-loop ship) | |
| A-TP-PRI-01 | Pressurizer of SeaCore, spray through a ThermoPower valve | |
| A-TP-PRI-02, -04, -05 | Superseded by TP-D-13: ThermoPower `PumpMech` in the primary, with a SeaCore head curve, shaft friction and an internal volume. `PumpFlowSeaCore` is what remains of it | A-PRI-01 |
| A-TP-PRI-03 | Plate under the pressurizer: pressure drop without volume | |
| A-TP-PRI-06 | A reversed loop does not mix with the volume of the vessel header | |
| A-TP-SG-01 | Tube roughness 1.5 µm in Colebrook. A hypothesis, without source | |
| A-TP-SG-02 | Heat transfer of a volume at the state of its downstream node | |
| A-TP-SG-03 | Constant Ito factor on the friction, `SC` variant | |
| A-TP-SG-04 | Module benches started at steady state | |
| A-TP-SG-05, -07 | Cylindrical tube wall instead of the plane wall of SeaCore, for the helical tubes and for the U-tubes | |
| A-TP-SG-06 | The ThermoPower modules of the ship start from their own steady profile | A-NUM-09 |
| A-TP-NUM-01, -02 | TANDEM is developed for Dymola. The classes used here also run in OpenModelica; for Dymola see L-TP-18 | |
| A-TP-NUM-03 | Pipes at zero flow start from fixed enthalpies: the steady state is undetermined | |
| A-TP-NUM-05, -06, -10 | One pressure state per junction: pipes and channels between two headers have it in the middle, and the channel has its own initial pressure in the closed primary | |
| A-TP-NUM-07 | Two benches reach natural circulation by a pump trip at constant reactivity | |
| A-TP-NUM-08, -11 | Benches started in natural circulation, module benches on fine grids, two-loop benches and the two-loop `CrashStop` and `LoadChange` are initialised without homotopy | |
| A-TP-NUM-09 | Steam-generator modules of the ship start from fixed states, the primary at steady state against them | A-NUM-09 |
| A-TP-NUM-12 | Start values added for the initialisation in Dymola; the equations do not change | A-NUM-20 |
| A-TP-VAL-01 | The core is verified in two steps: identical to TANDEM with the added features off, then against the SeaCore references with them on | |

## 5. Departures from the unchanged use of ThermoPower and TANDEM

Mechanism: **I** wrapper around the intact class, **R** redeclaration of a replaceable element, **P** non-default
parameter that changes the behaviour, **C** formula replicated outside the class, **E** class replaced.

| ID | Class | Mechanism | Departure |
|---|---|---|---|
| MT-01 | `Water.Flow1DFV` | I, P | `ShipFlow1DFV`: static head in series, `H = 0` |
| MT-02 | `Water.Header` | I, P | `ShipHeader`: same, with N ports |
| MT-03 | `Thermal.HT_DHTVolumes` | E | `HeatPortsDHTVolumes`: one heat port per volume |
| MT-04 | `System` | | `inner ThermoPower.System` in every model |
| MT-05 | `Water.Flow1DFV` | P | Pressure state in the middle for pipes between two headers |
| MT-06 | `Water.Flow1DFV` | P | Closed column: fixed initial enthalpies |
| MT-07 | core channel | P | Initial pressure, simplified mass flow, friction of the SeaCore core |
| MT-08, MT-09, MT-09b, MT-10 | `Water.PumpMech` | R, P, I | Removed: SeaCore pump (TP-D-13). `PumpFlowSeaCore` remains as a flow characteristic |
| MT-11 | `Water.PressDrop`, `Water.ValveLiq` | P | Plate and spray valve with the SeaCore data |
| MT-12 | `Water.Flow1DFV2ph` | I, P | `ShipFlow1DFV2ph`: as MT-01, for the two-phase pipe |
| MT-13 | `Water.Flow1DFV2ph` | C | Average density of a volume, protected in the class, replicated for the static head |
| MT-14 | `Water.Flow1DFV2ph` | R, P | Helical tubes: `HeatTransfer2phDB`, Colebrook friction |
| MT-15 | `Thermal.MetalTubeFV` | P | Wall of the helical tubes in Inconel 690 |
| MT-16 | `Water.Flow1DFEM` | I, P, E | `ShipFlow1DFEM` and `HeatPortsDHTNodes`; bench only |
| MT-17 | heat transfer of `Flow1DFV2ph` | R, P | `HeatTransfer2phSeaCore`, Ito factor in `Kfc` |
| MT-18 | `Water.SteamTurbineStodola` | P | Flow coefficient and efficiency from the nominal point of SeaCore |
| MT-19 | `Water.ValveVap`, `Water.ValveLiq` | P | Valves of the secondary with the SeaCore flow coefficients |
| MT-20 | `Water.Flow1DFV` | P, R | Removed: heater tubes are now the SeaCore `Pipe` (TP-D-21) |
| MT-21 | `Water.ValveLiq` | P | Main feedwater isolation valves: 20 kPa at nominal flow, quadratic law |
| MT-22 | `Thermal.MetalTubeFV` | P | Wall of the U-tubes |
| MT-23 | `Water.Header`, `Water.Flow1DFV`, `Water.ValveLiq` | I, P | Vessel of the two-loop primary |
| MT-24 | `Water.Flow1DFV` | P | End flows start at the nominal value (Dymola) |
| MT-25 | `Flow1DFV`, `Flow1DFV2ph`, `Flow1DFEM` | P | Share of the static head at each end fixed at translation (Dymola) |
| MT-T1 | TANDEM `Flow1DFV_LiquidCoolant` | I, P | `CoolantChannel` |
| MT-T2 | TANDEM `NeutronicKinetics` | P | Rods, samarium and the other added terms enter through the external reactivity |
| MT-T3 | TANDEM `Fuel` | I, P | `FuelPower` adds the decay heat and removes the direct heating |
| MT-T4 | TANDEM `MaterialProperties` | | Used unchanged |
| MT-T5 | TANDEM `PRZeq` | E | Replaced by the SeaCore pressurizer (TP-D-11) |

## 6. Limitations

They concern the use on a ship: natural circulation, roll, reversed or vanishing flow. ThermoPower was developed for
land plants in forced flow.

| ID | Component | Limitation | Answer in SeaCoreTP |
|---|---|---|---|
| L-TP-01 | `Water.PumpMech` | No torque curve nor locked-rotor resistance, singular at zero speed | SeaCore pump |
| L-TP-02 | `Water.Flow1DFV` | No flow reversal | SeaCore `Pipe` where the flow reverses |
| L-TP-03 | `Water.Flow1DFEM` | Allows reversal but did not converge in the closed primary | Not used in the plants |
| L-TP-04 | `Water.Header` | Two flanges only; clusters of events when a flow reverses | SeaCore `Volume` where needed |
| L-TP-05 | `Flow1DFV` and `Header` | Same pressure state for a pipe outlet and the header after it | State in the middle of the pipe |
| L-TP-06 | `Water.Flow1DFV` | Mass not exactly conserved in a transient | Declared (A-TP-TH-04) |
| L-TP-07 | `Water.Flow1DFV` | No steady-state start at zero flow | Fixed initial enthalpies |
| L-TP-08 | `Flow1DFV`, `Header` | Constant gravity | Static head in series |
| L-TP-09 | `System` | Does not coexist with MSL fluid components | No MSL fluid components in the plants |
| L-TP-10 | TANDEM `PRZeq` | One region: chattering at steady state, pressure falling on an insurge | SeaCore two-region pressurizer |
| L-TP-11 | primary circuit | Cost: 1.3 times SeaCore in natural circulation, 1.9–2.9 in roll | Accepted |
| L-TP-12 | `Water.Flow1DFV2ph` | Constant two-phase heat-transfer coefficient without dryout; homogeneous friction, −53 % against the SIET data (REF-41) | `SC` variant for the heat transfer; friction declared |
| L-TP-13 | natural circulation | The global homotopy stalls with the pumps stopped | Start without homotopy |
| L-TP-14 | `Water.SteamTurbineStodola` | Constant efficiency, no wetness correction; singular at zero speed | Efficiency set at the nominal point |
| L-TP-15 | two-phase vessels | No vessel with a level-controlled liquid outlet and a heat port | SeaCore `TwoPhaseTank` |
| L-TP-16 | two-phase pipe of the module | The solver stalls when the feedwater flow falls to a few per cent | SeaCore quasi-static module in the default ship |
| L-TP-17 | U-tube steam generator | Neither library has a recirculating U-tube steam generator | SeaCore secondary side |
| L-TP-18 | Dymola 2025x | The pedantic check stops on the `pcm` display unit of TANDEM. In some benches a few quantities close to zero differ from OpenModelica by more than 1 %. The ships were compared over the first 60 s and agree | Units defined by `test_dymola.py` |
| L-TP-19 | TANDEM `Fuel` | Pellet conduction with the plane-slab formula: centre temperature difference +20 % over the cylinder | Declared |
| L-TP-20 | TANDEM `Fuel` | Axial power sampled at points that include the ends: peak +8 % | Declared |
| L-TP-21 | `Water.Flow1DFV2ph` | In a power ramp the outlet quality lags the MSL `DynamicPipe` by up to 0.020 | Declared |
| L-TP-22 | two-loop ship with battery | `CrashStopBattery` does not initialise in OpenModelica 1.27.1; it does in Dymola | Accepted |

## 7. Verification

The scripts `scripts/test_tp_*.py` import the checks and the references of the SeaCore tests. Figures below are for
OpenModelica 1.27.1.

| ID | Result | Script |
|---|---|---|
| TP-01 | ThermoPower and SeaCore components in one circuit: exact to solver precision | `test_tp_infrastructure` |
| TP-02 | Ship pipe at rest = ThermoPower pipe with `H`, within 0.22 Pa | `test_tp_gravity` |
| TP-03 | Static head in roll, pitch and heave within 0.23 Pa of the closed form | `test_tp_gravity` |
| TP-04 | Core with the added features off = TANDEM core within 2e-4 of each excursion | `test_tp_core` |
| TP-05 | Core with the added features on, at the design point | `test_tp_core` |
| TP-06 | Finite-element pipe with flow reversal, within 0.02 Pa | `test_tp_gravity` |
| TP-07 | Integral primary at steady state: flow +0.7 % on the design value, energy balance 4e-10 | `test_tp_integral_primary` |
| TP-08 | Natural circulation after a pump trip: −1.7 % on SeaCore | `test_tp_integral_primary` |
| TP-09 | Roll of ±20° in natural circulation. Hours of simulation: not in the regression | |
| TP-10 | Pressurizer transients: signs and sizes | `test_tp_integral_primary` |
| TP-11 | Helical module, 20 volumes: superheat −1.2 K (`SC`) and +6.4 K (ThermoPower correlations) on SeaCore | `test_tp_helical_sg` |
| TP-12 | Grid convergence of the module | `test_tp_helical_sg` |
| TP-13 | Integral primary with the two modules: core within 0.4 K (`SC`) and 2.6 K of SeaCore | `test_tp_helical_sg` |
| TP-14 | Two-phase friction against the SIET data | `test_tp_benchmark_siet` |
| TP-15 | Same benches as SeaCore: natural circulation −1.7 %, roll harmonics within 1 % | `test_tp_primary_same_bench` |
| TP-16 | Turbine section against SeaCore: 7e-5 at the nominal point | `test_tp_secondary` |
| TP-17 | Turbine line: power +0.17 % | `test_tp_secondary` |
| TP-18 | Steam cycle: power +0.17 %, feedwater +0.02 K | `test_tp_secondary` |
| TP-19 | iPWR ship with the ThermoPower modules at steady state: power +0.28 % | `test_tp_ship_ipwr` |
| TP-20…TP-24 | Scenarios of the iPWR ship with the ThermoPower modules (`TP`, `SC`) | `test_tp_scenarios_ipwr` |
| TP-25 | Scram and pump loss do not complete with the ThermoPower modules (L-TP-16), hence TP-D-23 | |
| TP-26 | Two-loop primary: flows within 1.1 %, core within 1 K of SeaCore | `test_tp_loop_primary` |
| TP-27 | With one axial core node SeaCore overestimates natural circulation by 5 % in the two-loop primary | `test_tp_loop_primary` |
| TP-28 | U-tube steam generator: power within 0.09 % of SeaCore | `test_tp_utube_sg` |
| TP-29 | Two-loop ship: steady state and seven scenarios pass the SeaCore checks; reactor power −0.13 % | `test_tp_loop_pwr_ship` |
| TP-30 | iPWR ship: steady state and seven scenarios pass; final reactor power within 0.21 % of nominal | `test_tp_ship_ipwr`, `test_tp_scenarios_ipwr` |
| TP-31 | Kinetics, fuel, Doppler and xenon benches against closed forms | `test_tp_core` |
| TP-32 | Columns, heated and two-phase pipes against closed forms and the MSL `DynamicPipe` | `test_tp_gravity` |
| TP-33 | Heat exchanger, valves and once-through pipe | `test_tp_components` |
| TP-34 | Feedwater system with imposed boundaries | `test_tp_secondary` |
| TP-35 | Module up to 160 volumes; steam storage behind the admission valve | `test_tp_helical_sg`, `test_tp_sg_storage` |
| TP-36 | iPWR controls: reactor power within 0.2 % of SeaCore | `test_tp_controls_ipwr` |
| TP-37 | NS *Savannah* sea trial V-C1 within the bands of the SeaCore test | `test_tp_savannah` |

`test_tp_core` compares the core with the TANDEM results of the code-to-code verification, so run that one first:

```bash
python3 scripts/test_crosscheck_tandem.py && python3 scripts/test_tp_core.py
```

`test_tp_components` needs about two and a half hours, almost all to compile the two once-through pipe benches.

The ship tests compare each scenario with the same scenario of SeaCore. Run both first, in parallel, then let the test
reuse them (hours for the iPWR ships, see the user guide, section 2.2):

```bash
scripts/run.sh SeaCore.Plant.Examples.ContainerShip.ScramIPWR   > build/sc.out 2>&1 &
scripts/run.sh SeaCoreTP.Plant.Examples.ContainerShip.ScramIPWR > build/tp.out 2>&1 &
wait
SIM_RIUSA=1 python3 scripts/test_tp_scenarios_ipwr.py ScramIPWR
```
