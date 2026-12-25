within SeaCoreTP.Reactor.Examples;
model CoreTANDEM "SeaCoreTP core with the SeaCore additions off and the E-SMR data of the TANDEM bench CrossCheckTD.Core: it must be the TANDEM core"
  extends Modelica.Icons.Example;
  import Modelica.Constants.pi;
  inner ThermoPower.System system(initOpt=ThermoPower.Choices.Init.Options.steadyState);
  inner SeaCore.Environment.ShipMotion nave "At rest";
  SeaCoreTP.Reactor.Core nocciolo(
    dn=SeaCore.Reactor.Data.Core(P_nom=540e6, m_flow_nom=3700, p_nom=150e5, T_ingresso_nom=573.15,
      T_uscita_nom=324.79 + 273.15, H_attiva=2, delta_estrapolazione=0, r_ingresso={0, 0, 0}, r_uscita={0, 0, 2.159},
      A_passaggio=21964*(0.012598^2 - pi*4.7498e-3^2), dp_nom=22280),
    dcin=SeaCore.Reactor.Data.Kinetics(nGruppi=6, beta=605.33e-5,
      a={0.0275, 0.1688, 0.1591, 0.4491, 0.1478, 0.0477}, lambda={0.0125, 0.0314, 0.1102, 0.3209, 1.328, 3.01},
      Lambda=17.74e-6),
    dxe=SeaCore.Reactor.Data.Xenon(nu=2.46261),
    dfb=SeaCore.Reactor.Data.Feedbacks(alpha_D=-2e-5, alpha_M=-60e-5),
    Nch=21964, Nbarrette=20064, L_canale=2.159, potenzaUniforme=true, SigmaF=63.1259758,
    xeno=false, caloreDecadimento=false, f_moderatore=0, usaReattivitaEsterna=true,
    n_max=100, T_uscita_max=1000 "Protections out of reach: TANDEM has none (the power reaches 1.6 after the inlet step)",
    canale(tubo(FFtype=ThermoPower.Choices.Flow1D.FFtypes.Cfnom, Cfnom=0.0037)))
    "E-SMR: 540 MWt, 3700 kg/s, 15 MPa, 300 °C inlet; 10 x 5 fuel nodes, 6 groups, Doppler -2 pcm/K, coolant -60 pcm/K";
  ThermoPower.Water.SourceMassFlow ingresso(w0=3700, p0=150e5 + 22280, use_T=true, T=573.15, use_in_T=true);
  ThermoPower.Water.SinkPressure uscita(p0=150e5);
  Modelica.Blocks.Sources.Step T_ingresso(height=-5, offset=573.15, startTime=10);
  Modelica.Blocks.Sources.Step barre(height=-50, startTime=300) "pcm";
  Modelica.Blocks.Sources.Constant z_cmd(k=nocciolo.z_barre_start) "Rods still: their worth is balanced by the bias";
  Modelica.Blocks.Sources.BooleanConstant scram(k=false);
equation
  connect(T_ingresso.y, ingresso.in_T);
  connect(ingresso.flange, nocciolo.port_a);
  connect(nocciolo.port_b, uscita.flange);
  connect(barre.y, nocciolo.rho_esterna_pcm);
  connect(z_cmd.y, nocciolo.z_cmd);
  connect(scram.y, nocciolo.scram_manuale);
  annotation (experiment(StartTime=0, StopTime=600, Tolerance=1e-6, Interval=0.1),
    Documentation(info="<html>
<p>Same problem as the TANDEM bench <code>scripts/confronto_tandem/CrossCheckTD.mo</code>, model <code>Core</code>
(V-23): inlet temperature step of &minus;5 K at 10 s, reactivity step of &minus;50 pcm at 300 s. With decay heat, direct
heating, xenon and samarium off, rods still and the ship at rest, the SeaCoreTP core reduces to the TANDEM core
(A-TP-VAL-01, step 1); <code>scripts/test_tp_core.py</code> compares the two result files.</p>
</html>"));
end CoreTANDEM;
