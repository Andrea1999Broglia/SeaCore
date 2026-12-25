within SeaCoreTP.Primary.Examples;
model IntegralPrimaryRolling
  "SeaCoreTP integral primary: natural circulation (2 %, pumps tripped at 10 s), then roll of ±20° and period 10 s from 1000 s, amplitude ramped in 200 s"
  extends IntegralPrimaryNaturalCirculation(nave(use_input=true));
  parameter Modelica.Units.SI.Time t_rollio = 1000 "Start of the roll, once natural circulation has settled";
  Modelica.Blocks.Sources.Sine onda(amplitude=Modelica.Units.Conversions.from_deg(20), f=0.1, startTime=t_rollio)
    "Roll ±20°, period 10 s";
  Modelica.Blocks.Sources.Ramp crescita(height=1, duration=200, startTime=t_rollio)
    "Amplitude from 0 to 1 in 200 s: a roll started at full amplitude stalls the solver at its first step";
  Modelica.Blocks.Math.Product rollio;
  Modelica.Blocks.Sources.Constant zero[2](each k=0) "No pitch, no heave";
equation
  connect(onda.y, rollio.u1);
  connect(crescita.y, rollio.u2);
  connect(rollio.y, nave.rollio_in);
  connect(zero[1].y, nave.beccheggio_in);
  connect(zero[2].y, nave.sussulto_in);
  annotation (experiment(StartTime=0, StopTime=1600, Tolerance=1e-8, Interval=0.5));
end IntegralPrimaryRolling;
