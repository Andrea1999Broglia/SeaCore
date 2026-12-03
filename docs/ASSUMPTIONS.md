# Assumptions of the SeaCore simulations

Index of every modelling assumption behind the results of the library (iPWR, common components and two-loop
reference): architecture, design data, physics of each subsystem, mathematics, numerics and solver, with the
results that depend on each assumption (column *Findings*).

**Conventions.**
* ID `A-<area>-nn`; areas: ARC architecture, DP design point and data, NEU neutronics, COR core thermal, TH
  thermohydraulics, FLU fluid properties, PRI primary circuit, SG steam generator, SEC secondary cycle, EL grid, PRO
  propulsion and ship, CTL controls and protections, MAT mathematical formulation, NUM numerics and solver, VAL
  verification and validation.
* *Type*: **choice** (design decision of the authors, date), **literature** (value or model from open
  literature), **hypothesis** (plausible value without a specific source; real naval plant data are classified),
  **simplification** (physics deliberately left out), **numerical** (needed by the solver, no physical meaning).
* *Where*: record `Data` and parameter, or model. Numerical values are those of the code (checked on 2026-09-27).
* Main plant: the **iPWR** (A-ARC-08); the two-loop PWR is the reference. Assumptions marked "reference" concern only the
  two-loop PWR.
* *Findings*: IDs of the results that depend on the assumption, as labelled in the tests and notebooks (`all` = every
  plant-level result).
* *Source*: the justification of every assumption, with the IDs of [`REFERENCES.md`](REFERENCES.md) (`REF-nn` literature,
  "design choice" for a choice of the authors) or an internal source (finding, test, doc
  section). **⚠ no source** marks the assumptions still without a justification, with candidate sources to look for:
  they must be closed or declared as hypotheses in the papers. A source with status A (abstract only) or C (to
  verify) is not enough for a number in a paper until it is read.
* Details and equations: the documentation of each class (`docs/COMPONENT_REFERENCE.md`).
* Provenance of the nuclear and material data, compared with evaluated libraries: [`NUCLEAR_DATA.md`](NUCLEAR_DATA.md).

---

## 1. The assumptions that matter most

The assumptions to state in any paper, because they bound the validity of the plant-level results.

| # | Assumption | Why it matters | Findings |
|---|---|---|---|
| 1 | **Generic plant with plausible open-literature data** (A-DP-*, A-VAL-02): no comparison with a real naval plant (only a sea trial of the merchant NS Savannah, A-VAL-04) | results are representative of the class, not of a specific ship | all |
| 2 | **Point kinetics with linear feedback** (A-NEU-01, -04) | no spatial effects (rod shadowing, xenon oscillations); linear Doppler non-conservative for large excursions | R-*, N-*, V-06 |
| 3 | **Lumped fuel (1 axial node) in the plant** (A-COR-01, -05) | reactivity feedback correct, hot-spot temperatures not available (114 K above the mean) | R-02, N-*, M-02 |
| 4 | **Quasi-static momentum balance, no fluid inertia** (A-TH-03) | hydraulic transients faster than ~1 s are not resolved; flow follows pressure instantly | P-*, N-* |
| 5 | **Two-quadrant pump curves** (A-PRI-01) | a stopped pump in reverse flow keeps turning forward at 18 % | P-06, N-06 |
| 6 | **Åström–Bell SG with saturated regions** (A-SG-01) | shrink & swell captured; no subcooling at the riser inlet, no dryout | G-*, N-* |
| 7 | **Quasi-stationary grid, active power only** (A-EL-01) | no voltage or reactive-power dynamics, no short circuits | E-01, N-* |
| 8 | **Simplified propeller quadrants 2–4, 1-DOF ship** (A-PRO-02, -06) | crash-stop distances indicative only | E-03, E-05, N-03 |
| 9 | **Ship motion imposed as sinusoids** (A-PRO-08) | effects of roll/pitch/heave on the plant, not a seakeeping model | V-08, R-06, P-04, N-04 |
| 10 | **Mean-temperature programme 280 → 295 °C and steam dump at 6.2–6.7 MPa** (A-CTL-01, -04) | sets part-load pressures, hot standby and the dump margin at low load | N-*, M-* |
| 11 | **DASSL, tolerance 1e-6 (1e-8 at low flow), numerical Jacobian** (A-NUM-01…03) | accuracy of transients; low-flow results need 1e-8 | all, C-* |
| 12 | **Flow regularisation near zero** (A-TH-06) | reverse flow and stagnant branches are smoothed below 1 % of nominal (10 % in truly stagnant branches); `m_flow_small` must stay below the minimum operating flow of a heated pipe | P-03…P-06, N-06, C-06 |
| 13 | **iPWR as main plant with the primary design point of the reference** (A-ARC-08, -09) | the comparison isolates the architecture (integral vessel, once-through SG) but the iPWR is not optimised: a 310 °C hot leg limits the superheat to ≈25 K and needs 52 m tubes | V-17, V-18, G-07, G-08 |
| 14 | **Once-through SG: one representative tube, dryout at a fixed quality 0.85, equilibrium post-dryout** (A-SG-06, A-TH-13, -14) | no parallel-channel instability or maldistribution; superheat and wall temperatures depend on the dryout quality | V-18, G-07, G-08 |
| 15 | **Integral primary: the GV annulus lumped into two sectors on either side of the vessel, quasi-static momentum** (A-PRI-06, A-TH-03) | the cross-vessel loop through the two sectors sets the roll response in natural circulation (sector flows reverse); its amplitude depends on this lumping and on the missing fluid inertia | P-10 |
| 16 | **Once-through feedwater control with cross-limit and superheat on the mean temperature** (A-CTL-08…A-CTL-13) | the iPWR plant responses (load steps, scenarios) depend on this control design, including the runback after a turbine trip; the simpler designs fail (N-13) | N-12…N-21 |

---

## 2. Architecture — A-ARC

| ID | Assumption | Type | Where | Findings | Source |
|---|---|---|---|---|---|
| A-ARC-01 | PWR, **180 MWt**, surface ship of about 22 000 t, 25 knots | choice (2026-09-25) | | all | design choice |
| A-ARC-02 | Reference plant: **two explicit primary loops**, each with 1 pump and 1 SG; pressurizer on the hot leg of loop 1 | choice | `Primary.LoopPrimary` | P-*, N-* | design choice |
| A-ARC-03 | Reference plant: **recirculating U-tube SGs** with a level to control | choice | `SteamGenerator.UTubeSteamGenerator` | G-01…G-06, N-* | design choice |
| A-ARC-08 | **Main plant: integral PWR (iPWR)**: core, SGs, canned pumps (4–8 in parallel) and pressurizer in one vessel, no legs; primary design point identical to the reference (180 MWt, 15.5 MPa, 280 → 310 °C, 1120 kg/s) so that the comparison isolates the architecture; the reference stays in the code (tag `v1.0-pwr-anelli`) | choice (2026-09-28) | | V-17, V-18, G-07, G-08 and all future iPWR findings | integral layout as IRIS and SMART: REF-21, REF-27 (A) |
| A-ARC-09 | **2 helical once-through SG modules** of 90 MW, one per turbogenerator; steam at 5.5 MPa, superheated; no level. The superheat is **an outcome of the module geometry, not a target** (relaxed on 2026-10-03): about 35–38 K with the grid-converged quasi-statical module and 52 m tubes (L-04, L-05); bounded at about 40 K by the 310 °C hot leg. The former 25 K target came from the 20-node, non-converged model | choice (2026-09-28, value relaxed 2026-10-03) | `SteamGenerator.HelicalSteamGenerator` | G-07, G-08 | helical once-through modules with superheated steam: REF-21, REF-27 (A); superheat of the same order in marine integral plants: Otto Hahn 36 °C (REF-89, R), RITM-200M 295 °C at 3.83 MPa, about 47 K (REF-94, R); IRIS 5.8 MPa / 317 °C (≈44 K) in REF-33 is status C |
| A-ARC-04 | **Turbo-electric propulsion**: 2 turbogenerators → switchboard → 2 propulsion motors on 2 shafts, fixed-pitch propellers, astern by motor reversal; no propulsion turbines | choice | `Plant.LoopPWRShip` | E-*, N-* | design choice |
| A-ARC-05 | **2 × 50 % turbogenerators**, each fed by its own SG (independent trains, no common steam header); with one TG out, propulsion is limited to what the other can carry. iPWR ship: electrical power available per TG 29 MW with both TGs in service, **27.5 MW with one TG** (half of the 55 MW nominal load, what its SG module can superheat at the design flow, A-CTL-16) | choice (revised 2026-09-25) | `LoopPWRShip` | N-07 | design choice |
| A-ARC-06 | Emergency diesel of 8 MW **always connected in parallel** at zero power (no batteries) | choice / simplification | `Electrical.Components.EmergencyDiesel` | N-05, N-06, N-08 | ⚠ no source for the 8 MW rating |
| A-ARC-07 | Only the Modelica Standard Library 4.0.0 (portability to Dymola); no ThermoPower/ClaRa/ThermoSysPro | choice | `package.mo` `uses(...)` | all | REF-20 |

## 3. Design point and data — A-DP

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-DP-01 | Primary pressure; core inlet/outlet temperatures | 15.5 MPa; 280 / 310 °C (margin to saturation ≈35 K) | literature (typical PWR) | `Primary.Data.LoopPrimary`, `Reactor.Data.Core` | all | RITM-200M marine integral PWR: 15.7 MPa, core 282/318 °C (REF-94, R); ⚠ no source for the exact values (choice); candidates: Todreas & Kazimi, *Nuclear Systems* |
| A-DP-02 | Primary flow | 1120 kg/s (560 per loop) from P/Δh with IF97 | derived | same | all | derived with REF-15 |
| A-DP-03 | Pressure losses at nominal flow | core 60 kPa, downcomer 50 kPa, hot leg 30 kPa, SG tubes 200 kPa, cold leg 2 × 30 kPa; pump head 0.4 MPa | hypothesis | `Primary.Data.LoopPrimary` | P-*, N-* | ⚠ no source: hypothesis |
| A-DP-04 | Steam pressure; feedwater temperature | ≈5.5 MPa (5.47 simulated); 140 °C | hypothesis / simulated | `SteamGenerator.Data`, `Secondary.Data` | G-*, S-*, N-* | ⚠ no source: hypothesis (IRIS 6–7 MPa, REF-21) |
| A-DP-05 | Sea water | 25 °C, 1950 kg/s per condenser, UA 6.6 MW/K (7 kPa) | choice / hypothesis | `Secondary.Data.Secondary` | S-03, N-*, M-* | ⚠ no source: hypothesis |
| A-DP-06 | Electrical loads | hotel 6 MW (2 MW essential in emergency); auxiliaries computed by the model | hypothesis | `LoopPWRShip` | N-*, M-* | ⚠ no source: hypothesis |
| A-DP-07 | Ship | displacement 22 000 t, length 200 m, resistance $R = k v^2$ with k = 14 090 N·s²/m² (2.33 MN at 25 kn, Admiralty coefficient ≈270) | hypothesis | `Propulsion.Data.NavalShip` | E-*, N-*, M-* | ⚠ no source: hypothesis (Admiralty coefficient) |
| A-DP-08 | Geometry of vessel, loops, SG and pressurizer (elevations, lengths, areas, volumes) | e.g. core −4 → −2.8 m, SG tube sheet 0 m, U-bends at +6 m, pressurizer 8 m³ | hypothesis | `Primary.Data.LoopPrimary`, `Reactor.Data.Core` | P-03, P-04, N-04 | ⚠ no source: hypothesis |
| A-DP-10 | **Container ship (merchant variant)**: KCS hull **scaled by Froude similarity** (geosim λ = 1.1864) until its design-Froude shaft power (27.0 MW, ∝ λ^3.5) becomes the 49.1 MW of the plant at full load; resistance $R = k v^2$ with k = k_KCS λ² = 14 414 N·s²/m² (k_KCS from T(1 − t)/V² at the full-scale self-propulsion point); resistance, wake and thrust-deduction coefficients independent of the scale (the frictional part decreases with Re: power slightly overestimated) | Lpp 272.9 m, 89 070 t, 2.48 MN at 25.47 kn, Admiralty coefficient ≈670 | literature + derived | `Propulsion.Data.ContainerShip` | E-04, E-05 | REF-97 (R), REF-98 (R) |
| A-DP-11 | Container-ship electrical loads: hotel 2.5 MW (essential 2 MW in emergency, as the naval ship); same auxiliaries and gross generation (56.7 MWe) as the naval ship | 2.5 MW | literature / hypothesis | `Propulsion.Data.ContainerShip` (`P_hotel`), `LoopPWRShip`, `IPWRShip` | E-04 | REF-101 (R: mean generator output 2528 ± 523 kWh/h of an 8508 TEU ship at sea); REF-102 (R: total electrical load of NS Savannah 2.17–2.41 MW); ⚠ no source for the essential load |
| A-DP-09 | Open issues: values marked "stima" in; φ_nom to be checked on primary sources. The 11-group decay-heat constants were checked on 2026-10-03 (identical to RELAP4, REF-46; a fit of Shure's data, not the ANS standard itself) | — | to confirm | — | V-02, V-03, R-04 | REF-46 (R); open issue on REF-02 |

## 4. Neutronics — A-NEU

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-NEU-01 | **Point kinetics**: no spatial flux shape, no external neutron source | — | simplification | `Reactor.Components.PointKinetics` | R-*, N-* | REF-01 |
| A-NEU-02 | Delayed neutrons: 6 groups of U-235 thermal fission (Keepin 1965); β_eff = β; λ_i and relative abundances as in Keepin's table, β rounded to 0.0065 (the sum of Keepin's β_i is 0.00641) | β = 0.0065 | literature / simplification | `Reactor.Data.U235_6groups` | V-01, R-*, N-* | REF-01 (C), values checked on REF-45 (R) |
| A-NEU-03 | Prompt generation time | Λ = 2e-5 s (typical PWR 1e-5…3e-5) | hypothesis | same | V-01, R-04 | ⚠ no source ("typical PWR"); candidates: reactor-physics textbooks |
| A-NEU-04 | **Linear feedback**: Doppler α_D = −2.5 pcm/K on the mean fuel temperature, moderator α_M = −20 pcm/K on the mean coolant temperature (trapezoidal); √T Doppler available as an option | reference 645 / 295 °C | literature (typical ranges) / simplification | `Reactor.Data.Feedbacks` | V-06, R-03, N-*, M-02 | ⚠ no source ("typical ranges"); candidates: PWR safety analysis reports, textbooks |
| A-NEU-05 | Decay heat: 11-group fit of RELAP4 (Shure's data, similar to the proposed ANS-5.1 of 1971/1973, called "ANS-1973" in the docs), infinite irradiation before shutdown | — | literature | `Reactor.Data.ANS73_11groups` | V-02, R-04, N-05 | REF-46 (R, constants identical), REF-02 (C), REF-03 (R) |
| A-NEU-06 | Xenon-135 and samarium-149 worth $-\sigma N/(\nu\Sigma_f)$ with one-group constants; samarium off in the plant | γ_I 0.0639, γ_X 0.00237, σ_X 2.65e-22 m², ν 2.43, Σ_f 5 m⁻¹, φ_nom 3e17 m⁻²s⁻¹; γ_Pm 0.0113, σ_Sm 4.08e-24 m² | literature (yields, half-lives, cross sections) / hypothesis (Σ_f, φ_nom) | `Reactor.Data.Xenon`, `.Samario` | V-03, V-04, R-05, M-02 | REF-138 (half-lives NUBASE2020/ENSDF, yields JEFF-3.1.1, R), REF-139 (cross sections JENDL-3.2, R), REF-141 (ν, A): xenon data within the evaluated uncertainties; γ_Pm 7.3 % and σ_Sm 1.6 % above the evaluations ([`NUCLEAR_DATA.md`](NUCLEAR_DATA.md) §4); ⚠ Σ_f, φ_nom hypothesis |
| A-NEU-07 | Control rods: integral S-curve $W(z - \sin 2\pi z/2\pi)$, positioner with rate limit and proportional band; scram with delay | W = 8000 pcm; full stroke 300 s; scram 0.2 s + 2.5 s | hypothesis (typical PWR) | `Reactor.Data.Rods` | V-07, R-04, N-* | ⚠ no source for the worth (hypothesis); speeds compared with the IRIS CRDM, REF-143 (R): full stroke 280 s, scram 1.4 s ([`NUCLEAR_DATA.md`](NUCLEAR_DATA.md) §5) |
| A-NEU-08 | Initial criticality by a bias reactivity solved at initialisation (`rho_bias`, `fixed=false`) with rods at z = 0.5 | — | numerical / simplification | `Reactor.Core` | all | internal (numerical) |
| A-NEU-09 | **Neutron source in the iPWR ship** (exception to A-NEU-01): constant normalised source S = 1.65e-3 1/s in the point kinetics (start-up source and photoneutrons), so that a shut-down core stays at n = SΛ/(−ρ) ≈ 1e-6 (ρ = −3.3 %) instead of decaying to 1e-9, where the kinetics became numerical noise and DASSL stalled (Blackout, L-03); at power it is equivalent to −3.3e-8 of reactivity. Stronger than a real start-up source (source-range levels ≈1e-9…1e-7 of full power): numerical floor, thermally negligible (≈200 W against MW of decay heat). Default S = 0 in `PointKinetics` (reactor tests unchanged) | S = 1.65e-3 1/s | numerical / simplification | `NaveCompletaIPWR.S_neutroni`, `CineticaPuntiforme.S` | N-21, N-18 | ⚠ no source for a real naval start-up source strength (to find: reactor-physics texts on source-range instrumentation) |

## 5. Core thermal — A-COR

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-COR-01 | Fuel, gap and cladding as **one thermal node** per axial node | — | simplification | `Reactor.Components.Fuel` | R-*, N-* | internal (simplification; R-02 quantifies it) |
| A-COR-02 | Nominal fuel-to-coolant difference and fuel time constant | ΔT 350 K with all power in the fuel; τ = 5 s (typical 4–7 s) | hypothesis | `Reactor.Data.Core` | V-05, R-01, R-02 | ⚠ no source: hypothesis |
| A-COR-03 | **Direct moderator heating**: 2.6 % of the power (slowing down, gamma) deposited in the coolant with the same axial shape and no delay, decay heat included | f = 0.026 (2–3 % in PWRs) | literature / simplification | `Reactor.Data.Core.f_moderatore` | R-01, R-02 | ⚠ no source ("2–3 % in PWRs"); candidates: core design textbooks |
| A-COR-04 | Axial power: truncated cosine, active height 1.2 m, extrapolation distance 0.1 m per side (water reflector) | H_e = 1.4 m | hypothesis | `Reactor.Components.cosineShape` | R-02 | ⚠ no source: hypothesis |
| A-COR-05 | **One axial node in the plant** (`nNodi = 1`): the fuel exchanges with the outlet coolant, the moderator feedback uses the trapezoidal mean | — | simplification | `Reactor.Core` | N-*, M-* | internal (R-02) |
| A-COR-06 | No transport delay between the plena and the core beyond the volumes of the loop model | — | simplification | `Reactor.Core` | N-* | internal (simplification) |

## 6. Thermohydraulics — A-TH

| ID | Assumption | Type | Where | Findings | Source |
|---|---|---|---|---|---|
| A-TH-01 | 1D finite volumes (staggered: mass/energy in volumes, momentum on segments); upwind enthalpy transport | numerical / simplification | `ThermalHydraulics.Pipe` | all | REF-20 (MSL finite-volume scheme); |
| A-TH-02 | Energy balance without kinetic and potential energy; single-component medium | simplification | `Pipe`, `Volume` | all | internal (simplification) |
| A-TH-03 | **Quasi-static momentum balance** (no fluid inertia, `momentoDinamico=false`): inertia is negligible against friction at low flow (Iω ≈ 16 ≪ R ≈ 80 Pa per kg/s) and would introduce acoustic modes | simplification / numerical | `Pipe` | P-*, N-* | internal estimate (P-10) |
| A-TH-04 | Friction (default `attrito=Nominale`): quadratic in the flow, scaled from the nominal Δp of each component (no Reynolds dependence, no two-phase multiplier); the once-through option is A-TH-11 | simplification | `Pipe` (`regSquare`) | P-03, P-06, G-* | internal (simplification) |
| A-TH-05 | Convection: Dittus–Boelter blended with Nu = 3.66 (single phase); ideal heat transfer in the core channel; the boiling option is A-TH-13 | literature | `Tubo.scambio` | V-14, G-01, S-* | REF-09 |
| A-TH-06 | **Flow regularisation** below `m_flow_small`: 0.01·ṁ_nom in core, loops and feed-heater tubes, 0.1·ṁ_nom in the surge line and truly stagnant branches; `regStep` instead of events for flow reversal. Below `m_flow_small` the enthalpy transport blends upstream and downstream values: `m_flow_small` must stay below the minimum operating flow of a heated pipe (C-06) | numerical | `Pipe`, `Loop`, `Core`, `FeedwaterSystem` | P-03…P-06, N-05…N-08, C-06 | REF-20 (`regStep`); internal (C-06) |
| A-TH-07 | Gravity: effective gravity vector in the ship frame at the midpoint of each segment; ports have positions in the ship frame (x forward, y port, z up) | modelling choice | `Environment.ShipMotion`, `Environment.gEff` | V-08, R-06, P-04, N-04 | internal (V-08) |
| A-TH-08 | Relative-pressure states (`pressioneRelativa=true`) only in isolated stagnant branches | numerical | `Pipe` | V-08b | internal (V-08b) |
| A-TH-09 | Perfectly mixed plena and junctions (no thermal stratification) | simplification | `ThermalHydraulics.Volume` | P-*, N-* | internal (simplification) |
| A-TH-10 | Heat-exchanger walls: plane wall with N nodes and heat capacity; counter-flow | simplification | `PlaneWall`, `HeatExchanger` | V-14, G-* | internal (simplification) |
| A-TH-11 | **Darcy friction option** (`attrito=Darcy`, iPWR once-through SG): Darcy–Weisbach with IF97 properties; smooth-pipe factor 64/Re – explicit Prandtl–Kármán form of VDI-Wärmeatlas (within 0.3 %; formerly attributed to Filonenko) blended at Re 1025–1075 (as in MSL `Dissipation`); in two-phase the all-liquid factor with the **Friedel** multiplier (*3R International* 1979 form for horizontal and vertical upflow, MSL `TwoPhaseMultiplierFriedel`); homogeneous flow, no slip; continuous at x = 0 and 1 but steep near x = 1 (+20 % between x = 0.999 and 1) | literature / simplification | `Pipe`, `Correlazioni.gradienteAttrito` | V-17, V-19 | REF-06, REF-10, REF-20, REF-49; benchmark REF-41 (V-19, L-11) |
| A-TH-12 | **Helical coil**: friction ratio of Ito (1959), $[Re\,(r/R)^2]^{0.05}$, applied also in two-phase with the homogeneous (McAdams) viscosity; single-phase convection and the convective term of Chen multiplied by 1 + 3.5 D/D_coil (Jeschke); no coil correction of nucleate boiling, dryout or post-dryout. The ratio form is valid only for Re (r/R)² > 6 and is blended to 1 below: in the liquid of the ship's module (Re (r/R)² ≈ 4) the coil friction is practically off; against the SIET single-phase data the library is 6 % low, Ito's explicit form 3 % (V-19, L-11) | literature / simplification | `Correlazioni.fattoreElica`, `helicalHeatTransferFactor` | V-17, V-18, V-19 | REF-07, REF-08 (C, ratio form not found in the sources read); explicit Ito form in REF-41, REF-47 (R) |
| A-TH-13 | **Boiling heat transfer option** (`scambio=Bifase`): Dittus–Boelter in single phase, **Chen** (1966) with Forster–Zuber nucleate term in saturated boiling, extended to subcooled boiling (Butterworth), **Groeneveld** (1973, tubes) after dryout with the Prandtl number of saturated vapour (not at wall temperature); equilibrium quality (no thermal non-equilibrium in post-dryout); transitions blended with `regStep` (dryout ±0.02, superheated vapour between x = 1 and 1.1) | literature / simplification | `Correlazioni.flussoTermicoBifase` | V-18 | REF-04, REF-05, REF-11 |
| A-TH-14 | **Dryout at a fixed quality** `x_dryout` = 0.85 (no CHF correlation or look-up table); SIET helical-coil experiments: first dryout 0.72–0.92 (0.785–0.88 at 57–61 bar and G ≥ 400 kg/m²s, rising with the mass flux), complete dryout 0.89–0.96 (REF-42); sensitivity to be done | assumption | `Tubo.x_dryout` | V-18, V-20 | REF-42 (R) |
| A-TH-15 | **Helical-coil two-phase friction, option** (`Pipe.attritoBifase = Colombo`, coils only; default `FriedelIto`, so that every result of the ships is unchanged): only-liquid multiplier of Colombo (REF-41, Eq. 5.19) $\Phi_l^2 = 0.13\,\Phi_{LM}^2\,De_l^{0.15}(\rho_m/\rho_l)^{-0.37}$ with the Lockhart–Martinelli multiplier with C = 10, the liquid-alone Dean number $G(1-x)d/\mu_l\,(d/D)^{1/2}$, the homogeneous density and the liquid-alone gradient with Ito's explicit factor $0.304\,Re_l^{-0.25} + 0.029\,(d/D)^{1/2}$ (Eq. 5.12) on $G(1-x)$ (consistent with the multiplier of Eq. 5.8); the same linear blends to the single-phase limits within 0.02 of x = 0 and 1 as Friedel. Fitted on the diabatic SIET data (10–65 bar, 200–800 kg/m²s, 11.5 % mean error in the source); against the adiabatic SIET data 18 % mean error and −3 % bias in the module range (G ≥ 400 kg/m²s, x 0.3–0.8) against 25 % and −21 % for Friedel × Ito (V-19) | literature | `Correlations.twoPhaseFrictionGradientColombo`, `frictionGradient`, `Pipe` | V-19, L-11 | REF-41 (R: ch. 5.1–5.4 and 5.7 read on 2026-10-19) |

## 7. Fluid properties — A-FLU

| ID | Assumption | Type | Where | Findings | Source |
|---|---|---|---|---|---|
| A-FLU-01 | Water and steam: IAPWS-IF97 (`Modelica.Media.Water.StandardWater`), states p and h | literature | all fluid models | all | REF-15 |
| A-FLU-02 | Near the critical point (15–20 MPa) IF97 densities and derivatives are mutually inconsistent at ~1e-4: mass/energy of the pressurizer conserved to ~1e-4 of the exchanged amount, independently of the tolerance | numerical (known limit) | `Pressurizer` | P-02, N-01 | internal (P-02) |
| A-FLU-03 | Two-phase flow in `Pipe`: homogeneous equilibrium model (no slip); slip only in the SG (Thom) | simplification | `Pipe`, `UTubeSteamGenerator` | V-10, G-* | REF-12 |
| A-FLU-04 | Sea water as a constant-cp stream in the condenser (ε-NTU) | simplification | `SeawaterCooling` | S-03, N-* | internal (simplification); c_p = 4000 J/kg K checked on REF-142 (R) |

## 8. Primary circuit — A-PRI

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-PRI-01 | **Pump**: affinity laws in two quadrants (forward rotation, moderate reverse flow); no four-quadrant homologous curves, no NPSH | — | simplification | `ThermalHydraulics.Pump` | P-05, P-06, N-06 | internal (simplification) |
| A-PRI-02 | Pump inertia (coast-down T ≈ 10 s), efficiency, speed | J 100 kg·m², η 0.85, 1800 rpm | hypothesis | `Primary.Data.LoopPrimary` | V-12, P-05 | ⚠ no source: hypothesis |
| A-PRI-03 | **Two-region pressurizer** (liquid and vapour, p and h of each), condensation/flashing and exchange between regions; no wall condensation; free surface normal to the ship z axis | 8 m³, level 2 m, losses 50 kW | simplification / hypothesis | `Primary.Components.Pressurizer` | P-02, N-* | internal (simplification); ⚠ no source for the values |
| A-PRI-04 | Loops mirror-symmetric about the centreline plane; downcomer on the vessel axis (an off-axis downcomer gives a spurious Euler force) | — | modelling choice | `Primary.Data.LoopPrimary` | P-04, N-04 | internal (P-04) |
| A-PRI-05 | Ideal SGs (prescribed secondary temperature 270 °C, UA 4.47 MW/K per SG) in the stand-alone primary tests | — | test simplification | `Primary.Examples` | P-01…P-06 | internal (test simplification) |
| A-PRI-06 | **Integral primary (iPWR) geometry**: core as in the reference, chimney from the core top to z = 8.5 m (2 m²), upper plenum under the vessel head, the GV annulus lumped into **two sectors** (one per SG module) at y = ±1.2 m with the primary flowing down the shell side from z = 8 to 0 m, suction collectors, downcomer and plena on the vessel axis; no legs | 36.5 t of water | hypothesis / simplification | `Primary.IntegralPrimary`, `Primary.Data.IntegralPrimary` | P-08…P-10 | ⚠ no source: hypothesis; 8 sectors decided as SMART (REF-27, A) |
| A-PRI-07 | **Canned-motor pumps**: 4 in parallel (2 per sector, as SMART), 150 kPa, 3600 rpm, J 1.5 kg·m² without flywheel (coast-down T ≈ 3 s), η 0.75; friction budget at nominal flow 150 kPa (core 60, chimney 10, bundle 50, suction 10, downcomer 20) against 400 kPa in the reference | 4 × 280 kg/s | hypothesis | `Primary.Data.IntegralPrimary` | P-08…P-10 | 4 canned pumps as SMART (REF-27, A) and RITM-200M (4 canned main circulation pumps, REF-94, R); ⚠ no source for the values |
| A-PRI-08 | Stand-alone tests of the integral primary: ideal SG sectors at 270 °C with the conductance exact for 20 mixed nodes in series, UA = (Q/ΔT) n [((T_h − T_s)/(T_c − T_s))^{1/n} − 1] = 4.31 MW/K (no tuning) | — | test simplification | `Primary.Examples.BaseIntegralPrimary` | P-08…P-10, P-12 | internal (derivation) |
| A-PRI-09 | **Pressurizer in the vessel head** (iPWR): the two-region model of A-PRI-03 on the vessel axis above the upper plenum, connected through the holes of a perforated plate (short pipe, 0.5 m², 5 kPa at 20 kg/s, relative pressure states and regularisation 0.4 kg/s: with 0.05 m² the 0.04 m³ plate volume heated above saturation at near-zero flow) instead of a surge line; larger than in the reference (14 m³, 7 m², level 1 m) as in IRIS and SMART; spray from the pump discharge kept for comparability with the reference controls | 14 m³, losses 50 kW | hypothesis / simplification | `Primary.IntegralPrimary`, `Primary.Data.IntegralPrimary` | P-08…P-12 | pressurizer in the head as IRIS and SMART: REF-21, REF-27 (A); ⚠ no source for the values |
| A-PRI-10 | **Replaceable pressurizer** in the integral primary (`constrainedby InterfacciaPressurizzatore`): the IF97 two-region model (A-PRI-03, A-PRI-09) remains the default; a linearised two-region model (`LinearPressurizer`, properties linearised around 15.5 MPa) is available but not used, because in the ship it was slower than IF97 (max(0, x) relaxations at saturation: 1197 s against 190 s on the same case) | — | numerical option | `Primary.Components.LinearPressurizer` | — | internal (development runs of 2026-10-01) |

## 9. Steam generator — A-SG

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-SG-01 | **Åström & Bell (2000)** drum-boiler model adapted to the U-tube bundle: saturated liquid and vapour everywhere on the secondary side, riser void fraction with linear quality, steam under the level $V_{sd}$ | T_d 12 s, β 0.3 | literature / simplification | `SteamGenerator.Components.SecondarySide` | G-*, N-* | REF-14 (R): model and Eqs. 10, 18; T_d = 12 s and β = 0.3 are the values of the fossil drum-boiler plant of REF-14 §5.1, adopted unchanged for the U-tube SG (no nuclear-SG data) |
| A-SG-02 | $V_{sd}^0$ proportional to the steam produced in the riser; feedwater condensation limited by $V_{sd}$ | 7.7 m³ at nominal power | modification of the literature model | same | G-02, G-06, N-05 | REF-14 (modified, internal G-02) |
| A-SG-03 | Quasi-static downcomer recirculation driven by the effective gravity along the SG axis | k = 292 (circulation ratio ≈4) | simplification / hypothesis | same | G-01, M-04 | ⚠ no source: hypothesis |
| A-SG-04 | Thom slip in nucleate boiling only (no dryout, no superheat) | — | literature / simplification | same | G-* | REF-12 |
| A-SG-05 | Geometry: 750 U-tubes Ø15×1 mm, 14 m, Inconel 690; riser 4 m³, downcomer 2 m³, dome 10 m³ (3 m² at the level); shell metal 2e7 J/K | — | hypothesis (compact naval SG) | `SteamGenerator.Data` | G-*, N-* | ⚠ no source: hypothesis (geometry); Inconel 690 properties REF-140 (R): c is the 25 °C value, 14 % below 300 °C ([`NUCLEAR_DATA.md`](NUCLEAR_DATA.md) §7) |
| A-SG-06 | **Once-through SG (iPWR)**: the N_tubi parallel helical tubes are one representative `Pipe` (same flow, length and heat flux in every tube): no maldistribution between inner and outer coils, no parallel-channel or density-wave instability, no inlet orifices | 420 tubes | simplification | `HelicalSteamGenerator` | G-07, G-08 | simplification; what it leaves out: REF-21 (orifices, parallel-channel instability), REF-24 (A) |
| A-SG-07 | Once-through SG geometry scaled from IRIS to 90 MW per module at the same mass flux (≈690 kg/m²s): 13.2 × 2.1 mm Inconel 690, coil diameter 1.1 m, bundle height 8 m; tube length 52 m (sized for ≈25 K with the 20-node model; with the converged model it gives 35–38 K, kept as is since 2026-10-03) | L = 52 m | hypothesis (literature scaling) | `Dati.GeneratoreVaporeElicoidale` | G-07 | scaled from IRIS: REF-21 (coil 1.64 m, ≈32 m tubes, 6–7 MPa), REF-33 (C) ; Inconel 690 properties REF-140 (R), c at 25 °C ([`NUCLEAR_DATA.md`](NUCLEAR_DATA.md) §7) |
| A-SG-08 | Shell side of the helical bundle modelled as an axial channel with Dittus–Boelter on the bundle hydraulic diameter (25 mm, pitch 1.4 D_e), no cross-flow correlation (Žukauskas); flow area 0.5 m², Δp 50 kPa | — | simplification | `TestHelicalSteamGenerator` (and the future integral primary) | G-07 | internal (simplification) |
| A-SG-09 | **Passive residual heat removal (PRHRS, iPWR), as in SMART**: one train per SG module; on the signal the PRHRS isolation valve (on the condensate return) opens and the main steam and feed are isolated; the SG secondary side becomes a closed natural-circulation loop: steam rises 10 m to a condensing heat exchanger immersed in an emergency cooldown tank (ECT), condensate returns to the SG feed inlet. Capacity 2 % of the nominal power per train (4 % in all, as the 4 trains of 1 % of SMART); 40 vertical tubes Ø21 mm × 4 m (10.6 m²), constant coefficients (condensation 10 kW/m²K inside, 2 kW/m²K wall + pool); ECT as a heat capacity only (100 m³ at 40 °C per train, no boiling: ≈18 K of heating, 40 → 58 °C, in 30 min at ≈4 MW (TestPRHRS); boiling would start after ≈1.5 h); **no makeup tank**; elevations assumed (SMART values not found); stagnant dead-end branch in normal operation (tight valve: a 1e-4 leakage let the 3 bar of SG friction drive ≈0.03 kg/s backwards, below `m_flow_small`, and the regularised enthalpy transport drove a node to 7 MJ/kg) with relative pressure states | Q 3.6 MW per train, z_hx 14–18 m | hypothesis / simplification | `SteamGenerator.PRHRS`, `Dati.PRHRS` | P-13, N-18, N-19 | REF-30, REF-31 (R: configuration, two-phase natural circulation, valve sequence); REF-32 (A: 1 % per train); ⚠ no source for elevations, HX geometry and ECT volume (to find in SMART design documents, REF-34) |
| A-SG-12 | **Quasi-static once-through SG module (iPWR ship default)**: secondary side without storage, explicit march over N = n·m sub-nodes (m = 4 per wall node, 80 in all) from the feed to the outlet; flux from the correlations of the `Pipe` (Dittus–Boelter with helix factor, Chen, Groeneveld, post-dryout blends) evaluated with the wall-node mean temperature, in series with half the wall resistance; sub-node pressure from the design friction profile scaled with the flow squared; per sub-node isothermal-wall effectiveness Q = qPΔL(1−e^−NTU)/NTU with dT/dh blended continuously across x = 0 and 1 (regStep ±0.01); outlet enthalpy through a first-order lag τ = M/ṁ (transport delay of the tubes); wall (`PlaneWall`) and primary side unchanged; inlet pressure = outlet + estimated Δp (hydraulically decoupled from the profile). Loses the secondary mass and energy storage (no swell, faster pressure dynamics) and the parallel-channel dynamics; the storage is worth about 2.4 s of nominal steam flow and without it the steam pressure behind a valve overshoots (+73 kPa on a 0.47 MPa rise) and undershoots (−14 kPa), a conservative bound, and the wet steam of a fast depressurisation (5 s) is not seen (G-15) | m = 4, τ = M/ṁ ≥ 1 s | simplification | `SteamGenerator.HelicalSteamGeneratorQS` | G-12, G-15, N-14…N-21 | internal: G-12 (matches the 80-node finite-volume model within 0.02 % of power and 0.1 K, same resolution; 1.9 K and 0.26 % below the Richardson limit of both modules, L-04) |
| A-SG-13 | **Equivalent PRHRS (with the quasi-static SG)**: the quasi-static secondary cannot carry the PRHRS natural circulation (G-11), so the train is replaced by a heat sink on the primary SG-sector nodes towards the sea at 25 °C, G = Q_nom/(280 °C − 25 °C) per train (3.6 MW at 280 °C, the capacity of the natural-circulation bench G-11), split evenly on the n nodes; passive (works in blackout), no tank; actuated 5 s after the scram signal with the valve time constant of `Dati.PRHRS`. Loses the circuit flow, the pressure of the isolated secondary and its dynamics | G = 14.1 kW/K per train | simplification | `SteamGenerator.EquivalentPRHRS` | G-14, N-18…N-21 | internal: G-11 (capacity); REF-30, REF-31 (configuration of the real system) |

## 10. Secondary cycle — A-SEC

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-SEC-01 | Turbines: Stodola ellipse law with the constant from the design point; Baumann wetness correction | η_is,dry 0.87 | literature | `Secondary.Components.StodolaTurbine` | V-15, S-*, N-* | REF-16, REF-17 |
| A-SEC-02 | HP + ideal moisture separator + 2 LP sections; bleeds to the feedwater heater (HP exhaust, 0.5 MPa) and deaerator (0.2 MPa) | — | choice / simplification | `Secondary.Components.TurbineLine` | S-*, M-05 | internal |
| A-SEC-03 | Deaerator as an equilibrium tank (no degassing model); feedwater heater with constant water-side coefficient, shell at saturation | α 5000 W/m²K | simplification | `FeedwaterSystem` | S-01, M-05 | internal (simplification) |
| A-SEC-04 | Pumps with simplified always-on motors; pump and heater powers counted as electrical loads | — | simplification | `FeedwaterSystem`, `LoopPWRShip` | S-01, N-01 | internal (simplification) |
| A-SEC-05 | Non-return valves on the bleeds, minimum-flow recirculation of the feed pump | — | modelling choice (from the scenarios) | `TurbineLine`, `FeedwaterSystem` | N-05…N-08 | internal (scenarios) |
| A-SEC-06 | **Closed water inventory**: no make-up or reject, no condensate recirculation to the condenser; the condensate valve has a 2 % minimum opening (≈2 kg/s at low load) | — | simplification | `SistemaAlimento.aperturaCondensa` | N-11 | internal (N-11) |
| A-SEC-07 | **Steam cycle with the iPWR**: same components; steam at 5.5 MPa superheated by 25 K, design flows 39.6 kg/s (HP), 33.0 and 28.9 kg/s (LP sections) estimated by scaling the reference and removing less water in the separator (drier HP exhaust); **steam dump 60 %** of the steam flow (Kv 158 per train, reference 40 %): the small SG inventory makes the pressure rise faster after a turbine trip (7.17 MPa with 40 %) | Kv 158 | hypothesis | `Secondary.Data.SecondaryIPWR` | N-14…N-21 | ⚠ no source: hypothesis (scaling of the reference) |

## 11. Electrical grid — A-EL

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-EL-01 | **Quasi-stationary switchboard**: equivalent DC bus with active power only; frequency = TG speed; no voltage, reactive power, short circuits or electromagnetic transients | 6.6 kV, 60 Hz | simplification | `Electrical` | E-01, N-* | internal (simplification) |
| A-EL-02 | Turbogenerators: rotor inertia, generator efficiency, rating | J 1500 kg·m² (H ≈ 1.9 s), η 0.975, 55 MVA | hypothesis | `Electrical.Data.Grid` | E-01, N-* | ⚠ no source: hypothesis |
| A-EL-03 | Loads at constant power (regularised near zero voltage) | — | simplification | `PowerLoad` | E-01, N-* | internal (simplification) |
| A-EL-04 | **Switchboard braking resistor of the container ship** (load bank driven by the frequency, added to the hotel load): 0 → 10 MW between 61 and 63 Hz; none in the naval ship. Without it the crash stop of the container ship (hotel 2.5 MW) rejected the propulsion load down to ≈4 MW and the TGs reached 70.2 Hz, above their 110 % overspeed trip (not modelled); with it 62.6 Hz, 8.2 MW peak, 79 MJ dissipated (two-loop plant) | 10 MW, 61–63 Hz | hypothesis / choice | `Propulsion.Data.ContainerShip` (`P_resistenza_quadro`), `LoopPWRShip`, `IPWRShip` | container-ship scenarios | decision of 2026-10-09 (`build/lancio_portacontainer_ipwr/registro.md`, R-CS-1); ⚠ no source (candidates: load banks / dynamic braking of turbo-electric and island grids) |
| A-EL-05 | **Battery on the switchboard (container ship, mitigation case only)**: quasi-stationary energy integrator behind a bidirectional converter that injects the commanded active power into the equivalent switchboard (as `PowerLoad` with the opposite sign); command clipped to the converter rating and reduced linearly to zero within 5 % of the state-of-charge limits (10 % and 90 %); efficiency 0.95 per direction (round trip 0.90); no cell voltage, internal resistance, temperature or ageing. Rating 30 MW for 10 MWh (3C), initial state of charge 0.5 | 30 MW, 10 MWh, SOC 0.1–0.9, η 0.95 | literature / choice | `Electrical.Components.Battery`; `IPWRShip`, `LoopPWRShip` (`usaBatteria`, `P_batteria`, `E_batteria`) | crash stop with battery (`CrashStopBattery*`), `test_battery.py` | REF-110 (R: 3C charge and discharge of a marine NMC battery); REF-111 (A: 12 MWh on the largest sea-going hybrid ferries); efficiency: ⚠ no source (candidates: vendor data of marine ESS, converter efficiency of MV drives) |

## 12. Propulsion and ship — A-PRO

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-PRO-01 | Wageningen B-series polynomials (Oosterveld & van Oossanen), B5-80, P/D 1.2, D 5.5 m | η0 0.669 at J 0.84 | literature | `Propulsion.Components.bSeriesCoefficients` | V-16, E-02 | REF-18 |
| A-PRO-02 | Quadrants 2–4 simplified: linear extensions and constant reverse-rotation factors (no Van Lammeren data) | α_T 0.65, α_Q 0.75 | hypothesis | `Propulsion.Data.NavalShip` (same values in `ContainerShip`) | E-03, E-05, N-03 | simplification of REF-19; ⚠ no source for α_T, α_Q |
| A-PRO-03 | No Reynolds correction (polynomials at Re = 2e6), no cavitation | — | simplification | `Propeller` | E-*, M-06 | internal (simplification) |
| A-PRO-04 | Constant wake fraction and thrust deduction (twin screw); relative rotative efficiency 1 | w 0.10, t 0.12 | hypothesis | `Propulsion.Data.NavalShip` | E-02, M-06 | ⚠ no source: hypothesis |
| A-PRO-05 | Propulsion motor and converter: speed PI, torque limit 1.2 × nominal, power limit 25 MW per motor (27 MW in the container ship), efficiency 0.95, braking resistor (no regeneration to the switchboard) | — | hypothesis / choice | `Propulsion.Components.PropulsionMotor` | E-03, N-03 | ⚠ no source: hypothesis |
| A-PRO-06 | Ship with **1 degree of freedom** (surge), added mass 5 %, purely quadratic resistance | — | simplification | `Propulsion.Components.Hull` | E-*, N-* | internal (simplification) |
| A-PRO-07 | Shaft line inertia (propeller with entrained water, shaft, motor rotor) | 5e4 kg·m² | hypothesis | `Propulsion.Data.NavalShip` | E-03 | ⚠ no source: hypothesis |
| A-PRO-09 | **Container-ship propeller**: Wageningen B-series with Z and EAR of the KCS propeller KP505 (5, 0.8), D = 7.9 λ = 9.373 m, P/D chosen so that $K_T$ equals the KCS behind-ship value 0.172 at the KCS advance coefficient 0.7144 (P/D 0.9825; KP505: 0.950); open-water torque, relative rotative efficiency 1; shaft speed from the power | 91.4 rpm, η0 0.656, η_D 0.661 (KCS: 0.717), speed 25.47 kn instead of ≈26.1 for a pure geosim | derived / hypothesis | `Propulsion.Data.ContainerShip` | E-04, E-05 | REF-18, REF-97 (R); `build/portacontainer/punto_progetto.py` |
| A-PRO-10 | Container-ship wake fraction and thrust deduction: KCS full-scale CFD values, constant | w 0.2216, t 0.2160 | literature | `Propulsion.Data.ContainerShip` | E-04, E-05 | REF-97 (R; URANS, not measured) |
| A-PRO-11 | **One shaft with the two propulsion motors in tandem**: motor 2 is a torque follower of motor 1 (master speed PI, equal torque, each with its own limits); 27 MW per motor; speed-PI gain scaled with the shaft-line inertia per motor (10 rad/s; 5e5 N·m·s/rad in the naval ship) | — | choice / hypothesis | `Propulsion.Components.PropulsionMotor` (`use_tau_rif`), `LoopPWRShip`, `IPWRShip` | E-04, E-05 | ⚠ no source for the control scheme (candidates: tandem-motor drives of electric ships, e.g. ABB/Siemens application notes) |
| A-PRO-12 | Container-ship shaft-line inertia scaled from the naval one with D⁵ | 7.2e5 kg·m² | hypothesis | `Propulsion.Data.ContainerShip` | E-05 | ⚠ no source: hypothesis (as A-PRO-07) |
| A-PRO-13 | **Crash-stop order of the container ship**: shaft-speed reference from full ahead to 70 % astern in 120 s (naval ship: 30 s), on the propulsion bench and on both plants. With the 30 s reversal the iPWR of the container ship scrammed for overpower: the astern load came back on a reactor reduced to 14 MW by the low-steam-pressure limiter, the once-through SGs cooled the primary and the moderator feedback took the power to 207 MW (R-CS-3); the slow reversal is the merchant practice for a heavy single-screw ship | 120 s | choice / hypothesis | `Plant.Examples.ContainerShip.CrashStop`, `CrashStopIPWR`, `Propulsion.Examples.TestContainerShip` | E-05, container-ship crash stop | design choice (`build/lancio_portacontainer_ipwr/registro.md`, R-CS-3); ⚠ no source for the reversal time (candidates: IMO MSC/Circ.1053 explanatory notes on stopping ability, sea-trial reports of large container ships) |
| A-PRO-14 | **Heavy sea of the container ship** (both plants): roll ±10° with period 25 s, pitch ±2° and heave ±0.5 m/s² with period 10 s, imposed as in A-PRO-08; the naval ship keeps ±15°/10 s, ±5°/7 s, ±1 m/s²/8 s. Roll period = natural roll period of the C11 post-Panamax container ship (262 m, B 40 m, GM 1.965 m: 25.1 s), similar in size to the container ship (272.9 m, B 38.2 m); pitch and heave at the mean period of the H1/3 = 5 m sea of the same study (λ ≈ 156 m, shorter than the hull, so heave and pitch are a fraction of the wave's: amplitudes estimated); roll amplitude a hypothesis. The Euler term of roll (θ ω²) is 9 times smaller than in the naval ship | ±10°/25 s, ±2°/10 s, ±0.5 m/s²/10 s | literature (periods) / hypothesis (amplitudes) | `Plant.Examples.ContainerShip.HeavySea`, `.HeavySeaIPWR` | CS-04 | REF-108 (R: roll period, sea state); ⚠ no source for the amplitudes (candidates: seakeeping calculations or full-scale measurements of post-Panamax container ships) |
| A-PRO-08 | **Ship motion imposed** as sinusoids of roll, pitch and heave (no yaw, no sway/surge accelerations from waves), external angles filtered at 2 Hz | e.g. roll ±15–20°, 10 s | simplification | `Environment.ShipMotion` | V-08, R-06, P-04, N-04 | internal (simplification) |

## 13. Controls and protections — A-CTL

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-CTL-01 | **Mean-temperature programme** on the rods: PI, reference linear in the turbine steam flow (filtered 60 s). **iPWR: constant mean temperature 295 °C** at all loads (`programma=false`, decision of 2026-09-29), as in once-through plants (B&W practice, to be confirmed in the literature): with the reference programme on the mean turbine load, after the trip of one TG the primary went to half-load temperatures while the other module still had to deliver full-load steam, and its superheat collapsed (scram 56 s after the trip); constant 295 °C also leaves 17 K above saturation at the dump opening (6.2 MPa) in hot standby. The controls bench `ControlsIPWR` already used the constant reference | 280 °C at no load (raised from 276 °C on 2026-09-27, N-08b), 295 °C at full load (iPWR: 295 °C constant); k 0.02 1/K, Ti 60 s | choice | `Controls.MeanTemperatureController`, `NaveCompletaIPWR.regBarre` | N-*, M-*, N-12…N-21 | B&W once-through practice: REF-25 (A, to read) |
| A-CTL-02 | Pressurizer pressure: proportional heaters 0–1.2 MW, spray from the pump discharge above p_ref + 0.1 MPa | 5 W/Pa | hypothesis | `Controls.PressureController` | N-*, M-03 | ⚠ no source: hypothesis |
| A-CTL-03 | SG level: three-element controller (feed-forward on the total steam leaving the SG, dump included, + PI on the level) | k 5 (kg/s)/m, Ti 600 s | tuning () | `Controls.SGLevelController` | G-05, N-* | internal tuning () |
| A-CTL-04 | **Steam dump** to the condenser, proportional opening between 6.2 and 6.7 MPa (same band in the iPWR, `NaveCompletaIPWR.p_bypass`, kept on 2026-09-29: close to the limit of the once-through SG, whose superheat at 6.7 MPa is at most ≈26 K with a 310 °C hot leg, A-CTL-10; with the constant 295 °C mean temperature, A-CTL-01, the no-load margin to saturation at 6.2 MPa is 17 K) | Kv 105 per train (≈17 kg/s choked) | hypothesis | `NaveCompleta.p_bypass`, `Secondary.Data` | N-03, N-05…N-08, M-04, N-16, N-18…N-21 | ⚠ no source: hypothesis |
| A-CTL-05 | TG speed governor with 4 % droop and common secondary frequency control; power management reduces propulsion between 59.5 and 58 Hz | Ti 30 s | hypothesis | `Controls.TGSpeedController`, `FrequencyController`, `LoopPWRShip` | E-01, N-* | ⚠ no source: hypothesis |
| A-CTL-06 | Reactor trips: overpower 118 %, core outlet 330 °C, low flow 85 %; plant trips: primary pressure 13.5 / 17 MPa, SG level 0.5 m, turbine trip; 0.5 s delay, latched | — | hypothesis (typical) | `Reactor.Components.ScramLogic`, `Controls.Protections` | P-05, N-05, N-06 | ⚠ no source ("typical"); candidates: PWR technical specifications |
| A-CTL-07 | Emergency logic: on scram or below 58 Hz, turbine trip after 1 s (sequential: breaker opens on reverse power), hotel loads to 2 MW, propulsion to zero in 30 s | — | choice (from the scenarios) | `Controls.EmergencyLogic`, `LoopPWRShip` | N-05, N-06, N-08 | internal (scenarios) |
| A-CTL-08 | **Once-through feedwater control (iPWR, no level)**: feed = load demand + PI on the steam pressure (±5 % of nominal flow), with a **cross-limit** to 1.15 × reactor power / nominal enthalpy rise + 20 % of the nominal flow. The demand is the steam admitted to turbine and dump scaled to the reference pressure (valves nearly choked), not the measured steam flow: "feed = measured steam" is a gain-1 loop with the ≈18 s tube renewal delay and oscillates (≈200 s); without the cross-limit a +10 % load step over-feeds the modules before the reactor responds, the steam goes wet and the low-superheat trip scrams the reactor; without the absolute offset, after a load rejection (crash stop) feed and reactor lock each other at low power and the turbines empty the modules. **Runback**: after a turbine trip the feed of that module follows the power available to it, 1.05 P_k/Δh (allocation A-CTL-11), plus a mean-temperature term (A-CTL-12), without the pressure PI (with the dump holding the pressure above the reference the demand and the PI took the feed to zero, the SG stopped removing heat and the rods shut the reactor down: blackout without hot standby) | k 1e-5 (kg/s)/Pa, Ti 60 s, PI ±2 kg/s, Δh_nom 2.27 MJ/kg | hypothesis (B&W once-through practice) | `Controls.FeedwaterControllerOT` | N-12…N-21 | B&W once-through practice: REF-25, REF-26 (A, to read); internal (N-13) |
| A-CTL-09 | **Superheat minimum limiter (iPWR)**: slow PI on the minimum superheat of the modules of the TGs in service that **raises** the mean-temperature reference by 0…+10 K when the superheat falls below 15 K (never lowers it; frozen when all TGs have tripped). Until 2026-09-29 it was a two-sided PI on 25 K (±10 K): with the constant mean temperature (A-CTL-01) it would lower the reference at part load, where the superheat naturally rises, reintroducing a programme; after a blackout it raised the no-load reference towards an unreachable 25 K | threshold 15 K, k 0.1 K/K, Ti 300 s | hypothesis | `Controls.SuperheatController`, `RegolatoreTmedia.correzione`, `NaveCompletaIPWR.surriscaldamento` | N-12…N-21 | internal (N-13) |
| A-CTL-10 | **iPWR plant trips**: low superheat < 5 K for 10 s (wet steam to the turbines) instead of the low SG level, **inhibited on the module whose TG has tripped** (steam only to the dump and the condenser; since 2026-09-29); primary pressure and turbine trip as in A-CTL-06. Without the inhibition a TG trip or a blackout ends in a scram: the dump holds the steam at 6.2–6.7 MPa (saturation up to 284 °C) with the primary at 280–310 °C, and the superheat falls below 5 K about 10 s after the trip (N-13). The inhibition acts from the event iteration after the TG trip (`pre`, A-NUM-11) | 5 K, 10 s | hypothesis | `Controls.ProtectionsIPWR` (`usaInibizione`) | N-12, N-13, N-16, N-20, N-21 | internal (N-13) |
| A-CTL-11 | **Power allocation in the runback (iPWR)**: the modules of the TGs in service get priority, P/n_in service each (cross-limit of A-CTL-08); the modules of tripped TGs (steam only to the dump) share the residual P − Q_in service, where Q_in service is **estimated as turbine steam flow × Δh_nom** (A-NUM-10). With P/2 per module after the trip of one TG, the tripped module sent ≈72 MW to the condenser while the module of the TG in service, carrying the whole ship (≈95 MW), got ≈72 MW: its superheat fell below 5 K and the reactor scrammed 66 s after the trip (2026-09-29) | Δh_nom 2.27 MJ/kg | choice | `Plant.IPWRShip` (`potenza_disponibile`, `Q_servizio`) | N-20, N-21 | internal (N-13) |
| A-CTL-13 | **Hot-standby cap on the tripped modules (iPWR)**: a module whose TG has tripped removes at most 5 % of its nominal power (4.5 MW) plus the mean-temperature term of A-CTL-12. With the constant mean temperature (A-CTL-01) there is no signal that lowers the reactor power after a trip: with the feed following the residual power, after a blackout the reactor stayed at 154 MW with all the steam to the dump, and after the trip of one TG ≈77 MW went to the condenser (2026-09-29). With the cap the primary heats up and the moderator feedback and the rods bring the reactor to hot-standby power (reference: 7.3 MW, N-08) | 5 % of `dgv.Q_nom` per module | hypothesis (value chosen by the authors on 2026-09-29) | `NaveCompletaIPWR.P_attesa` | N-18…N-21 | design choice (value chosen by the authors) |
| A-CTL-12 | **Mean-temperature term in the runback (iPWR)**: feed = 1.05 P_k/Δh_nom + k_T (T_mean − T_ref), ≥ 0. A feed that only removes the reactor power does not cool the primary: after a blackout the mean temperature stayed at 289 °C against the 280 °C no-load reference, the rods went in and fission died out without a scram (no hot standby, 2026-09-29). The recirculating U-tube SG of the reference did this by itself with its saturated water inventory. Gain from a primary heat capacity of ≈200 MJ/K: ≈1.1 MW/K per module, time constant ≈90 s; **not tuned**. Hot standby after a blackout is kept as a requirement; the gain is kept at 0.5 with the constant mean temperature (A-CTL-01) and raised only if the blackout still ends without fission (decision of 2026-09-29) | k_T 0.5 (kg/s)/K per module | hypothesis (tuning) | `Controls.FeedwaterControllerOT` (`k_T`, `errore_Tmedia`), `NaveCompletaIPWR.erroreTmedia` | N-18, N-19, N-21 | internal (N-13) |
| A-CTL-14 | **Minimum-superheat limit on the feed (iPWR)**: with the TG in service, below 15 K of superheat the feed of the module is reduced by 0.8 kg/s per kelvin (2 % of the nominal flow per K). After the trip of one TG the TG in service took up to 30 MW, the steam pressure fell and the demand fed its module 110 % of the design flow, which the module cannot superheat at the constant mean temperature: superheat below 5 K and scram 68 s after the trip (2026-09-30); the slow limiter on the mean temperature (A-CTL-09, ≈1000 s) cannot act within a minute. Less feed lowers the pressure and the turbine load, and the power management reduces propulsion Since 2026-10-01 also a **design cap**: with the TG in service the feed does not exceed the module design flow (39.6 kg/s, `m_progetto`; default m_max, i.e. no cap, in the stand-alone benches) | 15 K, 0.8 (kg/s)/K | hypothesis | `Controls.FeedwaterControllerOT` (`usaLimiteSurriscaldamento`) | N-12, N-20 | ⚠ no source for the values; practice of once-through SG control (feed limited to what the SG can superheat): REF-25, REF-26 (A, to read) |
| A-CTL-15 | **PRHRS actuation (iPWR)**: the PRHRS signal comes with every scram (decision of 2026-09-30); 5 s later the PRHRS valves open and the main steam (turbine and dump valves, i.e. the MSIV) and feed (MFIV) are isolated. The blackout without scram keeps hot standby on the dump, as the reference (comparable scenarios) | 5 s | choice | `Plant.IPWRShip` | N-18, N-19 | sequence from REF-30, REF-31 (R) |
| A-CTL-16 | **Cross limit of the in-service module (iPWR)**: the available power of the module of a TG in service is max(P_reactor/n_in_service, turbine steam flow × Δh_nom). After the trip of the other TG the rods bring the reactor from 170 to 37 MW in 35 s, and the limit on the reactor power alone cut the feed below the steam drawn by the remaining TG: module pressure 5.5 → 4.25 MPa and solver failure (ScattoTurbina, 2026-10-01). Against overfeeding remain the superheat limit and the design cap (A-CTL-14). At steady state the reactor term prevails (unchanged regime) **Only with one TG in service**: applied with both TGs it let the primary overcool at the motor reversal of CrashStopIPWR (feed 38 kg/s with the reactor at 32 MW, power 14 → 119 %, overpower scram, 2026-10-02) | — | hypothesis | `IPWRShip` (`regAlimento.potenza_disponibile`) | N-20 | design choice |
| A-CTL-17 | **Low-steam-pressure limiter on the propulsion (both ships)**: the power management multiplies the propulsion limit by a factor going linearly from 1 at 4.8 MPa to 0 at 4.3 MPa (4.5 → 4.0 MPa until 2026-10-07) of the lowest steam pressure among the SGs of the TGs in service (tripped and isolated modules excluded); it acts like the frequency-based reduction (59.5 → 58 Hz). In once-through plants the steam pressure is held by the turbine valves (IRIS, REF-57) or by an integrated control (B&W, REF-26); in this ship the TG governors hold speed, so without the limiter the turbines drew steam the modules could not produce and the crash stop dropped the steam to 1.77 MPa (L-09). Being proportional, the limiter settles the pressure inside its band where the allowed propulsion matches the steam produced (4.09 MPa in the crash stop, N-16; 1.76 MPa without it, N-16b). The thresholds are below every steam pressure of an SG in service in the other scenarios (≥ 5.02 MPa in the iPWR apart from an instant at the turbine trip 1 s after a scram: 4.80 MPa in `ScramIPWR`, 4.72 MPa in `PumpLossIPWR`, where the 4.8 → 4.3 MPa band gives a factor 0.83 for that instant with no effect on the results, ≥ 5.43 MPa in the reference apart from `TurbineTrip`, where the SG of the TG in service settles at 4.67 MPa: with the 4.8 → 4.3 MPa band the factor falls to 0.744 there but does not bind, because the single-TG cap (0.43) is lower; results unchanged, 2026-10-08), so the limiter changes results only in the iPWR crash stop; NS Mutsu went from 5.2 to 4.3 MPa in a sharp load increase (REF-63). Kept after launch 3 by the authors (2026-10-05). The crash-stop minimum (4.09 MPa) is below the SMART low-main-steam-pressure trip (4.2 MPa, REF-30); the minimum is set by the band (N-16c: 4.39 MPa with 4.8 → 4.3 MPa, 4.59 MPa with 5.0 → 4.5 MPa, 1–1.5 s more of stopping time), and 4.8 → 4.3 MPa is the band that stays above the trip without acting in the other scenarios: adopted on 2026-10-08 (launch 4) | 4.8 / 4.3 MPa (4.5 / 4.0 until 2026-10-07) | choice | `IPWRShip`, `LoopPWRShip` (`usaLimitePressione`, `p_limite_inizio`, `p_limite_zero`) | N-16, N-16b, N-16c, N-03 | REF-57, REF-63 (R); REF-30 (R: SMART low-steam-pressure trip 4.2 MPa, lower bound of the band); ⚠ no source for the threshold values themselves (candidate: REF-25, B&W crosstraining manual) |
| A-CTL-18 | **Rod withdrawal prohibit on high start-up rate (container ship, both plants)**: between 10⁻⁴ % and 15 % of full power the command to the rod drive cannot exceed the present position when the start-up rate SUR = 60/ln10 · (dn/dt)/n of the measuring channel exceeds 1.5 decades/min (period ≈17 s); the channel is a first-order lag of the instantaneous SUR with time constant 2 s, the Technical Specification minimum of the rate modules of Westinghouse power-range channels, assumed to hold for the start-up rate channel (without it the prompt response to the rod motion made the prohibit chatter every few milliseconds, R-CS-6); released below 1.0 decade/min (hysteresis, modelling choice); insertion always allowed; the rate-of-change trip (2.6 decades/min) is not modelled. Not in the naval ship (frozen). Added after the overpower scram of the iPWR crash stop of the container ship, where the mean-temperature controller withdrew the rods at full speed from 0.3 % power (windup) up to +0.5 $ (R-CS-5) | 1.5 dec/min, 10⁻⁴–15 %, filter 2 s | literature / choice | `Controls.RodWithdrawalBlock` (`T_filtro`), `Controls.Examples.TestRodWithdrawalBlock`, `LoopPWRShip`, `IPWRShip` (`usaBloccoEstrazione`), `Plant.Examples.ContainerShip.*` | container-ship scenarios (CS-02, CS-03), CS-09 | REF-105 (R: Palisades UFSAR Tables 7-2, 7-3); REF-106, REF-107 (R: 2 s rate-module time constant); `test_rod_withdrawal_block.py` |
| A-CTL-19 | **Bypass to the condenser on the mean-temperature error (container ship, both plants)**: the bypass of each train whose TG is in service opens also in proportion to T_mean − T_ref (reference in use of the rod controller), from 0 at +0.5 K to fully open at +3.5 K; the opening is the larger of this and of the pressure opening (6.2 → 6.7 MPa, A-CTL-04); not on the trains of tripped TGs (iPWR: hot standby, A-CTL-13) nor with the modules isolated. In the iPWR the feedwater demand already includes the bypass steam (A-CTL-08), so the once-through module makes steam for the condenser and the reactor keeps a heat sink when the propulsion load disappears; in the two-loop plant the U-tube SG did this by itself through its water inventory. The PWR load-rejection dump has a dead-band of 2–5 °F and a 16 °F proportional band (REF-109, example); here a narrower band (0.5 K, 3 K) because the iPWR reference is constant (A-CTL-01) and the rods integrate any lasting error (PI, Ti 60 s), so the band sets how far the rods go in during a reversal; no arming signal (the error is zero at steady state). The temperature opening goes through a first-order valve actuator of 3 s (REF-109: a bank of dump valves strokes from 0 to 100 % in 3 s). Steam-pressure permissive: the temperature opening is scaled by (p_steam − 4.8 MPa)/0.5 MPa, clipped to 0–1 (full above 5.3 MPa, zero at the start of the propulsion limiter, A-CTL-17), because without it in the iPWR crash stop the bypass on the temperature dragged the steam of the small once-through inventory down to 3.2 MPa, the limiter cut the propulsion, and the two entered a limit cycle (about 20 s, launch 5, R-L5-3) followed by an overpower scram when the propulsion came back. Not in the naval ship (frozen) | 0.5 K → 3.5 K, actuator 3 s, permissive 4.8 → 5.3 MPa | literature / choice | `LoopPWRShip`, `IPWRShip` (`usaBypassTmedia`, `dT_bypass_inizio`, `dT_bypass_pieno`, `T_bypass`, `dp_consenso_bypass`), `Plant.Examples.ContainerShip.*` | container-ship scenarios (CS-01…CS-08), CS-03 | REF-109 (R: load-rejection controller on Tavg − Tref, dead-band, 40 % capacity, 50 % load rejection without trip); band values: choice, ⚠ no source for the narrower band; permissive: choice (launch 5 register, R-L5-3), ⚠ no source (candidates: dump interlocks of Westinghouse plants, P-12 low-low Tavg) |
| A-CTL-20 | **Load levelling with the battery**: the load of the TGs follows the measured switchboard load (propulsion, auxiliaries, hotel; braking resistor excluded; measurement lag 0.2 s) with time constant 5 s but no faster than 5 MW/min; the battery is asked the difference; anti-windup (1 s) when the battery is at its rating or at a limit of the state of charge; slow restoration of the state of charge to 0.5 (time constant 1800 s, at most 3 MW). Through the speed governors the TGs, and through the turbine admission the reactor, see the slow part of the load only | 5 MW/min, 5 s, 0.2 s | choice | `Controls.BatteryManagement`; `IPWRShip`, `LoopPWRShip` (`dP_TG_max`) | crash stop with battery (`CrashStopBattery*`), `test_battery.py` | REF-112 (A: load levelling and spinning reserve of ship batteries); ramp: choice, ⚠ no source (candidates: EPRI URD load-following ramp of 5 %/min for PWRs, load-following capability of SMR designs) |
| A-CTL-21 | **Anti-windup of the rod controller** (switch `usaAntiWindup`, off by default): PI with back-calculation on the command actually applied to the rods, i.e. after the withdrawal prohibit, dI/dt = (k/Ti) e + (z_applied − z_free)/T_t, with T_t = 5 s; it also replaces the anti-windup of the MSL LimPID on the limits 0 and 1. Without a downstream limit z_applied = z_cmd and the controller is the same PI | 5 s | choice | `Controls.PIAntiWindup`, `Controls.MeanTemperatureController`; `IPWRShip`, `LoopPWRShip` (`usaAntiWindup`) | crash stop with anti-windup (`CrashStopAntiWindupIPWR`) | R-L5-4 (the PI integrates while the prohibit holds the rods); T_t: choice, ⚠ no source (candidates: Åström & Hägglund, *Advanced PID Control*, ISA 2006, back-calculation and the rule T_t ≈ √(Ti Td); the MSL LimPID default Ni Ti = 0.9 Ti) |
| A-CTL-22 | **Power-mismatch channel of the rod controller** (switch `usaMismatch`, off by default): mismatch = total steam flow / design flow − reactor power / nominal (neutron flux), through a rate compensation τ s/(1 + τ s) with τ = 60 s, times a constant gain G = 20 K per unit, added to the mean-temperature error. The rate compensation removes any steady-state influence (T_media still settles on the reference); in a fast transient the rods follow the power balance before T_media moves. IRIS uses a power-dependent gain, here constant | τ = 60 s, G = 20 K/pu | choice | `Controls.MeanTemperatureController`; `IPWRShip` (`usaMismatch`) | crash stop with anti-windup and mismatch (`CrashStopMismatchIPWR`) | structure: REF-57 (IRIS: power mismatch through a rate compensation filter to eliminate steady-state influence, then a non-linear power-dependent gain), REF-63 (Mutsu: rods on Tav and on the reactor power − steam flow mismatch); REF-59 Eq. 11 (steam-flow feed-forward); values of τ and G: choice, ⚠ no source (candidates: Westinghouse rod control system, USNRC Westinghouse Technology Manual ch. 8; IRIS control papers of the Politecnico di Milano) |

## 14. Mathematical formulation — A-MAT

| ID | Assumption | Type | Where | Findings | Source |
|---|---|---|---|---|---|
| A-MAT-01 | Lumped-parameter / 1D DAE model, reduced by omc to index 1 (no user-specified index reduction); preferred states p, h in the fluid volumes | numerical | all | all | REF-20; internal |
| A-MAT-02 | Normalised precursor concentrations $c_i = C_i\Lambda\lambda_i/\beta_i$ (equilibrium $c_i = n$) | numerical | `PointKinetics` | V-01 | REF-01 (normalisation, internal) |
| A-MAT-03 | Smooth switching (`regStep`, `regSquare`, `max`/`min` without events) instead of discrete events for flow reversal and limits | numerical | `Pipe`, `Volume`, `Pressurizer`, controllers | P-*, N-* | REF-20 |
| A-MAT-04 | Time derivatives of IF97 properties in the SG by the chain rule; ∂ᾱ_v/∂p by central differences (±100 Pa) so that the tool does not differentiate IF97 | numerical | `SecondarySide` | G-* | internal (numerical) |
| A-MAT-05 | Reactivity worth of poisons linearised: $\rho = -\sigma N/(\nu\Sigma_f)$ | simplification | `XenonIodine`, `SamariumPromethium` | V-03, V-04 | internal (simplification) |
| A-MAT-06 | Quasi-static xenon (instantaneous equilibrium) only for the steady-state map | simplification | `Nocciolo.xenoQuasiStatico` | M-* | internal (simplification) |

## 15. Numerics and solver — A-NUM

| ID | Assumption | Value | Type | Where | Findings | Source |
|---|---|---|---|---|---|---|
| A-NUM-01 | OpenModelica 1.27.1, DASSL (variable order BDF), coloured numerical Jacobian (the symbolic one cannot be generated for IF97), one thread per simulation: the runtime option `-jacobianThreads` (`SIM_FLAGS` in `scripts/run.sh`) gives no gain on the iPWR ship (150 s of `SteadyStateIPWR`: 390 s with 1 thread, 392 s with 4; results identical to the last digit, 2026-09-29) | — | tool | `scripts/run.sh` | all, C-01, C-04, C-07 | internal (numerical; see the row) |
| A-NUM-02 | **Relative tolerance** 1e-6 for the plant scenarios; 1e-7/1e-8 for components; **1e-8 for low-flow / natural circulation** (pressure resolution vs ≈80 Pa per kg/s). iPWR ship with the quasi-static SG: 1e-6 also in PerditaPompaIPWR (with 1e-8 DASSL chased 1e-7 kg/s of noise in the collectors, 0.02× in the initial steady state; the 1e-8 run of 2026-10-02 is kept as the comparison). **For the iPWR ship 1e-6 is the only DASSL tolerance that completes** (solver study of 2026-10-03, C-07): looser tolerances stall between the scram and the isolation, tighter ones are too slow in the steady state (L-10); IDA 1e-6 gives the same result 19 % faster | per `experiment` annotation | numerical | `*/Examples/*.mo` | all, C-02, C-07 | internal (numerical; C-07, nb ipwr/06) |
| A-NUM-03 | Output interval 0.5 s in the plant scenarios (results between samples are interpolated in the notebooks) | — | numerical | `Plant.Examples` | N-*, C-01 | internal (numerical; see the row) |
| A-NUM-04 | Initialisation: reactor, primary and propulsion at steady state; SGs and steam cycle from start values (steady-state initialisation of the coupled system does not converge), 1500 s of settling before every event | — | numerical | `LoopPWRShip` | N-*, C-05 | internal (numerical; see the row) |
| A-NUM-05 | Steady-state criterion of the load map: relative change < 1e-3 over the last 300 s of each 2400 s level; means over the last 200 s | — | numerical | `scripts/mappatura_regime.py` | M-* | internal (numerical; see the row) |
| A-NUM-06 | Stagnant branches: relative pressure states or larger `m_flow_small` (see A-TH-06, A-TH-08) | — | numerical | `Pipe` | V-08b, P-* | internal (numerical; see the row) |
| A-NUM-07 | Darcy friction evaluated per segment with the segment's own flow and the properties of the two adjacent nodes: each momentum equation stays scalar (with node-averaged flows the whole pipe formed one nonlinear system, 4.5× slower) | — | numerical | `Pipe` | V-17 | internal (numerical; see the row) |
| A-NUM-08 | Integral primary at low flow: **relative pressure states in the GV sectors** (`Tubo.pressioneRelativa`; with absolute states the roll case stalls DASSL at t = 0.27 s, when the sector flow approaches reversal with a few Pa per node); **pump curve regularised** ν sqrt(ν² + 0.01²) (stopped identical pumps in parallel have a singular flow split at zero flow); `m_flow_small` of the collectors and upper plenum 0.01 of the pump/sector flow | — | numerical | `IntegralPrimary`, `Pompa.nu_small` | P-10, P-11 | internal (numerical; see the row) |
| A-NUM-09 | **Initial state of the once-through SG coupled with the reactor**: tubes and wall start from the design-point profile of the module (`Dati.GeneratoreVaporeElicoidale.h_tubi_regime`, `T_parete_regime`, from `TestHelicalSteamGenerator` at 1199 s via `scripts/profilo_regime_gv.py`; `Tubo.h_start_nodi`, `ParetePiana.T_start_nodi`); the primary starts at steady state against it. Liquid-filled tubes over-cool the primary (overpower trip, pressurizer empty); steady-state initialisation of the boiling tubes does not compile in reasonable time; a linear enthalpy profile gives a cold primary that `rho_bias` then takes as the critical state | 20 nodes | numerical | `IntegralPrimaryWithSG` | G-09 | internal (numerical; see the row) |
| A-NUM-10 | **Sparse Jacobian in the iPWR ship**: the power of the modules in service used by the runback allocation (A-CTL-11) is estimated from the turbine steam flow (a few states), not from the heat flow of the SG nodes. With the sum of the node heat flows of both SGs in the feed of each module, one row of the numerical Jacobian depended on ≈80 states and the colouring collapsed: 150 s of steady state took 731 s against 322 s (0.21 against 0.47 × real time) | — | numerical | `NaveCompletaIPWR.Q_servizio` | C-07 | internal (numerical; see the row) |
| A-NUM-11 | **Discrete loop broken with `pre`**: TG trip ← scram ← plant protections ← superheat-trip inhibition ← TG trip form a loop of discrete variables that omc 1.27 cannot sort (internal error in `analyseStrongComponentBlock`, no message from `simulate`); the inhibition uses `pre(inibito)`, i.e. it acts one event iteration after the trip (no delay in physical time) | — | numerical | `Controls.ProtectionsIPWR` | N-20, N-21 | internal (numerical; see the row) |
| A-NUM-12 | **Inlet collector of each SG module (iPWR ship)**: a 0.05 m³ mixing volume (`ThermalHydraulics.Volume`) joins the MFIV, the PRHRS return and the SG tubes. With a plain connection node the mixing at zero PRHRS flow (kink of `max(m_flow, 1e-7)` and `regSquare`) entered the torn nonlinear system of the feed line (63 unknowns, with the feed-valve PI, pump, heater, MFIV and first tube segment): solved 7.9 M times in 100 s with two IF97 calls per iteration, ship 1.8× slower (789 s against 421 s for 100 s of `SteadyStateIPWR`, block profile of 2026-09-30); with the collector its pressure and enthalpy are states and the feed system is back to ≈0.1 M solutions. Physically the module feed header | 0.05 m³ | numerical | `NaveCompletaIPWR.collettore` | C-07, N-14…N-21 | internal (profile in `build/diagnosi/`, C-07) |
| A-NUM-13 | **Conditional PRHRS in the ship** (`usaPRHRS`): off in Regime, MareMosso, CrashStop and VariazioneCarico (no scram expected, fewer equations and events), on in Scram, PerditaPompa, ScattoTurbina, Blackout; the PRHRS isolation signal is taken with `pre()` (discrete loop signal → isolation → valves → superheat → protections → scram → signal, as A-NUM-11) | — | numerical | `IPWRShip` (`usaPRHRS`, `prhrsEquivalente`) | N-14…N-21 | design choice |
| A-NUM-14 | **Start temperature of the equivalent-PRHRS ports** 568.15 K: with the sink connected omc tears the primary SG-node port temperatures in the initial system (1212 unknowns) and the default 288 K start made the initialisation fail (Scram, ScattoTurbina, 2026-10-01) | 568.15 K | numerical | `PRHRSEquivalente.T_start` | N-18…N-21 | internal (init log, LOG_NLS) |
| A-NUM-15 | **Low-flow robustness of the quasi-static SG** (explicit march at a few % of the flow, tripped-TG module and isolation): (1) NTU effectiveness with continuous dT/dh; (2) wall resistance in series as q = α_eff/(1+R α_eff)·ΔT with α_eff = max(q_corr ΔT, 0)/(ΔT² + 0.1²) ≥ 0, zero when the correlation flux has the opposite sign of ΔT (the post-dryout blend of `wallHeatFlux` refers to T_sat for 1 < x < 1.1, so in stagnant superheated steam it heated the steam above the wall); (3) soft cap of each sub-node enthalpy rise at the enthalpy of the fluid at the wall temperature (p = 4 smooth minimum, ≈1e-6 relative at the design point; wall enthalpy continuous across T_sat ±0.5 K): in two-phase dT/dh = 0 and NTU gives no bound, a saturated sub-node reached 4.1 MJ/kg (800 K steam with a 570 K wall, IF97 out of range: Scram at 1514 s, ScattoTurbina at 1540 s, 2026-10-02). Design point unchanged (92.05 MW, 35.5 K); 3 % and zero feed bench: fluid at the wall temperature (+7 K at zero flow), primary = secondary power | dT_reg 0.1 K, p = 4 | numerical | `HelicalSteamGeneratorQS` | G-12, N-18…N-21 | internal (G-12, low-flow bench in `build/`) |
| A-NUM-16 | **Shorter half-load plateau in the load change of the container ship**: return to full ahead at 2400 s instead of 3000 s (600 s at half load instead of 1200 s; end at 4200 s), for both plants. On the plateau of the iPWR the surge flow through the perforated plate decays towards zero (4.7e-2 → 1.9e-3 kg/s between 2100 and 2600 s, time constant ≈150 s) and the solver slows to ≈0.05× real time, the cost mechanism of the steady state (C-07); the half-load values are read at 2390 s, when in launch 3 the reactor power was within 0.15 % of the value reached at 2600 s (95.07 against 95.19 MW) | 2400 s, 4200 s | numerical | `Plant.Examples.ContainerShip.LoadChange`, `.LoadChangeIPWR`; `sim.NAVI` (`t_meta`) | CS-02 | launch 3 register (`build/lancio3_portacontainer/registro.md`), C-07 |
| A-NUM-17 | **End of the Scram of the container ship at 3000 s** (1500 s after the scram) instead of 3300 s, for both plants. In the two-loop plant the feedwater flow after the scram decays slowly (6.0 kg/s at 1600 s, 0.44 kg/s at 3000 s) and at about 3050 s falls below m_flow_small of the heater tubes (0.01 m_nom = 0.42 kg/s): the nodal flows reverse and DASSL stops (launch 4, 3073.6 s). The checks of the scenario (decay heat at 600 s, diesel frequency, ship below 7 knots) hold at 3000 s in both plants (5.9 knots) | 3000 s | numerical | `Plant.Examples.ContainerShip.Scram`, `.ScramIPWR` | CS-05 | launch 4 register (`build/lancio4_portacontainer/registro.md`, R-CS-7) |
| A-NUM-18 | **TG trip acting on the actuator of the bypass opening on the mean temperature**: one opening state per train, whose actuator target is zero when its TG has tripped (`T_bypass der(a_k) = (if scattoTG[k] then 0 else f(T_mean − T_ref)) − a_k`), instead of excluding the tripped trains on the opening itself. The TG trip depends on the scram, the scram on the when-equation of the iPWR protections (low superheat, primary pressure), and these on the bypass flow: with the exclusion on the opening the when-equation fell inside a torn nonlinear system of 7 equations, which omc 1.27 does not support ("non-linear equations within when-equations"; the code generation failed with an empty buildModel diagnostic, found with `--showErrorMessages`), and with `pre(scattoTG[k])` the backend did not end in 2 h (launch 5). Through the state the trip enters only a derivative: no algebraic loop. Effect: the bypass of a tripped train closes on the temperature with the 3 s actuator time constant instead of at once. Same form in the two-loop plant | — | numerical | `IPWRShip`, `LoopPWRShip` (`apertura_bypass_T[2]`) | container-ship scenarios (CS-01…CS-08) | launch 5 register (`build/lancio5_portacontainer/registro.md`, R-L5-1, R-L5-2); A-CTL-19, A-CTL-13 |
| A-NUM-19 | **Initialization of the Savannah bench** (`LoopPrimarySteamFlowControl`): the coupled steady-state initialization of the primary with the U-tube SGs fails (NaN in the SG wall temperatures) as soon as the bench gains equations, depending on tearing and variable names. Remedies: guess values of the wall temperatures from the full-power steady profile (`T_start_nodi`, surface `T(start)`), the pressure measurement through a 1 s first-order lag initialized at the nominal pressure, and the heaters held at the losses (with heaters and spray both on the controller the initialization fails) | — | numerical | `SteamGenerator.Examples.LoopPrimarySteamFlowControl` | V-22 | internal (V-22 bench, 2026-10-20) |
| A-NUM-20 | **Start values for a second tool** (2026-11-27, Dymola 2025x): Dymola selects other iteration variables of the initialization than omc and starts those without a `start` from zero. Explicit start values in the examples that did not initialize in Dymola: relative pump flow `pompa.nu` at the initial flow (`IntegralPrimaryNaturalCirculation` and `Rolling` 80 kg/s, `IntegralPrimaryWithSG` nominal; from zero flow the stopped pump has a flat head curve and the Newton iterations leave the IF97 range), feedwater valve opening and PI output 0.6 (`TestFeedwaterSystem`; from the closed valve the iterations reach negative pressures). Placed in the examples, not in `Pump` and `FeedwaterSystem`: in omc a start value in the component reorders the generated code of the ships (results different at solver noise, hours of re-runs). OpenModelica CSVs identical byte for byte (the three integral-primary examples) or within solver noise (`TestFeedwaterSystem`, 2e-2 Pa/s on a pressure derivative). The closed columns `TestColumnStatic`, `TestColumnHeel` use `pressioneRelativa=true` as the documentation of `Pipe` prescribes for stagnant branches (with absolute pressure states Dymola's DASSL crawls with 1e-4 s steps on flow noise; omc results of all common variables identical) | start ≈ steady state | numerical | the four examples | C-09 | internal (`build/dymola_init/`, `scripts/test_dymola.py`) |

## 16. Verification and validation — A-VAL

| ID | Assumption | Type | Findings | Source |
|---|---|---|---|---|
| A-VAL-01 | Components are **verified** against closed-form solutions, exact solutions of linear systems or MSL reference models (`scripts/test_*.py`, notebook 01) | method | V-*, K1 | internal (method) |
| A-VAL-02 | The integrated plant is **not validated** against measured data of a real naval plant (classified); plausibility is checked with balances, published component values (B-series, Keepin, ANS, IF97) and typical PWR ranges; the only plant-level comparison with measurements is the semi-quantitative one of the two-loop reference with a sea trial of the merchant NS Savannah (A-VAL-04, V-22) | limitation | all | REF-01, REF-02, REF-15, REF-18 |
| A-VAL-03 | Analytical estimates used as references for plant behaviour (natural-circulation cube-root law, hydraulic network of the loops, swing equation, droop) are themselves approximations: agreement within the stated tolerance, not identity | method | P-03, P-06, E-01 | internal (method) |
| A-VAL-04 | **Comparison with the NS Savannah sea trial V-C1** (60 % to base load, rods not moved): bench `SteamGenerator.Examples.LoopPrimarySteamFlowControl` = the two-loop primary with the U-tube SGs, steam through the admission valves to a 4.5 MPa boundary; valve opening from a PI on the steam flow (k 0.02 per kg/s, Ti 2 s), set-point = relative history of Fig. V-C1 after a reduction to 60 % (100 → 400 s) with the rods on a constant mean temperature, rods held from 1500 s; feedwater at constant temperature on the level; pressurizer spray from `PressureController`, heaters at the losses. Quantities compared as ratios or differences (scale: Savannah 74 MWt, 3.9 MPa steam at 60 %). Savannah coefficients at power (3.25 ¢/°F, 1.25 ¢/MW × 74 MWt) converted with the β of this core (1 ¢ = 6.5 pcm): α_M + α_D = −38.0 pcm/K, α_D (T_f − T_m) = −601 pcm at full power with T_f − T_m = 356 K, so α_D = −1.69 pcm/K, α_M = −36.3 pcm/K; xenon bounded by two runs (transient after the reduction / no xenon). Criteria on the second half (3–6 min): mean-temperature rise within ±30 % + 0.3 K (range of the measured coefficients + reading), steam-pressure rise within ±40 % | method | V-22 | REF-129 (pp. 147–148, Fig. V-C1), REF-102 (74 MWt) |
| A-VAL-05 | **Cross-tool comparison criterion** (`scripts/test_dymola.py`, Dymola 2025x against OpenModelica 1.27, both DASSL with the tolerance, interval and stop time of the `experiment` annotation): every variable with the same name; Dymola interpolated on the OpenModelica grid; error normalised with the excursion of the variable (scale = max(range, 1e-3 max\|y\|, 1e-4 in SI units)); RMS over time below 1e-2; samples within 1.5 output intervals of an event excluded; port outflow enthalpies and net balances of the volumes not compared. Differences in flows that are numerical noise around zero (stagnant branches, closed columns) exceed the threshold although both tools are within the resolution of their pressure states: they are classified by hand, not as portability failures | method | C-09 | internal (method); A-VAL-01 |
| A-VAL-06 | **Cross-check against TANDEM 1.1** (`scripts/test_crosscheck_tandem.py`, benches `scripts/confronto_tandem/`): code-to-code verification, not validation (TANDEM has no measured data). Same E-SMR data in both libraries (kinetics, xenon, feedback, geometry, pump curve: SeaCore `H0_rel` = 1.46 reproduces TANDEM's quadratic head curve). Changes needed to run TANDEM in omc, as modifiers in the benches and never in TANDEM's files: kinetics `initOpt = fixedState`, no initial pressure in the SG primary, `-noHomotopyOnFirstTry`; the feedwater ramp of its test moved from 100 to 1000 s (the plant is not at rest at t = 0: Tavg outside the dead zone, proportional heaters on). Choices on the SeaCore side, each identified on TANDEM and stated: lumped fuel with the differential resistance of the TANDEM rod between n = 1 and 1.17 (8.284e-7 K/W) and the UO2 heat capacity only; no decay heat (absent in TANDEM); fast rod positioner converting TANDEM's reactivity command through the S curve; SG sectors with TANDEM's zigzag node coupling; plate wall as `PlaneWall` with TANDEM's conductance and heat capacity; spray valve Kv 32 (about TANDEM's 4.8 kg/s fully open) and pressuriser regularisation flow 0.2 kg/s (m_flow_surge = 2 kg/s; with 2 kg/s the spray entered half at vapour enthalpy); relief valve omitted (opens at 15.52 MPa, never reached). The calibrated variant multiplies TANDEM's secondary coefficient by 1.64 and sets the SG friction to start from TANDEM's initial state; the uncalibrated variants and the 40-volume grid measure what the calibration compensates. Tolerances set after the first comparison, as regression guards on explained differences | method, validation | V-23 | REF-135, REF-136; `test_crosscheck_tandem` |

---

## Appendix — Parameter index of the `Data` records

Every parameter of the `src/SeaCore/*/Dati/*.mo` records with its value as written in the code, its
description (code comment) and the assumption that covers it. Generated by `python3 scripts/indice_parametri.py`
(re-run it when a `Data` record changes; it fails if a new record has no assumption assigned). The kinetics and
decay-heat data are given as modifiers of `Kinetics`/`Decay` (`U235_6groups`, `U235_1group`,
`ANS73_11groups`): their values are in A-NEU-02, A-NEU-03 and A-NEU-05.

<!-- PARAMETRI:inizio -->
| Record | Parameter | Value (code) | Description (code comment) | Assumption |
|---|---|---|---|---|
| `Electrical.Data.Grid` | `V_nom` | `6600` | Equivalent switchboard voltage (active power = V i) | A-EL-01 |
| `Electrical.Data.Grid` | `f_nom` | `60` | Nominal frequency | A-EL-01 |
| `Electrical.Data.Grid` | `w_TG` | `2*Modelica.Constants.pi*f_nom` | TG speed (2 poles: 3600 rpm) | A-EL-01 |
| `Electrical.Data.Grid` | `P_TG` | `55e6` | Nominal power of a TG (each covers the total load) | A-EL-02 |
| `Electrical.Data.Grid` | `eta_generatore` | `0.975` | Generator efficiency at full power | A-EL-02 |
| `Electrical.Data.Grid` | `J_TG` | `1500` | Inertia of turbine and generator of a TG (H = J w^2/(2 P) about 1.9 s on 55 MW; assumption) | A-EL-02 |
| `Electrical.Data.Grid` | `statismo` | `0.04` | Droop of the speed governor (4 %: 100 % load -> -4 % speed) | A-CTL-05 |
| `Electrical.Data.Grid` | `k_EMF` | `V_nom/w_TG` | Generator constant (v = k w) | A-EL-01 |
| `Electrical.Data.Grid` | `R_generatore` | `(1 - eta_generatore)*V_nom^2/P_TG` | Equivalent loss resistance: (1 - eta) P_TG at full current | A-EL-02 |
| `Primary.Data.IntegralPrimary` | `p_nom` | `15.5e6` | Pressure in the head (pressurizer dome) | A-DP-01 |
| `Primary.Data.IntegralPrimary` | `T_calda` | `583.15` | Core outlet (310 °C) | A-DP-01 |
| `Primary.Data.IntegralPrimary` | `T_fredda` | `553.15` | Core inlet (280 °C) | A-DP-01 |
| `Primary.Data.IntegralPrimary` | `m_flow_nom` | `1120` | Nominal core flow | A-DP-02 |
| `Primary.Data.IntegralPrimary` | `nPompe` | `4` | Canned-motor pumps in parallel, half for each SG sector (SMART: 4) | A-PRI-07 |
| `Primary.Data.IntegralPrimary` | `m_flow_settore` | `m_flow_nom/2` | Nominal flow of a sector (one SG module) | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `m_flow_pompa` | `m_flow_nom/nPompe` | Nominal flow of one pump | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `dp_camino` | `10e3` | Chimney (riser), at the total flow | A-PRI-07 |
| `Primary.Data.IntegralPrimary` | `dp_aspirazione` | `10e3` | Bundle outlet - pump suction, at the sector flow | A-PRI-07 |
| `Primary.Data.IntegralPrimary` | `dp_downcomer` | `20e3` | Downcomer, at the total flow | A-PRI-07 |
| `Primary.Data.IntegralPrimary` | `dp_pompa` | `150e3` | Nominal head | A-PRI-07 |
| `Primary.Data.IntegralPrimary` | `w_pompa` | `376.99` | Nominal speed (3600 rpm: 2 poles at 60 Hz) | A-PRI-07 |
| `Primary.Data.IntegralPrimary` | `J_pompa` | `1.5` | Inertia of impeller and canned rotor, without flywheel (coast-down T about 3 s: canned-motor pumps have little inertia; assumption) | A-PRI-07 |
| `Primary.Data.IntegralPrimary` | `eta_pompa` | `0.75` | Pump efficiency (canned motor: losses in the wetted air gap) | A-PRI-07 |
| `Primary.Data.IntegralPrimary` | `s_motore` | `0.02` | Nominal slip of the induction motor | A-PRI-07 |
| `Primary.Data.IntegralPrimary` | `A_camino` | `2.0` | Chimney (D about 1.6 m: 0.8 m/s) | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `A_downcomer` | `1.0` | Annular downcomer below the SGs | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `A_aspirazione` | `0.5` | Connection between the bottom of the bundle and the suction of the pumps of a sector | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `V_plenum_inf` | `4` | Lower plenum | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `V_plenum_sup` | `6` | Upper plenum (top of the chimney, flow reversal towards the SGs) | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `V_aspirazione` | `1` | Suction header of the pumps of a sector | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `V_mandata` | `2` | Discharge header of the pumps (top of the downcomer) | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `z_camino` | `8.5` | Top of the chimney and centre of the upper plenum | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `z_gv_alto` | `8.0` | Primary inlet into the SG bundle (top of the bundle) | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `z_gv_basso` | `0.0` | Primary outlet from the bundle (bottom): bundle height 8 m (Dati.GeneratoreVaporeElicoidale.H) | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `y_gv` | `1.2` | Distance of the SG sectors from the vessel axis | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `z_pompe` | `-0.6` | Elevation of the pumps (suction and discharge) and of the top of the downcomer | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `r_plenum_inf` | `{0, 0, -4.5}` | Centre of the lower plenum and bottom of the downcomer | A-PRI-06 |
| `Primary.Data.IntegralPrimary` | `nNodi_gv` | `20` | Nodes of the primary side of a sector (equal to the nodes of the SG module) | A-TH-01 |
| `Primary.Data.IntegralPrimary` | `V_prz` | `14` | Pressurizer volume | A-PRI-09 |
| `Primary.Data.IntegralPrimary` | `A_prz` | `7` | Pressurizer cross section (height 2 m) | A-PRI-09 |
| `Primary.Data.IntegralPrimary` | `r_prz_fondo` | `{0, 0, 9.3}` | Bottom of the pressurizer (perforated plate) on the vessel axis | A-PRI-09 |
| `Primary.Data.IntegralPrimary` | `livello_prz` | `1` | Nominal level (50 %) | A-PRI-09 |
| `Primary.Data.IntegralPrimary` | `Q_perdite_prz` | `50e3` | Heat losses of the pressurizer | A-PRI-09 |
| `Primary.Data.IntegralPrimary` | `A_piastra` | `0.5` |  | A-PRI-09 |
| `Primary.Data.IntegralPrimary` | `dp_piastra` | `5e3` | Loss of the plate at m_flow_surge | A-PRI-09 |
| `Primary.Data.IntegralPrimary` | `m_flow_surge` | `20` | Reference flow of the plate | A-PRI-09 |
| `Primary.Data.IntegralPrimary` | `Kv_spray` | `37` | Spray valve (from the pump discharge): about 10 kg/s with 0.15 MPa at full opening | A-CTL-02 |
| `Primary.Data.IntegralPrimary` | `T_secondario` | `543.15` | Temperature of the ideal sink (saturation at 5.5 MPa: 270 °C) | A-PRI-08 |
| `Primary.Data.IntegralPrimary` | `UA_gv` | `90e6/(T_calda - T_fredda)*nNodi_gv*(((T_calda - T_secondario)/(T_fredda - T_secondario))^(1/nNodi_gv) - 1)` | Conductance of a sector: exact for nNodi_gv mixed volumes in series, 90 MW between 310 and 280 °C against T_secondario | A-PRI-08 |
| `Primary.Data.LoopPrimary` | `p_nom` | `15.5e6` | Pressure in the pressurizer dome | A-DP-01 |
| `Primary.Data.LoopPrimary` | `T_calda` | `583.15` | Hot leg (core outlet, 310 °C) | A-DP-01 |
| `Primary.Data.LoopPrimary` | `T_fredda` | `553.15` | Cold leg (core inlet, 280 °C) | A-DP-01 |
| `Primary.Data.LoopPrimary` | `m_flow_anello` | `560` | Nominal flow of one loop | A-DP-02 |
| `Primary.Data.LoopPrimary` | `dp_gamba_calda` | `30e3` | Hot leg (nozzle - SG) | A-DP-03 |
| `Primary.Data.LoopPrimary` | `dp_gv` | `200e3` | SG U-tubes, primary side (water boxes included) | A-DP-03 |
| `Primary.Data.LoopPrimary` | `dp_gamba_fredda` | `30e3` | Each of the two cold-leg sections (SG - pump, pump - nozzle) | A-DP-03 |
| `Primary.Data.LoopPrimary` | `dp_downcomer` | `50e3` | Downcomer, at the total flow | A-DP-03 |
| `Primary.Data.LoopPrimary` | `dp_pompa` | `400e3` | Nominal head | A-DP-03 |
| `Primary.Data.LoopPrimary` | `w_pompa` | `188.5` | Nominal speed (1800 rpm: 4 poles at 60 Hz) | A-PRI-02 |
| `Primary.Data.LoopPrimary` | `J_pompa` | `100` | Inertia of pump, motor and flywheel (coast-down T about 10 s; assumption) | A-PRI-02 |
| `Primary.Data.LoopPrimary` | `eta_pompa` | `0.85` | Pump efficiency | A-PRI-02 |
| `Primary.Data.LoopPrimary` | `s_motore` | `0.01` | Nominal slip of the induction motor | A-PRI-02 |
| `Primary.Data.LoopPrimary` | `A_gamba` | `0.283` | Hot and cold legs (D = 0.6 m: 2.7 m/s) | A-DP-08 |
| `Primary.Data.LoopPrimary` | `A_gv` | `0.1325` | SG tubes (750 tubes of 15 mm inner diameter, SteamGenerator.Data: 5.7 m/s) | A-DP-08 |
| `Primary.Data.LoopPrimary` | `D_h_gv` | `0.015` | Inner diameter of an SG tube | A-DP-08 |
| `Primary.Data.LoopPrimary` | `A_downcomer` | `1.0` | Annular downcomer | A-DP-08 |
| `Primary.Data.LoopPrimary` | `V_anello_ingresso` | `2` | Inlet annulus of the vessel (collects the cold legs) | A-DP-08 |
| `Primary.Data.LoopPrimary` | `V_plenum_inf` | `4` | Lower plenum | A-DP-08 |
| `Primary.Data.LoopPrimary` | `V_plenum_sup` | `5` | Upper plenum | A-DP-08 |
| `Primary.Data.LoopPrimary` | `V_giunzione` | `0.3` | Junction on the hot leg (surge line branch) | A-DP-08 |
| `Primary.Data.LoopPrimary` | `z_ugelli` | `-1.5` | Elevation of the vessel nozzles and of the inlet annulus | A-DP-08 |
| `Primary.Data.LoopPrimary` | `y_ugelli` | `1.0` | Distance of the nozzles from the vessel axis | A-DP-08 |
| `Primary.Data.LoopPrimary` | `r_plenum_sup` | `{0, 0, -2.0}` | Centre of the upper plenum | A-DP-08 |
| `Primary.Data.LoopPrimary` | `r_plenum_inf` | `{0, 0, -4.5}` | Centre of the lower plenum | A-DP-08 |
| `Primary.Data.LoopPrimary` | `r_downcomer_basso` | `{0, 0, -4.5}` | Bottom of the downcomer: symmetric annulus, represented on the axis (off-axis it would create a fictitious area for the roll forces) | A-DP-08 |
| `Primary.Data.LoopPrimary` | `y_gv` | `3.5` | SG axis | A-DP-08 |
| `Primary.Data.LoopPrimary` | `z_piastra_gv` | `0` | SG tube sheet (inlet and outlet of the tubes) | A-DP-08 |
| `Primary.Data.LoopPrimary` | `z_curva_gv` | `6` | Top of the U-bends | A-DP-08 |
| `Primary.Data.LoopPrimary` | `L_ramo_gv` | `7` | Length of each leg of the U-tubes (bend included) | A-DP-08 |
| `Primary.Data.LoopPrimary` | `r_giunzione` | `{0, 2.5, -1.0}` | Junction of the surge line on the hot leg | A-DP-08 |
| `Primary.Data.LoopPrimary` | `r_pompa` | `{0, 2.5, -2.0}` | Pump (suction and discharge) | A-DP-08 |
| `Primary.Data.LoopPrimary` | `nNodi_gv` | `5` | Nodes for each leg of the U-tubes | A-TH-01 |
| `Primary.Data.LoopPrimary` | `T_secondario` | `543.15` | Saturation on the secondary side (5.5 MPa: 270 °C) | A-PRI-05 |
| `Primary.Data.LoopPrimary` | `UA_gv` | `4.47e6` | Global conductance of one SG: 90 MW between 310 and 280 °C against 270 °C (4.16e6 with continuous LMTD = 21.6 K; +7 % for the 10 mixed nodes, tuned on the simulated steady state) | A-PRI-05 |
| `Primary.Data.LoopPrimary` | `V_prz` | `8` | Pressurizer volume | A-PRI-03 |
| `Primary.Data.LoopPrimary` | `A_prz` | `2` | Pressurizer cross section (height 4 m) | A-PRI-03 |
| `Primary.Data.LoopPrimary` | `r_prz_fondo` | `{2, 1.5, 1.0}` | Bottom of the pressurizer | A-PRI-03 |
| `Primary.Data.LoopPrimary` | `livello_prz` | `2` | Nominal level (50 %) | A-PRI-03 |
| `Primary.Data.LoopPrimary` | `Q_perdite_prz` | `50e3` | Heat losses of the pressurizer | A-PRI-03 |
| `Primary.Data.LoopPrimary` | `A_surge` | `0.0314` | Surge line (D = 0.2 m) | A-DP-08 |
| `Primary.Data.LoopPrimary` | `L_surge` | `6` | Length of the surge line | A-DP-08 |
| `Primary.Data.LoopPrimary` | `dp_surge` | `20e3` | Loss of the surge line at 20 kg/s | A-DP-08 |
| `Primary.Data.LoopPrimary` | `m_flow_surge` | `20` | Reference flow of the surge line | A-DP-08 |
| `Primary.Data.LoopPrimary` | `Kv_spray` | `30` | Spray valve (from the pump discharge): about 10 kg/s with 0.25 MPa at full opening | A-CTL-02 |
| `Propulsion.Data.ContainerShip` | `nAssi` | `1` | modifier of the extended record | A-PRO-11 |
| `Propulsion.Data.ContainerShip` | `v_nom` | `13.1053` | modifier of the extended record | A-PRO-09 |
| `Propulsion.Data.ContainerShip` | `P_hotel` | `2.5e6` | modifier of the extended record | A-DP-11 |
| `Propulsion.Data.ContainerShip` | `P_resistenza_quadro` | `10e6` | modifier of the extended record | A-EL-04 |
| `Propulsion.Data.ContainerShip` | `m_nave` | `89.07e6` | modifier of the extended record | A-DP-10 |
| `Propulsion.Data.ContainerShip` | `L` | `272.9` | modifier of the extended record | A-DP-10 |
| `Propulsion.Data.ContainerShip` | `k_resistenza` | `14414` | modifier of the extended record | A-DP-10 |
| `Propulsion.Data.ContainerShip` | `w_scia` | `0.2216` | modifier of the extended record | A-PRO-10 |
| `Propulsion.Data.ContainerShip` | `t_deduzione` | `0.2160` | modifier of the extended record | A-PRO-10 |
| `Propulsion.Data.ContainerShip` | `D` | `9.373` | modifier of the extended record | A-PRO-09 |
| `Propulsion.Data.ContainerShip` | `PD` | `0.9825` | modifier of the extended record | A-PRO-09 |
| `Propulsion.Data.ContainerShip` | `EAR` | `0.8` | modifier of the extended record | A-PRO-09 |
| `Propulsion.Data.ContainerShip` | `Z` | `5` | modifier of the extended record | A-PRO-09 |
| `Propulsion.Data.ContainerShip` | `w_nom` | `91.4*2*Modelica.Constants.pi/60` | modifier of the extended record | A-PRO-09 |
| `Propulsion.Data.ContainerShip` | `P_asse` | `49.1e6` | modifier of the extended record | A-DP-10 |
| `Propulsion.Data.ContainerShip` | `P_motore` | `27e6` | modifier of the extended record | A-PRO-11 |
| `Propulsion.Data.ContainerShip` | `J_asse` | `7.2e5` | modifier of the extended record | A-PRO-12 |
| `Propulsion.Data.NavalShip` | `nAssi` | `2` | Number of shafts: 2 (one motor per shaft) or 1 (the two propulsion motors in tandem on the same shaft) | A-PRO-11 |
| `Propulsion.Data.NavalShip` | `nMotoriAsse` | `div(2, nAssi)` | Propulsion motors per shaft | A-PRO-11 |
| `Propulsion.Data.NavalShip` | `v_nom` | `25*0.514444` | Design speed (initial speed of the plant models) | A-DP-07 |
| `Propulsion.Data.NavalShip` | `P_hotel` | `6e6` | Hotel loads of the ship | A-DP-06 |
| `Propulsion.Data.NavalShip` | `P_resistenza_quadro` | `0` | Maximum power of the switchboard braking resistor (load bank driven by the frequency, against load rejections); 0: none | A-EL-04 |
| `Propulsion.Data.NavalShip` | `f_resistenza_inizio` | `61` | Frequency at which the switchboard braking resistor starts to absorb | A-EL-04 |
| `Propulsion.Data.NavalShip` | `f_resistenza_fine` | `63` | Frequency at which the switchboard braking resistor absorbs its maximum power | A-EL-04 |
| `Propulsion.Data.NavalShip` | `m_nave` | `22e6` | Displacement (22 000 t) | A-DP-07 |
| `Propulsion.Data.NavalShip` | `m_aggiunta_rel` | `0.05` | Added mass in surge / displacement | A-PRO-06 |
| `Propulsion.Data.NavalShip` | `L` | `200` | Length (to refer the stopping distance) | A-DP-07 |
| `Propulsion.Data.NavalShip` | `k_resistenza` | `14090` | Resistance R = k v/v/: 2.33 MN at 25 knots, consistent with 2 x 22.9 MW at the shafts and the propellers below | A-DP-07 |
| `Propulsion.Data.NavalShip` | `w_scia` | `0.10` | Wake fraction (twin screw) | A-PRO-04 |
| `Propulsion.Data.NavalShip` | `t_deduzione` | `0.12` | Thrust deduction fraction | A-PRO-04 |
| `Propulsion.Data.NavalShip` | `D` | `5.5` | Diameter | A-PRO-01 |
| `Propulsion.Data.NavalShip` | `PD` | `1.2` | Pitch/diameter ratio | A-PRO-01 |
| `Propulsion.Data.NavalShip` | `EAR` | `0.8` | Expanded area ratio | A-PRO-01 |
| `Propulsion.Data.NavalShip` | `Z` | `5` | Number of blades | A-PRO-01 |
| `Propulsion.Data.NavalShip` | `alfaT_inversa` | `0.65` | Thrust in reverse rotation / direct thrust (assumption) | A-PRO-02 |
| `Propulsion.Data.NavalShip` | `alfaQ_inversa` | `0.75` | Torque in reverse rotation / direct torque (assumption) | A-PRO-02 |
| `Propulsion.Data.NavalShip` | `w_nom` | `150*2*Modelica.Constants.pi/60` | Nominal shaft speed (150 rpm) | A-DP-07 |
| `Propulsion.Data.NavalShip` | `P_asse` | `22.9e6` | Shaft power at the design speed (per shaft) | A-DP-07 |
| `Propulsion.Data.NavalShip` | `P_motore` | `25e6` | Maximum power of a propulsion motor | A-PRO-05 |
| `Propulsion.Data.NavalShip` | `tau_max_rel` | `1.2` | Maximum torque / nominal torque | A-PRO-05 |
| `Propulsion.Data.NavalShip` | `J_asse` | `5e4` | Inertia of a shaft line: propeller (entrained water included), shaft and motor rotors | A-PRO-07 |
| `Propulsion.Data.NavalShip` | `eta_motore` | `0.95` | Efficiency of motor and converter | A-PRO-05 |
| `Propulsion.Data.NavalShip` | `tau_nom` | `P_asse/(nMotoriAsse*w_nom)` | Nominal torque of a motor | A-DP-07 |
| `Reactor.Data.ANS73_11groups` | `nGruppi` | `11` | modifier of the extended record | A-NEU-05 |
| `Reactor.Data.ANS73_11groups` | `E` | `{2.99e-3, 8.25e-3, 1.55e-2, 1.935e-2, 1.165e-2, 6.45e-3, 2.31e-3, 1.64e-3, 8.5e-4, 4.3e-4, 5.7e-4}` | RELAP4 11-group fit of Shure's data (1961), similar to the ANS-5.1 proposal (REF-46, Table IV; REF-02) | A-NEU-05 |
| `Reactor.Data.ANS73_11groups` | `lambda` | `{1.772, 0.5774, 6.743e-2, 6.214e-3, 4.739e-4, 4.81e-5, 5.344e-6, 5.726e-7, 1.036e-7, 2.959e-8, 7.585e-10}` | [1/s] | A-NEU-05 |
| `Reactor.Data.Core` | `P_nom` | `180e6` | Nominal thermal power (design point) | A-ARC-01 |
| `Reactor.Data.Core` | `f_moderatore` | `0.026` | Fraction of the power deposited directly in the coolant (neutron slowing-down and gamma; 2-3% in PWRs) | A-COR-03 |
| `Reactor.Data.Core` | `dT_comb_nom` | `350` | Mean fuel - coolant temperature difference with all the nominal power in the fuel (assumption, typical PWR; with f_moderatore it becomes (1 - f_moderatore)*dT_comb_nom) | A-COR-02 |
| `Reactor.Data.Core` | `tau_comb` | `5` | Thermal time constant of the fuel (typical PWR 4..7 s) | A-COR-02 |
| `Reactor.Data.Core` | `UA_comb` | `P_nom/dT_comb_nom` | Fuel-coolant conductance | A-COR-02 |
| `Reactor.Data.Core` | `C_comb` | `tau_comb*UA_comb` | Heat capacity of the fuel | A-COR-02 |
| `Reactor.Data.Core` | `p_nom` | `15.5e6` | Primary pressure | A-DP-01 |
| `Reactor.Data.Core` | `T_ingresso_nom` | `553.15` | Core inlet temperature (280 °C) | A-DP-01 |
| `Reactor.Data.Core` | `T_uscita_nom` | `583.15` | Core outlet temperature (310 °C) | A-DP-01 |
| `Reactor.Data.Core` | `m_flow_nom` | `1120` | Total nominal flow, 2 loops (P_nom/(h(T_outlet) - h(T_inlet)) at p_nom with IF97 = 1118 kg/s) | A-DP-02 |
| `Reactor.Data.Core` | `r_ingresso` | `{0, 0, -4}` | Coolant inlet (bottom of the core) | A-DP-08 |
| `Reactor.Data.Core` | `r_uscita` | `{0, 0, -2.8}` | Coolant outlet (top of the core, active height 1.2 m) | A-DP-08 |
| `Reactor.Data.Core` | `H_attiva` | `1.2` | Active height (consistent with r_ingresso and r_uscita) | A-COR-04 |
| `Reactor.Data.Core` | `delta_estrapolazione` | `0.1` | Axial extrapolation distance of the flux (water reflector; assumption, gives an axial peaking of 1.38) | A-COR-04 |
| `Reactor.Data.Core` | `A_passaggio` | `1.0` | Coolant flow area (velocity ~1.5 m/s at nominal flow) | A-DP-08 |
| `Reactor.Data.Core` | `dp_nom` | `6e4` | Core pressure drop at nominal flow | A-DP-03 |
| `Reactor.Data.Decay` | `nGruppi` | `(modifier)` | Number of groups | A-NEU-05 |
| `Reactor.Data.Decay` | `E` | `(modifier)` | Fractions of the fission power (equilibrium after infinite irradiation) | A-NEU-05 |
| `Reactor.Data.Decay` | `lambda` | `(modifier)` | Decay constants | A-NEU-05 |
| `Reactor.Data.Feedbacks` | `alpha_D` | `-2.5e-5` | Doppler coefficient (typical -1..-4 pcm/K) | A-NEU-04 |
| `Reactor.Data.Feedbacks` | `alpha_M` | `-2.0e-4` | Moderator coefficient (typical -10..-40 pcm/K hot) | A-NEU-04 |
| `Reactor.Data.Feedbacks` | `Tf_rif` | `568.15 + 350` | Reference mean fuel temperature | A-NEU-04 |
| `Reactor.Data.Feedbacks` | `dopplerRadice` | `false` | true: Doppler proportional to sqrt(Tf) (resonance broadening), with slope alpha_D at Tf_rif; false: linear | A-NEU-04 |
| `Reactor.Data.Feedbacks` | `Tm_rif` | `568.15` | Reference mean moderator temperature | A-NEU-04 |
| `Reactor.Data.Kinetics` | `nGruppi` | `(modifier)` | Number of precursor groups | A-NEU-02 |
| `Reactor.Data.Kinetics` | `beta` | `(modifier)` | Total delayed-neutron fraction (effective beta) | A-NEU-02 |
| `Reactor.Data.Kinetics` | `a` | `(modifier)` | Relative group fractions (sum = 1) | A-NEU-02 |
| `Reactor.Data.Kinetics` | `lambda` | `(modifier)` | Precursor decay constants | A-NEU-02 |
| `Reactor.Data.Kinetics` | `Lambda` | `(modifier)` | Prompt neutron generation time | A-NEU-02 |
| `Reactor.Data.Rods` | `W_tot` | `0.08` | Total integral worth of the rods (8000 pcm; typical PWR 7..10%) | A-NEU-07 |
| `Reactor.Data.Rods` | `v_max` | `1/300` | Maximum normal speed (full stroke in 300 s) | A-NEU-07 |
| `Reactor.Data.Rods` | `v_scram` | `1/2.5` | Insertion speed on scram (full stroke in 2.5 s) | A-NEU-07 |
| `Reactor.Data.Rods` | `ritardo_scram` | `0.2` | Delay between scram signal and start of the fall (release) | A-NEU-07 |
| `Reactor.Data.Rods` | `banda` | `0.005` | Proportional band of the positioner (avoids oscillations) | A-NEU-07 |
| `Reactor.Data.Samarium` | `gamma_Pm` | `0.0113` | Cumulative fission yield of the mass-149 chain (thermal U-235) | A-NEU-06 |
| `Reactor.Data.Samarium` | `lambda_Pm` | `Modelica.Math.log(2)/(53.1*3600)` | Pm-149, half-life 53.1 h | A-NEU-06 |
| `Reactor.Data.Samarium` | `sigma_Sm` | `4.08e-24` | Sm-149 absorption in a thermal spectrum (40 800 barn); Sm-149 is stable | A-NEU-06 |
| `Reactor.Data.U235_1group` | `nGruppi` | `1` | modifier of the extended record | A-NEU-02 |
| `Reactor.Data.U235_1group` | `beta` | `0.0065` | modifier of the extended record | A-NEU-02 |
| `Reactor.Data.U235_1group` | `a` | `{1}` | modifier of the extended record | A-NEU-02 |
| `Reactor.Data.U235_1group` | `lambda` | `{0.07672}` | 1/(sum(a_i/lambda_i)) with the 6 Keepin groups | A-NEU-02 |
| `Reactor.Data.U235_1group` | `Lambda` | `2e-5` | modifier of the extended record | A-NEU-02 |
| `Reactor.Data.U235_6groups` | `nGruppi` | `6` | modifier of the extended record | A-NEU-02 |
| `Reactor.Data.U235_6groups` | `beta` | `0.0065` | Keepin, U-235 thermal fission (effective beta assumed equal) | A-NEU-02 |
| `Reactor.Data.U235_6groups` | `a` | `{0.033, 0.219, 0.196, 0.395, 0.115, 0.042}` | Keepin 1965 | A-NEU-02 |
| `Reactor.Data.U235_6groups` | `lambda` | `{0.0124, 0.0305, 0.111, 0.301, 1.14, 3.01}` | Keepin 1965 [1/s] | A-NEU-02 |
| `Reactor.Data.U235_6groups` | `Lambda` | `2e-5` | Assumption: typical PWR value, 1e-5..3e-5 s | A-NEU-02 |
| `Reactor.Data.Xenon` | `gamma_I` | `0.0639` | Cumulative fission yield of I-135 (thermal U-235) | A-NEU-06 |
| `Reactor.Data.Xenon` | `gamma_X` | `0.00237` | Direct fission yield of Xe-135 (thermal U-235) | A-NEU-06 |
| `Reactor.Data.Xenon` | `lambda_I` | `Modelica.Math.log(2)/(6.57*3600)` | I-135, half-life 6.57 h | A-NEU-06 |
| `Reactor.Data.Xenon` | `lambda_X` | `Modelica.Math.log(2)/(9.14*3600)` | Xe-135, half-life 9.14 h | A-NEU-06 |
| `Reactor.Data.Xenon` | `sigma_X` | `2.65e-22` | Xe-135 absorption in a thermal spectrum (2.65e6 barn) | A-NEU-06 |
| `Reactor.Data.Xenon` | `nu` | `2.43` | Neutrons per fission (thermal U-235) | A-NEU-06 |
| `Reactor.Data.Xenon` | `Sigma_f` | `5` | Macroscopic fission cross section of the homogenised core (assumption; does not affect the equilibrium worth) | A-NEU-06 |
| `Reactor.Data.Xenon` | `phi_nom` | `3e17` | Mean thermal flux at nominal power (assumption: 3e13 n/cm2/s) | A-NEU-06 |
| `Secondary.Data.Secondary` | `m_vapore` | `42` | Steam flow of one TG | A-DP-04 |
| `Secondary.Data.Secondary` | `p_vapore` | `5.47e6` | Steam pressure at the SGs (PrimarioConGV) | A-DP-04 |
| `Secondary.Data.Secondary` | `surriscaldamento` | `0` | Steam superheat at the SGs used for the design point of the cycle (0: saturated steam, two-loop reference; iPWR: 25 K design value, SecondarioIPWR) | A-SEC-07 |
| `Secondary.Data.Secondary` | `p_ammissione` | `5.3e6` | Pressure in the steam chest (downstream of the valve) | A-SEC-02 |
| `Secondary.Data.Secondary` | `p_separatore` | `0.5e6` | HP exhaust, moisture separator and extraction to the feedwater heater | A-SEC-02 |
| `Secondary.Data.Secondary` | `p_spillamento` | `0.2e6` | LP extraction to the deaerator | A-SEC-02 |
| `Secondary.Data.Secondary` | `p_condensatore` | `7e3` | Condenser | A-SEC-02 |
| `Secondary.Data.Secondary` | `m_AP` | `42` | HP section | A-SEC-02 |
| `Secondary.Data.Secondary` | `m_BP1` | `34.2` | First LP section (after separator and extraction to the feedwater heater) | A-SEC-02 |
| `Secondary.Data.Secondary` | `m_BP2` | `29.9` | Second LP section (after the extraction to the deaerator) | A-SEC-02 |
| `Secondary.Data.Secondary` | `eta_turbina` | `0.87` | Dry isentropic efficiency | A-SEC-01 |
| `Secondary.Data.Secondary` | `V_cassa` | `2` | Steam chest | A-SEC-02 |
| `Secondary.Data.Secondary` | `V_separatore` | `6` | Moisture separator | A-SEC-02 |
| `Secondary.Data.Secondary` | `A_separatore` | `2` | Separator cross section | A-SEC-02 |
| `Secondary.Data.Secondary` | `V_spillamento` | `8` | LP crossover with the extraction | A-SEC-02 |
| `Secondary.Data.Secondary` | `V_degasatore` | `30` | Deaerator (feedwater tank) | A-SEC-03 |
| `Secondary.Data.Secondary` | `A_degasatore` | `12` | Deaerator cross section | A-SEC-03 |
| `Secondary.Data.Secondary` | `livello_degasatore` | `1.2` | Nominal deaerator level | A-SEC-03 |
| `Secondary.Data.Secondary` | `V_condensatore` | `60` | Condenser (shell and hotwell) | A-SEC-02 |
| `Secondary.Data.Secondary` | `A_condensatore` | `12` | Hotwell cross section | A-SEC-02 |
| `Secondary.Data.Secondary` | `livello_condensatore` | `0.6` | Nominal hotwell level | A-SEC-02 |
| `Secondary.Data.Secondary` | `V_preriscaldatore` | `3` | Feedwater-heater shell | A-SEC-02 |
| `Secondary.Data.Secondary` | `A_preriscaldatore` | `1.5` | Cross section of the feedwater-heater shell | A-SEC-02 |
| `Secondary.Data.Secondary` | `Kv_ammissione` | `785` | Admission valve: 42 kg/s with about 0.17 MPa at 90 % opening | A-SEC-02 |
| `Secondary.Data.Secondary` | `Kv_preriscaldatore` | `300` | Extraction to the feedwater heater (orifice) | A-SEC-02 |
| `Secondary.Data.Secondary` | `Kv_degasatore` | `1100` | Extraction to the deaerator (orifice) | A-SEC-02 |
| `Secondary.Data.Secondary` | `Kv_condensa` | `150` | Condensate valve (deaerator level) | A-SEC-02 |
| `Secondary.Data.Secondary` | `Kv_alimento` | `100` | Feedwater valve (steam flow) | A-SEC-02 |
| `Secondary.Data.Secondary` | `Kv_bypass` | `105` | Bypass to the condenser: about 17 kg/s (40 %) at critical flow from 5.5 MPa | A-CTL-04 |
| `Secondary.Data.Secondary` | `dp_pompa_condensa` | `0.5e6` | Extraction pump | A-SEC-04 |
| `Secondary.Data.Secondary` | `dp_pompa_alimento` | `6.2e6` | Feed pump | A-SEC-04 |
| `Secondary.Data.Secondary` | `A_tubi_preriscaldatore` | `0.02` | Flow area of the tubes | A-SEC-02 |
| `Secondary.Data.Secondary` | `L_tubi_preriscaldatore` | `10` | Length of the tubes | A-SEC-02 |
| `Secondary.Data.Secondary` | `D_tubi_preriscaldatore` | `0.015` | Inner diameter of the tubes | A-SEC-02 |
| `Secondary.Data.Secondary` | `alpha_preriscaldatore` | `5000` | Overall coefficient (water side dominant) | A-SEC-03 |
| `Secondary.Data.Secondary` | `UA_condensatore` | `6.6e6` | Condenser conductance: 7 kPa with the sea at 25 °C | A-DP-05 |
| `Secondary.Data.Secondary` | `m_mare` | `1950` | Sea-water flow | A-DP-05 |
| `Secondary.Data.Secondary` | `T_mare` | `298.15` | Sea temperature | A-DP-05 |
| `Secondary.Data.SecondaryIPWR` | `p_vapore` | `5.5e6` | modifier of the extended record | A-SEC-07 |
| `Secondary.Data.SecondaryIPWR` | `surriscaldamento` | `25` | modifier of the extended record | A-SEC-07 |
| `Secondary.Data.SecondaryIPWR` | `m_vapore` | `39.6` | modifier of the extended record | A-SEC-07 |
| `Secondary.Data.SecondaryIPWR` | `m_AP` | `39.6` | modifier of the extended record | A-SEC-07 |
| `Secondary.Data.SecondaryIPWR` | `m_BP1` | `33.0` | modifier of the extended record | A-SEC-07 |
| `Secondary.Data.SecondaryIPWR` | `m_BP2` | `28.9` | modifier of the extended record | A-SEC-07 |
| `Secondary.Data.SecondaryIPWR` | `Kv_bypass` | `158` | modifier of the extended record | A-CTL-04 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `Q_nom` | `90e6` | Nominal power of one module (half of the reactor) | A-ARC-09 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `p_vapore` | `5.5e6` | Steam pressure at the outlet | A-ARC-09 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `T_alimento` | `414.85` | Feedwater at 141.7 °C (cycle of the two-loop PWR, S-01) | A-DP-04 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `m_vapore` | `39.6` | Steam flow: Q_nom/(h(5.5 MPa, 295 °C) - h(141.7 °C)) = 90 MW/2.27 MJ/kg | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `m_primario` | `560` | Primary flow over the module (half of 1120 kg/s) | A-DP-02 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `N_tubi` | `420` | Number of tubes: G about 690 kg/m2s at the nominal flow (IRIS: 656 tubes for 125 MW) | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `D_i` | `0.0132` | Inner diameter (IRIS: 17.46 x 2.1 mm) | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `s_tubo` | `2.1e-3` | Wall thickness | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `L_tubo` | `52` | Length of a tube: tuned with TestGeneratoreVaporeElicoidale (44 m: 87.3 MW and 3 K of superheat; 52 m: 90.8 MW and 26 K with 20 finite-volume nodes, 35.4 K with 80, about 37.4 K in the Richardson limit, G-12). Longer than IRIS (about 32 m) because the hot leg is at 310 °C instead of 330: less temperature difference in the post-dryout | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `D_spira` | `1.1` | Mean coil diameter (IRIS: from 0.64 to 1.62 m) | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `H` | `8` | Height of the bundle (difference in elevation between feedwater inlet and steam outlet) | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `x_dryout` | `0.85` | Dryout quality (ASSUMPTIONS A-TH-14) | A-TH-14 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `lambda_tubo` | `16` | Conductivity of Inconel 690 | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `rho_tubo` | `8190` | Density of Inconel 690 | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `c_tubo` | `450` | Specific heat of Inconel 690 | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `A_tubi` | `N_tubi*Modelica.Constants.pi*D_i^2/4` | Flow area of the tubes | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `A_parete` | `N_tubi*Modelica.Constants.pi*(D_i + s_tubo)*L_tubo` | Mean area of the tube wall | A-SG-07 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `A_primario` | `0.5` | Flow area of the primary in the bundle (about 1.5 m/s) | A-SG-08 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `D_h_primario` | `0.025` | Hydraulic diameter of the bundle: 4 (p^2 - pi D_e^2/4)/(pi D_e) with pitch 1.4 D_e | A-SG-08 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `dp_primario` | `50e3` | Nominal pressure drop of the primary in the bundle (assumption) | A-SG-08 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `h_tubi_regime` | `{880476, 1044615, 1141314, 1204882, 1273564, 1348939, 1431777,` |  | A-NUM-09 |
| `SteamGenerator.Data.HelicalSteamGenerator` | `T_parete_regime` | `{521.53, 538.48, 548.29, 553.31, 553.61, 553.80, 553.99, 554.21, 554.47,` |  | A-NUM-09 |
| `SteamGenerator.Data.PRHRS` | `Q_nom` | `0.02*180e6` | Capacity of one train (one per SG module): 2 % of the nominal power, 4 % in all as the 4 trains of 1 % of SMART (REF-32, status A: assumption A-SG-09) | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `t_ritardo` | `5` | Delay between signal (scram) and opening of the PRHRS valves with closure of main steam and feedwater (SMART-ITL, REF-31) | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `T_valvole` | `2` | Stroke time constant of the valves | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `z_hx_alto` | `18` | Steam inlet into the heat exchanger (10 m above the SG outlet) | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `z_hx_basso` | `14` | Condensate outlet from the heat exchanger | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `N_tubi` | `40` | Vertical tubes of the heat exchanger | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `D_i` | `0.021` | Inner diameter of the tubes | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `L_tubi` | `4` | Length of the tubes (z_hx_alto - z_hx_basso) | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `alpha_interno` | `1e4` | Tube-side coefficient (film condensation), constant | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `alpha_esterno` | `2000` | Wall-tank coefficient (natural convection and subcooled boiling), wall included: U about 1.7 kW/m2K | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `A_scambio` | `N_tubi*Modelica.Constants.pi*D_i*L_tubi` | Heat transfer area (about 10.6 m2) | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `V_vasca` | `100` | Tank water per train | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `T_vasca` | `313.15` | Initial tank temperature (40 °C) | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `D_vapore` | `0.1` | Diameter of the steam line (SG -> heat exchanger) | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `D_ritorno` | `0.05` | Diameter of the condensate return line (heat exchanger -> SG inlet) | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `m_flow_nom` | `1.5` | Design flow: Q_nom / (h of saturated steam at 5 MPa - h of water at 60 °C) = 3.6 MW / 2.5 MJ/kg | A-SG-09 |
| `SteamGenerator.Data.PRHRS` | `dp_nom` | `1e4` | Pressure drops of the whole circuit at the design flow (small) | A-SG-09 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `Q_nom` | `90e6` | Nominal power (half of the reactor) | A-DP-04 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `p_nom` | `5.5e6` | Steam pressure | A-DP-04 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `m_vapore_nom` | `42` | Steam flow (feedwater at 140 °C) | A-DP-04 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `T_alimento` | `413.15` | Feedwater temperature | A-DP-04 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `N_tubi` | `750` | Number of U-tubes | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `D_i` | `0.015` | Inner diameter | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `s_tubo` | `1e-3` | Wall thickness | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `L_tubo` | `14` | Length of a tube (two legs of 7 m, bend included) | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `lambda_tubo` | `16` | Conductivity of Inconel 690 | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `rho_tubo` | `8190` | Density of Inconel 690 | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `c_tubo` | `450` | Specific heat of Inconel 690 | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `A_parete` | `N_tubi*Modelica.Constants.pi*(D_i + s_tubo)*L_tubo` | Mean area of the tube wall | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `A_esterna` | `N_tubi*Modelica.Constants.pi*(D_i + 2*s_tubo)*L_tubo` | Outer area of the tubes (boiling side) | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `V_riser` | `4` | Riser volume (tube bundle, tubes excluded) | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `V_downcomer` | `2` | Volume of the annular downcomer | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `A_downcomer` | `0.25` | Downcomer cross section | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `V_duomo` | `10` | Dome volume (separators and dryers) | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `A_duomo` | `3` | Dome cross section at the normal level | A-SG-05 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `livello_nom` | `1.5` | Nominal level in the dome (water + bubbles below the free surface) | A-CTL-03 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `k_circolazione` | `292` | Friction coefficient of the recirculation: circulation ratio 4 at nominal power (assumption) | A-SG-03 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `V_sd0` | `7.7` | Åström-Bell parameter: at steady state V_sd = V_sd0 - T_d q_cd/rho_s, with q_cd = (h_w - h_f)/h_c q_f = 15.6 kg/s of steam condensed by the feedwater; 7.7 m3 gives about 1 m3 of bubbles below the free surface | A-SG-02 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `q_vapore_riser_nom` | `56.5` | Steam produced in the riser at nominal power (x q_dc = 0.33 x 171 kg/s): V_sd0 refers to this value | A-SG-02 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `T_d` | `12` | Residence time of the steam in the dome (Åström-Bell) | A-SG-01 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `beta` | `0.3` | Coefficient of the steam flow through the free surface (Åström-Bell) | A-SG-01 |
| `SteamGenerator.Data.UTubeSteamGenerator` | `C_metallo` | `2e7` | Heat capacity of the shell (about 40 t of steel), at saturation | A-SG-05 |
<!-- PARAMETRI:fine -->
