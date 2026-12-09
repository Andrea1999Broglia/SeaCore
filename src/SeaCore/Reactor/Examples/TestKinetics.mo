within SeaCore.Reactor.Examples;
model TestKinetics "Reactivity steps (+0.1 $ and -0.5 $) with 6 groups and 1 group"
  extends Modelica.Icons.Example;
  parameter Real beta = 0.0065;

  SeaCore.Reactor.Components.PointKinetics k6p "6 groups, +0.1 $";
  SeaCore.Reactor.Components.PointKinetics k1p(dati=SeaCore.Reactor.Data.U235_1group()) "1 group, +0.1 $";
  SeaCore.Reactor.Components.PointKinetics k6n "6 groups, -0.5 $";
  SeaCore.Reactor.Components.PointKinetics k1n(dati=SeaCore.Reactor.Data.U235_1group()) "1 group, -0.5 $";

  Modelica.Blocks.Sources.Step rho_p(height=0.1*beta, startTime=1);
  Modelica.Blocks.Sources.Step rho_n(height=-0.5*beta, startTime=1);

equation
  connect(rho_p.y, k6p.rho);
  connect(rho_p.y, k1p.rho);
  connect(rho_n.y, k6n.rho);
  connect(rho_n.y, k1n.rho);

  annotation (experiment(StartTime=0, StopTime=60, Tolerance=1e-8, Interval=0.01));
end TestKinetics;
