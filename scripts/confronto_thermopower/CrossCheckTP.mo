package CrossCheckTP "Code-to-code benches: the ThermoPower side (ThermoPower 3.1, MSL 3.2.3)"
  // Same problems as CrossCheckNS (SeaCore, MSL 4.0.0): the two packages are run in separate omc sessions and
  // compared on their result files by scripts/test_crosscheck_thermopower.py. Parameters must stay equal in the two.
  extends Modelica.Icons.Package;

  model Functions "Chen boiling and smooth-pipe friction on a sweep: x = 0.01..0.80 and Re = 1e4..1e6 over 0..1 s"
    extends Modelica.Icons.Example;
    import SI = Modelica.SIunits;
    package Medium = ThermoPower.Water.StandardWater;
    parameter SI.AbsolutePressure p = 5.5e6 "Saturation pressure";
    parameter SI.Diameter D = 13.2e-3 "Tube diameter";
    parameter Real G(unit="kg/(m2.s)") = 700 "Mass flux";
    parameter SI.TemperatureDifference dT_w = 5 "Wall superheat";
    final parameter SI.Area A = Modelica.Constants.pi*D^2/4;
    final parameter SI.Temperature T_sat = Medium.saturationTemperature(p);
    final parameter Medium.SaturationProperties sat = Medium.setSat_p(p);
    final parameter Medium.ThermodynamicState liq = Medium.setBubbleState(sat);
    final parameter Medium.ThermodynamicState vap = Medium.setDewState(sat);
    final parameter SI.AbsolutePressure p_sat_w = Medium.saturationPressure(T_sat + dT_w);
    Real x(unit="1") = 0.01 + 0.79*time "Equilibrium quality";
    Real Re(unit="1") = 10^(4 + 2*time) "Reynolds number";
    SI.CoefficientOfHeatTransfer h_chen "Chen two-phase coefficient";
    SI.HeatFlux q_chen "Chen heat flux with dT_w of wall superheat";
    Real f_darcy(unit="1") "Darcy factor from ThermoPower's Colebrook (smooth pipe) = 4 Fanning";
    SI.MassFlowRate w_Re "Flow that gives Re in a tube of diameter D";
  equation
    h_chen = ThermoPower.Water.f_chen(G*A, D, A, Medium.dynamicViscosity(liq), Medium.thermalConductivity(liq),
      Medium.specificHeatCapacityCp(liq), Medium.density(liq), Medium.surfaceTension(sat), Medium.density(vap),
      Medium.dynamicViscosity(vap), dT_w, p_sat_w - p, Medium.dewEnthalpy(sat) - Medium.bubbleEnthalpy(sat), x);
    q_chen = h_chen*dT_w;
    w_Re = Re*Medium.dynamicViscosity(liq)*A/D;
    f_darcy = 4*ThermoPower.Water.f_colebrook(w_Re, D/A, 0, Medium.dynamicViscosity(liq));
    annotation (experiment(StartTime=0, StopTime=1, Interval=0.01));
  end Functions;

  model Turbine "Stodola turbine with constant isentropic efficiency: inlet 5.5 MPa, 300 C; outlet 5.0 -> 0.5 MPa in 100 s"
    extends Modelica.Icons.Example;
    import SI = Modelica.SIunits;
    parameter SI.MassFlowRate m_flow_nom = 40;
    parameter SI.AbsolutePressure p_in_nom = 5.5e6;
    parameter SI.AbsolutePressure p_out_nom = 0.6e6;
    parameter SI.Density d_in_nom = 25 "Arbitrary: only defines Kt, the same in both benches";
    final parameter SI.Area Kt = m_flow_nom/sqrt(p_in_nom*d_in_nom*(1 - (p_out_nom/p_in_nom)^2));
    inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.noInit);
    ThermoPower.Water.SourcePressure ingresso(p0=p_in_nom, use_T=true, T=573.15);
    ThermoPower.Water.SteamTurbineStodola turbina(wnom=m_flow_nom, pnom=p_in_nom, Kt=Kt, eta_iso_nom=0.87,
      eta_mech=1, PRstart=2, explicitIsentropicEnthalpy=true);
    ThermoPower.Water.SinkPressure scarico(use_in_p0=true);
    Modelica.Blocks.Sources.Ramp p_scarico(height=-4.5e6, offset=5.0e6, duration=100, startTime=0);
    Modelica.Mechanics.Rotational.Sources.ConstantSpeed velocita(w_fixed=314.159);
  equation
    connect(ingresso.flange, turbina.inlet);
    connect(turbina.outlet, scarico.flange);
    connect(p_scarico.y, scarico.in_p0);
    connect(turbina.shaft_b, velocita.flange);
    annotation (experiment(StartTime=0, StopTime=100, Interval=0.5));
  end Turbine;

  model Tube "Horizontal boiling tube with uniform imposed heat flux, from subcooled water to superheated steam; +10 % power at 200 s"
    extends Modelica.Icons.Example;
    import SI = Modelica.SIunits;
    package Medium = ThermoPower.Water.StandardWater;
    parameter Integer nVolumi = 20;
    parameter SI.Length L = 52;
    parameter SI.Diameter D = 13.2e-3;
    parameter SI.MassFlowRate w = 0.0943 "One tube of the SG module (39.6 kg/s / 420)";
    parameter SI.Power Q = 216e3 "One tube of the SG module (90.8 MW / 420)";
    parameter SI.SpecificEnthalpy h_in = 6.0e5 "Feedwater";
    parameter SI.AbsolutePressure p_out = 5.5e6;
    inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
    ThermoPower.Water.SourceMassFlow sorgente(w0=w, h=h_in, p0=p_out);
    ThermoPower.Water.Flow1DFV2ph tubo(redeclare package Medium = Medium, N=nVolumi + 1, L=L,
      A=Modelica.Constants.pi*D^2/4, omega=Modelica.Constants.pi*D, Dhyd=D, wnom=w,
      FFtype=ThermoPower.Choices.Flow1D.FFtypes.NoFriction, DynamicMomentum=false, pstart=p_out,
      hstartin=h_in, hstartout=h_in + Q/w, initOpt=ThermoPower.Choices.Init.Options.steadyState);
    ThermoPower.Thermal.HeatSource1DFV calore(Nw=nVolumi);
    Modelica.Blocks.Sources.Step potenza(height=0.1*Q, offset=Q, startTime=200);
    ThermoPower.Water.SinkPressure pozzo(p0=p_out, h=h_in + Q/w);
    SI.MassFlowRate w_out = -tubo.outfl.m_flow "Outlet flow";
    SI.SpecificEnthalpy h_out = tubo.htilde[nVolumi] "Outlet enthalpy";
  equation
    connect(sorgente.flange, tubo.infl);
    connect(tubo.outfl, pozzo.flange);
    connect(calore.wall, tubo.wall);
    connect(potenza.y, calore.power);
    annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-7, Interval=0.5));
  end Tube;


  model TubeFine "Tube with 80 volumes: grid convergence of the difference between the two libraries"
    extends Tube(nVolumi=80);
    annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-7, Interval=0.5));
  end TubeFine;

  annotation (uses(ThermoPower(version="3.1"), Modelica(version="3.2.3")));
end CrossCheckTP;
