within SeaCore.Reactor;
package Types "Types of the Reattore package"
  extends Modelica.Icons.TypesPackage;

  type Reactivity = Real (final quantity="Reactivity", final unit="1")
    "Reactivity Δk/k (1 pcm = 1e-5)";
  type RelativePower = Real (final quantity="PotenzaRelativa", final unit="1", min=0)
    "Power relative to the nominal one";
  type AtomicDensity = Real (final quantity="DensitaAtomica", final unit="1/m3", min=0, nominal=1e21)
    "Number of nuclei per unit volume";
  type NeutronFlux = Real (final quantity="FlussoNeutronico", final unit="1/(m2.s)", min=0, nominal=1e17)
    "Neutron flux";
  type MicroscopicCrossSection = Real (final quantity="SezioneMicroscopica", final unit="m2", min=0)
    "Microscopic cross section (1 barn = 1e-28 m2)";
end Types;
