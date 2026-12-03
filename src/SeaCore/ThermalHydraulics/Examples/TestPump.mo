within SeaCore.ThermalHydraulics.Examples;
model TestPump "Primary pump: nominal point on a pipe with friction, then coast-down with the motor disconnected"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter SI.AbsolutePressure p = 15.5e6 "Suction and discharge pressure";
  parameter SI.Temperature T = 553.15 "Suction temperature (cold leg, 280 °C)";
  parameter SI.Time t_stacco = 10 "Time at which the motor is disconnected";

  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.ThermalHydraulics.Pump pompa(redeclare package Medium = Medium,
    m_flow_nom=560, dp_nom=0.4e6, w_nom=188.5, J=100,
    d_nom=Medium.density_pT(p, T),
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart)
    "Data of a primary pump (docs/ASSUMPTIONS.md); 1800 rpm";
  SeaCore.ThermalHydraulics.Pipe circuito(redeclare package Medium = Medium,
    r_a={0, 0, 0}, r_b={10, 0, 0}, A=0.2, dp_nom=0.4e6, m_flow_nom=560,
    p_a_start=p + 0.4e6, p_b_start=p, T_start=T, m_flow_start=560)
    "Circuit resistance: same Δp as the pump at the nominal flow";
  Modelica.Fluid.Sources.Boundary_pT aspirazione(redeclare package Medium = Medium, nPorts=1, p=p, T=T);
  Modelica.Fluid.Sources.Boundary_pT scarico(redeclare package Medium = Medium, nPorts=1, p=p, T=T);

  Modelica.Mechanics.Rotational.Sources.Torque motore "Driving torque = hydraulic torque until the disconnection";
  Modelica.Blocks.Sources.RealExpression coppia(y=if time < t_stacco then pompa.tau_idr else 0);

equation
  connect(aspirazione.ports[1], pompa.port_a);
  connect(pompa.port_b, circuito.port_a);
  connect(circuito.port_b, scarico.ports[1]);
  connect(coppia.y, motore.tau);
  connect(motore.flange, pompa.flange);

  annotation (experiment(StartTime=0, StopTime=60, Tolerance=1e-8, Interval=0.05));
end TestPump;
