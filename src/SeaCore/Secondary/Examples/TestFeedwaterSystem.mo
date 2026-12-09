within SeaCore.Secondary.Examples;
model TestFeedwaterSystem "Feedwater system with imposed boundaries: condensate from the hotwell, drains and extractions from the line"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  parameter SeaCore.Secondary.Data.Secondary ds;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.Secondary.Components.FeedwaterSystem alimento(redeclare package Medium = Medium, ds=ds,
    pidAlimento(xi_start=0.6, limiter(u(start=0.6))), valvolaAlimento(opening(start=0.6)))
    "Start value of the feedwater valve opening near its steady state (0.60 at 42 kg/s): without it Dymola starts the
     initialization from the closed valve (start 0) and its Newton iterations reach negative pressures";
  Modelica.Fluid.Sources.Boundary_pT pozzoCaldo(redeclare package Medium = Medium, nPorts=1, p=7e3, T=311.1);
  Modelica.Fluid.Sources.MassFlowSource_h drenaggio(redeclare package Medium = Medium, nPorts=1, m_flow=5.66,
    h=Medium.bubbleEnthalpy(Medium.setSat_p(0.5e6)));
  Modelica.Fluid.Sources.Boundary_ph spillamentoDea(redeclare package Medium = Medium, nPorts=1, p=0.2e6, h=2.62e6);
  Modelica.Fluid.Sources.Boundary_ph spillamentoPre(redeclare package Medium = Medium, nPorts=1, p=0.5e6,
    h=Medium.dewEnthalpy(Medium.setSat_p(0.5e6)));
  Modelica.Fluid.Valves.ValveCompressible orifizioDea(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=ds.Kv_degasatore, p_nominal=0.2e6, dp_nominal=2e4, m_flow_nominal=4.3);
  Modelica.Fluid.Valves.ValveCompressible orifizioPre(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=ds.Kv_preriscaldatore, p_nominal=0.5e6, dp_nominal=2e4, m_flow_nominal=2);
  Modelica.Blocks.Sources.Constant aperto(k=1);
  Modelica.Fluid.Sources.Boundary_pT gv(redeclare package Medium = Medium, nPorts=1, p=ds.p_vapore, T=415);
  Modelica.Blocks.Sources.Constant richiesta(k=42);

equation
  connect(pozzoCaldo.ports[1], alimento.port_condensa);
  connect(drenaggio.ports[1], alimento.ports_drenaggi[1]);
  connect(spillamentoDea.ports[1], orifizioDea.port_a);
  connect(orifizioDea.port_b, alimento.port_spillamento_dea);
  connect(spillamentoPre.ports[1], orifizioPre.port_a);
  connect(orifizioPre.port_b, alimento.port_spillamento_pre);
  connect(aperto.y, orifizioDea.opening);
  connect(aperto.y, orifizioPre.opening);
  connect(alimento.port_alimento, gv.ports[1]);
  connect(richiesta.y, alimento.portata_richiesta);
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-6, Interval=0.1));
end TestFeedwaterSystem;
