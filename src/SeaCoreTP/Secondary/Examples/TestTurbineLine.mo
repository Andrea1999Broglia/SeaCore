within SeaCoreTP.Secondary.Examples;
model TestTurbineLine
  "SeaCoreTP turbine line on the bench of SeaCore.Secondary.Examples.TestTurbineLine: saturated steam, extractions and drain to fixed pressures"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  parameter SeaCore.Secondary.Data.Secondary ds;
  inner ThermoPower.System system;
  inner SeaCore.Environment.ShipMotion nave;
  ThermoPower.Water.SourcePressure gvVapore(redeclare package Medium = Medium, p0=ds.p_vapore,
    h=Medium.dewEnthalpy(Medium.setSat_p(ds.p_vapore)));
  SeaCoreTP.Secondary.TurbineLine linea(redeclare package Medium = Medium, ds=ds);
  ThermoPower.Water.SinkPressure degasatore(redeclare package Medium = Medium, p0=0.18e6, use_T=true, T=390);
  ThermoPower.Water.SinkPressure preriscaldatore(redeclare package Medium = Medium, p0=0.48e6, use_T=true, T=420);
  ThermoPower.Water.SinkMassFlow estrazione(redeclare package Medium = Medium, use_in_w0=true, p0=ds.p_condensatore,
    h=1.6e5) "Condensate extracted = steam at the LP exhaust";
  Modelica.Blocks.Sources.RealExpression m_condensa(y=linea.bp2.w);
  Modelica.Mechanics.Rotational.Sources.ConstantSpeed generatore(w_fixed=376.99);
  Modelica.Blocks.Sources.Constant apertura(k=0.9);
  Modelica.Blocks.Sources.Constant chiuso(k=0) "Bypass closed";
  Modelica.Blocks.Sources.Constant m_mare(k=ds.m_mare);
  Modelica.Blocks.Sources.Constant T_mare(k=ds.T_mare);
equation
  connect(gvVapore.flange, linea.port_vapore);
  connect(linea.port_drenaggio, degasatore.flange);
  connect(linea.port_spillamento_dea, degasatore.flange);
  connect(linea.port_spillamento_pre, preriscaldatore.flange);
  connect(linea.port_condensa, estrazione.flange);
  connect(m_condensa.y, estrazione.in_w0);
  connect(linea.flange, generatore.flange);
  connect(apertura.y, linea.apertura);
  connect(chiuso.y, linea.apertura_bypass);
  connect(m_mare.y, linea.m_mare);
  connect(T_mare.y, linea.T_mare);
  annotation (experiment(StartTime=0, StopTime=100, Tolerance=1e-6, Interval=0.1));
end TestTurbineLine;
