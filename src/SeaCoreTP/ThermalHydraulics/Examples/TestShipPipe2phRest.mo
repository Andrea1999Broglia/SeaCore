within SeaCoreTP.ThermalHydraulics.Examples;
model TestShipPipe2phRest
  "Ship at rest: ShipFlow1DFV2ph identical to ThermoPower Flow1DFV2ph with H, boiling tube from liquid to superheated vapour"
  extends Modelica.Icons.Example;
  import ThermoPower.Choices.Flow1D.HCtypes;
  import ThermoPower.Choices.Flow1D.FFtypes;
  parameter Modelica.Units.SI.MassFlowRate w = 0.1 "Feedwater flow";
  parameter Modelica.Units.SI.Power Q = 1.2e5 "Heat to each tube, steady state (two-phase outlet)";
  parameter Modelica.Units.SI.AbsolutePressure p_out = 5.5e6 "Outlet pressure";
  parameter Modelica.Units.SI.SpecificEnthalpy h_in = 1.0e6 "Inlet enthalpy (subcooled, about 230 °C)";
  parameter Integer N = 11 "Nodes";
  parameter HCtypes cap[2] = {HCtypes.Downstream, HCtypes.Upstream};
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave "At rest";
  ThermoPower.Water.Flow1DFV2ph originale[2](each N=N, each L=20, each H=10, each A=2e-4, each omega=0.0503,
    each Dhyd=0.016, each wnom=w, each FFtype=FFtypes.Colebrook, each e=1e-4, each dpnom=1e5,
    HydraulicCapacitance=cap, each pstart=p_out, each hstartin=h_in, each hstartout=h_in + Q/w)
    "ThermoPower, 10 m rise over 20 m";
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFV2ph marino[2](each r_a={1, 2, -3}, each r_b={1, 2, 7}, tubo(each N=N,
    each L=20, each A=2e-4, each omega=0.0503, each Dhyd=0.016, each wnom=w, each FFtype=FFtypes.Colebrook,
    each e=1e-4, each dpnom=1e5, HydraulicCapacitance=cap, each pstart=p_out, each hstartin=h_in,
    each hstartout=h_in + Q/w)) "Same tube, head from the ship at rest";
  ThermoPower.Water.SourceMassFlow sorgente[4](each w0=w, each h=h_in, each p0=p_out, each use_in_w0=true);
  ThermoPower.Water.SinkPressure pozzo[4](each p0=p_out, each h=h_in);
  SeaCoreTP.Interfaces.HeatPortsDHTVolumes adattatore[4](each N=N - 1);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore[4, N - 1];
  Modelica.Blocks.Sources.Ramp potenza(height=1.1*Q, offset=Q, startTime=20, duration=40)
    "Heat ramp from 1.2e5 to 2.52e5 W in 20...60 s: outlet from two phase to superheated vapour";
  Modelica.Blocks.Sources.Step portata(height=-0.2*w, offset=w, startTime=100) "Flow step -20 % at 100 s";
equation
  for i in 1:4 loop
    connect(portata.y, sorgente[i].in_w0);
    for j in 1:N - 1 loop
      calore[i, j].Q_flow = potenza.y/(N - 1);
      connect(calore[i, j].port, adattatore[i].heatPorts[j]);
    end for;
  end for;
  for k in 1:2 loop
    connect(sorgente[k].flange, originale[k].infl);
    connect(originale[k].outfl, pozzo[k].flange);
    connect(adattatore[k].DHT_port, originale[k].wall);
    connect(sorgente[2 + k].flange, marino[k].infl);
    connect(marino[k].outfl, pozzo[2 + k].flange);
    connect(adattatore[2 + k].DHT_port, marino[k].wall);
  end for;
  annotation (experiment(StartTime=0, StopTime=200, Tolerance=1e-8, Interval=0.2),
    Documentation(info="<html>
<p>Phase F4 (MT-12, MT-13). Two ThermoPower <code>Flow1DFV2ph</code> with H = 10 m (pressure state at the outlet,
Downstream, and at the inlet, Upstream) and the same two tubes as <code>ShipFlow1DFV2ph</code> rising 10 m in the ship
frame, ship at rest. Feedwater at 5.5 MPa and about 230 °C, uniform heating: two-phase outlet at steady state, then a
heat ramp that moves the outlet into superheated vapour (all the branches of the replicated average density are
crossed), then a flow step. <code>scripts/test_tp_gravity.py</code> checks that inlet pressure, outlet enthalpy and
mass agree to the solver tolerance.</p>
</html>"));
end TestShipPipe2phRest;
