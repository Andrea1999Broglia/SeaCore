within SeaCoreTP.Reactor.Examples;
model TestKinetics "Reactivity steps (+0.1 $ and -0.5 $) with 6 groups and 1 group: TANDEM point kinetics (dual of SeaCore.Reactor.Examples.TestKinetics)"
  extends Modelica.Icons.Example;
  model Kinetics "TANDEM point kinetics with the SeaCore kinetic data, no feedback, relative power n"
    parameter SeaCore.Reactor.Data.Kinetics dati = SeaCore.Reactor.Data.U235_6groups() "Kinetic data (as SeaCore)";
    parameter Modelica.Units.SI.Power P0 = 180e6 "Initial power";
    Modelica.Blocks.Interfaces.RealInput rho(unit="1") "Reactivity step [1]";
    TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.BaseClasses.NeutronicKinetics cinetica(
      KP=TANDEM.SMR.NSSS.NSSS_ThermoPower.Data.Core.Neutronics.KineticParameters(NPG=dati.nGruppi,
        lambda=dati.lambda, beta=dati.beta*dati.a, Beta=dati.beta, LAMBDA=dati.Lambda),
      P0=P0, initOpt=ThermoPower.Choices.Init.Options.fixedState, dynamicPromptNeutrons=true,
      T0_Doppler_ext=900, T0_Coolant_ext=570, alfa_D=0, alfa_C=0, Rho0=0,
      ReactivityInsertion=TANDEM.SMR.NSSS.NSSS_ThermoPower.Components.Core.Utilities.ReactivityInsertion.Reactivity,
      alfa_H=0, h_0=0, A_CR=0, B_CR=0, C_CR=0, D_CR=0, XenonFeedback=false)
      "TANDEM kinetics; reactivity through CRin [pcm]";
    Real n(unit="1") = cinetica.N/cinetica.Nstart "Relative power";
  equation
    cinetica.CRin = 1e5*rho;
    cinetica.fuel.T_Doppler = 900 "Fixed fuel temperature (no Doppler: alfa_D = 0)";
    cinetica.coolant.T = 570;
    cinetica.coolant.T_in = 570;
    cinetica.coolant.T_out = 570;
  end Kinetics;
  parameter Real beta = 0.0065;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.fixedState);
  Kinetics k6p "6 groups, +0.1 $";
  Kinetics k1p(dati=SeaCore.Reactor.Data.U235_1group()) "1 group, +0.1 $";
  Kinetics k6n "6 groups, -0.5 $";
  Kinetics k1n(dati=SeaCore.Reactor.Data.U235_1group()) "1 group, -0.5 $";
  Modelica.Blocks.Sources.Step rho_p(height=0.1*beta, startTime=1);
  Modelica.Blocks.Sources.Step rho_n(height=-0.5*beta, startTime=1);
equation
  connect(rho_p.y, k6p.rho);
  connect(rho_p.y, k1p.rho);
  connect(rho_n.y, k6n.rho);
  connect(rho_n.y, k1n.rho);
  annotation (experiment(StartTime=0, StopTime=60, Tolerance=1e-8, Interval=0.01));
end TestKinetics;
