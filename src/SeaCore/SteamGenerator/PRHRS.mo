within SeaCore.SteamGenerator;
model PRHRS
  "Passive residual heat removal of a once-through SG module (as SMART): steam from the SG to a heat exchanger in a tank, condensate back to the SG inlet"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium annotation (choicesAllMatching=true);

  parameter SeaCore.SteamGenerator.Data.PRHRS d = SeaCore.SteamGenerator.Data.PRHRS() "Train data";
  parameter SI.Position r_vapore[3] = {0, 0, 8} "Steam take-off (SG outlet) in the ship frame";
  parameter SI.Position r_ritorno[3] = {0, 0, 0} "Condensate return (SG feedwater inlet) in the ship frame";
  parameter Integer nNodi_hx = 6 "Nodes of the heat exchanger";
  parameter Medium.AbsolutePressure p_start = 5.5e6 "Initial pressure (that of the SG)";
  final parameter SI.Position r_hx_alto[3] = {r_vapore[1], r_vapore[2], d.z_hx_alto};
  final parameter SI.Position r_hx_basso[3] = {r_vapore[1], r_vapore[2], d.z_hx_basso};

  Modelica.Blocks.Interfaces.BooleanInput attivo "PRHRS signal (scram): opens the valves after d.t_ritardo"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.BooleanOutput aperto "PRHRS valves open (main steam and feedwater to be isolated)"
    annotation (Placement(transformation(extent={{100,30},{120,50}})));
  Modelica.Blocks.Interfaces.RealOutput M_circuito(unit="kg") "Water mass in the PRHRS circuit"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  Modelica.Fluid.Interfaces.FluidPort_a port_vapore(redeclare package Medium = Medium) "From the SG (steam outlet)"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_ritorno(redeclare package Medium = Medium) "To the SG (feedwater inlet)"
    annotation (Placement(transformation(extent={{90,-70},{110,-50}})));

  // Circuit: in normal service stagnant steam up to the heat exchanger, cold condensate in the exchanger and in the return
  // up to the closed valve (stagnant branches: relative pressures and regularisation at 0.1 of the design flow)
  SeaCore.ThermalHydraulics.Pipe lineaVapore(redeclare package Medium = Medium, nNodi=2, r_a=r_vapore,
    r_b=r_hx_alto, A=Modelica.Constants.pi*d.D_vapore^2/4, dp_nom=0.3*d.dp_nom, m_flow_nom=d.m_flow_nom,
    m_flow_small=0.1*d.m_flow_nom, pressioneRelativa=true,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione, p_a_start=p_start,
    h_start=Medium.dewEnthalpy(Medium.setSat_p(p_start)) + 1e4) "Steam line (rising)"
    annotation (Placement(transformation(extent={{9,75},{41,89}})));
  SeaCore.ThermalHydraulics.Pipe scambiatore(redeclare package Medium = Medium, nNodi=nNodi_hx, r_a=r_hx_alto,
    r_b=r_hx_basso, L=d.L_tubi, A=d.N_tubi*Modelica.Constants.pi*d.D_i^2/4, D_h=d.D_i, A_scambio=d.A_scambio,
    scambio=SeaCore.ThermalHydraulics.Types.HeatTransferModel.Costante, alpha_nom=d.alpha_interno,
    dp_nom=0.3*d.dp_nom, m_flow_nom=d.m_flow_nom, m_flow_small=0.1*d.m_flow_nom, pressioneRelativa=true,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione, p_a_start=p_start,
    T_start=d.T_vasca) "Tubes of the condensing heat exchanger (descending)"
    annotation (Placement(transformation(extent={{-20,-9},{20,9}}, rotation=-90, origin={55,45})));
  SeaCore.ThermalHydraulics.Pipe lineaRitorno(redeclare package Medium = Medium, nNodi=3, r_a=r_hx_basso,
    r_b=r_ritorno, A=Modelica.Constants.pi*d.D_ritorno^2/4, dp_nom=0.3*d.dp_nom, m_flow_nom=d.m_flow_nom,
    m_flow_small=0.1*d.m_flow_nom, pressioneRelativa=true,
    inizializzazione=SeaCore.ThermalHydraulics.Types.Initialization.RegimePressione, p_a_start=p_start,
    T_start=d.T_vasca) "Condensate return line (descending)"
    annotation (Placement(transformation(extent={{-15,-7},{15,7}}, rotation=-90, origin={55,-8})));
  Modelica.Fluid.Valves.ValveLinear valvola(redeclare package Medium = Medium, dp_nominal=0.1*d.dp_nom,
    m_flow_nominal=d.m_flow_nom) "PRHRS isolation valve (on the return, as in SMART)"
    annotation (Placement(transformation(extent={{-8,8},{8,-8}}, rotation=-90, origin={55,-40})));
  Modelica.Blocks.Sources.RealExpression comando(y=if attivo_ritardato then 1 else 0)
    "Tight shut-off: with a leakage of even 1e-4 the SG pressure drop (3 bar) pushes a reverse flow of
    about 0.03 kg/s, below m_flow_small, and the regularised enthalpy transport makes the energy of the nodes drift"
    annotation (Placement(transformation(extent={{-73,-48},{-47,-32}})));
  Modelica.Blocks.Continuous.FirstOrder manovra(T=d.T_valvole, initType=Modelica.Blocks.Types.Init.InitialOutput,
    y_start=0) "Valve stroke"
    annotation (Placement(transformation(extent={{-30,-50},{-10,-30}})));

  // Tank (ECT)
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor pareteVasca[nNodi_hx](
    each G=d.alpha_esterno*d.A_scambio/nNodi_hx) "Tube wall and heat transfer to the tank water"
    annotation (Placement(transformation(extent={{65,38},{79,52}})));
  Modelica.Thermal.HeatTransfer.Components.HeatCapacitor vasca(C=d.V_vasca*995*4180,
    T(start=d.T_vasca, fixed=true)) "Tank water (heat capacity only)"
    annotation (Placement(transformation(extent={{78,52},{98,72}})));

  discrete Boolean attivo_ritardato(start=false, fixed=true) "Valves open (signal + delay), latched";
  discrete SI.Time t_segnale(start=-1, fixed=true) "Time of the signal";
  SI.HeatFlowRate Q_vasca = -sum(scambiatore.heatPorts.Q_flow) "Power given to the tank";
  SI.MassFlowRate m_flow = valvola.m_flow "Circulation flow (towards the SG)";
  SI.Mass M = sum(lineaVapore.M) + sum(scambiatore.M) + sum(lineaRitorno.M) "Water in the PRHRS circuit";

equation
  aperto = attivo_ritardato;
  M_circuito = M;
  when attivo then
    t_segnale = time;
  end when;
  when attivo and time >= pre(t_segnale) + d.t_ritardo and pre(t_segnale) >= 0 then
    attivo_ritardato = true;
  end when;
  connect(comando.y, manovra.u)
    annotation (Line(points={{-45.7,-40},{-32,-40}}, color={0,0,127}, thickness=0.25));
  valvola.opening = min(1, max(0, manovra.y)) "Bounded: the filter gives -1e-21 around zero";
  connect(port_vapore, lineaVapore.port_a)
    annotation (Line(points={{0,100},{0,82},{9,82}}, color={0,127,255}, thickness=0.5));
  connect(lineaVapore.port_b, scambiatore.port_a)
    annotation (Line(points={{41,82},{55,82},{55,65}}, color={0,127,255}, thickness=0.5));
  connect(scambiatore.port_b, lineaRitorno.port_a)
    annotation (Line(points={{55,25},{55,7}}, color={0,127,255}, thickness=0.5));
  connect(lineaRitorno.port_b, valvola.port_a)
    annotation (Line(points={{55,-23},{55,-32}}, color={0,127,255}, thickness=0.5));
  connect(valvola.port_b, port_ritorno)
    annotation (Line(points={{55,-48},{55,-60},{100,-60}}, color={0,127,255}, thickness=0.5));
  for i in 1:nNodi_hx loop
    connect(scambiatore.heatPorts[i], pareteVasca[i].port_a)
      annotation (Line(points={{59.5,45},{65,45}}, color={191,0,0}, thickness=0.5));
    connect(pareteVasca[i].port_b, vasca.port)
      annotation (Line(points={{79,45},{88,45},{88,52}}, color={191,0,0}, thickness=0.5));
  end for;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{0,60},{0,100}}, color={191,0,0}, thickness=1),
      Rectangle(extent={{-90,60},{90,-90}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Line(points={{-90,52},{-75,68},{-60,52},{-45,68},{-30,52},{-15,68},{0,52},{15,68},{30,52},{45,68},{60,52},{75,68},{90,52}}, color={0,127,255}, thickness=0.5, smooth=Smooth.Bezier),
      Line(points={{-50,-70},{50,-60.8333},{50,-51.6667},{-50,-42.5},{-50,-33.3333},{50,-24.1667},{50,-15},{-50,-5.83333},{-50,3.33333},{50,12.5},{50,21.6667},{-50,30.8333},{-50,40}}, color={191,0,0}, thickness=1),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{42,76},{99,20}}, lineColor={215,235,255}, fillColor={215,235,255}, fillPattern=FillPattern.Solid, radius=8),
      Line(points={{-9,-40},{47,-40}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-100,0},{-85,0},{-85,-40},{-74,-40}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash)}),
    Documentation(info="<html>
<p>One train of the SMART PRHRS (docs/REFERENCES.md REF-30, REF-31): on scram the PRHRS valves open (here
<code>d.t_ritardo</code> after the signal) while main steam and feedwater are isolated by the model that uses it; the
secondary side of the SG becomes a closed circuit in natural circulation: the steam rises in <code>lineaVapore</code>
to the heat exchanger immersed in the tank, condenses, and the condensate descends in <code>lineaRitorno</code> to
the feedwater inlet of the SG. The driving head is the difference between the condensate column (from the exchanger at elevation
<code>d.z_hx_basso</code> to the SG inlet) and the steam and mixture in the SG and in the steam line.</p>
<p>In normal service the circuit is full of stagnant steam up to the exchanger and of cold condensate in the exchanger and
in the return, with the valve tightly closed (dead-end branch, pressure set by the steam take-off): stagnant branches with
relative pressures and regularisation at 0.1 of the design flow (A-TH-06, A-TH-08).</p>
<p>Simplifications (A-SG-09): tank as a heat capacity only (no boiling: with 100 m3 per train and about 4 MW it
heats up by about 18 K in 30 minutes, from 40 to 58 °C), constant heat transfer coefficient on the tube side (condensation and subcooled condensate),
no make-up tank.</p>
</html>"));
end PRHRS;
