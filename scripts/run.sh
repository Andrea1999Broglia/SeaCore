#!/usr/bin/env bash
# Verifica e simula un modello Modelica con OpenModelica.
# Uso: scripts/run.sh NomePkg.Examples.NomeModello [stopTime]
# SIM_FLAGS (facoltativa): opzioni dell'eseguibile, es. SIM_FLAGS="-jacobianThreads=4" (jacobiano in parallelo).
# Exit code != 0 se caricamento, checkModel o simulazione falliscono.
set -uo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Uso: $0 NomePkg.Examples.NomeModello [stopTime]" >&2
  exit 2
fi

MODEL="$1"
STOP="${2:-}"
MSL_VERSION="4.0.0"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/build"
PKG="${MODEL%%.*}"
PKG_FILE="$ROOT/src/$PKG/package.mo"

if [[ ! "$MODEL" =~ ^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)*$ ]]; then
  echo "=== FALLITO: nome modello non valido '$MODEL' ===" >&2
  exit 2
fi
if [[ ! -f "$PKG_FILE" ]]; then
  echo "=== FALLITO: package non trovato: $PKG_FILE ===" >&2
  exit 1
fi
SIM_FLAGS="${SIM_FLAGS:-}"
if [[ ! "$SIM_FLAGS" =~ ^[-A-Za-z0-9=._\ ]*$ ]]; then
  echo "=== FALLITO: SIM_FLAGS non valido '$SIM_FLAGS' ===" >&2
  exit 2
fi
if [[ -n "$STOP" && ! "$STOP" =~ ^[0-9]*\.?[0-9]+([eE][-+]?[0-9]+)?$ ]]; then
  echo "=== FALLITO: stopTime non numerico '$STOP' ===" >&2
  exit 2
fi

mkdir -p "$BUILD"
cd "$BUILD"

MOS="run_${MODEL}.mos"
LOG="run_${MODEL}.log"
CSV="${MODEL}_res.csv"
rm -f "$CSV"

SIM_ARGS="$MODEL, outputFormat=\"csv\""
[[ -n "$STOP" ]] && SIM_ARGS="$SIM_ARGS, stopTime=$STOP"
[[ -n "$SIM_FLAGS" ]] && SIM_ARGS="$SIM_ARGS, simflags=\"$SIM_FLAGS\""

cat > "$MOS" <<EOF
print("@@STEP load\n");
if not loadModel(Modelica, {"$MSL_VERSION"}) then
  print("@@FAIL load MSL\n"); print(getErrorString()); exit(1);
end if;
if not loadFile("$PKG_FILE") then
  print("@@FAIL load package\n"); print(getErrorString()); exit(1);
end if;
print(getErrorString());

print("@@STEP check\n");
print(checkModel($MODEL) + "\n");
print("@@ERRORS_CHECK\n");
print(getErrorString());

print("@@STEP simulate\n");
simulate($SIM_ARGS);
print("@@ERRORS_SIM\n");
print(getErrorString());
print("@@END\n");
EOF

omc "$MOS" 2>&1 | tee "$LOG"
OMC_RC=${PIPESTATUS[0]}

fail() { echo; echo "=== FALLITO: $1 (log: build/$LOG) ==="; exit 1; }

grep -q '^@@FAIL load' "$LOG" && fail "caricamento"
[[ $OMC_RC -ne 0 ]] && fail "omc exit code $OMC_RC"
grep -q '^@@END' "$LOG" || fail "script omc interrotto"

# Errori tra l'inizio di check e l'inizio della simulazione
if sed -n '/^@@STEP check/,/^@@STEP simulate/p' "$LOG" | grep -q 'Error:'; then
  fail "checkModel"
fi
# checkModel di omc non segnala come errore un modello sbilanciato: confronto esplicito
BAL=$(grep -oE 'has [0-9]+ equation\(s\) and [0-9]+ variable\(s\)' "$LOG" | head -1)
if [[ -z "$BAL" ]]; then
  fail "checkModel (conteggio equazioni/variabili non trovato)"
fi
read -r NEQ NVAR < <(echo "$BAL" | grep -oE '[0-9]+' | tr '\n' ' ')
[[ "$NEQ" -ne "$NVAR" ]] && fail "checkModel: modello sbilanciato ($NEQ equazioni, $NVAR variabili)"

if grep -q 'resultFile = ""' "$LOG"; then
  if grep -q 'Failed to build model' "$LOG"; then
    # simulate() non riporta gli errori di generazione del codice: li recupera buildModel()
    DIAG="diag_${MODEL}"
    head -n "$(grep -n '^print(getErrorString());' "$MOS" | head -1 | cut -d: -f1)" "$MOS" > "$DIAG.mos"
    echo "buildModel($MODEL); print(getErrorString());" >> "$DIAG.mos"
    echo; echo "--- diagnostica (buildModel) ---"
    omc "$DIAG.mos" 2>&1 | grep -v '^@@\|^true$\|^$' | tee -a "$LOG"
    fail "generazione del codice (build)"
  fi
  fail "simulazione (nessun resultFile)"
fi
if sed -n '/^@@STEP simulate/,/^@@END/p' "$LOG" | grep -q 'Error:'; then
  fail "simulazione"
fi
[[ -s "$CSV" ]] || fail "file risultati assente: build/$CSV"

echo
echo "=== OK: $MODEL -> build/$CSV ==="
