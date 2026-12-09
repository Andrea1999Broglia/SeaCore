within SeaCore.ThermalHydraulics.Examples;
model BenchmarkSIETFriction "Two-phase friction gradient in the SIET helical tube (MSL Friedel + Ito) to compare with the adiabatic measurements"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  // Geometry of the SIET tube (REF-41, Table 2.1): 32 m, inner diameter 12.53 mm, coil of 1.0 m, pitch 0.8 m
  parameter SI.Diameter D = 0.01253 "Inner diameter";
  parameter SI.Diameter D_spira = 1.0 "Coil diameter";
  parameter SI.Area A = Modelica.Constants.pi*D^2/4 "Flow area";
  // Conditions of the adiabatic tests (REF-41, figures 2.10-2.12): 3 mass fluxes x 3 pressures
  parameter Real G[9](each unit="kg/(m2.s)") = {200, 200, 200, 400, 400, 400, 600, 600, 600} "Mass flux";
  parameter SI.AbsolutePressure p[9] = {3e6, 4e6, 6e6, 3e6, 4e6, 6e6, 3e6, 4e6, 6e6} "Pressure";

  Real x(unit="1") = time "Equilibrium quality (time acts as the quality, from 0.02 to 1)";
  Medium.SaturationProperties sat[9] = {Medium.setSat_p(p[i]) for i in 1:9};
  SI.Density d_l[9] = {Medium.bubbleDensity(sat[i]) for i in 1:9};
  SI.Density d_v[9] = {Medium.dewDensity(sat[i]) for i in 1:9};
  SI.DynamicViscosity mu_l[9] = {Medium.dynamicViscosity(Medium.setBubbleState(sat[i])) for i in 1:9};
  SI.DynamicViscosity mu_v[9] = {Medium.dynamicViscosity(Medium.setDewState(sat[i])) for i in 1:9};
  SI.SurfaceTension sigma[9] = {Medium.surfaceTension(sat[i]) for i in 1:9};
  SI.Density d_hom[9] = {1/(x/d_v[i] + (1 - x)/d_l[i]) for i in 1:9} "Homogeneous density";
  SI.DynamicViscosity mu_hom[9] = {1/(x/mu_v[i] + (1 - x)/mu_l[i]) for i in 1:9} "Homogeneous viscosity";
  Real dpdz[9](each unit="Pa/m") = {Correlations.frictionGradient(G[i]*A, A, D, D_spira, x, d_hom[i], mu_hom[i], d_l[i],
    d_v[i], mu_l[i], mu_v[i], sigma[i])*(G[i]*A)^2 for i in 1:9} "Friction gradient, coil (Friedel + Ito)";
  Real dpdz_colombo[9](each unit="Pa/m") = {Correlations.frictionGradient(G[i]*A, A, D, D_spira, x, d_hom[i], mu_hom[i], d_l[i],
    d_v[i], mu_l[i], mu_v[i], sigma[i], modello=SeaCore.ThermalHydraulics.Types.TwoPhaseFrictionModel.Colombo)*(G[i]*A)^2
    for i in 1:9} "Friction gradient, coil (Colombo, REF-41)";
  Real dpdz_diritto[9](each unit="Pa/m") = {Correlations.frictionGradient(G[i]*A, A, D, 0, x, d_hom[i], mu_hom[i], d_l[i],
    d_v[i], mu_l[i], mu_v[i], sigma[i])*(G[i]*A)^2 for i in 1:9} "Same tube straight (Friedel only)";
  // Single phase (REF-41, figure 2.9: water at 20-25 °C, Re 1500-35000): time also acts as Re/30000
  Real Re_1f(unit="1") = 30000*time "Single-phase Reynolds number";
  Real f_1f(unit="1") = Correlations.darcyFactor(Re_1f)*Correlations.helicalFrictionFactor(Re_1f, D, D_spira)
    "Darcy friction factor in the coil (smooth pipe x Ito ratio)";

  annotation (experiment(StartTime=0.02, StopTime=1, Tolerance=1e-8, Interval=0.005),
    Documentation(info="<html>
<p>Benchmark against the literature (finding V-19): friction gradient of the library
(<code>Correlazioni.gradienteAttrito</code>: MSL Friedel multiplier, Ito coil factor with the homogeneous
viscosity, linear blends at the ends) in the helical tube of the SIET facility in Piacenza, at the conditions of the
adiabatic tests of M. Colombo (PhD thesis, Politecnico di Milano, 2013, REF-41): G = 200, 400, 600 kg/(m2 s),
p = 3, 4, 6 MPa. The quality is the time (0.02-1); for single phase (figure 2.9) Re = 30000 t. The data, digitised from the vector figures of the thesis, are in
<code>scripts/dati_letteratura/siet_attrito_bifase.csv</code>; the comparison is in <code>scripts/test_benchmark_siet.py</code>.
The measurements are friction gradients obtained by subtracting the gravitational term with the homogeneous density.</p>
</html>"));
end BenchmarkSIETFriction;
