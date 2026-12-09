within SeaCore.Electrical.Examples;
model TestGrid "Two TGs in parallel with an ideal prime mover with 4 % droop: load step of +10 MW"
  extends Modelica.Icons.Example;
  import Modelica.Units.SI;
  parameter SeaCore.Electrical.Data.Grid dr;
  parameter SI.Power P0 = 30e6 "Initial load";
  parameter SI.Time tau_turbina = 1 "Turbine lag";

  SeaCore.Electrical.Components.Generator gen[2](each dr=dr);
  Modelica.Mechanics.Rotational.Components.Inertia rotore[2](each J=dr.J_TG, each w(start=dr.w_TG*(1 - dr.statismo*P0/(2*dr.P_TG))));
  Modelica.Mechanics.Rotational.Sources.Torque turbina[2];
  Modelica.Blocks.Continuous.FirstOrder ritardo[2](each T=tau_turbina, each initType=Modelica.Blocks.Types.Init.SteadyState)
    "Turbine power";
  Modelica.Blocks.Sources.RealExpression richiesta[2](y={dr.P_TG*(1 - (rotore[k].w - dr.w_TG)/(dr.statismo*dr.w_TG)) - dr.P_TG
    for k in 1:2}) "Droop: zero power at nominal speed, full power at -4 %";
  Modelica.Blocks.Sources.RealExpression coppia[2](y={ritardo[k].y/rotore[k].w for k in 1:2});
  SeaCore.Electrical.Components.PowerLoad servizi(dr=dr, P=P0);
  SeaCore.Electrical.Components.PowerLoad aggiunto(dr=dr, use_P_in=true);
  Modelica.Blocks.Sources.Step gradino(height=10e6, startTime=10);
  Modelica.Electrical.Analog.Basic.Ground massa;

initial equation
  der(rotore[1].w) = 0;
  der(rotore[2].w) = 0;

equation
  for k in 1:2 loop
    connect(richiesta[k].y, ritardo[k].u);
    connect(coppia[k].y, turbina[k].tau);
    connect(turbina[k].flange, rotore[k].flange_a);
    connect(rotore[k].flange_b, gen[k].flange);
    connect(gen[k].p, servizi.p);
    connect(gen[k].n, massa.p);
  end for;
  connect(servizi.n, massa.p);
  connect(aggiunto.p, servizi.p);
  connect(aggiunto.n, massa.p);
  connect(gradino.y, aggiunto.P_in);

  annotation (experiment(StartTime=0, StopTime=60, Tolerance=1e-7, Interval=0.01));
end TestGrid;
