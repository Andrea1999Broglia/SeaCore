within SeaCore.SteamGenerator.Examples;
model LoopPrimarySteamFlowControl
  "Two-loop primary with the two steam generators, steam flow imposed through the admission valves by a flow controller: load reduction, then rods held and a prescribed steam-flow history (NS Savannah sea trial V-C1)"
  extends Modelica.Icons.Example;
  replaceable package Medium = Modelica.Media.Water.StandardWater;
  import Modelica.Units.SI;
  parameter SeaCore.Primary.Data.LoopPrimary dp;
  parameter SeaCore.SteamGenerator.Data.UTubeSteamGenerator dgv;
  parameter Real carico0(unit="1") = 0.6 "Steam flow before the test / initial (full-power) steam flow";
  parameter SI.Time t_riduzione = 100 "Start of the load reduction";
  parameter SI.Time durata_riduzione = 300 "Duration of the linear load reduction";
  parameter SI.Time t_prova = 1500 "Start of the test: rods held from here, prescribed steam-flow history";
  parameter Real profilo[:, 2] = [0, 1; 9, 0.557; 24, 0.449; 39, 0.424; 69, 0.424; 78, 0.335; 114, 0.316; 144, 0.297;
    600, 0.29]
    "Steam flow during the test (s from t_prova, fraction of the flow before the test): NS Savannah Fig. V-C1 (REF-129)";
  parameter Real k_portata(unit="1") = 0.02 "Gain of the flow controller (valve opening per kg/s of error)";
  parameter SI.Time Ti_portata = 2 "Integral time of the flow controller";
  parameter Real k_T(unit="1") = 0.02 "Gain of the rod controller before the test (withdrawal per kelvin)";
  parameter SI.Time Ti_T = 60 "Integral time of the rod controller before the test";
  parameter SeaCore.Reactor.Data.Feedbacks dfb "Reactivity feedback of the core";
  parameter SeaCore.Reactor.Data.Xenon dxe "Xenon (zero yields: no xenon)";
  parameter SI.MassFlowRate m0(fixed=false) "Initial steam flow of one SG";
  parameter SI.Temperature T_media0(fixed=false) "Initial mean primary temperature (reference of the rods before the test)";

  inner Modelica.Fluid.System system;
  inner SeaCore.Environment.ShipMotion nave;

  SeaCore.Primary.LoopPrimary primario(redeclare package Medium = Medium, dp=dp,
    scambioGV=SeaCore.ThermalHydraulics.Types.HeatTransferModel.DittusBoelter, nocciolo(dfb=dfb, dxe=dxe));
  SeaCore.SteamGenerator.UTubeSteamGenerator gv[2](redeclare each package Medium = Medium, each d=dgv,
    each n=2*dp.nNodi_gv, r={{0, dp.y_gv, 3}, {0, -dp.y_gv, 3}},
    each parete(T_start_nodi={559.0, 557.0, 555.3, 553.8, 552.5, 551.4, 550.4, 549.6, 548.8, 548.2},
      heatPorts_b(T(start={549.1, 548.6, 548.1, 547.7, 547.3, 547.0, 546.6, 546.3, 546.1, 545.8}))))
    "Guess values of the wall: full-power steady profile (the initialization of the U-tube SGs is fragile)";
  Modelica.Fluid.Valves.ValveCompressible valvola[2](redeclare each package Medium = Medium,
    each CvData=Modelica.Fluid.Types.CvTypes.Kv, each Kv=360, each p_nominal=dgv.p_nom, each dp_nominal=1e6,
    each m_flow_nominal=dgv.m_vapore_nom) "Admission valves (the turbine is a boundary condition here)";
  Modelica.Fluid.Sources.Boundary_pT turbina(redeclare package Medium = Medium, nPorts=2, p=4.5e6, T=530);
  Modelica.Fluid.Sources.MassFlowSource_T alimento[2](redeclare each package Medium = Medium, each nPorts=1,
    each use_m_flow_in=true, each T=dgv.T_alimento);
  Modelica.Blocks.Sources.RealExpression portataAlimento[2](y={gv[k].secondario.q_s
    + 10*(dgv.livello_nom - gv[k].livello) for k in 1:2}) "Feedwater = steam + level correction";
  Modelica.Blocks.Sources.CombiTimeTable carico(table=[0, 1; t_riduzione, 1; t_riduzione + durata_riduzione, carico0;
    [t_prova .+ profilo[:, 1], carico0*profilo[:, 2]]], extrapolation=Modelica.Blocks.Types.Extrapolation.HoldLastPoint)
    "Steam flow / initial steam flow";
  Modelica.Blocks.Continuous.LimPID regPortata[2](each controllerType=Modelica.Blocks.Types.SimpleController.PI,
    each k=k_portata, each Ti=Ti_portata, each yMax=1, each yMin=0.02,
    each initType=Modelica.Blocks.Types.Init.InitialOutput, each y_start=0.9) "Steam flow controllers on the valve openings";
  Modelica.Blocks.Sources.RealExpression m_rif[2](each y=m0*carico.y[1]) "Steam-flow set-point";
  Modelica.Blocks.Sources.RealExpression m_misura[2](y=valvola.m_flow) "Measured steam flow";
  Modelica.Blocks.Continuous.LimPID regBarre(controllerType=Modelica.Blocks.Types.SimpleController.PI, k=k_T, Ti=Ti_T,
    yMax=1, yMin=0, initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=primario.z_barre_start)
    "Rods on the mean temperature before the test";
  Modelica.Blocks.Sources.RealExpression T_rif(y=T_media0);
  Modelica.Blocks.Sources.RealExpression T_media(y=(primario.nocciolo.T_ingresso + primario.nocciolo.T_uscita)/2);
  Modelica.Blocks.Sources.RealExpression z_cmd(y=if time < t_prova then regBarre.y else z_tenuta)
    "Rods: on the mean temperature before the test, held during the test";
  SeaCore.Controls.PressureController regPressione(p_rif=dp.p_nom, Q0=dp.Q_perdite_prz)
    "Pressurizer spray, as in the ship (the Savannah pressure control stayed in automatic); the heaters stay at the losses (with both the initialization fails)";
  Modelica.Blocks.Continuous.FirstOrder misuraP(T=1, initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=dp.p_nom)
    "Pressure transmitter (1 s lag): keeps the controller out of the initialization system, which otherwise fails";
  Modelica.Blocks.Sources.BooleanConstant pompe[2](each k=true);
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);

  discrete Real z_tenuta(unit="1", start=primario.z_barre_start, fixed=true) "Rod withdrawal held during the test";
  SI.MassFlowRate m_vapore = sum(valvola.m_flow) "Total steam flow";
  SI.Power Q_vapore[2] = {gv[k].secondario.q_s*gv[k].secondario.h_s - gv[k].secondario.q_f*gv[k].secondario.h_f
    for k in 1:2} "Power carried away by the steam (minus the feedwater enthalpy)";

initial equation
  m0 = valvola[1].m_flow;
  T_media0 = T_media.y;
equation
  when time >= t_prova then
    z_tenuta = pre(z_cmd.y);
  end when;
  connect(gv[1].heatPorts_primario, primario.heatPorts_gv1);
  connect(gv[2].heatPorts_primario, primario.heatPorts_gv2);
  for k in 1:2 loop
    connect(gv[k].port_vapore, valvola[k].port_a);
    connect(valvola[k].port_b, turbina.ports[k]);
    connect(regPortata[k].y, valvola[k].opening);
    connect(m_rif[k].y, regPortata[k].u_s);
    connect(m_misura[k].y, regPortata[k].u_m);
    connect(alimento[k].ports[1], gv[k].port_alimento);
    connect(portataAlimento[k].y, alimento[k].m_flow_in);
  end for;
  connect(T_rif.y, regBarre.u_s);
  connect(T_media.y, regBarre.u_m);
  connect(z_cmd.y, primario.z_cmd);
  misuraP.u = primario.p_prz;
  connect(misuraP.y, regPressione.p);
  primario.Q_riscaldatori = dp.Q_perdite_prz;
  connect(regPressione.apertura_spray, primario.apertura_spray);
  connect(pompe.y, primario.pompa_accesa);
  connect(scram.y, primario.scram_manuale);

  annotation (experiment(StartTime=0, StopTime=2100, Tolerance=1e-7, Interval=0.5));
end LoopPrimarySteamFlowControl;
