within SeaCore.SteamGenerator.Examples;
model TestUTubeSteamGenerator "Isolated SG: imposed primary (560 kg/s at 310 °C), steam valve; opening step (shrink & swell)"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.SteamGenerator.Data.UTubeSteamGenerator d;
  parameter Integer nGV = 5 "Nodes per tube leg";
  parameter SI.Area A_tubi = d.N_tubi*Modelica.Constants.pi*d.D_i^2/4 "Primary-side flow area";

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  // Primary side: U-tubes with Dittus-Boelter
  Modelica.Fluid.Sources.MassFlowSource_T primarioIn(redeclare package Medium = Medium, nPorts=1, m_flow=560, T=583.15);
  SeaCore.ThermalHydraulics.Pipe salita(redeclare package Medium = Medium, nNodi=nGV, r_a={0, 3.5, 0},
    r_b={0, 3.5, 6}, L=d.L_tubo/2, A=A_tubi, D_h=d.D_i, dp_nom=1e5, m_flow_nom=560,
    scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, n_Pr=0.3,
    p_a_start=15.6e6, T_start=573.15, m_flow_start=560);
  SeaCore.ThermalHydraulics.Pipe discesa(redeclare package Medium = Medium, nNodi=nGV, r_a={0, 3.5, 6},
    r_b={0, 3.5, 0}, L=d.L_tubo/2, A=A_tubi, D_h=d.D_i, dp_nom=1e5, m_flow_nom=560,
    scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, n_Pr=0.3,
    p_a_start=15.5e6, T_start=558.15, m_flow_start=560);
  Modelica.Fluid.Sources.Boundary_pT primarioOut(redeclare package Medium = Medium, nPorts=1, p=15.4e6, T=553.15);

  SeaCore.SteamGenerator.UTubeSteamGenerator gv(redeclare package Medium = Medium, d=d, n=2*nGV);

  // Secondary side: steam valve to the turbine chest, feedwater with level correction
  Modelica.Fluid.Valves.ValveCompressible valvola(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=360, p_nominal=d.p_nom, dp_nominal=1e6, m_flow_nominal=d.m_vapore_nom);
  Modelica.Fluid.Sources.Boundary_pT turbina(redeclare package Medium = Medium, nPorts=1, p=4.5e6, T=530);
  Modelica.Blocks.Sources.Step apertura(height=0.1, offset=0.9, startTime=100) "Opening step +10 % at 100 s";
  Modelica.Fluid.Sources.MassFlowSource_T alimento(redeclare package Medium = Medium, nPorts=1, use_m_flow_in=true,
    T=d.T_alimento);
  Modelica.Blocks.Sources.RealExpression portataAlimento(y=gv.secondario.q_s + 10*(d.livello_nom - gv.livello))
    "Feedwater = steam + 10 (kg/s)/m of level error";

  SI.HeatFlowRate Q_prim = salita.m_flow[1]*inStream(salita.port_a.h_outflow) - discesa.m_flow[nGV + 1]*discesa.medium[nGV].h
    "Power given by the primary (balance at the ports)";

equation
  connect(primarioIn.ports[1], salita.port_a);
  connect(salita.port_b, discesa.port_a);
  connect(discesa.port_b, primarioOut.ports[1]);
  for i in 1:nGV loop
    connect(salita.heatPorts[i], gv.heatPorts_primario[i]);
    connect(discesa.heatPorts[i], gv.heatPorts_primario[nGV + i]);
  end for;
  connect(gv.port_vapore, valvola.port_a);
  connect(valvola.port_b, turbina.ports[1]);
  connect(apertura.y, valvola.opening);
  connect(alimento.ports[1], gv.port_alimento);
  connect(portataAlimento.y, alimento.m_flow_in);

  annotation (experiment(StartTime=0, StopTime=400, Tolerance=1e-7, Interval=0.1));
end TestUTubeSteamGenerator;
