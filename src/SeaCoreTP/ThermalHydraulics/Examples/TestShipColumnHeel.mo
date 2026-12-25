within SeaCoreTP.ThermalHydraulics.Examples;
model TestShipColumnHeel "Vertical column (in the ship frame) with the ship at rest heeled by 20 deg: dp = d*g*H*cos(20 deg) (dual of SeaCore.ThermalHydraulics.Examples.TestColumnHeel)"
  extends Modelica.Icons.Example;
  parameter Modelica.Units.SI.AbsolutePressure p_top = 15.5e6 "Pressure at the top";
  parameter Modelica.Units.SI.SpecificEnthalpy h0 = 1.3e6 "Enthalpy of the water";
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.fixedState);
  inner SeaCore.Environment.ShipMotion nave(rollio0=Modelica.Units.Conversions.from_deg(20));
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV colonna(r_a={0, 10, 10}, r_b={0, 10, 0}, tubo(N=5, L=10, A=0.01,
    omega=0.35, Dhyd=0.1, wnom=10, wnm=1, pstart=p_top, hstartin=h0, hstartout=h0, noInitialPressure=true));
  ThermoPower.Water.SourcePressure alto(p0=p_top, h=h0);
  ThermoPower.Water.SinkMassFlow tappo(w0=0, h=h0);
  Modelica.Units.SI.PressureDifference dp = colonna.outfl.p - colonna.infl.p "Bottom minus top";
equation
  connect(alto.flange, colonna.infl);
  connect(colonna.outfl, tappo.flange);
  annotation (experiment(StartTime=0, StopTime=10, Tolerance=1e-6, Interval=0.1));
end TestShipColumnHeel;
