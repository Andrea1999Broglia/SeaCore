within SeaCoreTP.Reactor.Examples;
model TestFuel "Power step (50% -> 100%) with the cladding surface at fixed temperature: TANDEM fuel rods (dual of SeaCore.Reactor.Examples.TestFuel)"
  extends Modelica.Icons.Example;
  import Modelica.Constants.pi;
  parameter SeaCore.Reactor.Data.Core dn;
  parameter Modelica.Units.SI.Temperature T_refr = 568.15 "Fixed temperature of the cladding outer surface";
  // Geometry of SeaCoreTP.Reactor.Core (TANDEM E-SMR rods, A-TP-COR-03)
  parameter Modelica.Units.SI.Length pitch = 0.012598;
  parameter Modelica.Units.SI.Length Rf = 4.05765e-3;
  parameter Modelica.Units.SI.Length Rci = 4.1402e-3;
  parameter Modelica.Units.SI.Length Rco = 4.7498e-3;
  parameter Integer Nbarrette = integer(dn.A_passaggio/(pitch^2 - pi*Rco^2) + 0.5) "Rods, as in Core";
  TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.BaseClasses.Fuel esmr(Nax=10, Nf=5, Nr=Nbarrette, H=dn.H_attiva,
    He=dn.H_attiva + 2*dn.delta_estrapolazione, Rf=Rf, Rci=Rci, Rco=Rco, UniformPower=false, steadyState=true,
    Tf_start=fill(900, 10, 5), Tc_start=fill(600, 10))
    "Materials and cosine profile of SeaCoreTP.Reactor.Core (UO2 and Zircaloy M5 of E-SMR)";
  TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.BaseClasses.Fuel costante(Nax=10, Nf=5, Nr=Nbarrette,
    H=dn.H_attiva, He=dn.H_attiva, Rf=Rf, Rci=Rci, Rco=Rco, UniformPower=true, steadyState=true,
    redeclare model FuelProperties = TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.MaterialProperties.StandardFuelConstant,
    redeclare model CladdingProperties = TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.MaterialProperties.Zircaloy4Constant,
    Tf_start=fill(900, 10, 5), Tc_start=fill(600, 10))
    "Constant properties and uniform power: closed-form checks";
  ThermoPower.Thermal.TempSource1DFV refr1(Nw=10);
  ThermoPower.Thermal.TempSource1DFV refr2(Nw=10);
  Modelica.Blocks.Sources.Constant T_superficie(k=T_refr);
  Modelica.Blocks.Sources.Step P(height=0.5*dn.P_nom, offset=0.5*dn.P_nom, startTime=1);
equation
  esmr.fission.P = P.y;
  costante.fission.P = P.y;
  connect(T_superficie.y, refr1.temperature);
  connect(T_superficie.y, refr2.temperature);
  connect(refr1.wall, esmr.coolant);
  connect(refr2.wall, costante.coolant);
  annotation (experiment(StartTime=0, StopTime=40, Tolerance=1e-8, Interval=0.01));
end TestFuel;
