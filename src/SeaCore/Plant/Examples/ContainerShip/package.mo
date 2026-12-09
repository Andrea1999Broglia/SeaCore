within SeaCore.Plant.Examples;
package ContainerShip "Scenarios of the container ship (iPWR and two loops) with Propulsion.Data.ContainerShip"
  extends Modelica.Icons.ExamplesPackage;
  annotation (Documentation(info="<html>
<p>Container ship: the 180 MWt plant with its two turbogenerators and the switchboard, one shaft driven by the
two propulsion motors in tandem, KCS hull and propeller scaled by Froude similarity. Eight scenarios for each
plant (steady state, load change, crash stop, heavy sea, scram, pump loss, turbine trip, blackout), with the same
telegraph orders and event times for the two plants; the manoeuvres are 1200-1500 s apart, long compared with the
speed time constant of the ship (about 250 s).</p>
</html>"));
end ContainerShip;
