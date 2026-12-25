within SeaCoreTP.ThermalHydraulics.Examples;
model TestConnectors "ThermoPower and SeaCore components in one circuit: heated ThermoPower pipe, SeaCore riser, ThermoPower boundaries"
  extends Modelica.Icons.Example;
  package Medium = Modelica.Media.Water.StandardWater;
  parameter Modelica.Units.SI.MassFlowRate w = 10 "Imposed flow";
  parameter Modelica.Units.SI.Power Q = 1e6 "Heat to the ThermoPower pipe";
  parameter Modelica.Units.SI.AbsolutePressure p_out = 15.5e6 "Outlet pressure";
  parameter Modelica.Units.SI.SpecificEnthalpy h_in = 1.2e6 "Inlet enthalpy";
  inner ThermoPower.System system "ThermoPower system object (the MSL one cannot coexist, A-TP-ARC-04)";
  inner SeaCore.Environment.ShipMotion nave "Ship at rest";
  ThermoPower.Water.SourceMassFlow sorgente(redeclare package Medium = Medium, w0=w, h=h_in, p0=p_out);
  ThermoPower.Water.Flow1DFV riscaldato(redeclare package Medium = Medium, N=5, L=2, A=0.01, omega=0.35, wnom=w,
    pstart=p_out, hstartin=h_in, hstartout=h_in + Q/w, initOpt=ThermoPower.Choices.Init.Options.steadyState,
    redeclare model HeatTransfer = ThermoPower.Thermal.HeatTransferFV.IdealHeatTransfer)
    "ThermoPower pipe, horizontal, no friction, heated through the adapter";
  SeaCoreTP.Interfaces.HeatPortsDHTVolumes adattatore(N=4);
  Modelica.Thermal.HeatTransfer.Sources.FixedHeatFlow calore[4](each Q_flow=Q/4) "MSL heat sources, one per volume";
  SeaCore.ThermalHydraulics.Pipe risalita(redeclare package Medium = Medium, nNodi=4, r_a={0, 0, 0}, r_b={0, 0, 10},
    A=0.01, dp_nom=1e4, m_flow_nom=w, m_flow_start=w, p_a_start=p_out, h_start=h_in + Q/w)
    "SeaCore riser, 10 m high, dp_nom at the nominal flow";
  ThermoPower.Water.SinkPressure pozzo(redeclare package Medium = Medium, p0=p_out, h=h_in);
equation
  connect(sorgente.flange, riscaldato.infl);
  connect(calore.port, adattatore.heatPorts);
  connect(adattatore.DHT_port, riscaldato.wall);
  connect(riscaldato.outfl, risalita.port_a);
  connect(risalita.port_b, pozzo.flange);
  annotation (experiment(StartTime=0, StopTime=50, Tolerance=1e-6, Interval=0.5),
    Documentation(info="<html>
<p>Bench of phase F0 (A-TP-ARC-02, A-TP-ARC-03): a ThermoPower <code>Flow1DFV</code> heated by MSL heat sources through
<code>Interfaces.HeatPortsDHTVolumes</code>, followed by a SeaCore <code>Pipe</code> rising 10 m, between ThermoPower
boundaries. Checks in <code>scripts/test_tp_infrastructure.py</code>: same flow everywhere at steady state, outlet
enthalpy rise Q/w, pressure difference over the riser equal to the static head plus the nominal friction drop.</p>
</html>"));
end TestConnectors;
