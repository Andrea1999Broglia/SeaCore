within SeaCoreTP.Secondary.Examples;
model SteamCycle
  "SeaCoreTP cycle of a turbogenerator on the bench of SeaCore.Secondary.Examples.SteamCycle: imposed saturated steam and feedwater return, steady state and opening step"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Secondary.Data.Secondary ds;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.noInit)
    "Start from the start values, as the SeaCore bench (the cycle reaches steady state in the first 300 s)";
  inner SeaCore.Environment.ShipMotion nave;
  ThermoPower.Water.SourcePressure gvVapore(redeclare package Medium = Medium, p0=ds.p_vapore,
    h=Medium.dewEnthalpy(Medium.setSat_p(ds.p_vapore))) "Saturated steam from the SGs";
  SeaCoreTP.Secondary.TurbineLine linea(redeclare package Medium = Medium, ds=ds,
    separatore(regimeIniziale=false), condensatore(regimeIniziale=false));
  SeaCoreTP.Secondary.FeedwaterSystem alimento(redeclare package Medium = Medium, ds=ds,
    degasatore(regimeIniziale=false), mantello(regimeIniziale=false),
    tubiPreriscaldatore(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaCondensa(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaAlimento(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart));
  ThermoPower.Water.SinkPressure gvAlimento(redeclare package Medium = Medium, p0=ds.p_vapore, use_T=true, T=415)
    "Feedwater inlet into the SGs";
  Modelica.Mechanics.Rotational.Sources.ConstantSpeed generatore(w_fixed=376.99) "TG at 3600 rpm";
  Modelica.Blocks.Sources.Step apertura(height=-0.2, offset=0.9, startTime=600) "Load reduction at 600 s";
  Modelica.Blocks.Sources.Constant chiuso(k=0) "Bypass closed";
  Modelica.Blocks.Sources.Constant m_mare(k=ds.m_mare);
  Modelica.Blocks.Sources.Constant T_mare(k=ds.T_mare);
  Modelica.Blocks.Sources.RealExpression richiesta(y=linea.m_vapore) "Feedwater = steam";
  SI.Power Q_ciclo = linea.valvola.w*inStream(linea.valvola.inlet.h_outflow)
    + alimento.port_alimento.m_flow*alimento.port_alimento.h_outflow "Power received by the cycle (steam minus feedwater)";
  Real rendimento(unit="1") = (linea.W - alimento.W_pompe)/Q_ciclo "Net cycle efficiency (mechanical)";
equation
  connect(gvVapore.flange, linea.port_vapore);
  connect(linea.port_condensa, alimento.port_condensa);
  connect(linea.port_drenaggio, alimento.ports_drenaggi[1]);
  connect(linea.port_spillamento_pre, alimento.port_spillamento_pre);
  connect(linea.port_spillamento_dea, alimento.port_spillamento_dea);
  connect(alimento.port_alimento, gvAlimento.flange);
  connect(linea.flange, generatore.flange);
  connect(apertura.y, linea.apertura);
  connect(chiuso.y, linea.apertura_bypass);
  connect(m_mare.y, linea.m_mare);
  connect(T_mare.y, linea.T_mare);
  connect(richiesta.y, alimento.portata_richiesta);
  annotation (experiment(StartTime=0, StopTime=1200, Tolerance=1e-6, Interval=0.5),
    Documentation(info="<html>
<p>Phase F5 of SeaCoreTP: the bench of <code>SeaCore.Secondary.Examples.SteamCycle</code> with
<code>SeaCoreTP.Secondary.TurbineLine</code> and <code>FeedwaterSystem</code> (ThermoPower turbine sections, valves
and headers; SeaCore pumps, heater tubes and two-phase vessels, TP-D-13, TP-D-16…TP-D-18). <code>scripts/test_tp_secondary.py</code>
repeats the checks of <code>test_steam_cycle.py</code> and compares the two cycles.</p>
</html>"));
end SteamCycle;
