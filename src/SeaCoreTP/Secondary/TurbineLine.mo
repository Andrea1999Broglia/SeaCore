within SeaCoreTP.Secondary;
model TurbineLine
  "Steam line of a turbogenerator on ThermoPower: admission, HP, moisture separator, LP with extraction, condenser (interface and data of SeaCore.Secondary.Components.TurbineLine)"
  import Modelica.Units.SI;
  replaceable package Medium = ThermoPower.Water.StandardWater
    constrainedby Modelica.Media.Interfaces.PartialTwoPhaseMedium "Medium";
  outer ThermoPower.System system
    annotation (Placement(transformation(extent={{-209,-189},{-191,-171}})));
  parameter SeaCore.Secondary.Data.Secondary ds = SeaCore.Secondary.Data.Secondary() "Cycle data";
  final parameter SI.SpecificEnthalpy h_vapore = if ds.surriscaldamento > 0 then Medium.specificEnthalpy_pTX(ds.p_vapore,
    Medium.saturationTemperature(ds.p_vapore) + ds.surriscaldamento, Medium.X_default)
    else Medium.dewEnthalpy(Medium.setSat_p(ds.p_vapore))
    "Steam at the SGs: saturated (reference) or superheated by ds.surriscaldamento (iPWR)";
  final parameter SI.SpecificEnthalpy h_crossover = 2.62e6 "Nominal enthalpy in the crossover (as SeaCore)";
  final parameter SI.Density d_ap = Medium.density(Medium.setState_phX(ds.p_ammissione, h_vapore, Medium.X_default));
  final parameter SI.Density d_bp1 = Medium.dewDensity(Medium.setSat_p(ds.p_separatore));
  final parameter SI.Density d_bp2 = Medium.density(Medium.setState_phX(ds.p_spillamento, h_crossover, Medium.X_default));

  Modelica.Fluid.Interfaces.FluidPort_a port_vapore(redeclare package Medium = Medium) "Steam from the SGs"
    annotation (Placement(transformation(extent={{-230,90},{-210,110}}), iconTransformation(extent={{-110,50},{-90,70}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_condensa(redeclare package Medium = Medium) "Condensate from the hotwell"
    annotation (Placement(transformation(extent={{135,-210},{155,-190}}), iconTransformation(extent={{50,-110},{70,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_drenaggio(redeclare package Medium = Medium)
    "Drain of the moisture separator (trap: imposed flow, downstream pressure)"
    annotation (Placement(transformation(extent={{-45,-210},{-25,-190}}), iconTransformation(extent={{-70,-110},{-50,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_spillamento_pre(redeclare package Medium = Medium)
    "Steam extracted at the HP exhaust, to the feedwater heater"
    annotation (Placement(transformation(extent={{-10,-210},{10,-190}}), iconTransformation(extent={{-30,-110},{-10,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_spillamento_dea(redeclare package Medium = Medium)
    "Steam extracted between the LP sections, to the deaerator"
    annotation (Placement(transformation(extent={{58,-210},{78,-190}}), iconTransformation(extent={{10,-110},{30,-90}})));
  Modelica.Mechanics.Rotational.Interfaces.Flange_b flange "Shaft (towards the generator)"
    annotation (Placement(transformation(extent={{210,50},{230,70}}), iconTransformation(extent={{90,-10},{110,10}})));
  Modelica.Blocks.Interfaces.RealInput apertura(unit="1") "Opening of the admission valve"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={-165,210}), iconTransformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={-60,110})));
  Modelica.Blocks.Interfaces.RealInput apertura_bypass(unit="1") "Opening of the bypass to the condenser"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={0,210}), iconTransformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={-20,110})));
  Modelica.Blocks.Interfaces.RealInput m_mare(unit="kg/s") "Sea-water flow to the condenser"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=180, origin={230,-95}), iconTransformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={30,110})));
  Modelica.Blocks.Interfaces.RealInput T_mare(unit="K") "Sea temperature"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=180, origin={230,-140}), iconTransformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={70,110})));

  // ThermoPower: valves, headers, turbine sections (unchanged; parameters from the SeaCore data, TP-D-15, TP-D-16)
  ThermoPower.Water.ValveVap valvola(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=ds.Kv_ammissione, pnom=ds.p_vapore, dpnom=ds.p_vapore - ds.p_ammissione, wnom=ds.m_vapore) "Admission valve"
    annotation (Placement(transformation(extent={{-176,89},{-154,111}})));
  SeaCoreTP.ThermalHydraulics.ShipHeader cassa(redeclare package Medium = Medium, nPorts=2, V=ds.V_cassa,
    pstart=ds.p_ammissione, hstart=h_vapore) "Steam chest"
    annotation (Placement(transformation(extent={{-141,100},{-119,122}})));
  ThermoPower.Water.SteamTurbineStodola ap(redeclare package Medium = Medium, wnom=ds.m_AP, pnom=ds.p_ammissione,
    Kt=ds.m_AP/sqrt(ds.p_ammissione*d_ap*(1 - (ds.p_separatore/ds.p_ammissione)^2)),
    eta_iso_nom=SeaCoreTP.Secondary.nominalEfficiency(ds.p_ammissione, h_vapore, ds.p_separatore, ds.eta_turbina),
    eta_mech=1, PRstart=ds.p_ammissione/ds.p_separatore) "HP section"
    annotation (Placement(transformation(extent={{-116,36},{-68,84}})));
  ThermoPower.Water.ValveVap spillamentoPre(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=ds.Kv_preriscaldatore, pnom=ds.p_separatore, dpnom=2e4, wnom=2, CheckValve=true, useThetaInput=false)
    "Orifice of the extraction to the feedwater heater, with check valve (turbine trip)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, rotation=-90, origin={0,-70})));
  ThermoPower.Water.SteamTurbineStodola bp1(redeclare package Medium = Medium, wnom=ds.m_BP1, pnom=ds.p_separatore,
    Kt=ds.m_BP1/sqrt(ds.p_separatore*d_bp1*(1 - (ds.p_spillamento/ds.p_separatore)^2)),
    eta_iso_nom=SeaCoreTP.Secondary.nominalEfficiency(ds.p_separatore, Medium.dewEnthalpy(Medium.setSat_p(ds.p_separatore)),
      ds.p_spillamento, ds.eta_turbina),
    eta_mech=1, PRstart=ds.p_separatore/ds.p_spillamento) "First LP section"
    annotation (Placement(transformation(extent={{8,38},{52,82}})));
  SeaCoreTP.ThermalHydraulics.ShipHeader crossover(redeclare package Medium = Medium, nPorts=3, V=ds.V_spillamento,
    pstart=ds.p_spillamento, hstart=h_crossover) "Crossover with the deaerator extraction"
    annotation (Placement(transformation(extent={{-11,-11},{11,11}}, rotation=180, origin={68,19})));
  ThermoPower.Water.ValveVap spillamentoDea(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=ds.Kv_degasatore, pnom=ds.p_spillamento, dpnom=2e4, wnom=4.3, CheckValve=true, useThetaInput=false)
    "Orifice of the extraction to the deaerator, with check valve (turbine trip)"
    annotation (Placement(transformation(extent={{-10,10},{10,-10}}, rotation=-90, origin={68,-70})));
  ThermoPower.Water.SteamTurbineStodola bp2(redeclare package Medium = Medium, wnom=ds.m_BP2, pnom=ds.p_spillamento,
    Kt=ds.m_BP2/sqrt(ds.p_spillamento*d_bp2*(1 - (ds.p_condensatore/ds.p_spillamento)^2)),
    eta_iso_nom=SeaCoreTP.Secondary.nominalEfficiency(ds.p_spillamento, h_crossover, ds.p_condensatore, ds.eta_turbina),
    eta_mech=1, PRstart=ds.p_spillamento/ds.p_condensatore) "Second LP section"
    annotation (Placement(transformation(extent={{94,36},{142,84}})));
  ThermoPower.Water.ValveVap bypass(redeclare package Medium = Medium, CvData=ThermoPower.Choices.Valve.CvTypes.Kv,
    Kv=ds.Kv_bypass, pnom=ds.p_vapore, dpnom=ds.p_vapore - ds.p_condensatore, wnom=17)
    "Steam bypass to the condenser (turbine trip, scram, start-up)"
    annotation (Placement(transformation(extent={{-11,139},{11,161}})));
  // SeaCore: two-phase vessels and sea water (TP-D-18, L-TP-15)
  SeaCore.Secondary.Components.TwoPhaseTank separatore(redeclare package Medium = Medium, nPorts=1,
    nVapore=2, V=ds.V_separatore, A=ds.A_separatore, scaricatore=true, livello_scaricatore=0.5,
    k_scaricatore=50, p_start=ds.p_separatore, livello_start=0.613)
    "Moisture separator: SeaCore TwoPhaseTank (TP-D-18)"
    annotation (Placement(transformation(extent={{-57,-18},{-13,18}})));
  SeaCore.Secondary.Components.TwoPhaseTank condensatore(redeclare package Medium = Medium, nPorts=2,
    V=ds.V_condensatore, A=ds.A_condensatore, p_start=ds.p_condensatore, livello_start=ds.livello_condensatore)
    "Condenser: SeaCore TwoPhaseTank (TP-D-18)"
    annotation (Placement(transformation(extent={{171,-90},{119,-50}})));
  SeaCore.Secondary.Components.SeawaterCooling mare(UA=ds.UA_condensatore)
    annotation (Placement(transformation(extent={{206,-132},{178,-104}})));

  SI.Power W = ap.Pm + bp1.Pm + bp2.Pm "Mechanical power of the turbine";
  SI.MassFlowRate m_vapore = valvola.w "Steam flow admitted to the turbine";
  SI.MassFlowRate m_bypass = bypass.w "Steam flow to the bypass";
  Real x_scarico(unit="1") = (bp2.hout - Medium.bubbleEnthalpy(Medium.setSat_p(bp2.pout)))
    /(Medium.dewEnthalpy(Medium.setSat_p(bp2.pout)) - Medium.bubbleEnthalpy(Medium.setSat_p(bp2.pout)))
    "Quality at the LP exhaust (diagnostic, as SeaCore bp2.x_out)";
equation
  connect(port_vapore, valvola.inlet)
    annotation (Line(points={{-220,100},{-176,100}}, color={0,127,255}, thickness=0.5));
  connect(port_vapore, bypass.inlet)
    annotation (Line(points={{-220,100},{-195,100},{-195,150},{-11,150}}, color={0,127,255}, thickness=0.5));
  connect(bypass.outlet, condensatore.ports[2])
    annotation (Line(points={{11,150},{180,150},{180,-30},{155.4,-30},{155.4,-52}}, color={0,127,255}, thickness=0.5));
  connect(apertura_bypass, bypass.theta)
    annotation (Line(points={{0,210},{0,158.8}}, color={0,0,127}, thickness=0.25));
  connect(apertura, valvola.theta)
    annotation (Line(points={{-165,210},{-165,108.8}}, color={0,0,127}, thickness=0.25));
  connect(valvola.outlet, cassa.ports[1])
    annotation (Line(points={{-154,100},{-130,100}}, color={0,127,255}, thickness=0.5));
  connect(cassa.ports[2], ap.inlet)
    annotation (Line(points={{-130,100},{-120,100},{-120,79.2},{-111.2,79.2}}, color={0,127,255}, thickness=0.5));
  connect(ap.outlet, separatore.ports[1])
    annotation (Line(points={{-72.8,79.2},{-43.8,79.2},{-43.8,16.2}}, color={0,127,255}, thickness=0.5));
  connect(separatore.port_liquido, port_drenaggio)
    annotation (Line(points={{-35,-16.2},{-35,-200}}, color={0,127,255}, thickness=0.5));
  connect(separatore.ports_vapore[1], bp1.inlet)
    annotation (Line(points={{-24,16.2},{-24,77.6},{12.4,77.6}}, color={0,127,255}, thickness=0.5));
  connect(separatore.ports_vapore[2], spillamentoPre.inlet)
    annotation (Line(points={{-24,16.2},{-24,28},{0,28},{-0,-60}}, color={0,127,255}, thickness=0.5));
  connect(spillamentoPre.outlet, port_spillamento_pre)
    annotation (Line(points={{0,-80},{0,-200}}, color={0,127,255}, thickness=0.5));
  connect(bp1.outlet, crossover.ports[1])
    annotation (Line(points={{47.6,77.6},{68,77.6},{68,30}}, color={0,127,255}, thickness=0.5));
  connect(crossover.ports[2], bp2.inlet)
    annotation (Line(points={{68,30},{84,30},{84,79.2},{98.8,79.2}}, color={0,127,255}, thickness=0.5));
  connect(crossover.ports[3], spillamentoDea.inlet)
    annotation (Line(points={{68,30},{92,30},{92,-30},{68,-30},{68,-60}}, color={0,127,255}, thickness=0.5));
  connect(spillamentoDea.outlet, port_spillamento_dea)
    annotation (Line(points={{68,-80},{68,-200}}, color={0,127,255}, thickness=0.5));
  connect(bp2.outlet, condensatore.ports[1])
    annotation (Line(points={{137.2,79.2},{155.4,79.2},{155.4,-52}}, color={0,127,255}, thickness=0.5));
  connect(condensatore.heatPort, mare.port)
    annotation (Line(points={{171,-70},{192,-70},{192,-104}}, color={191,0,0}, thickness=0.5));
  connect(m_mare, mare.m_flow)
    annotation (Line(points={{230,-95},{218.7,-95},{218.7,-112.4},{207.4,-112.4}}, color={0,0,127}, thickness=0.25));
  connect(T_mare, mare.T_mare)
    annotation (Line(points={{230,-140},{218.7,-140},{218.7,-123.6},{207.4,-123.6}}, color={0,0,127}, thickness=0.25));
  connect(condensatore.port_liquido, port_condensa)
    annotation (Line(points={{145,-88},{145,-200}}, color={0,127,255}, thickness=0.5));
  connect(ap.shaft_b, flange)
    annotation (Line(points={{-76.64,60},{220,60}}, color={0,0,0}, thickness=0.5));
  connect(bp1.shaft_b, flange)
    annotation (Line(points={{44.08,60},{220,60}}, color={0,0,0}, thickness=0.5));
  connect(bp2.shaft_b, flange)
    annotation (Line(points={{133.36,60},{220,60}}, color={0,0,0}, thickness=0.5));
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
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-220,-200},{220,200}}), graphics={Rectangle(extent={{-120,92},{150,34}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8)}),
    Documentation(info="<html>
<p>Phase F5 of SeaCoreTP: the turbine line of <code>SeaCore.Secondary.Components.TurbineLine</code> (same interface,
data and layout) with ThermoPower valves (<code>ValveVap</code>, <code>Kv</code> from the SeaCore data, check valves on
the extractions), headers (<code>Header</code> through <code>ShipHeader</code>) for steam chest and crossover, and turbine
sections <code>SteamTurbineStodola</code> unchanged (TP-D-16: constant isentropic efficiency set to the SeaCore efficiency
at the nominal point, <code>eta_mech = 1</code>). Moisture separator and condenser are the SeaCore
<code>TwoPhaseTank</code> (TP-D-18: ThermoPower has no two-phase vessel with a liquid outlet through a trap and a heat
port), with the SeaCore sea-water cooling.</p>
</html>"));
end TurbineLine;
