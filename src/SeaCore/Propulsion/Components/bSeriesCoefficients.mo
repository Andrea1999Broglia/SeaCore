within SeaCore.Propulsion.Components;
function bSeriesCoefficients "KT and KQ of the Wageningen B-series propellers (Oosterveld and van Oossanen, 1975), Re = 2e6"
  extends Modelica.Icons.Function;
  input Real J "Advance coefficient Va/(n D)";
  input Real PD "Pitch/diameter ratio (0.5..1.4)";
  input Real EAR "Expanded area ratio (0.30..1.05)";
  input Real Z "Number of blades (2..7)";
  output Real KT "Thrust coefficient";
  output Real KQ "Torque coefficient";
  output Real dKT "dKT/dJ";
  output Real dKQ "dKQ/dJ";
protected
  // Rows: coefficient, exponents of J, P/D, EAR, Z
  constant Real cT[39, 5] = {{0.00880496, 0, 0, 0, 0},
    {-0.204554, 1, 0, 0, 0},
    {0.166351, 0, 1, 0, 0},
    {0.158114, 0, 2, 0, 0},
    {-0.147581, 2, 0, 1, 0},
    {-0.481497, 1, 1, 1, 0},
    {0.415437, 0, 2, 1, 0},
    {0.0144043, 0, 0, 0, 1},
    {-0.0530054, 2, 0, 0, 1},
    {0.0143481, 0, 1, 0, 1},
    {0.0606826, 1, 1, 0, 1},
    {-0.0125894, 0, 0, 1, 1},
    {0.0109689, 1, 0, 1, 1},
    {-0.133698, 0, 3, 0, 0},
    {0.00638407, 0, 6, 0, 0},
    {-0.00132718, 2, 6, 0, 0},
    {0.168496, 3, 0, 1, 0},
    {-0.0507214, 0, 0, 2, 0},
    {0.0854559, 2, 0, 2, 0},
    {-0.0504475, 3, 0, 2, 0},
    {0.010465, 1, 6, 2, 0},
    {-0.00648272, 2, 6, 2, 0},
    {-0.00841728, 0, 3, 0, 1},
    {0.0168424, 1, 3, 0, 1},
    {-0.00102296, 3, 3, 0, 1},
    {-0.0317791, 0, 3, 1, 1},
    {0.018604, 1, 0, 2, 1},
    {-0.00410798, 0, 2, 2, 1},
    {-0.000606848, 0, 0, 0, 2},
    {-0.0049819, 1, 0, 0, 2},
    {0.0025983, 2, 0, 0, 2},
    {-0.000560528, 3, 0, 0, 2},
    {-0.00163652, 1, 2, 0, 2},
    {-0.000328787, 1, 6, 0, 2},
    {0.000116502, 2, 6, 0, 2},
    {0.000690904, 0, 0, 1, 2},
    {0.00421749, 0, 3, 1, 2},
    {5.65229e-05, 3, 6, 1, 2},
    {-0.00146564, 0, 3, 2, 2}};
  constant Real cQ[47, 5] = {{0.00379368, 0, 0, 0, 0},
    {0.00886523, 2, 0, 0, 0},
    {-0.032241, 1, 1, 0, 0},
    {0.00344778, 0, 2, 0, 0},
    {-0.0408811, 0, 1, 1, 0},
    {-0.108009, 1, 1, 1, 0},
    {-0.0885381, 2, 1, 1, 0},
    {0.188561, 0, 2, 1, 0},
    {-0.00370871, 1, 0, 0, 1},
    {0.00513696, 0, 1, 0, 1},
    {0.0209449, 1, 1, 0, 1},
    {0.00474319, 2, 1, 0, 1},
    {-0.00723408, 2, 0, 1, 1},
    {0.00438388, 1, 1, 1, 1},
    {-0.0269403, 0, 2, 1, 1},
    {0.0558082, 3, 0, 1, 0},
    {0.0161886, 0, 3, 1, 0},
    {0.00318086, 1, 3, 1, 0},
    {0.015896, 0, 0, 2, 0},
    {0.0471729, 1, 0, 2, 0},
    {0.0196283, 3, 0, 2, 0},
    {-0.0502782, 0, 1, 2, 0},
    {-0.030055, 3, 1, 2, 0},
    {0.0417122, 2, 2, 2, 0},
    {-0.0397722, 0, 3, 2, 0},
    {-0.00350024, 0, 6, 2, 0},
    {-0.0106854, 3, 0, 0, 1},
    {0.00110903, 3, 3, 0, 1},
    {-0.000313912, 0, 6, 0, 1},
    {0.0035985, 3, 0, 1, 1},
    {-0.00142121, 0, 6, 1, 1},
    {-0.00383637, 1, 0, 2, 1},
    {0.0126803, 0, 2, 2, 1},
    {-0.00318278, 2, 3, 2, 1},
    {0.00334268, 0, 6, 2, 1},
    {-0.00183491, 1, 1, 0, 2},
    {0.000112451, 3, 2, 0, 2},
    {-2.97228e-05, 3, 6, 0, 2},
    {0.000269551, 1, 0, 1, 2},
    {0.00083265, 2, 0, 1, 2},
    {0.00155334, 0, 2, 1, 2},
    {0.000302683, 0, 6, 1, 2},
    {-0.0001843, 0, 0, 2, 2},
    {-0.000425399, 0, 3, 2, 2},
    {8.69243e-05, 3, 3, 2, 2},
    {-0.0004689, 0, 6, 2, 2},
    {5.54194e-05, 1, 6, 2, 2}};
algorithm
  KT := 0;
  KQ := 0;
  dKT := 0;
  dKQ := 0;
  for i in 1:size(cT, 1) loop
    // J^0 written as 1: the propeller calls this function with J = 0, and 0^0 is an error in the Modelica
    // specification (Dymola stops, OpenModelica returns 1); P/D, EAR and Z are positive
    KT := KT + cT[i, 1]*(if cT[i, 2] > 0 then J^cT[i, 2] else 1)*PD^cT[i, 3]*EAR^cT[i, 4]*Z^cT[i, 5];
    if cT[i, 2] > 0 then
      dKT := dKT + cT[i, 1]*cT[i, 2]*(if cT[i, 2] > 1 then J^(cT[i, 2] - 1) else 1)*PD^cT[i, 3]*EAR^cT[i, 4]*Z^cT[i, 5];
    end if;
  end for;
  for i in 1:size(cQ, 1) loop
    KQ := KQ + cQ[i, 1]*(if cQ[i, 2] > 0 then J^cQ[i, 2] else 1)*PD^cQ[i, 3]*EAR^cQ[i, 4]*Z^cQ[i, 5];
    if cQ[i, 2] > 0 then
      dKQ := dKQ + cQ[i, 1]*cQ[i, 2]*(if cQ[i, 2] > 1 then J^(cQ[i, 2] - 1) else 1)*PD^cQ[i, 3]*EAR^cQ[i, 4]*Z^cQ[i, 5];
    end if;
  end for;
  annotation (Documentation(info="<html>
<p>Regression polynomials of M.W.C. Oosterveld and P. van Oossanen, <i>Further computer-analyzed data of the
Wageningen B-screw series</i>, International Shipbuilding Progress 22 (1975): KT with 39 terms, KQ with 47 terms,
KT = sum C_stuv J^s (P/D)^t (Ae/A0)^u Z^v, valid for Reynolds numbers of 2e6 (without the Reynolds correction).
Coefficients transcribed from the published table (digital source: github.com/mkergoat/bseries, coeffs.dat) and
checked on the B4-70 with P/D = 1: KT(0) = 0.455, 10 KQ(0) = 0.675, maximum efficiency 0.69 at J about 0.85.</p>
</html>"));
end bSeriesCoefficients;
