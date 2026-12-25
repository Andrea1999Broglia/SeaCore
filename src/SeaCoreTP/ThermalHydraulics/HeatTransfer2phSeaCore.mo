within SeaCoreTP.ThermalHydraulics;
model HeatTransfer2phSeaCore
  "Heat transfer model for ThermoPower Flow1DFV2ph with the SeaCore correlations: Dittus-Boelter with the coil factor, Chen, dryout, Groeneveld"
  extends ThermoPower.Thermal.BaseClasses.DistributedHeatTransferFV(
    final useAverageTemperature=false,
    redeclare replaceable package Medium = Modelica.Media.Interfaces.PartialTwoPhaseMedium);
  import Modelica.Units.SI;
  parameter SI.Length D_spira = 0 "Coil diameter for helical tubes (0: straight tube)";
  parameter Real x_dryout(unit="1") = 0.85 "Dryout quality (A-TH-14)";
  parameter Real dx_dryout(unit="1") = 0.02 "Half-width of the blend at dryout";
  parameter Real n_Pr(unit="1") = 0.4 "Exponent of Pr in Dittus-Boelter (0.4 fluid heated)";
  parameter SI.MassFlowRate w_small = 0.01*wnom "Regularisation of the mass flux around zero flow (single tube)";
  final parameter Real k_elica(unit="1") = SeaCore.ThermalHydraulics.Correlations.helicalHeatTransferFactor(Dhyd, D_spira)
    "Enhancement of convective heat transfer in the coil";
  Medium.SaturationProperties sat "Saturation properties at the pressure of the tube";
  SI.AbsolutePressure p "Pressure of the tube";
  Real x[Nw](each unit="1") "Equilibrium quality of each volume (state of the volume: its downstream node)";
  SI.CoefficientOfHeatTransfer alpha_1f[Nw] "Single-phase coefficient (Dittus-Boelter with the coil factor)";
  SI.HeatFlux phi[Nw] "Heat flux from the wall to the fluid";
  SI.AbsolutePressure p_sat_parete[Nw] "Saturation pressure at the wall temperature";
protected
  SI.Density d_l = Medium.bubbleDensity(sat);
  SI.Density d_v = Medium.dewDensity(sat);
  SI.DynamicViscosity mu_l = Medium.dynamicViscosity(Medium.setBubbleState(sat));
  SI.DynamicViscosity mu_v = Medium.dynamicViscosity(Medium.setDewState(sat));
  SI.ThermalConductivity k_l = Medium.thermalConductivity(Medium.setBubbleState(sat));
  SI.ThermalConductivity k_v = Medium.thermalConductivity(Medium.setDewState(sat));
  SI.SpecificHeatCapacity cp_l = Medium.specificHeatCapacityCp(Medium.setBubbleState(sat));
  SI.SpecificHeatCapacity cp_v = Medium.specificHeatCapacityCp(Medium.setDewState(sat));
  SI.SurfaceTension sigma = Medium.surfaceTension(sat);
  SI.SpecificEnthalpy hl = Medium.bubbleEnthalpy(sat);
  SI.SpecificEnthalpy hv = Medium.dewEnthalpy(sat);
  Real G[Nw](each unit="kg/(m2.s)") "Mass flux, regularised around zero";
  Real Re[Nw](each unit="1");
  Real Pr[Nw](each unit="1");
equation
  p = Medium.pressure(fluidState[1]);
  sat = Medium.setSat_p(p);
  for j in 1:Nw loop
    x[j] = (Medium.specificEnthalpy(fluidState[j + 1]) - hl)/(hv - hl);
    G[j] = sqrt(w[j + 1]^2 + w_small^2)/A;
    // single phase with the fluid properties; in two phase (where it is not used) with those of saturated liquid
    Re[j] = G[j]*Dhyd/(if noEvent(x[j] <= 0 or x[j] >= 1) then Medium.dynamicViscosity(fluidState[j + 1]) else mu_l);
    Pr[j] = if noEvent(x[j] <= 0 or x[j] >= 1) then Medium.specificHeatCapacityCp(fluidState[j + 1])
      *Medium.dynamicViscosity(fluidState[j + 1])/Medium.thermalConductivity(fluidState[j + 1]) else cp_l*mu_l/k_l;
    alpha_1f[j] = k_elica*((0.023*Re[j]^0.8*Pr[j]^n_Pr)^4 + 3.66^4)^0.25
      *(if noEvent(x[j] <= 0 or x[j] >= 1) then Medium.thermalConductivity(fluidState[j + 1]) else k_l)/Dhyd;
    p_sat_parete[j] = Medium.saturationPressure(min(max(Tw[j], 273.16), 647.0));
    phi[j] = SeaCore.ThermalHydraulics.Correlations.wallHeatFlux(Tw[j], T[j + 1], sat.Tsat, p, p_sat_parete[j], G[j],
      Dhyd, k_elica, x[j], x_dryout, dx_dryout, alpha_1f[j], d_l, d_v, mu_l, mu_v, k_l, k_v, cp_l, cp_v, sigma, hv - hl);
    Qw[j] = phi[j]*omega*l*Nt*kc;
  end for;
  annotation (Documentation(info="<html>
<p>Heat transfer sub-model for <code>ThermoPower.Water.Flow1DFV2ph</code> (replaceable <code>HeatTransfer</code>,
constrained by <code>DistributedHeatTransferFV</code>) with the correlations of <code>SeaCore.ThermalHydraulics.Pipe</code>
(<code>scambio = Bifase</code>): Dittus-Boelter in single phase with the Jeschke coil factor and the Gnielinski-like
blend to laminar Nu = 3.66, Chen (with Butterworth's subcooled extension) in boiling, Groeneveld post-dryout blended at
<code>x_dryout</code>, Dittus-Boelter of the vapour beyond x = 1.05; the function is
<code>SeaCore.ThermalHydraulics.Correlations.wallHeatFlux</code>, called unchanged. It plugs into the ThermoPower pipe
without copying it.</p>
<p>Each wall volume j exchanges with fluid volume j, whose state in <code>Flow1DFV2ph</code> is the enthalpy of its
downstream node j + 1 (upwind, as the volume state of the SeaCore <code>Pipe</code>): quality, temperature and
properties are taken there. The mass flux is the flow of the tube, regularised with <code>w_small</code>.
Q<sub>w,j</sub> = &phi;<sub>j</sub>&middot;&omega;&middot;l&middot;N<sub>t</sub>&middot;k<sub>c</sub>.</p>
</html>"));
end HeatTransfer2phSeaCore;
