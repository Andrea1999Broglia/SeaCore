within SeaCore.Secondary.Examples;
model SteamCycle "Cycle of a turbogenerator between imposed saturated steam (SG) and feedwater return: steady state and opening step"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Secondary.Data.Secondary ds;

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  Modelica.Fluid.Sources.Boundary_ph gvVapore(redeclare package Medium = Medium, nPorts=1, p=ds.p_vapore,
    h=Medium.dewEnthalpy(Medium.setSat_p(ds.p_vapore))) "Saturated steam from the SGs";
  // Initialization from the start values (the steady state of the coupled cycle is a nonlinear system too large for
  // the initialization): the cycle reaches steady state by itself in the first 300 s.
  SeaCore.Secondary.Components.TurbineLine linea(redeclare package Medium = Medium, ds=ds,
    cassa(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    crossover(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    separatore(regimeIniziale=false), condensatore(regimeIniziale=false));
  SeaCore.Secondary.Components.FeedwaterSystem alimento(redeclare package Medium = Medium, ds=ds,
    degasatore(regimeIniziale=false), mantello(regimeIniziale=false),
    tubiPreriscaldatore(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaCondensa(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaAlimento(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart));
  Modelica.Fluid.Sources.Boundary_pT gvAlimento(redeclare package Medium = Medium, nPorts=1, p=ds.p_vapore, T=415)
    "Feedwater inlet into the SGs";
  Modelica.Mechanics.Rotational.Sources.ConstantSpeed generatore(w_fixed=376.99) "TG at 3600 rpm";
  Modelica.Blocks.Sources.Step apertura(height=-0.2, offset=0.9, startTime=600) "Load reduction at 600 s";
  Modelica.Blocks.Sources.Constant m_mare(k=ds.m_mare);
  Modelica.Blocks.Sources.Constant T_mare(k=ds.T_mare);
  Modelica.Blocks.Sources.RealExpression richiesta(y=linea.m_vapore) "Feedwater = steam";

  SI.Power Q_ciclo = linea.valvola.port_a.m_flow*inStream(linea.valvola.port_a.h_outflow)
    + alimento.port_alimento.m_flow*alimento.port_alimento.h_outflow "Power received by the cycle (steam minus feedwater)";
  Real rendimento(unit="1") = (linea.W - alimento.W_pompe)/Q_ciclo "Net cycle efficiency (mechanical)";

equation
  connect(gvVapore.ports[1], linea.port_vapore);
  connect(linea.port_condensa, alimento.port_condensa);
  connect(linea.port_drenaggio, alimento.ports_drenaggi[1]);
  connect(linea.port_spillamento_pre, alimento.port_spillamento_pre);
  connect(linea.port_spillamento_dea, alimento.port_spillamento_dea);
  connect(alimento.port_alimento, gvAlimento.ports[1]);
  connect(linea.flange, generatore.flange);
  connect(apertura.y, linea.apertura);
  linea.apertura_bypass = 0;
  connect(m_mare.y, linea.m_mare);
  connect(T_mare.y, linea.T_mare);
  connect(richiesta.y, alimento.portata_richiesta);

  annotation (experiment(StartTime=0, StopTime=1200, Tolerance=1e-6, Interval=0.5));
end SteamCycle;
