within SeaCoreTP.ThermalHydraulics.Examples;
model TestShipPipeFEM "Ship at rest: ShipFlow1DFEM identical to ThermoPower Flow1DFEM with H, three capacitances, through flow reversal"
  extends Modelica.Icons.Example;
  import ThermoPower.Choices.Flow1D.HCtypes;
  import ThermoPower.Choices.Flow1D.FFtypes;
  parameter Modelica.Units.SI.MassFlowRate w = 10 "Nominal flow";
  parameter Modelica.Units.SI.Power Q = 1e6 "Heat to each pipe (reversed at -w/2 and +50 %: h up to 1.5 MJ/kg, liquid)";
  parameter Modelica.Units.SI.AbsolutePressure p_out = 15.5e6 "Outlet pressure";
  parameter Modelica.Units.SI.SpecificEnthalpy h_in = 1.2e6 "Enthalpy of the water entering from either end";
  parameter Integer N = 7 "Nodes (odd, for HCtypes.Middle)";
  parameter Modelica.Units.SI.Length L = 12 "Pipe length";
  parameter Modelica.Units.SI.Length omega = 0.35 "Wet perimeter";
  parameter HCtypes cap[3] = {HCtypes.Downstream, HCtypes.Middle, HCtypes.Upstream};
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave "At rest";
  ThermoPower.Water.Flow1DFEM originale[3](each N=N, each L=L, each H=10, each A=0.01, each omega=omega,
    each Dhyd=0.1, each wnom=w, each FFtype=FFtypes.OpPoint, each dpnom=2e4, each rhonom=700,
    HydraulicCapacitance=cap, each pstart=p_out, each hstartin=h_in, each hstartout=h_in + Q/w)
    "ThermoPower, 10 m rise over 12 m";
  SeaCoreTP.ThermalHydraulics.ShipFlow1DFEM marino[3](each r_a={1, 2, -3}, each r_b={1, 2, 7}, tubo(each N=N,
    each L=L, each A=0.01, each omega=omega, each Dhyd=0.1, each wnom=w, each FFtype=FFtypes.OpPoint,
    each dpnom=2e4, each rhonom=700, HydraulicCapacitance=cap, each pstart=p_out, each hstartin=h_in,
    each hstartout=h_in + Q/w)) "Same pipe, head from the ship at rest";
  ThermoPower.Water.SourceMassFlow sorgente[6](each w0=w, each h=h_in, each p0=p_out, each use_in_w0=true);
  ThermoPower.Water.SinkPressure pozzo[6](each p0=p_out, each h=h_in);
  SeaCoreTP.Interfaces.HeatPortsDHTNodes adattatore[6](each N=N, each S=omega*L);
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow calore[6, N - 1];
  Modelica.Blocks.Sources.Ramp portata(height=-1.5*w, offset=w, startTime=20, duration=20)
    "Flow from +w to -w/2 between 20 and 40 s: reversal at 33.3 s";
  Modelica.Blocks.Sources.Step potenza(height=0.5*Q, offset=Q, startTime=60) "Heat step +50 % at 60 s";
  Modelica.Units.SI.Power Q_porte[6] = {sum(calore[i, j].Q_flow for j in 1:N - 1) for i in 1:6}
    "Heat given by the MSL ports";
equation
  for i in 1:6 loop
    connect(portata.y, sorgente[i].in_w0);
    for j in 1:N - 1 loop
      calore[i, j].Q_flow = potenza.y/(N - 1);
      connect(calore[i, j].port, adattatore[i].heatPorts[j]);
    end for;
  end for;
  for k in 1:3 loop
    connect(sorgente[k].flange, originale[k].infl);
    connect(originale[k].outfl, pozzo[k].flange);
    connect(adattatore[k].DHT_port, originale[k].wall);
    connect(sorgente[3 + k].flange, marino[k].infl);
    connect(marino[k].outfl, pozzo[3 + k].flange);
    connect(adattatore[3 + k].DHT_port, marino[k].wall);
  end for;
  annotation (experiment(StartTime=0, StopTime=120, Tolerance=1e-8, Interval=0.2),
    Documentation(info="<html>
<p>Phase F3 (MT-16). Three ThermoPower <code>Flow1DFEM</code> with H = 10 m (hydraulic capacitance Downstream, Middle,
Upstream) and the same three pipes as <code>ShipFlow1DFEM</code> rising 10 m in the ship frame, ship at rest, heated
through <code>Interfaces.HeatPortsDHTNodes</code>. The flow ramps from +w to &minus;w/2 between 20 and 40 s (reversal),
then the heat steps up at 60 s. <code>scripts/test_tp_gravity.py</code> checks that inlet pressure, the enthalpy at both
ends and the mass agree to the solver tolerance, and that the heat of the ports reaches the fluid.</p>
</html>"));
end TestShipPipeFEM;
