within SeaCore.SteamGenerator;
model EquivalentPRHRS
  "PRHRS as an equivalent heat sink on the primary side of the SG (for the quasi-static SG, which does not represent natural circulation in the tubes)"
  import Modelica.Units.SI;

  parameter SeaCore.SteamGenerator.Data.PRHRS d = SeaCore.SteamGenerator.Data.PRHRS() "Train data";
  parameter Integer n = 20 "Nodes of the primary side of the SG";
  parameter SI.Temperature T_progetto = 553.15
    "Primary temperature at which the train removes the design capacity d.Q_nom (280 °C, about the saturated SG outlet
    in the natural-circulation bench TestPRHRS: 3.95 MW at 281 °C, G-11)";
  parameter SI.Temperature T_mare = 298.15
    "Sink: sea water at constant temperature (as the condenser), passive natural-convection heat exchanger
    (decision of 2026-10-01: no tank, the sea is also the sink of the secondary; it works in a blackout)";
  final parameter SI.ThermalConductance G = d.Q_nom/(T_progetto - T_mare) "Equivalent primary-sea conductance";

  Modelica.Blocks.Interfaces.BooleanInput attivo "PRHRS signal (scram): sink active after d.t_ritardo"
    annotation (Placement(transformation(extent={{-120,-10},{-100,10}})));
  Modelica.Blocks.Interfaces.BooleanOutput aperto "PRHRS valves open (main steam and feedwater to be isolated)"
    annotation (Placement(transformation(extent={{100,30},{120,50}})));
  Modelica.Blocks.Interfaces.RealOutput M_circuito(unit="kg") "Mass of the circuit (0: no water circuit)"
    annotation (Placement(transformation(extent={{100,-50},{120,-30}})));
  parameter SI.Temperature T_start = 568.15
    "Start value of the port temperatures (mean of the primary in the SG): with the sink connected omc chooses the
    port temperatures as iteration variables of the initial system, and with the default of 288 K it does not converge"
    annotation (Dialog(tab="Initialization"));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a ports[n](each T(start=T_start)) "Nodes of the primary side of the SG"
    annotation (Placement(transformation(extent={{-10,90},{10,110}})));

  discrete Boolean attivo_ritardato(start=false, fixed=true);
  discrete SI.Time t_segnale(start=-1, fixed=true);
  Modelica.Blocks.Sources.RealExpression comando(y=if attivo_ritardato then 1 else 0)
    annotation (Placement(transformation(extent={{-74,-9},{-46,9}})));
  Modelica.Blocks.Continuous.FirstOrder manovra(T=d.T_valvole, initType=Modelica.Blocks.Types.Init.InitialOutput,
    y_start=0) "Gradual opening of the valves"
    annotation (Placement(transformation(extent={{-31,-11},{-9,11}})));
  SI.HeatFlowRate Q_mare = sum(ports.Q_flow) "Power removed from the primary and given to the sea";

equation
  when attivo then
    t_segnale = time;
  end when;
  when attivo and time >= pre(t_segnale) + d.t_ritardo and pre(t_segnale) >= 0 then
    attivo_ritardato = true;
  end when;
  connect(comando.y, manovra.u)
    annotation (Line(points={{-44.6,0},{-33.2,0}}, color={0,0,127}, thickness=0.25));
  for i in 1:n loop
    ports[i].Q_flow = min(1, max(0, manovra.y))*G/n*(ports[i].T - T_mare);
  end for;
  aperto = pre(attivo_ritardato) "Previous event iteration: with the quasi-static SG the loop signal -> isolation
    -> valves -> superheat -> protections -> scram -> signal does not cross any state and omc does not solve the initial
    system (as A-NUM-11)";
  M_circuito = 0;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Line(points={{0,60},{0,100}}, color={191,0,0}, thickness=1),
      Rectangle(extent={{-90,60},{90,-90}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid),
      Line(points={{-90,52},{-75,68},{-60,52},{-45,68},{-30,52},{-15,68},{0,52},{15,68},{30,52},{45,68},{60,52},{75,68},{90,52}}, color={0,127,255}, thickness=0.5, smooth=Smooth.Bezier),
      Line(points={{-50,-70},{50,-60.8333},{50,-51.6667},{-50,-42.5},{-50,-33.3333},{50,-24.1667},{50,-15},{-50,-5.83333},{-50,3.33333},{50,12.5},{50,21.6667},{-50,30.8333},{-50,40}}, color={191,0,0}, thickness=1),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{20,25},{70,-25}}, lineColor={232,243,255}, fillColor={232,243,255}, fillPattern=FillPattern.Solid, radius=8),
      Text(extent={{22,8},{68,-6}}, textColor={0,0,0}, textString="G/n (T_i - T_sea)"),
      Text(extent={{-95,-50},{95,-64}}, textColor={0,0,0}, textString="opening delayed after the signal, then first-order valves"),
      Line(points={{-7,0},{20,0}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{45,25},{45,60},{0,60},{0,90}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash),
      Line(points={{-100,0},{-76,0}}, color={0,0,127}, thickness=0.25, pattern=LinePattern.Dash)}),
    Documentation(info="<html>
<p>With the quasi-static SG (<code>HelicalSteamGeneratorQS</code>) the secondary has no storage and cannot
represent the natural circulation of the PRHRS in the tubes (G-11). This model replaces it with a heat sink
on the nodes of the primary side of the SG: after the scram and the signal delay (as in <code>PRHRS</code>, REF-30, REF-31) the
heat goes from the local primary temperature to the sea (25 °C, passive heat exchanger, no tank) with a conductance tuned on the
natural-circulation bench (3.6 MW per train with the primary at 280 °C). The flow of the circuit, the pressure of the
isolated secondary and its dynamics are lost (A-SG-13).</p>
</html>"));
end EquivalentPRHRS;
