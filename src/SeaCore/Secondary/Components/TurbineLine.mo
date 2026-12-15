within SeaCore.Secondary.Components;
model TurbineLine "Steam line of a turbogenerator: admission, HP, moisture separator, LP with extraction, condenser"
  import Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Medium" annotation (choicesAllMatching=true);

  parameter SeaCore.Secondary.Data.Secondary ds = SeaCore.Secondary.Data.Secondary() "Cycle data";
  final parameter SI.SpecificEnthalpy h_vapore = if ds.surriscaldamento > 0 then Medium.specificEnthalpy_pTX(ds.p_vapore,
    Medium.saturationTemperature(ds.p_vapore) + ds.surriscaldamento, Medium.X_default)
    else Medium.dewEnthalpy(Medium.setSat_p(ds.p_vapore))
    "Steam at the SGs: saturated (reference) or superheated by ds.surriscaldamento (iPWR)";

  Modelica.Fluid.Interfaces.FluidPort_a port_vapore(redeclare package Medium = Medium) "Steam from the SGs"
    annotation (Placement(transformation(extent={{-110,50},{-90,70}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_condensa(redeclare package Medium = Medium) "Condensate from the hotwell"
    annotation (Placement(transformation(extent={{50,-110},{70,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_drenaggio(redeclare package Medium = Medium)
    "Drain of the moisture separator (trap: imposed flow, downstream pressure)"
    annotation (Placement(transformation(extent={{-70,-110},{-50,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_spillamento_pre(redeclare package Medium = Medium)
    "Steam extracted at the HP exhaust, to the feedwater heater"
    annotation (Placement(transformation(extent={{-30,-110},{-10,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_spillamento_dea(redeclare package Medium = Medium)
    "Steam extracted between the LP sections, to the deaerator"
    annotation (Placement(transformation(extent={{10,-110},{30,-90}})));
  Modelica.Mechanics.Rotational.Interfaces.Flange_b flange "Shaft (towards the generator)"
    annotation (Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Blocks.Interfaces.RealInput apertura(unit="1") "Opening of the admission valve"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={-60,110})));
  Modelica.Blocks.Interfaces.RealInput apertura_bypass(unit="1") "Opening of the bypass to the condenser"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={-20,110})));
  Modelica.Blocks.Interfaces.RealInput m_mare(unit="kg/s") "Sea-water flow to the condenser"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={30,110})));
  Modelica.Blocks.Interfaces.RealInput T_mare(unit="K") "Sea temperature"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={70,110})));

  Modelica.Fluid.Valves.ValveCompressible valvola(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=ds.Kv_ammissione, p_nominal=ds.p_vapore,
    dp_nominal=ds.p_vapore - ds.p_ammissione, m_flow_nominal=ds.m_vapore) "Admission valve";
  SeaCore.ThermalHydraulics.Volume cassa(redeclare package Medium = Medium, nPorts=2, V=ds.V_cassa,
    p_start=ds.p_ammissione, h_start=h_vapore) "Steam chest";
  SeaCore.Secondary.Components.StodolaTurbine ap(redeclare package Medium = Medium, m_flow_nom=ds.m_AP,
    p_in_nom=ds.p_ammissione, p_out_nom=ds.p_separatore, eta_secco=ds.eta_turbina,
    d_in_nom=Medium.density(Medium.setState_phX(ds.p_ammissione, h_vapore, Medium.X_default))) "HP section";
  SeaCore.Secondary.Components.TwoPhaseTank separatore(redeclare package Medium = Medium, nPorts=1,
    nVapore=2, V=ds.V_separatore, A=ds.A_separatore, scaricatore=true, livello_scaricatore=0.5,
    k_scaricatore=50, p_start=ds.p_separatore, livello_start=0.613)
    "Moisture separator (initial level = 0.5 m + 5.66 kg/s of drain / 50)";
  Modelica.Fluid.Valves.ValveCompressible spillamentoPre(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=ds.Kv_preriscaldatore, p_nominal=ds.p_separatore, dp_nominal=2e4,
    m_flow_nominal=2, checkValve=true)
    "Orifice of the extraction to the feedwater heater, with check valve (turbine trip)";
  Modelica.Blocks.Sources.Constant aperto(k=1);
  SeaCore.Secondary.Components.StodolaTurbine bp1(redeclare package Medium = Medium, m_flow_nom=ds.m_BP1,
    p_in_nom=ds.p_separatore, p_out_nom=ds.p_spillamento, eta_secco=ds.eta_turbina,
    d_in_nom=Medium.dewDensity(Medium.setSat_p(ds.p_separatore))) "First LP section";
  SeaCore.ThermalHydraulics.Volume crossover(redeclare package Medium = Medium, nPorts=3, V=ds.V_spillamento,
    p_start=ds.p_spillamento, h_start=2.62e6) "Crossover with the deaerator extraction";
  Modelica.Fluid.Valves.ValveCompressible spillamentoDea(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=ds.Kv_degasatore, p_nominal=ds.p_spillamento, dp_nominal=2e4,
    m_flow_nominal=4.3, checkValve=true)
    "Orifice of the extraction to the deaerator, with check valve (turbine trip)";
  SeaCore.Secondary.Components.StodolaTurbine bp2(redeclare package Medium = Medium, m_flow_nom=ds.m_BP2,
    p_in_nom=ds.p_spillamento, p_out_nom=ds.p_condensatore, eta_secco=ds.eta_turbina,
    d_in_nom=Medium.density(Medium.setState_phX(ds.p_spillamento, 2.62e6, Medium.X_default))) "Second LP section";
  Modelica.Fluid.Valves.ValveCompressible bypass(redeclare package Medium = Medium,
    CvData=Modelica.Fluid.Types.CvTypes.Kv, Kv=ds.Kv_bypass, p_nominal=ds.p_vapore, dp_nominal=ds.p_vapore - ds.p_condensatore,
    m_flow_nominal=17) "Steam bypass to the condenser (turbine trip, scram, start-up)";
  SeaCore.Secondary.Components.TwoPhaseTank condensatore(redeclare package Medium = Medium, nPorts=2,
    V=ds.V_condensatore, A=ds.A_condensatore, p_start=ds.p_condensatore, livello_start=ds.livello_condensatore);
  SeaCore.Secondary.Components.SeawaterCooling mare(UA=ds.UA_condensatore);

  SI.Power W = ap.W + bp1.W + bp2.W "Mechanical power of the turbine";
  SI.MassFlowRate m_vapore = valvola.m_flow "Steam flow admitted to the turbine";
  SI.MassFlowRate m_bypass = bypass.m_flow "Steam flow to the bypass";

equation
  connect(port_vapore, valvola.port_a);
  connect(port_vapore, bypass.port_a);
  connect(bypass.port_b, condensatore.ports[2]);
  connect(apertura_bypass, bypass.opening);
  connect(apertura, valvola.opening);
  connect(valvola.port_b, cassa.ports[1]);
  connect(cassa.ports[2], ap.port_a);
  connect(ap.port_b, separatore.ports[1]);
  connect(separatore.port_liquido, port_drenaggio);
  connect(separatore.ports_vapore[1], bp1.port_a);
  connect(separatore.ports_vapore[2], spillamentoPre.port_a);
  connect(aperto.y, spillamentoPre.opening);
  connect(spillamentoPre.port_b, port_spillamento_pre);
  connect(bp1.port_b, crossover.ports[1]);
  connect(crossover.ports[2], bp2.port_a);
  connect(crossover.ports[3], spillamentoDea.port_a);
  connect(aperto.y, spillamentoDea.opening);
  connect(spillamentoDea.port_b, port_spillamento_dea);
  connect(bp2.port_b, condensatore.ports[1]);
  connect(condensatore.heatPort, mare.port);
  connect(m_mare, mare.m_flow);
  connect(T_mare, mare.T_mare);
  connect(condensatore.port_liquido, port_condensa);
  connect(ap.flange, flange);
  connect(bp1.flange, flange);
  connect(bp2.flange, flange);

  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,0}, fillColor={250,250,250}, fillPattern=FillPattern.Solid),
      Line(points={{-100,60},{-80,60},{-80,25}}, color={191,0,0}, thickness=1),
      Line(points={{-85,0},{100,0}}, color={135,135,135}, thickness=2),
      Polygon(points={{-80,14},{-25,34},{-25,-34},{-80,-14},{-80,14}}, lineColor={0,0,0}, fillColor={192,192,192}, fillPattern=FillPattern.Solid),
      Polygon(points={{5,18},{60,48},{60,-48},{5,-18},{5,18}}, lineColor={0,0,0}, fillColor={192,192,192}, fillPattern=FillPattern.Solid),
      Line(points={{-25,34},{-10,34},{-10,18},{5,18}}, color={128,128,255}, thickness=1),
      Rectangle(extent={{10,-62},{85,-88}}, lineColor={0,0,0}, fillColor={85,170,255}, fillPattern=FillPattern.Solid, radius=8),
      Line(points={{60,-48},{60,-62}}, color={128,128,255}, thickness=1),
      Line(points={{20,-80},{26.875,-70},{33.75,-80},{40.625,-70},{47.5,-80},{54.375,-70},{61.25,-80},{68.125,-70},{75,-80}}, color={255,255,255}, thickness=0.5, smooth=Smooth.Bezier),
      Text(extent={{-150,-110},{150,-150}}, textColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>Admission valve → chest → HP section (Stodola, Baumann) → moisture separator (drain with trap,
dry steam to the LP and to the feedwater heater) → first LP section → crossover with the extraction to the deaerator →
second LP section → sea-water-cooled condenser. The three sections are on the same shaft.
<code>inner Environment.ShipMotion nave</code> (volumes) and <code>inner Modelica.Fluid.System system</code> (valves) are required.</p>
</html>"));
end TurbineLine;
