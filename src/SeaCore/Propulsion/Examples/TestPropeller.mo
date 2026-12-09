within SeaCore.Propulsion.Examples;
model TestPropeller "Open-water test in four quadrants: imposed shaft speed, ramp of the advance speed"
  extends Modelica.Icons.Example;
  parameter SeaCore.Propulsion.Data.Ship dn = SeaCore.Propulsion.Data.Ship(D=5.5, PD=1.2, EAR=0.8, Z=5, w_scia=0.10, t_deduzione=0.12)
    "Test propeller: B-series, D 5.5 m, P/D 1.2, EAR 0.8, 5 blades; wake 0.10, thrust deduction 0.12";

  SeaCore.Propulsion.Components.Propeller elicaAvanti(dn=dn);
  Modelica.Mechanics.Rotational.Sources.Speed asseAvanti(exact=true);
  Modelica.Mechanics.Translational.Sources.Speed carroAvanti(exact=true);
  SeaCore.Propulsion.Components.Propeller elicaIndietro(dn=dn);
  Modelica.Mechanics.Rotational.Sources.Speed asseIndietro(exact=true);
  Modelica.Mechanics.Translational.Sources.Speed carroIndietro(exact=true);
  Modelica.Blocks.Sources.Constant n_avanti(k=2.5*2*Modelica.Constants.pi) "2.5 rev/s";
  Modelica.Blocks.Sources.Constant n_indietro(k=-2.5*2*Modelica.Constants.pi);
  Modelica.Blocks.Sources.Ramp v(height=30, offset=-10, duration=10) "Ship speed from -10 to 20 m/s";

equation
  connect(n_avanti.y, asseAvanti.w_ref);
  connect(asseAvanti.flange, elicaAvanti.asse);
  connect(v.y, carroAvanti.v_ref);
  connect(carroAvanti.flange, elicaAvanti.scafo);
  connect(n_indietro.y, asseIndietro.w_ref);
  connect(asseIndietro.flange, elicaIndietro.asse);
  connect(v.y, carroIndietro.v_ref);
  connect(carroIndietro.flange, elicaIndietro.scafo);
  annotation (experiment(StartTime=0, StopTime=10, Tolerance=1e-8, Interval=0.01));
end TestPropeller;
