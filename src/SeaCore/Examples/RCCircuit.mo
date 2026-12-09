within SeaCore.Examples;
model RCCircuit "Charging of a capacitor through a resistor (voltage step)"
  extends Modelica.Icons.Example;

  parameter Modelica.Units.SI.Voltage V0 = 10 "Amplitude of the voltage step";
  parameter Modelica.Units.SI.Resistance R = 1000 "Resistance";
  parameter Modelica.Units.SI.Capacitance C = 1e-3 "Capacitance";
  final parameter Modelica.Units.SI.Time tau = R*C "Time constant";

  Modelica.Electrical.Analog.Sources.StepVoltage source(V=V0, startTime=0);
  Modelica.Electrical.Analog.Basic.Resistor resistor(R=R);
  Modelica.Electrical.Analog.Basic.Capacitor capacitor(C=C, v(start=0, fixed=true));
  Modelica.Electrical.Analog.Basic.Ground ground;

equation
  connect(source.p, resistor.p);
  connect(resistor.n, capacitor.p);
  connect(capacitor.n, source.n);
  connect(source.n, ground.p);

  annotation (experiment(StartTime=0, StopTime=5, Tolerance=1e-6, Interval=0.01));
end RCCircuit;
