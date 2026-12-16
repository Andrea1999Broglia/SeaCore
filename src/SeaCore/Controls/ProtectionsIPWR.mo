within SeaCore.Controls;
block ProtectionsIPWR
  "Plant protections of the iPWR: primary pressure, low superheat of the once-through SGs, turbine trip"
  import Modelica.Units.SI;
  parameter SI.AbsolutePressure p_min = 13.5e6 "Low primary pressure";
  parameter SI.AbsolutePressure p_max = 17.0e6 "High primary pressure";
  parameter SI.TemperatureDifference surriscaldamento_min = 5
    "Low superheat: wet steam to the turbines (instead of the low level of the U-tube SGs)";
  parameter SI.Time ritardo = 0.5 "Actuation delay of the pressure and turbine protections";
  parameter SI.Time ritardo_surriscaldamento = 10
    "Actuation delay on the superheat (short load transients tolerated)";
  parameter Boolean usaInibizione = false
    "true: input inibito[k] that excludes the low superheat of module k (TG k tripped: steam only to the bypass)"
    annotation (Evaluate=true);
  Modelica.Blocks.Interfaces.RealInput p_prz(unit="Pa")
    annotation (Placement(transformation(extent={{-120,65},{-100,85}})));
  Modelica.Blocks.Interfaces.RealInput surriscaldamento_gv[2](each unit="K")
    annotation (Placement(transformation(extent={{-120,15},{-100,35}})));
  Modelica.Blocks.Interfaces.BooleanInput scatto_turbine "Trip of all turbines"
    annotation (Placement(transformation(extent={{-120,-35},{-100,-15}})));
  Modelica.Blocks.Interfaces.BooleanInput inibito[2] if usaInibizione
    "Low superheat of module k inhibited (its TG has tripped)"
    annotation (Placement(transformation(extent={{-120,-85},{-100,-65}})));
  Modelica.Blocks.Interfaces.BooleanOutput scram "Scram request (stays active)"
    annotation (Placement(transformation(extent={{100,-10},{120,10}})));
  discrete Integer causa(start=0, fixed=true)
    "0 none, 1 low p, 2 high p, 3 low superheat, 4 turbine trip";
  discrete SI.Time t_intervento(start=-1, fixed=true);
protected
  Boolean c_pressione = p_prz < p_min or p_prz > p_max or scatto_turbine;
  Modelica.Blocks.Interfaces.BooleanInput inibito_int[2];
  Boolean c_surriscaldamento = Modelica.Math.BooleanVectors.anyTrue(
    {not pre(inibito_int[k]) and surriscaldamento_gv[k] < surriscaldamento_min for k in 1:2})
    "Low superheat on a module that feeds a turbine in service (pre: the TG trip in turn depends on the scram,
    and without pre the loop between discrete variables cannot be sorted)";
  discrete SI.Time t_pressione(start=-1, fixed=true);
  discrete SI.Time t_surriscaldamento(start=-1, fixed=true);
equation
  connect(inibito, inibito_int);
  if not usaInibizione then
    inibito_int = {false, false};
  end if;
  when c_pressione then
    t_pressione = time;
  end when;
  when c_surriscaldamento then
    t_surriscaldamento = time;
  end when;
  when pre(causa) == 0 and (c_pressione and time >= pre(t_pressione) + ritardo
      or c_surriscaldamento and time >= pre(t_surriscaldamento) + ritardo_surriscaldamento) then
    causa = if p_prz < p_min then 1 elseif p_prz > p_max then 2 elseif scatto_turbine then 4 else 3;
    t_intervento = time;
  end when;
  scram = causa > 0;
  annotation (Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Scram"),
      Text(extent={{-150,150},{150,110}}, textColor={0,0,255}, textString="%name")}), 
    Diagram(coordinateSystem(preserveAspectRatio=true, extent={{-140,-140},{490,140}}), graphics={Rectangle(extent={{140,96},{480,-28}}, lineColor={246,246,246}, fillColor={246,246,246}, fillPattern=FillPattern.Solid, radius=8),
      Rectangle(extent={{-100,-100},{100,100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="Scram"),
      Text(extent={{150,88},{470,72}}, textColor={0,0,127}, textString="Scram signals of the iPWR", textStyle={TextStyle.Bold}, horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,58},{470,42}}, textColor={0,0,0}, textString="pressurizer pressure out of range", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,36},{470,20}}, textColor={0,0,0}, textString="low superheat in a module in service", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,14},{470,-2}}, textColor={0,0,0}, textString="turbine trip", horizontalAlignment=TextAlignment.Left),
      Text(extent={{150,-8},{470,-24}}, textColor={0,0,0}, textString="each after a delay", horizontalAlignment=TextAlignment.Left)}),
    Documentation(info="<html>
<p>The low superheat protects the turbines from wet steam. With <code>usaInibizione=true</code> it does not act
on the module whose TG has tripped: the steam goes only to the bypass to the condenser, and after the trip the pressure rises
to the bypass band (6.2-6.7 MPa, saturation up to 284 °C) with the primary at 280-310 °C, so the superheat
falls below the threshold in about 10 s without danger for the turbines (A-CTL-10).</p>
</html>"));
end ProtectionsIPWR;
