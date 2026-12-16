within SeaCore.SteamGenerator;
model HelicalSteamGenerator
  "Once-through helical-tube SG (iPWR): tubes with Friedel friction and two-phase heat transfer, tube wall"
  extends SeaCore.SteamGenerator.Interfaces.OnceThroughModule;
  import Modelica.Units.SI;

  parameter Boolean regimeIniziale = false
    "true: wall and tubes at steady state at the start (difficult convergence with the phase change); false: start values"
    annotation (Evaluate=true);
  parameter Boolean pareteRegimeIniziale = regimeIniziale
    "true: wall at steady state at the start (linear problem, also with the tubes from the start values)" annotation (Evaluate=true);

  SeaCore.ThermalHydraulics.Pipe tubi(redeclare package Medium = Medium, nNodi=n, r_a=r_ingresso, r_b=r_uscita,
    L=d.L_tubo, A=d.A_tubi, D_h=d.D_i, D_spira=d.D_spira,
    attrito=SeaCore.ThermalHydraulics.Types.FrictionModel.Darcy,
    scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.Bifase, x_dryout=d.x_dryout,
    dp_nom=1e5, m_flow_nom=d.m_vapore, m_flow_small=0.01*d.m_vapore,
    inizializzazione=if regimeIniziale then SeaCore.ThermalHydraulics.Types.Initialization.Regime
      else SeaCore.ThermalHydraulics.Types.Initialization.ValoriStart,
    p_a_start=p_start + 3e5, p_b_start=p_start, T_start=T_start, h_start_nodi=h_start_tubi, m_flow_start=d.m_vapore)
    "Helical tubes (N_tubi in parallel represented by one mean tube)"
    annotation (Placement(transformation(extent={{-60,-22},{60,22}}, rotation=90, origin={30,0})));
  SeaCore.ThermalHydraulics.PlaneWall parete(nNodi=n, A=d.A_parete, s=d.s_tubo, lambda=d.lambda_tubo,
    rho=d.rho_tubo, c=d.c_tubo, regimeIniziale=pareteRegimeIniziale, T_start=T_parete_start,
    T_start_nodi=T_parete_start_nodi) "Tube wall"
    annotation (Placement(transformation(extent={{-45,-25},{45,25}}, rotation=90, origin={-35,0})));

equation
  Q_secondario = tubi.Q_tot;
  T_vapore = tubi.medium[n].T;
  surriscaldamento = tubi.medium[n].T - tubi.sat[n].Tsat;
  x_uscita = tubi.x[n];
  M_secondario = sum(tubi.M);
  U_secondario = sum(tubi.U);
  m_vapore_uscita = tubi.m_flow[n + 1];
  h_vapore_uscita = tubi.medium[n].h;
  connect(heatPorts_primario, parete.heatPorts_a)
    annotation (Line(points={{-100,0},{-47.5,0}}, color={191,0,0}, thickness=0.5));
  connect(parete.heatPorts_b, tubi.heatPorts)
    annotation (Line(points={{-22.5,-0},{19,0}}, color={191,0,0}, thickness=0.5));
  connect(port_alimento, tubi.port_a)
    annotation (Line(points={{0,-100},{0,-80},{30,-80},{30,-60}}, color={0,127,255}, thickness=0.5));
  connect(tubi.port_b, port_vapore)
    annotation (Line(points={{30,60},{30,80},{0,80},{0,100}}, color={0,127,255}, thickness=0.5));
  annotation (Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}})),
    Documentation(info="<html>
<p>Once-through SG module: the <code>N_tubi</code> helical tubes are a single <code>Pipe</code> with the total
cross section (<code>attrito=Darcy</code> with Friedel and Ito, <code>scambio=Bifase</code> with Chen, dryout and Groeneveld) and a
<code>PlaneWall</code> of Inconel 690. The primary side (shell) is not in the module: it belongs to the integral primary,
which connects to <code>heatPorts_primario</code> in counter-flow (the primary enters from the top, node n).</p>
<p>No level and no dome: the feedwater flow directly sets steam production and superheat.
Default initialization from the start values (tubes full of liquid): the SG reaches steady state in a few minutes.</p>
</html>"));
end HelicalSteamGenerator;
