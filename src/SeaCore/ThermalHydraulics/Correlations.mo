within SeaCore.ThermalHydraulics;
package Correlations "Friction and heat transfer correlations used by Tubo"
  extends Modelica.Icons.FunctionsPackage;

  function darcyFactor "Darcy friction factor for a smooth pipe, as in Modelica.Fluid.Dissipation (Friedel)"
    extends Modelica.Icons.Function;
    input Real Re(unit="1") "Reynolds number";
    output Real f(unit="1") "Darcy friction factor";
  protected
    Real Re_ = max(1, Re);
    Real f_lam = 64/Re_;
    Real f_turb = 1/max(Modelica.Constants.eps, 0.86859*Modelica.Math.log(max(1, Re_/max(Modelica.Constants.eps,
      1.964*Modelica.Math.log(Re_) - 3.8215))))^2;
  algorithm
    // same formula and same laminar-turbulent blend (1025-1075) as
    // Modelica.Fluid.Dissipation.Utilities.Functions.PressureLoss.TwoPhase.TwoPhaseMultiplierFriedel:
    // so single-phase and two-phase friction coincide at quality 0 and 1
    f := f_lam*Modelica.Fluid.Dissipation.Utilities.Functions.General.Stepsmoother(1025, 1075, Re_)
      + f_turb*Modelica.Fluid.Dissipation.Utilities.Functions.General.Stepsmoother(1075, 1025, Re_);
    annotation (Documentation(info="<html>
<p>Laminar 64/Re, turbulent (0.86859 ln(Re/(1.964 ln Re - 3.8215)))<sup>-2</sup> (explicit form of the
Prandtl-Kármán law for a smooth pipe, within 0.3 % for Re 4e3-1e7; VDI-Wärmeatlas as cited in the MSL, REF-10), blended
between Re = 1025 and 1075 with the MSL <code>Stepsmoother</code>.</p>
</html>"));
  end darcyFactor;

  function helicalFrictionFactor "Ratio of the friction in a helical tube to that in a straight tube (Ito 1959, turbulent)"
    extends Modelica.Icons.Function;
    input Real Re(unit="1") "Reynolds number";
    input Modelica.Units.SI.Diameter D "Inner diameter of the tube";
    input Modelica.Units.SI.Diameter D_spira "Coil diameter (<= 0: straight tube)";
    output Real k(unit="1") "f_coil/f_straight";
  protected
    Real a = if D_spira > 0 then (max(1, Re)*(D/D_spira)^2)^0.05 else 1;
  algorithm
    // Ito: f_c/f_s = [Re (r/R)^2]^0.05 for Re (r/R)^2 > 6; smooth maximum with 1 below the validity range
    k := if D_spira > 0 then 0.5*(a + 1 + sqrt((a - 1)^2 + 1e-4)) else 1;
    annotation (Documentation(info="<html>
<p>H. Ito, <em>Friction factors for turbulent flow in curved pipes</em>, J. Basic Eng. 81 (1959) 123-134:
f<sub>c</sub>/f<sub>s</sub> = [Re (r/R)<sup>2</sup>]<sup>0.05</sup>, valid for Re (r/R)<sup>2</sup> &gt; 6, with r radius
of the tube and R radius of the coil. Below the validity range the ratio is blended to 1 (smooth maximum).</p>
</html>"));
  end helicalFrictionFactor;

  function twoPhaseFrictionGradient "Two-phase friction gradient (Friedel, Ito with homogeneous viscosity), without blends at the ends"
    extends Modelica.Icons.Function;
    import Modelica.Units.SI;
    input SI.MassFlowRate m_abs "Flow (magnitude, regularised around zero)";
    input SI.Area A "Total flow area";
    input SI.Diameter D_h "Hydraulic diameter of one channel";
    input SI.Diameter D_spira "Coil diameter (<= 0: straight tube)";
    input Real x(unit="1") "Quality (0..1)";
    input SI.Density d_l "Density of saturated liquid";
    input SI.Density d_v "Density of saturated vapour";
    input SI.DynamicViscosity mu_l "Viscosity of saturated liquid";
    input SI.DynamicViscosity mu_v "Viscosity of saturated vapour";
    input SI.SurfaceTension sigma "Surface tension";
    output Real K(unit="1/(kg.m)") "dp/L = K m|m|";
  protected
    SI.DynamicViscosity mu_hom = 1/(x/mu_v + (1 - x)/mu_l) "McAdams homogeneous viscosity";
    Real phi2(unit="1") = Modelica.Fluid.Dissipation.Utilities.Functions.PressureLoss.TwoPhase.TwoPhaseMultiplierFriedel(
      Modelica.Fluid.Dissipation.Utilities.Records.General.TwoPhaseFlow_con(A_cross=A, perimeter=4*A/D_h, length=1),
      Modelica.Fluid.Dissipation.Utilities.Records.General.TwoPhaseFlow_var(rho_g=d_v, rho_l=d_l, eta_g=mu_v,
        eta_l=mu_l, sigma=sigma, x_flow=x), m_abs);
  algorithm
    K := darcyFactor(m_abs/A*D_h/mu_l)*helicalFrictionFactor(m_abs/A*D_h/mu_hom, D_h, D_spira)*phi2/(2*D_h*A^2*d_l);
  end twoPhaseFrictionGradient;

  function twoPhaseFrictionGradientColombo "Two-phase friction gradient in helical coils (Colombo 2013, Eq. 5.19), without blends at the ends"
    extends Modelica.Icons.Function;
    import Modelica.Units.SI;
    input SI.MassFlowRate m_abs "Flow (magnitude, regularised around zero)";
    input SI.Area A "Total flow area";
    input SI.Diameter D_h "Hydraulic diameter of one channel";
    input SI.Diameter D_spira "Coil diameter (> 0)";
    input Real x(unit="1") "Quality (0 < x < 1)";
    input SI.Density d_l "Density of saturated liquid";
    input SI.Density d_v "Density of saturated vapour";
    input SI.DynamicViscosity mu_l "Viscosity of saturated liquid";
    input SI.DynamicViscosity mu_v "Viscosity of saturated vapour";
    output Real K(unit="1/(kg.m)") "dp/L = K m|m|";
  protected
    Real Re_l(unit="1") = max(1, m_abs/A*(1 - x)*D_h/mu_l) "Reynolds number of the liquid flowing alone";
    Real f_l(unit="1") = 0.304*Re_l^(-0.25) + 0.029*sqrt(D_h/D_spira) "Ito, explicit form for turbulent flow in coils";
    Real chi2(unit="1") = ((1 - x)/x)^1.8*d_v/d_l*(mu_l/mu_v)^0.2 "Lockhart-Martinelli parameter squared";
    Real phi2_LM(unit="1") = 1 + 10/sqrt(chi2) + 1/chi2 "Lockhart-Martinelli multiplier with C = 10 (Chenoweth and Martin)";
    Real De_l(unit="1") = Re_l*sqrt(D_h/D_spira) "Dean number of the liquid flowing alone";
    SI.Density d_m = 1/(x/d_v + (1 - x)/d_l) "Homogeneous density";
  algorithm
    // dp/L = phi_l^2 (dp/L)_l, (dp/L)_l = f_l (G (1 - x))^2/(2 d_l D), phi_l^2 = 0.13 phi_LM^2 De_l^0.15 (d_m/d_l)^-0.37
    K := 0.13*phi2_LM*De_l^0.15*(d_m/d_l)^(-0.37)*f_l*(1 - x)^2/(2*D_h*A^2*d_l);
    annotation (Documentation(info="<html>
<p>M. Colombo, PhD thesis, Politecnico di Milano, 2013 (REF-41), Section 5.4: only-liquid two-phase multiplier
&Phi;<sub>l</sub><sup>2</sup> = 0.13 &Phi;<sub>LM</sub><sup>2</sup> De<sub>l</sub><sup>0.15</sup>
(&rho;<sub>m</sub>/&rho;<sub>l</sub>)<sup>-0.37</sup> (Eq. 5.19), with the Lockhart-Martinelli multiplier
&Phi;<sub>LM</sub><sup>2</sup> = 1 + C/&chi; + 1/&chi;<sup>2</sup>, C = 10 (Eq. 5.16), the Martinelli parameter of Eq. 5.9,
the liquid-alone Dean number De<sub>l</sub> = G(1 - x)d/&mu;<sub>l</sub> (d/D)<sup>1/2</sup> (Eq. 5.15), the homogeneous
density (Eq. 5.4) and the liquid-alone gradient with Ito's explicit friction factor
f = 0.304 Re<sup>-0.25</sup> + 0.029 (d/D)<sup>0.5</sup> (Eq. 5.12). Fitted on the diabatic SIET data (10-65 bar,
200-800 kg/m<sup>2</sup>s, d = 12.53 mm, D = 1 m): mean relative error 11.5 % in the source. Valid in coils only and
inside the two-phase region: the ends are blended in <code>frictionGradient</code>.</p>
</html>"));
  end twoPhaseFrictionGradientColombo;

  function frictionGradient "Darcy-Weisbach friction gradient dp/L = K m|m|, with Friedel in two phase and Ito in coils"
    extends Modelica.Icons.Function;
    import Modelica.Units.SI;
    input SI.MassFlowRate m_abs "Flow (magnitude, regularised around zero)";
    input SI.Area A "Total flow area";
    input SI.Diameter D_h "Hydraulic diameter of one channel";
    input SI.Diameter D_spira "Coil diameter (<= 0: straight tube)";
    input Real x(unit="1") "Equilibrium quality";
    input SI.Density d "Density of the fluid";
    input SI.DynamicViscosity mu "Viscosity of the fluid (in two phase: homogeneous mean)";
    input SI.Density d_l "Density of saturated liquid";
    input SI.Density d_v "Density of saturated vapour";
    input SI.DynamicViscosity mu_l "Viscosity of saturated liquid";
    input SI.DynamicViscosity mu_v "Viscosity of saturated vapour";
    input SI.SurfaceTension sigma "Surface tension";
    input Real dx(unit="1") = 0.02 "Quality band near 0 and 1 in which the two-phase correlation is replaced by a linear blend";
    input SeaCore.ThermalHydraulics.Types.TwoPhaseFrictionModel modello=
      SeaCore.ThermalHydraulics.Types.TwoPhaseFrictionModel.FriedelIto
      "Two-phase correlation (Colombo only in coils, D_spira > 0)";
    output Real K(unit="1/(kg.m)") "dp/L = K m|m|";
  protected
    Real K_l "Saturated-liquid limit";
    Real K_v "Saturated-vapour limit";
    Boolean colombo = modello == SeaCore.ThermalHydraulics.Types.TwoPhaseFrictionModel.Colombo and D_spira > 0;
  algorithm
    if x <= 0 or x >= 1 then
      // single phase: f(Re) and fluid density, Ito with the fluid viscosity
      K := darcyFactor(m_abs/A*D_h/mu)*helicalFrictionFactor(m_abs/A*D_h/mu, D_h, D_spira)/(2*D_h*A^2*d);
    elseif x < dx then
      // Friedel has infinite slope at x = 0 (x^0.685): linear blend between the liquid limit and x = dx
      K_l := darcyFactor(m_abs/A*D_h/mu_l)*helicalFrictionFactor(m_abs/A*D_h/mu_l, D_h, D_spira)/(2*D_h*A^2*d_l);
      K := K_l + ((if colombo then twoPhaseFrictionGradientColombo(m_abs, A, D_h, D_spira, dx, d_l, d_v, mu_l, mu_v)
        else twoPhaseFrictionGradient(m_abs, A, D_h, D_spira, dx, d_l, d_v, mu_l, mu_v, sigma)) - K_l)*x/dx;
    elseif x > 1 - dx then
      // and at x = 1 ((1 - x)^0.24): the solver cannot make a node cross x = 1
      K_v := darcyFactor(m_abs/A*D_h/mu_v)*helicalFrictionFactor(m_abs/A*D_h/mu_v, D_h, D_spira)/(2*D_h*A^2*d_v);
      K := K_v + ((if colombo then twoPhaseFrictionGradientColombo(m_abs, A, D_h, D_spira, 1 - dx, d_l, d_v, mu_l, mu_v)
        else twoPhaseFrictionGradient(m_abs, A, D_h, D_spira, 1 - dx, d_l, d_v, mu_l, mu_v, sigma)) - K_v)*(1 - x)/dx;
    else
      K := if colombo then twoPhaseFrictionGradientColombo(m_abs, A, D_h, D_spira, x, d_l, d_v, mu_l, mu_v)
        else twoPhaseFrictionGradient(m_abs, A, D_h, D_spira, x, d_l, d_v, mu_l, mu_v, sigma);
    end if;
    annotation (Documentation(info="<html>
<p>Single phase: f(Re) and fluid density. Two phase (<code>twoPhaseFrictionGradient</code>): all-liquid f, liquid density,
Friedel multiplier and Ito factor with the homogeneous viscosity. The Friedel multiplier is continuous at the
ends but has infinite slope (x<sup>0.685</sup> at quality 0, (1 - x)<sup>0.24</sup> at quality 1): in the bands
x &lt; dx and x &gt; 1 - dx it is replaced by a linear blend between the value at dx (or 1 - dx) and the single-phase limit.
Without the blend a node crossing x = 1 stalls the integration (once-through SG, feedwater step). With
<code>modello = Colombo</code> and a coil (D_spira &gt; 0) the two-phase gradient is that of
<code>twoPhaseFrictionGradientColombo</code>, with the same blends.</p>
</html>"));
  end frictionGradient;

  function helicalHeatTransferFactor "Enhancement of single-phase heat transfer in a helical tube (Jeschke): 1 + 3.5 D/D_spira"
    extends Modelica.Icons.Function;
    input Modelica.Units.SI.Diameter D "Inner diameter of the tube";
    input Modelica.Units.SI.Diameter D_spira "Coil diameter (<= 0: straight tube)";
    output Real k(unit="1") "Nu_coil/Nu_straight";
  algorithm
    k := if D_spira > 0 then 1 + 3.5*D/D_spira else 1;
    annotation (Documentation(info="<html>
<p>Jeschke correlation (1925), as reported by Seban and McLaughlin (1963) and by Prabhanjan et al. (2002):
Nu<sub>coil</sub> = Nu<sub>straight</sub> (1 + 3.5 D/D<sub>coil</sub>), turbulent.</p>
</html>"));
  end helicalHeatTransferFactor;

  function wallHeatFlux "Wall-to-fluid heat flux: single phase, Chen boiling, Groeneveld post-dryout, vapour"
    extends Modelica.Icons.Function;
    import Modelica.Units.SI;
    input SI.Temperature T_w "Wall temperature";
    input SI.Temperature T_b "Fluid (bulk) temperature";
    input SI.Temperature T_sat "Saturation temperature";
    input SI.AbsolutePressure p "Fluid pressure";
    input SI.AbsolutePressure p_sat_w "Saturation pressure at the wall temperature";
    input Real G(unit="kg/(m2.s)") "Mass flux (magnitude, regularised)";
    input SI.Diameter D_h "Hydraulic diameter";
    input Real k_elica(unit="1") "Enhancement of convective heat transfer in the coil (1: straight tube)";
    input Real x(unit="1") "Equilibrium quality";
    input Real x_dryout(unit="1") "Dryout quality";
    input Real dx_dryout(unit="1") "Half-width of the blend at dryout";
    input SI.CoefficientOfHeatTransfer alpha_1f "Single-phase coefficient of the fluid (Dittus-Boelter, coil included)";
    input SI.Density d_l "Density of saturated liquid";
    input SI.Density d_v "Density of saturated vapour";
    input SI.DynamicViscosity mu_l "Viscosity of saturated liquid";
    input SI.DynamicViscosity mu_v "Viscosity of saturated vapour";
    input SI.ThermalConductivity k_l "Conductivity of saturated liquid";
    input SI.ThermalConductivity k_v "Conductivity of saturated vapour";
    input SI.SpecificHeatCapacity cp_l "Specific heat of saturated liquid";
    input SI.SpecificHeatCapacity cp_v "Specific heat of saturated vapour";
    input SI.SurfaceTension sigma "Surface tension";
    input SI.SpecificEnthalpy h_lv "Latent heat";
    input Real dx_estremi(unit="1") = 0.02 "Quality band before 1 in which Groeneveld is blended linearly";
    output SI.HeatFlux q "Heat flux from the wall to the fluid";
  protected
    Real dT_sat = T_w - T_sat;
    Real dT_p = max(dT_sat, 0);
    Real dp_p = max(p_sat_w - p, 0);
    Real xc = min(max(x, 0), 0.999) "Quality for Chen (bounded: the branch does not count beyond dryout)";
    Real xg = min(max(x, 0), 1) "Quality for Groeneveld";
    Real Re_l = max(1, G*(1 - xc)*D_h/mu_l) "Reynolds number of the liquid phase alone";
    Real Pr_l = cp_l*mu_l/k_l;
    Real h_l = k_elica*0.023*Re_l^0.8*Pr_l^0.4*k_l/D_h "Dittus-Boelter of the liquid phase alone";
    Real Xtt_inv = (xc/(1 - xc))^0.9*(d_l/d_v)^0.5*(mu_v/mu_l)^0.1 "Martinelli 1/X_tt";
    Real F = max(1, 2.35*(Xtt_inv + 0.213)^0.736) "Chen: convective enhancement";
    Real S = 1/(1 + 2.53e-6*(Re_l*F^1.25)^1.17) "Chen: suppression of nucleate boiling";
    Real h_nb = 0.00122*k_l^0.79*cp_l^0.45*d_l^0.49/(sigma^0.5*mu_l^0.29*h_lv^0.24*d_v^0.24)*dT_p^0.24*dp_p^0.75
      "Forster-Zuber";
    Real q_chen;
    Real Re_v = G*D_h/mu_v;
    Real Pr_v = cp_v*mu_v/k_v;
    // Groeneveld has infinite slope at x = 1 ((1 - x)^0.4 in Y): linear blend in the last band 1 - dx_estremi .. 1
    Real xg1 = min(xg, 1 - dx_estremi);
    Real Y = 1 - 0.1*((d_l/d_v - 1)*(1 - xg1))^0.4;
    Real h_pdo1 = 1.09e-3*(Re_v*(xg1 + d_v/d_l*(1 - xg1)))^0.989*Pr_v^1.41*Y^(-1.15)*k_v/D_h "Groeneveld (1973), tubes";
    Real h_pdo_v = 1.09e-3*Re_v^0.989*Pr_v^1.41*k_v/D_h "Groeneveld at x = 1 (Y = 1)";
    Real h_pdo = if xg <= 1 - dx_estremi then h_pdo1 else h_pdo1 + (h_pdo_v - h_pdo1)*(xg - (1 - dx_estremi))/dx_estremi;
    Real q_bifase;
  algorithm
    // Chen (1966); below saturation, Butterworth's extension: single-phase convection on the wall-bulk difference plus
    // subcooled nucleate boiling on the wall superheat (continuous at quality 0: F = 1)
    q_chen := if x <= 0 then alpha_1f*(T_w - T_b) + S*h_nb*dT_p else F*h_l*dT_sat + S*h_nb*dT_p;
    // dryout: blend with the Groeneveld post-dryout in [x_dryout - dx, x_dryout + dx]
    q_bifase := Modelica.Fluid.Utilities.regStep(x - x_dryout, h_pdo*dT_sat, q_chen, dx_dryout);
    // superheated vapour: Dittus-Boelter of the vapour, blended in equilibrium quality between 1 and 1.1
    q := Modelica.Fluid.Utilities.regStep(x - 1.05, alpha_1f*(T_w - T_b), q_bifase, 0.05);
    annotation (Documentation(info="<html>
<ul>
<li>Subcooled liquid (x &le; 0): alpha_1f (T<sub>w</sub> - T<sub>b</sub>) + S h<sub>nb</sub> (T<sub>w</sub> - T<sub>sat</sub>)<sup>+</sup>
 (Chen extended to subcooled boiling, Butterworth 1977).</li>
<li>Saturated boiling (0 &lt; x &lt; x<sub>dryout</sub>): Chen, <em>Ind. Eng. Chem. Process Des. Dev.</em> 5 (1966) 322:
 q = F h<sub>l</sub> &Delta;T<sub>sat</sub> + S h<sub>nb</sub> &Delta;T<sub>sat</sub>, with the Forster-Zuber h<sub>nb</sub>,
 F = max(1, 2.35 (1/X<sub>tt</sub> + 0.213)<sup>0.736</sup>), S = 1/(1 + 2.53e-6 Re<sub>tp</sub><sup>1.17</sup>).</li>
<li>Post-dryout (x &gt; x<sub>dryout</sub>): Groeneveld (1973), tubes: Nu<sub>v</sub> = 1.09e-3
 [Re<sub>v</sub> (x + &rho;<sub>v</sub>/&rho;<sub>l</sub> (1 - x))]<sup>0.989</sup> Pr<sub>v</sub><sup>1.41</sup> Y<sup>-1.15</sup>,
 Y = 1 - 0.1 [(&rho;<sub>l</sub>/&rho;<sub>v</sub> - 1)(1 - x)]<sup>0.4</sup>, with Pr of saturated vapour; between 1 - dx_estremi and 1
 a linear blend up to the value at x = 1 (Y has infinite slope at x = 1).</li>
<li>Superheated vapour (x &gt; 1.1): alpha_1f (T<sub>w</sub> - T<sub>b</sub>).</li>
</ul>
<p>The transitions at dryout and to vapour are blended with <code>regStep</code> (no events). The nucleate term
&prop; &Delta;T<sup>1.24</sup> &Delta;p<sup>0.75</sup> vanishes with zero derivative when the wall drops below saturation.</p>
</html>"));
  end wallHeatFlux;
end Correlations;
