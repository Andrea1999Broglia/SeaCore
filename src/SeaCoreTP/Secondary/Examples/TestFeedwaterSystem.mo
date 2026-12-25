within SeaCoreTP.Secondary.Examples;
model TestFeedwaterSystem "SeaCoreTP feedwater system with imposed boundaries: condensate from the hotwell, drains and extractions through ThermoPower orifices (dual of SeaCore.Secondary.Examples.TestFeedwaterSystem)"
  extends Modelica.Icons.Example;
  package Medium = ThermoPower.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Secondary.Data.Secondary ds;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.noInit)
    "Start from the start values, as SteamCycle";
  inner SeaCore.Environment.ShipMotion nave;
  SeaCoreTP.Secondary.FeedwaterSystem alimento(redeclare package Medium = Medium, ds=ds,
    degasatore(regimeIniziale=false), mantello(regimeIniziale=false),
    tubiPreriscaldatore(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaCondensa(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart),
    pompaAlimento(inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart));
  ThermoPower.Water.SourcePressure pozzoCaldo(redeclare package Medium = Medium, p0=7e3, use_T=true, T=311.1);
  ThermoPower.Water.SourceMassFlow drenaggio(redeclare package Medium = Medium, w0=5.66, p0=0.5e6,
    h=Medium.bubbleEnthalpy(Medium.setSat_p(0.5e6)));
  ThermoPower.Water.SourcePressure spillamentoDea(redeclare package Medium = Medium, p0=0.2e6, h=2.62e6);
  ThermoPower.Water.SourcePressure spillamentoPre(redeclare package Medium = Medium, p0=0.5e6,
    h=Medium.dewEnthalpy(Medium.setSat_p(0.5e6)));
  ThermoPower.Water.ValveVap orifizioDea(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=ds.Kv_degasatore, pnom=0.2e6, dpnom=2e4, wnom=4.3, rhonom=1.2, useThetaInput=false);
  ThermoPower.Water.ValveVap orifizioPre(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=ds.Kv_preriscaldatore, pnom=0.5e6, dpnom=2e4, wnom=2, rhonom=2.7, useThetaInput=false);
  ThermoPower.Water.SinkPressure gv(redeclare package Medium = Medium, p0=ds.p_vapore, use_T=true, T=415);
  Modelica.Blocks.Sources.Constant richiesta(k=42);
  SI.MassFlowRate w_alimento = -alimento.port_alimento.m_flow "Feedwater to the SGs";
  SI.MassFlowRate w_entrate = alimento.port_condensa.m_flow + alimento.ports_drenaggi[1].m_flow
    + alimento.port_spillamento_dea.m_flow + alimento.port_spillamento_pre.m_flow "Flows entering the system";
equation
  connect(pozzoCaldo.flange, alimento.port_condensa);
  connect(drenaggio.flange, alimento.ports_drenaggi[1]);
  connect(spillamentoDea.flange, orifizioDea.inlet);
  connect(orifizioDea.outlet, alimento.port_spillamento_dea);
  connect(spillamentoPre.flange, orifizioPre.inlet);
  connect(orifizioPre.outlet, alimento.port_spillamento_pre);
  connect(alimento.port_alimento, gv.flange);
  connect(richiesta.y, alimento.portata_richiesta);
  annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-6, Interval=0.1));
end TestFeedwaterSystem;
