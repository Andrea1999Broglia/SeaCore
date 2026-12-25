within SeaCoreTP.ThermalHydraulics.Examples;
model BenchmarkSIETFriction
  "Friction of the ThermoPower two-phase pipe (Colebrook homogeneous, with and without the Ito factor) in the SIET helical tube, against the adiabatic measurements"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  // Geometry of the SIET tube (REF-41, Table 2.1): inner diameter 12.53 mm, coil of 1.0 m (as SeaCore BenchmarkSIETFriction)
  parameter SI.Diameter D = 0.01253 "Inner diameter";
  parameter SI.Diameter D_spira = 1.0 "Coil diameter";
  parameter SI.Area A = Modelica.Constants.pi*D^2/4 "Flow area";
  parameter SI.Length rugosita = 1.5e-6 "Absolute roughness, as the SG module (A-TP-SG-01)";
  // Conditions of the adiabatic tests (REF-41, figures 2.10-2.12): 3 mass fluxes x 3 pressures
  parameter Real G[9](each unit="kg/(m2.s)") = {200, 200, 200, 400, 400, 400, 600, 600, 600} "Mass flux";
  parameter SI.AbsolutePressure p[9] = {3e6, 4e6, 6e6, 3e6, 4e6, 6e6, 3e6, 4e6, 6e6} "Pressure";

  Real x(unit="1") = time "Equilibrium quality (time acts as the quality, from 0.02 to 1)";
  Medium.SaturationProperties sat[9] = {Medium.setSat_p(p[i]) for i in 1:9};
  SI.Density d_l[9] = {Medium.bubbleDensity(sat[i]) for i in 1:9};
  SI.Density d_v[9] = {Medium.dewDensity(sat[i]) for i in 1:9};
  SI.DynamicViscosity mu_l[9] = {Medium.dynamicViscosity(Medium.setBubbleState(sat[i])) for i in 1:9};
  SI.DynamicViscosity mu_v[9] = {Medium.dynamicViscosity(Medium.setDewState(sat[i])) for i in 1:9};
  SI.Density d_hom[9] = {1/(x/d_v[i] + (1 - x)/d_l[i]) for i in 1:9} "Homogeneous density";
  // Kfc of the SG module variant SC: Ito at the liquid-only Reynolds number, constant along the tube (A-TP-SG-03)
  Real k_ito[9](each unit="1") = {SeaCore.ThermalHydraulics.Correlations.helicalFrictionFactor(G[i]*D/mu_l[i], D, D_spira)
    for i in 1:9} "Ito factor at the liquid-only Reynolds number";
  // Fanning factor of Flow1DFV2ph (FFtype = Colebrook, two-phase branch) and dp/dz = 2 Cf G^2/(rho D), as Kf w^2 vbar / l
  Real Cf[9](each unit="1") = {ThermoPower.Water.f_colebrook_2ph(G[i]*A, D/A, rugosita/D, mu_l[i], mu_v[i], x)
    for i in 1:9} "Fanning friction factor, Colebrook with the homogeneous (McAdams) viscosity";
  Real dpdz_tp[9](each unit="Pa/m") = {2*Cf[i]*G[i]^2/(d_hom[i]*D) for i in 1:9}
    "Friction gradient of the ThermoPower pipe (homogeneous, Kfc = 1)";
  Real dpdz_tp_ito[9](each unit="Pa/m") = {k_ito[i]*dpdz_tp[i] for i in 1:9}
    "Same with Kfc = Ito factor (SG module variant SC)";
  // Single phase (REF-41, figure 2.9: water at 20-25 °C, Re 1500-35000): time also acts as Re/30000
  Real Re_1f(unit="1") = 30000*time "Single-phase Reynolds number";
  Real f_1f(unit="1") = 4*ThermoPower.Water.f_colebrook(Re_1f*1e-3*A/D, D/A, rugosita/D, 1e-3)
    "Darcy factor of the ThermoPower pipe (Colebrook, 4 x Fanning; viscosity 1e-3 Pa s only sets Re)";
  Real f_1f_ito(unit="1") = f_1f*SeaCore.ThermalHydraulics.Correlations.helicalFrictionFactor(Re_1f, D, D_spira)
    "Same multiplied by the Ito factor at the local Reynolds number";

  annotation (experiment(StartTime=0.02, StopTime=1, Tolerance=1e-8, Interval=0.005),
    Documentation(info="<html>
<p>Phase F4 of SeaCoreTP: the friction of the ThermoPower 3.2 two-phase pipe <code>Water.Flow1DFV2ph</code> used in the
SG module (<code>FFtype = Colebrook</code>: in two phase the Fanning factor <code>f_colebrook_2ph</code> with the
homogeneous viscosity, times the homogeneous specific volume; correction <code>Kfc</code>), evaluated with the ThermoPower
functions in the geometry of the SIET helical tube at the conditions of the adiabatic tests of REF-41, as the SeaCore bench
<code>SeaCore.ThermalHydraulics.Examples.BenchmarkSIETFriction</code>. <code>dpdz_tp</code>: default module
(<code>Kfc = 1</code>); <code>dpdz_tp_ito</code>: variant SC (<code>Kfc</code> = Ito factor at the liquid-only Reynolds
number). The comparison is in <code>scripts/test_tp_benchmark_siet.py</code>.</p>
</html>"));
end BenchmarkSIETFriction;
