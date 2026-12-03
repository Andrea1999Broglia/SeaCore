within SeaCore.Secondary.Examples;
model TestTurbineLine "Turbine line with imposed boundaries: saturated steam, extractions and drain to fixed pressures"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  parameter SeaCore.Secondary.Data.Secondary ds;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  Modelica.Fluid.Sources.Boundary_ph gvVapore(redeclare package Medium = Medium, nPorts=1, p=ds.p_vapore,
    h=Medium.dewEnthalpy(Medium.setSat_p(ds.p_vapore)));
  SeaCore.Secondary.Components.TurbineLine linea(redeclare package Medium = Medium, ds=ds);
  Modelica.Fluid.Sources.Boundary_pT degasatore(redeclare package Medium = Medium, nPorts=2, p=0.18e6, T=390);
  Modelica.Fluid.Sources.Boundary_pT preriscaldatore(redeclare package Medium = Medium, nPorts=1, p=0.48e6, T=420);
  Modelica.Fluid.Sources.MassFlowSource_T estrazione(redeclare package Medium = Medium, nPorts=1, use_m_flow_in=true, T=310);
  Modelica.Blocks.Sources.RealExpression m_condensa(y=-linea.bp2.m_flow) "Extracted condensate = steam at the LP exhaust";
  Modelica.Mechanics.Rotational.Sources.ConstantSpeed generatore(w_fixed=376.99);
  Modelica.Blocks.Sources.Constant apertura(k=0.9);
  Modelica.Blocks.Sources.Constant m_mare(k=ds.m_mare);
  Modelica.Blocks.Sources.Constant T_mare(k=ds.T_mare);

equation
  connect(gvVapore.ports[1], linea.port_vapore);
  connect(linea.port_drenaggio, degasatore.ports[1]);
  connect(linea.port_spillamento_dea, degasatore.ports[2]);
  connect(linea.port_spillamento_pre, preriscaldatore.ports[1]);
  connect(linea.port_condensa, estrazione.ports[1]);
  connect(m_condensa.y, estrazione.m_flow_in);
  connect(linea.flange, generatore.flange);
  connect(apertura.y, linea.apertura);
  linea.apertura_bypass = 0;
  connect(m_mare.y, linea.m_mare);
  connect(T_mare.y, linea.T_mare);
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-6, Interval=0.1));
end TestTurbineLine;
