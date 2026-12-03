within SeaCore.Plant.Examples;
package ContainerShip "Scenarios of the container ship: the 8 cases of the naval ship (iPWR and two loops) with Propulsion.Data.ContainerShip"
  extends Modelica.Icons.ExamplesPackage;
  annotation (Documentation(info="<html>
<p>Merchant variant of the ship: same reactor, turbogenerators and switchboard, one shaft driven by the two
propulsion motors in tandem, KCS hull and propeller scaled by Froude similarity. Each model extends the
scenario of the naval ship with the same name and replaces only the ship data, so telegraph orders and event times
are the same (the speed time constant of the container ship, about 250 s, is still short compared with the 1200-1500 s
between the manoeuvres).</p>
</html>"));
end ContainerShip;
