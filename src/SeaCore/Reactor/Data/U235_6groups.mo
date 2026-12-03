within SeaCore.Reactor.Data;
record U235_6groups "Thermal U-235, 6 groups (Keepin 1965); typical PWR Lambda"
  extends Kinetics(
    nGruppi=6,
    beta=0.0065 "Keepin, U-235 thermal fission (effective beta assumed equal)",
    a={0.033, 0.219, 0.196, 0.395, 0.115, 0.042} "Keepin 1965",
    lambda={0.0124, 0.0305, 0.111, 0.301, 1.14, 3.01} "Keepin 1965 [1/s]",
    Lambda=2e-5 "Assumption: typical PWR value, 1e-5..3e-5 s");
end U235_6groups;
