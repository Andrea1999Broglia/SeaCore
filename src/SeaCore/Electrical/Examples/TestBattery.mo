within SeaCore.Electrical.Examples;
model TestBattery
  "Two TGs as in TestGrid with a battery levelling the load: step of +20 MW at 10 s (within the rating), step of -40 MW at 900 s (beyond it)"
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
  Modelica.Blocks.Sources.Step gradino[2](height={20e6, -40e6}, startTime={10, 900});
  Modelica.Blocks.Math.Sum somma(nin=2);
  SeaCore.Electrical.Components.Battery batteria(dr=dr);
  SeaCore.Controls.BatteryManagement gestione(E_nom=batteria.E_nom);
  Modelica.Blocks.Sources.RealExpression P_carichi(y=servizi.P_assorbita + aggiunto.P_assorbita);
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
  connect(gradino.y, somma.u);
  connect(somma.y, aggiunto.P_in);
  connect(batteria.p, servizi.p);
  connect(batteria.n, massa.p);
  connect(P_carichi.y, gestione.P_carichi);
  connect(batteria.SOC, gestione.SOC);
  connect(batteria.P_rete, gestione.P_rete);
  connect(gestione.P_rif, batteria.P_rif);

  annotation (experiment(StartTime=0, StopTime=1800, Tolerance=1e-7, Interval=0.1));
end TestBattery;
