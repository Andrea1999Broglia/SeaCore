within SeaCore.Reactor.Data;
record U235_1group "Thermal U-235, 1 equivalent group (1/lambda = sum of a_i/lambda_i of the 6 Keepin groups)"
  extends Kinetics(
    nGruppi=1,
    beta=0.0065,
    a={1},
    lambda={0.07672} "1/(sum(a_i/lambda_i)) with the 6 Keepin groups",
    Lambda=2e-5);
end U235_1group;
