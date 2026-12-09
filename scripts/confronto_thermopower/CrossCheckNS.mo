package CrossCheckNS "Code-to-code benches: the SeaCore side (MSL 4.0.0)"
  // Same problems as CrossCheckTP (ThermoPower 3.1, MSL 3.2.3): the two packages are run in separate omc sessions and
  // compared on their result files by scripts/test_crosscheck_thermopower.py. Parameters must stay equal in the two.
  extends Modelica.Icons.Package;

  model Functions "Chen boiling and smooth-pipe friction on a sweep: x = 0.01..0.80 and Re = 1e4..1e6 over 0..1 s"
    extends Modelica.Icons.Example;
    import Modelica.Units.SI;
    package Medium = Modelica.Media.Water.StandardWater;
    parameter SI.AbsolutePressure p = 5.5e6 "Saturation pressure";
    parameter SI.Diameter D = 13.2e-3 "Tube diameter";
    parameter Real G(unit="kg/(m2.s)") = 700 "Mass flux";
    parameter SI.TemperatureDifference dT_w = 5 "Wall superheat";
    final parameter SI.Temperature T_sat = Medium.saturationTemperature(p);
    final parameter Medium.SaturationProperties sat = Medium.setSat_p(p);
    final parameter Medium.ThermodynamicState liq = Medium.setBubbleState(sat);
    final parameter Medium.ThermodynamicState vap = Medium.setDewState(sat);
    final parameter SI.AbsolutePressure p_sat_w = Medium.saturationPressure(T_sat + dT_w);
    Real x(unit="1") = 0.01 + 0.79*time "Equilibrium quality";
    Real Re(unit="1") = 10^(4 + 2*time) "Reynolds number";
    SI.HeatFlux q_chen "Chen heat flux with dT_w of wall superheat";
    Real f_darcy(unit="1") "Darcy factor of SeaCore (smooth pipe)";
  equation
    q_chen = SeaCore.ThermalHydraulics.Correlations.wallHeatFlux(T_sat + dT_w, T_sat, T_sat, p, p_sat_w, G, D, 1, x,
      0.85, 0.02, 0, Medium.density(liq), Medium.density(vap), Medium.dynamicViscosity(liq),
      Medium.dynamicViscosity(vap), Medium.thermalConductivity(liq), Medium.thermalConductivity(vap),
      Medium.specificHeatCapacityCp(liq), Medium.specificHeatCapacityCp(vap), Medium.surfaceTension(sat),
      Medium.dewEnthalpy(sat) - Medium.bubbleEnthalpy(sat));
    f_darcy = SeaCore.ThermalHydraulics.Correlations.darcyFactor(Re);
    annotation (experiment(StartTime=0, StopTime=1, Interval=0.01));
  end Functions;

  model Turbine "Stodola turbine with constant isentropic efficiency: inlet 5.5 MPa, 300 C; outlet 5.0 -> 0.5 MPa in 100 s"
    extends Modelica.Icons.Example;
    import Modelica.Units.SI;
    package Medium = Modelica.Media.Water.StandardWater;
    parameter SI.MassFlowRate m_flow_nom = 40;
    parameter SI.AbsolutePressure p_in_nom = 5.5e6;
    parameter SI.AbsolutePressure p_out_nom = 0.6e6;
    parameter SI.Density d_in_nom = 25 "Arbitrary: only defines K_t, the same in both benches";
    inner Modelica.Fluid.System system;
    Modelica.Fluid.Sources.Boundary_pT ingresso(redeclare package Medium = Medium, nPorts=1, p=p_in_nom, T=573.15);
    SeaCore.Secondary.Components.StodolaTurbine turbina(redeclare package Medium = Medium, m_flow_nom=m_flow_nom,
      p_in_nom=p_in_nom, p_out_nom=p_out_nom, d_in_nom=d_in_nom, eta_secco=0.87, a_Baumann=0);
    Modelica.Fluid.Sources.Boundary_ph scarico(redeclare package Medium = Medium, nPorts=1, use_p_in=true, h=2.5e6);
    Modelica.Blocks.Sources.Ramp p_scarico(height=-4.5e6, offset=5.0e6, duration=100, startTime=0);
    Modelica.Mechanics.Rotational.Sources.ConstantSpeed velocita(w_fixed=314.159);
  equation
    connect(ingresso.ports[1], turbina.port_a);
    connect(turbina.port_b, scarico.ports[1]);
    connect(p_scarico.y, scarico.p_in);
    connect(turbina.flange, velocita.flange);
    annotation (experiment(StartTime=0, StopTime=100, Interval=0.5));
  end Turbine;

  model Tube "Horizontal boiling tube with uniform imposed heat flux, from subcooled water to superheated steam; +10 % power at 200 s"
    extends Modelica.Icons.Example;
    import Modelica.Units.SI;
    package Medium = Modelica.Media.Water.StandardWater;
    parameter Integer nVolumi = 20;
    parameter SI.Length L = 52;
    parameter SI.Diameter D = 13.2e-3;
    parameter SI.MassFlowRate w = 0.0943 "One tube of the SG module (39.6 kg/s / 420)";
    parameter SI.Power Q = 216e3 "One tube of the SG module (90.8 MW / 420)";
    parameter SI.SpecificEnthalpy h_in = 6.0e5 "Feedwater";
    parameter SI.AbsolutePressure p_out = 5.5e6;
    inner Modelica.Fluid.System system;
    inner SeaCore.Environment.ShipMotion nave;
    Modelica.Fluid.Sources.MassFlowSource_h sorgente(redeclare package Medium = Medium, nPorts=1, m_flow=w, h=h_in);
    SeaCore.ThermalHydraulics.Pipe tubo(redeclare package Medium = Medium, nNodi=nVolumi, r_a={0, 0, 0},
      r_b={L, 0, 0}, A=Modelica.Constants.pi*D^2/4, dp_nom=1e3, m_flow_nom=w, p_a_start=p_out, p_b_start=p_out,
      h_start_nodi={h_in + Q/w*i/nVolumi for i in 1:nVolumi}, m_flow_start=w,
      inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.Regime);
    Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore[nVolumi];
    Modelica.Blocks.Sources.Step potenza(height=0.1*Q, offset=Q, startTime=200);
    Modelica.Blocks.Math.Gain quota(k=1/nVolumi);
    Modelica.Fluid.Sources.Boundary_ph pozzo(redeclare package Medium = Medium, nPorts=1, p=p_out, h=h_in + Q/w);
    SI.MassFlowRate w_out = -tubo.port_b.m_flow "Outlet flow";
    SI.SpecificEnthalpy h_out = tubo.medium[nVolumi].h "Outlet enthalpy";
    SI.Mass M = sum(tubo.M) "Fluid mass";
  equation
    connect(sorgente.ports[1], tubo.port_a);
    connect(tubo.port_b, pozzo.ports[1]);
    connect(potenza.y, quota.u);
    for i in 1:nVolumi loop
      connect(quota.y, calore[i].Q_flow);
      connect(calore[i].port, tubo.heatPorts[i]);
    end for;
    annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-7, Interval=0.5));
  end Tube;


  model TubeFine "Tube with 80 volumes: grid convergence of the difference between the two libraries"
    extends Tube(nVolumi=80);
    annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-7, Interval=0.5));
  end TubeFine;

  annotation (uses(SeaCore, Modelica(version="4.0.0")));
end CrossCheckNS;
