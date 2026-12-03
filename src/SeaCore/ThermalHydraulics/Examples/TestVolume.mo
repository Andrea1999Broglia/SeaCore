within SeaCore.ThermalHydraulics.Examples;
model TestVolume "Volume: mixing of two streams, temperature step, hydrostatic head in roll"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;

  parameter SI.MassFlowRate m1 = 50 "Flow of stream 1";
  parameter SI.MassFlowRate m2 = 30 "Flow of stream 2";
  parameter SI.Temperature T1 = 553.15 "Temperature of stream 1 (280 °C)";
  parameter SI.Temperature T2 = 583.15 "Initial temperature of stream 2 (310 °C)";
  parameter SI.AbsolutePressure p = 15.5e6 "Discharge pressure";

  inner SeaCore.Environment.ShipMotion nave(rollio_amp=Modelica.Constants.pi/12, rollio_T=10);

  SeaCore.ThermalHydraulics.Volume miscelatore(redeclare package Medium = Medium,
    nPorts=3, V=2, r={0, 0, 0}, r_porte={{-1, 0, -0.5}, {1, 0, -0.5}, {0, 0, 1}},
    p_start=p, T_start=(m1*T1 + m2*T2)/(m1 + m2)) "Two inlets at the bottom, outlet at the top";
  SeaCore.ThermalHydraulics.Volume stagnante(redeclare package Medium = Medium,
    nPorts=2, V=1, r={0, 2, 0}, r_porte={{0, 2, 1}, {0, 3, -1}},
    p_start=p, T_start=T1, inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione)
    "Connected only at the top: port 2 is closed (zero flow: initial enthalpy imposed)";

  SeaCore.ThermalHydraulics.Pipe uscita(redeclare package Medium = Medium,
    r_a={0, 0, 1}, r_b={0, 0, 2}, A=0.05, dp_nom=1e4, m_flow_nom=m1 + m2, p_a_start=p,
    T_start=(m1*T1 + m2*T2)/(m1 + m2), m_flow_start=m1 + m2) "Discharge pipe of the mixer";
  SeaCore.ThermalHydraulics.Pipe collegamento(redeclare package Medium = Medium,
    r_a={0, 2, 1}, r_b={0, 2, 2}, A=0.01, dp_nom=1e4, m_flow_nom=10, m_flow_small=1, p_a_start=p, T_start=T1,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione)
    "Connecting pipe of the stagnant volume";
  Modelica.Fluid.Sources.MassFlowSource_T ingresso1(redeclare package Medium = Medium, nPorts=1, m_flow=m1, T=T1);
  Modelica.Fluid.Sources.MassFlowSource_T ingresso2(redeclare package Medium = Medium, nPorts=1, m_flow=m2,
    use_T_in=true);
  Modelica.Fluid.Sources.Boundary_pT scarico(redeclare package Medium = Medium, nPorts=2, p=p, T=T1);
  Modelica.Blocks.Sources.Step T2_in(height=-40, offset=T2, startTime=10) "Step of -40 K on stream 2";

equation
  connect(ingresso1.ports[1], miscelatore.ports[1]);
  connect(ingresso2.ports[1], miscelatore.ports[2]);
  connect(miscelatore.ports[3], uscita.port_a);
  connect(uscita.port_b, scarico.ports[1]);
  connect(stagnante.ports[1], collegamento.port_a);
  connect(collegamento.port_b, scarico.ports[2]);
  connect(T2_in.y, ingresso2.T_in);

  annotation (experiment(StartTime=0, StopTime=150, Tolerance=1e-8, Interval=0.05));
end TestVolume;
