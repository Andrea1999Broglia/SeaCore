within SeaCore.Controls.Examples;
model TestRodWithdrawalBlock
  "Rod withdrawal prohibit on high start-up rate: rods commanded to full withdrawal from 0.1 % power, point kinetics without feedback"
  extends Modelica.Icons.Example;
  parameter Real n0(unit="1") = 1e-3 "Initial relative power (inside the active range of the prohibit)";
  parameter Real z0(unit="1") = 0.3 "Initial rod withdrawal (critical position)";
  final parameter Real rho0(unit="1") = barre.dati.W_tot*(z0 - sin(2*Modelica.Constants.pi*z0)/(2*Modelica.Constants.pi))
    "Rod worth at the critical position";
  SeaCore.Reactor.Components.PointKinetics cinetica(dati=SeaCore.Reactor.Data.U235_6groups(), n_start=n0)
    "Point kinetics, 6 groups, critical at the start";
  SeaCore.Reactor.Components.ControlRods barre(z_start=z0) "Rate-limited rods (full stroke in 300 s)";
  SeaCore.Controls.RodWithdrawalBlock bloccoEstrazione(n=cinetica.n, z=barre.z, z_cmd_in=z_rif.y)
    "Withdrawal prohibit with the start-up rate channel";
  Modelica.Blocks.Sources.Step z_rif(height=1 - z0, offset=z0, startTime=10)
    "Rod controller asking for full withdrawal at 10 s (windup of a controller far from its set point)";
  Modelica.Blocks.Sources.BooleanConstant noScram(k=false);
equation
  cinetica.rho = barre.rho - rho0;
  connect(bloccoEstrazione.z_cmd, barre.z_cmd);
  connect(noScram.y, barre.scram);
  annotation (experiment(StartTime=0, StopTime=125, Tolerance=1e-8, Interval=0.05), Documentation(info="<html>
<p>Bench of <code>Controls.RodWithdrawalBlock</code> (A-CTL-18, R-CS-6). The reactor is critical at 0.1 % power with the
rods at 30 % withdrawal; at 10 s the controller asks for full withdrawal and the rods move at their normal speed
(full stroke in 300 s, 35 pcm/s here). Without feedback the reactivity, and with it the start-up rate, grows until the
prohibit stops the withdrawal at 1.5 decades per minute of the filtered start-up rate; the rods move again when it
falls below 1.0, and the power climbs in steps until it leaves the active range at 15 %, where the prohibit is
bypassed (as in REF-105) and the rods withdraw fully. Checked by <code>scripts/test_rod_withdrawal_block.py</code>.</p>
</html>"));
end TestRodWithdrawalBlock;
