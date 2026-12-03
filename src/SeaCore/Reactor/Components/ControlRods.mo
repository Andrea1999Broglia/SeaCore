within SeaCore.Reactor.Components;
model ControlRods "Control rods: rate-limited positioner, S-shaped integral worth curve, scram"
  import Modelica.Constants.pi;

  parameter SeaCore.Reactor.Data.Rods dati = SeaCore.Reactor.Data.Rods() "Parameters";
  parameter Real z_start(unit="1", min=0, max=1) = 0.5 "Initial withdrawal (0 = inserted, 1 = withdrawn)";

  Modelica.Blocks.Interfaces.RealInput z_cmd(unit="1") "Commanded withdrawal (0..1)";
  Modelica.Blocks.Interfaces.BooleanInput scram "Scram signal (must stay true: use a latching logic)";
  Modelica.Blocks.Interfaces.RealOutput rho(unit="1")
    "Rod reactivity with respect to all rods inserted (0..W_tot)";
  Modelica.Blocks.Interfaces.RealOutput z(unit="1") "Current withdrawal";

  Boolean inCaduta "Rods falling on scram (after the release delay)";
  discrete Modelica.Units.SI.Time t_scram(start=0, fixed=true) "Time of the scram signal";

protected
  Real z_state(unit="1", start=z_start, fixed=true) "Withdrawal (state)";

equation
  when scram then
    t_scram = time;
  end when;
  inCaduta = scram and time >= t_scram + dati.ritardo_scram;

  der(z_state) = if inCaduta then (if z_state > 0 then -dati.v_scram else 0)
    else dati.v_max*max(-1, min(1, (max(0, min(1, z_cmd)) - z_state)/dati.banda));
  z = max(0, z_state);
  rho = dati.W_tot*(z - sin(2*pi*z)/(2*pi));

  annotation (Documentation(info="<html>
<p>S-shaped integral curve: rho(z) = W_tot*(z - sin(2*pi*z)/(2*pi)), i.e. differential worth
proportional to sin^2(pi*z) (maximum at mid-stroke, zero at the ends).</p>
<p>Normal motion: speed v_max, proportional to the error within the band.
Scram: <code>ritardo_scram</code> after the edge of the signal, insertion at speed v_scram
down to z = 0.</p>
</html>"));
end ControlRods;
