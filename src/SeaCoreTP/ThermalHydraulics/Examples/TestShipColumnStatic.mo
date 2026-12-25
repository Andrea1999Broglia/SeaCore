within SeaCoreTP.ThermalHydraulics.Examples;
model TestShipColumnStatic "Columns closed at the bottom, ship at rest: dp = d*g*H, vertical and inclined with the same elevation (dual of SeaCore.ThermalHydraulics.Examples.TestColumnStatic)"
  extends Modelica.Icons.Example;
  parameter Modelica.Units.SI.AbsolutePressure p_top = 15.5e6 "Pressure at the top";
  parameter Modelica.Units.SI.SpecificEnthalpy h0 = 1.3e6 "Enthalpy of the water (about 573 K at 15.5 MPa)";
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.fixedState)
    "Fixed initial enthalpies: with zero flow the steady state of the enthalpies is singular";
  inner SeaCore.Environment.ShipMotion nave;
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV verticale(r_a={0, 0, 10}, r_b={0, 0, 0}, tubo(N=5, L=10, A=0.01,
    omega=0.35, Dhyd=0.1, wnom=10, wnm=1, pstart=p_top, hstartin=h0, hstartout=h0, noInitialPressure=true))
    "10 m high";
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV inclinato(r_a={0, 0, 10}, r_b={10, 0, 0}, tubo(N=5, L=sqrt(200), A=0.01,
    omega=0.35, Dhyd=0.1, wnom=10, wnm=1, pstart=p_top, hstartin=h0, hstartout=h0, noInitialPressure=true))
    "Inclined at 45 deg, 10 m difference in elevation";
  ThermoPower.Water.SourcePressure alto1(p0=p_top, h=h0);
  ThermoPower.Water.SourcePressure alto2(p0=p_top, h=h0);
  ThermoPower.Water.SinkMassFlow tappo1(w0=0, h=h0);
  ThermoPower.Water.SinkMassFlow tappo2(w0=0, h=h0);
  Modelica.Units.SI.PressureDifference dp_verticale = verticale.outfl.p - verticale.infl.p "Bottom minus top";
  Modelica.Units.SI.PressureDifference dp_inclinato = inclinato.outfl.p - inclinato.infl.p "Bottom minus top";
equation
  connect(alto1.flange, verticale.infl);
  connect(verticale.outfl, tappo1.flange);
  connect(alto2.flange, inclinato.infl);
  connect(inclinato.outfl, tappo2.flange);
  annotation (experiment(StartTime=0, StopTime=10, Tolerance=1e-6, Interval=0.1));
end TestShipColumnStatic;
