# Nuclear and material data of SeaCore: provenance

Where every nuclear constant and material property of the library comes from, the value in the code, the value of
the source, the difference and what it affects. The parameters themselves are indexed in
[`ASSUMPTIONS.md`](ASSUMPTIONS.md) (appendix) and the sources in [`REFERENCES.md`](REFERENCES.md). Status of each source
in the tables: **R** read in this project, **A** only an abstract or a search summary, **C** standard reference cited from knowledge.
**⚠ no source** marks a value that is a hypothesis without a source yet. Checked on 2026-12-03.

**What the library does not contain.** SeaCore has no cross-section library, no burnup and no spatial neutronics:
the core is point kinetics with lumped feedback coefficients (A-NEU-01, -04), and the fuel is one thermal node defined
by a temperature difference and a time constant (A-COR-01, -02), with no UO₂, gap or cladding property. The only
microscopic nuclear data are those of the xenon and samarium chains (one-group, thermal), the delayed-neutron groups
and the decay-heat groups.

## 1. Summary

| Data | Code | Source | Status | Agreement |
|---|---|---|---|---|
| Delayed neutrons, 6 groups U-235 (λ_i, a_i) | Keepin | REF-01 checked on REF-45 | R | identical |
| β | 0.0065 | Keepin Σβ_i = 0.00641 (REF-45) | R | rounded up by 1.4 % |
| Λ | 2e-5 s | — | ⚠ | hypothesis ("typical PWR 1e-5…3e-5 s") |
| Decay heat, 11 groups | RELAP4 fit of Shure's data | REF-46 | R | identical constants |
| Half-lives I-135, Xe-135, Pm-149 | 6.57 h, 9.14 h, 53.1 h | NUBASE2020/ENSDF via REF-138 | R | within 0.15 % |
| Yields γ_I, γ_X | 0.0639, 0.00237 | JEFF-3.1.1 via REF-138 | R | within 0.4 % |
| Yield γ_Pm | 0.0113 | JEFF-3.1.1 via REF-138: 0.01053 | R | **code 7.3 % higher** |
| σ_a Xe-135 | 2.65e6 b | JENDL-3.2, 2200 m/s: 2.648e6 b (REF-139) | R | within 0.1 % |
| σ_a Sm-149 | 40 800 b | JENDL-3.2, 2200 m/s: 40 150 b (REF-139) | R | **code 1.6 % higher** |
| ν (thermal U-235) | 2.43 | 2.425(11) (neutron standards 2017, REF-141) | R | +0.2 %, within the uncertainty |
| Σ_f, φ_nom | 5 m⁻¹, 3e17 m⁻²s⁻¹ | — | ⚠ | hypothesis; no effect on the equilibrium worths |
| Doppler, moderator coefficients | −2.5, −20 pcm/K | — | ⚠ | hypothesis ("typical ranges") |
| Rod worth | 8000 pcm | — | ⚠ | hypothesis |
| Rod speeds | full stroke 300 s; scram 0.2 + 2.5 s | IRIS CRDM: 280 s, scram 1.4 s (REF-143) | R | normal speed 7 % slower; scram 1.9 times slower (conservative) |
| Fuel ΔT, τ; direct moderator heating | 350 K, 5 s; 2.6 % | — | ⚠ | hypothesis |
| Inconel 690 (SG tubes) | λ 16, ρ 8190, c 450 | REF-140 | R | ρ exact; c is the 25 °C value (−14 % at 300 °C); λ is the 230 °C value |
| Water and steam | IAPWS-IF97 | REF-15 | R | standard, as implemented in the MSL |
| Sea water c_p | 4000 J/kg K | 4001 J/kg K at 25 °C, 35 g/kg (REF-142) | R | identical |

## 2. Point kinetics — `Reactor.Data.U235_6groups`, `U235_1group` (A-NEU-02, A-NEU-03)

| Group | λ_i [1/s] code | a_i code | Source |
|---|---|---|---|
| 1 | 0.0124 | 0.033 | Keepin 1965 (REF-01, C), values checked on Table II of REF-45 (R) |
| 2 | 0.0305 | 0.219 | same |
| 3 | 0.111 | 0.196 | same |
| 4 | 0.301 | 0.395 | same |
| 5 | 1.14 | 0.115 | same |
| 6 | 3.01 | 0.042 | same |

* β = 0.0065: Keepin's total for thermal fission of U-235, rounded; the sum of the six β_i of REF-45 is 0.00641.
  β_eff = β (no importance weighting): a simplification of A-NEU-02. The kinetics tests (V-01) compare with the exact
  solution of the same equations, so they do not depend on the rounding; the reactivities of the scenarios in dollars do
  (1.4 %).
* `U235_1group`: λ = 0.07672 1/s = 1/Σ(a_i/λ_i) of the six groups (derived in the code, checked: Σ a_i/λ_i = 13.03 s).
* Λ = 2e-5 s: **⚠ no source**, hypothesis inside the 1e-5…3e-5 s range of PWRs. Candidates: reactor-physics textbooks
  (Lamarsh, Duderstadt–Hamilton), PWR safety analysis reports. For comparison, TANDEM's E-SMR uses 17.74 µs (6 groups)
  and 15.67 µs (8 groups) (REF-136, §10).

## 3. Decay heat — `Reactor.Data.ANS73_11groups` (A-NEU-05)

The 11 energy fractions E_j and decay constants λ_j are the RELAP4 fit of K. Shure's data (WAPD-BT-24, 1961), checked
identical on Table IV of REF-46 (R); REF-46 describes them as similar to the proposed ANS-5.1 standard of 1971/1973
(REF-02, C, not read), which is why the docs call them "ANS-1973". Infinite irradiation before shutdown. Values in the
appendix of `ASSUMPTIONS.md`.

## 4. Fission-product poisons — `Reactor.Data.Xenon`, `Reactor.Data.Samarium` (A-NEU-06, A-MAT-05)

Evaluated values from the IAEA LiveChart API (REF-138), extracted on 2026-12-03: half-lives from NUBASE2020/ENSDF,
thermal fission yields of U-235 from the evaluated library of the API (the guide lists JEFF-3.1.1 as its only evaluated
library). Cross sections at 2200 m/s from the JENDL-3.2 tables of JAEA (REF-139). Uncertainties in brackets on the last
digits.

| Parameter | Code | Evaluated | Difference | Note |
|---|---|---|---|---|
| T½ I-135 (`lambda_I`) | 6.57 h | 6.58(3) h | −0.15 % | within the uncertainty |
| T½ Xe-135 (`lambda_X`) | 9.14 h | 9.14(2) h | 0 | |
| T½ Pm-149 (`lambda_Pm`) | 53.1 h | 53.08(9) h | +0.04 % | Sm-149 stable |
| γ I-135, cumulative (`gamma_I`) | 0.0639 | 0.06385(219) | +0.08 % | |
| γ Xe-135, independent (`gamma_X`) | 0.00237 | 0.00069(24) ground state + 0.00167(57) isomer = 0.00236 | +0.4 % | Xe-135m decays to the ground state, so the code value is the sum of both |
| γ mass 149, cumulative at Pm-149 (`gamma_Pm`) | 0.0113 | 0.01053(21) | **+7.3 %** | the code value is the older textbook figure |
| σ_a Xe-135 (`sigma_X`) | 2.65e6 b | 2.648e6 b (Maxwellian average 2.732e6 b) | +0.1 % | |
| σ_a Sm-149 (`sigma_Sm`) | 40 800 b | 40 150 b (Maxwellian average 60 230 b) | **+1.6 %** | Sm-149 has a resonance at 0.1 eV: the one-group value depends on the spectrum |
| ν, thermal U-235 (`nu`) | 2.43 | 2.425(11) | +0.2 % | REF-141, neutron standards 2017 (2006 evaluation: 2.4355) |
| Σ_f (`Sigma_f`) | 5 m⁻¹ | — | — | ⚠ hypothesis of the homogenised core |
| φ_nom (`phi_nom`) | 3e17 m⁻²s⁻¹ | — | — | ⚠ hypothesis (3e13 n/cm²s) |

**Effect of the differences.**
* Xenon: all its constants agree with the evaluations within their uncertainties. The equilibrium worth
  −(γ_I + γ_X)/ν · σφ/(λ_X + σφ) depends on φ_nom, which is a hypothesis.
* Samarium:
  * the equilibrium worth −γ_Pm/ν does not depend on the flux or on σ_Sm. With the code value it is −465 pcm; with
    JEFF-3.1.1 it would be −433 pcm;
  * σ_Sm only sets the build-up time;
  * samarium is off in the plant scenarios (A-NEU-06). It acts only in its bench (`TestSamarium`, `CoreSamarium`, V-04),
    whose test compares the model with the exact solution of the same equations. The verification therefore holds
    whatever the data; only the absolute worth in the notebook (V-04) is 7 % too strong.
* **To decide:** align `gamma_Pm` to 0.01053, and `sigma_Sm` to the 2200 m/s value or to a spectrum-averaged value. This
  changes V-04 and the poison figure of `01_component_verification`, and no plant result.

## 5. Reactivity feedback and rods — `Reactor.Data.Feedbacks`, `Reactor.Data.Rods` (A-NEU-04, A-NEU-07, A-NEU-09)

| Parameter | Code | Status |
|---|---|---|
| Doppler `alpha_D` | −2.5 pcm/K on the mean fuel temperature, reference 645 °C (`Tf_rif` = 918.15 K); option √T with the same slope at the reference | ⚠ hypothesis, "typical −1…−4 pcm/K" |
| Moderator `alpha_M` | −20 pcm/K on the mean coolant temperature, reference 295 °C | ⚠ hypothesis, "typical −10…−40 pcm/K hot" |
| Rod worth `W_tot` | 8000 pcm, S-curve | ⚠ hypothesis, "typical 7…10 %" |
| Rod speeds | full stroke 300 s; scram 0.2 s delay + 2.5 s | IRIS in-vessel CRDM (REF-143, R): stroke 1400 mm at 300 mm/min, i.e. 280 s; scram 1.4 s. The SeaCore scram is slower, which is conservative |
| Neutron source `S` (iPWR ship only) | 1.65e-3 1/s | numerical floor (A-NEU-09), not a physical source strength |

Candidate sources: PWR safety analysis reports and design-control documents (moderator and Doppler coefficients, rod
worth, scram time, e.g. NuScale or SMART), and reactor-physics textbooks. For comparison, the E-SMR of TANDEM uses −2 pcm/K
and −60 pcm/K (REF-136).

## 6. Core thermal — `Reactor.Data.Core` (A-COR-02…-04)

The fuel has no material data. It is defined by:
* the fuel-to-coolant temperature difference at nominal power, ΔT = 350 K (`dT_comb_nom`), which gives
  UA = P/ΔT;
* the time constant τ = 5 s (`tau_comb`), which gives C = τ·UA ≈ 2.6 MJ/K at 180 MW.

Both are **⚠ hypotheses** ("typical PWR"). The other core values are also hypotheses:
* direct moderator heating, f = 2.6 % ("2–3 % in PWRs");
* the cosine axial shape with a 0.1 m extrapolation distance (A-COR-04).

**Check against TANDEM** (V-23). The cross-check with TANDEM (REF-136) gives an order-of-magnitude check of these
values:
* the E-SMR fuel of TANDEM has temperature-dependent UO₂, helium-gap and M5 laws, 21 393 kg of UO₂ and 4441 kg of M5;
* its lumped equivalent is UA = 1.37 MW/K and C = 7.8 MJ/K at 540 MW, that is ΔT = 393 K and τ ≈ 5.7 s.

These are the same order as the SeaCore hypotheses. They are TANDEM's data for another core, so they are not a
source for the SeaCore values.

**Secant conductance** (A-COR-02). UA = P/ΔT at the nominal point is a secant: the lumped fuel is a straight line
ΔT = P/UA from zero through the nominal point. The TANDEM rod is not a straight line: its conductivities fall with
temperature, so ΔT grows faster than P. Between its steady states at n = 1 and n = 1.175 the differential resistance is
8.284e-7 K/W, 1.137 times the secant 7.284e-7 K/W. With the secant UA the lumped fuel under-predicts the change of fuel
temperature in a transient by about 12 %, and the Doppler with it; with the differential UA the changes are right and
the nominal fuel temperature is 54 K too high (1033 against 979 K), a constant Doppler offset that the initial
reactivity absorbs. The ship core uses the secant definition; the size of the effect on its scenarios is not known
(no rod data for that core).

## 7. Structural materials

| Where | Parameter | Code | Source value (REF-140, Special Metals SMC-079, R) | Note |
|---|---|---|---|---|
| SG tubes, Inconel 690 (`HelicalSteamGenerator`, `UTubeSteamGenerator`) | `rho_tubo` | 8190 kg/m³ | 8.19 Mg/m³ | exact |
| same | `c_tubo` | 450 J/kg K | 450 at 25 °C (calculated); 525 at 300 °C | **14 % low at the operating temperature**: the tube-wall heat capacity is underestimated |
| same | `lambda_tubo` | 16 W/m K | 15.4 at 200 °C, 17.3 at 300 °C | the code value corresponds to about 230 °C; at 300 °C the wall resistance is 8 % lower |
| U-tube SG shell (reference plant) | `C_metallo` | 2e7 J/K | — | ⚠ hypothesis: "about 40 t of steel" at 500 J/kg K |

**Effect of the differences.** The wall resistance of the 13.2 × 2.1 mm tube is small next to the film resistances,
and the tube-wall heat capacity is small next to the water inventory. The effect on the results is expected to be
small but has not been quantified. **To decide:** use the values at 300 °C (c = 525, λ = 17.3) and rerun the SG tests
and the scenario data.

## 8. Fluids

* Water and steam: IAPWS-IF97 (REF-15, R), as `Modelica.Media.Water.StandardWater` of the MSL 4.0.0 (A-FLU-01). The
  inconsistency of ~1e-4 near the critical point is a property of the formulation (A-FLU-02).
* Sea water in the condenser: constant c_p = 4000 J/kg K (`SeawaterCooling.cp`, A-FLU-04). Eq. 9 of Sharqawy, Lienhard
  and Zubair (REF-142, R) gives 4001 J/kg K at 25 °C (the sea temperature of the model) and 35 g/kg.

## 9. Data of the TANDEM benches (not SeaCore defaults)

The benches of `scripts/confronto_tandem/` (V-23, A-VAL-06) use the E-SMR data of TANDEM v1.1 (REF-136, R), copied so
that the two libraries solve the same problems:
* 6 and 8 delayed-neutron groups (β = 605.33 and 717.962 pcm, Λ = 17.74 and 15.6672 µs);
* xenon with σ_X = 2.71e-22 m², ν = 2.46261 and Σ_f = 63.126 m⁻¹, and 202.509 MeV per fission;
* Doppler −2 pcm/K and moderator −60 pcm/K;
* UO₂ and M5 masses and heat capacities;
* plate wall of the compact SG with λ = 15.1 W/m K and c = 487.18 J/kg K.

Their provenance is TANDEM's (its `Data` packages), not checked against evaluations. They are not used by any SeaCore
model outside the benches.

## 10. Open items

1. `gamma_Pm`, `sigma_Sm`: align to the evaluations (§4).
2. `c_tubo`, `lambda_tubo`: values at the operating temperature (§7).
3. Hypotheses still without a source:
   * Λ;
   * α_D, α_M;
   * rod worth;
   * fuel ΔT and τ;
   * direct heating;
   * axial extrapolation;
   * shell heat capacity.

   For a paper they are declared as hypotheses (A-VAL-02), or closed with a design document of a comparable plant.
