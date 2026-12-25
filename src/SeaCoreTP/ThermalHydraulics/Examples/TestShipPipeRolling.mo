within SeaCoreTP.ThermalHydraulics.Examples;
model TestShipPipeRolling "Closed off-axis column with roll, pitch and heave: ShipFlow1DFV against the closed form and SeaCore Pipe"
  extends Modelica.Icons.Example;
  parameter Modelica.Units.SI.AbsolutePressure p_top = 15.5e6 "Pressure at the top";
  parameter Modelica.Units.SI.SpecificEnthalpy h0 = 1.3e6 "Enthalpy of the water";
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.fixedState)
    "Fixed initial enthalpies: with zero flow the steady state of the enthalpies is singular";
  inner SeaCore.Environment.ShipMotion nave(
    rollio_amp=Modelica.Units.Conversions.from_deg(20), rollio_T=10,
    beccheggio_amp=Modelica.Units.Conversions.from_deg(5), beccheggio_T=7,
    sussulto_amp=1, sussulto_T=8) "Same motion as SeaCore TestColumnRolling";
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV colonna(r_a={5, 10, 10}, r_b={5, 10, 0}, tubo(N=5, L=10, A=0.01,
    omega=0.35, Dhyd=0.1, wnom=10, wnm=1, pstart=p_top, hstartin=h0, hstartout=h0, noInitialPressure=true))
    "ThermoPower pipe, 10 m column, top to bottom, closed at the bottom";
  ThermoPower.Water.SourcePressure alto(p0=p_top, h=h0);
  ThermoPower.Water.SinkMassFlow tappo(w0=0, h=h0);
  SeaCore.ThermalHydraulics.Pipe colonnaSC(redeclare package Medium = ThermoPower.Water.StandardWater, nNodi=4,
    r_a={5, 10, 10}, r_b={5, 10, 0}, A=0.01, dp_nom=1e4, m_flow_nom=10, m_flow_small=1, p_a_start=p_top,
    h_start=h0, inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione)
    "SeaCore Pipe on the same column";
  ThermoPower.Water.SourcePressure altoSC(p0=p_top, h=h0);
  ThermoPower.Water.SinkMassFlow tappoSC(w0=0, h=h0);
  Modelica.Units.SI.PressureDifference dp = colonna.outfl.p - colonna.infl.p "Bottom minus top, ShipFlow1DFV";
  Modelica.Units.SI.PressureDifference dpSC = colonnaSC.dp "Bottom minus top, SeaCore Pipe";
equation
  connect(alto.flange, colonna.infl);
  connect(colonna.outfl, tappo.flange);
  connect(altoSC.flange, colonnaSC.port_a);
  connect(colonnaSC.port_b, tappoSC.flange);
  annotation (experiment(StartTime=0, StopTime=30, Tolerance=1e-6, Interval=0.05),
    Documentation(info="<html>
<p>Phase F1 (TP-D-08). Same closed column as <code>SeaCore.ThermalHydraulics.Examples.TestColumnRolling</code> (10 m,
off axis, roll 20&deg;, pitch 5&deg;, heave 1 m/s&sup2;) as <code>ShipFlow1DFV</code> and as SeaCore <code>Pipe</code>.
<code>scripts/test_tp_gravity.py</code> compares the head with the closed form of <code>test_gravity.py</code>.</p>
</html>"));
end TestShipPipeRolling;
