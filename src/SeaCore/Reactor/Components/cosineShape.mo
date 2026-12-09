within SeaCore.Reactor.Components;
function cosineShape "Truncated-cosine axial power shape, integrated over the nodes (sum = 1)"
  extends Modelica.Icons.Function;
  input Integer nNodi "Number of axial nodes (equal, from bottom to top)";
  input Modelica.Units.SI.Length H "Active height";
  input Modelica.Units.SI.Length H_e "Extrapolated height (H + 2 times the extrapolation distance)";
  output Real forma[nNodi](each unit="1") "Fraction of the power in each node";
protected
  Real s = 2*sin(Modelica.Constants.pi*H/(2*H_e)) "Integral of the cosine over the active height (in units of H_e/pi)";
algorithm
  for i in 1:nNodi loop
    forma[i] := (sin(Modelica.Constants.pi*(i/nNodi - 0.5)*H/H_e)
      - sin(Modelica.Constants.pi*((i - 1)/nNodi - 0.5)*H/H_e))/s;
  end for;
  annotation (Documentation(info="<html>
<p>q'(z) = q'<sub>0</sub> cos(&pi; (z - H/2)/H<sub>e</sub>) for 0 &le; z &le; H: the fraction of node i is the integral
of q' over the node divided by the integral over the whole height,
forma<sub>i</sub> = [sin(&pi;(z<sub>i</sub> - H/2)/H<sub>e</sub>) - sin(&pi;(z<sub>i-1</sub> - H/2)/H<sub>e</sub>)]
/ [2 sin(&pi;H/(2H<sub>e</sub>))], with z<sub>i</sub> = i H/nNodi.
With nNodi = 1 it gives {1}. Axial peaking factor q'<sub>0</sub>/q'<sub>mean</sub> = (&pi;H/2H<sub>e</sub>)/sin(&pi;H/2H<sub>e</sub>).</p>
</html>"));
end cosineShape;
