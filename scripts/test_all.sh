#!/usr/bin/env bash
# Esegue tutti i test fisici scripts/test_*.py e riassume PASS/FAIL.
# Uso: [NAVE=portacontainer|militare] scripts/test_all.sh [filtro]   (filtro: sottostringa del nome del test, es. "nocciolo")
# Nave: portacontainer di default; agli script che leggono --nave (nave_da_argv) si passa --nave $NAVE, e gli
# script marcati "REGRESSIONE: solo nave militare" si eseguono solo con NAVE=militare.
# Esce con codice != 0 se almeno un test fallisce. Log di ogni test in build/test_<nome>.log.
set -u
cd "$(dirname "$0")/.."
mkdir -p build

filtro="${1:-}"
nave="${NAVE:-portacontainer}"
echo "Nave: $nave"
falliti=0
righe=()
for f in scripts/test_*.py; do
  nome=$(basename "$f" .py)
  [[ -n "$filtro" && "$nome" != *"$filtro"* ]] && continue
  if grep -q "REGRESSIONE: solo nave militare" "$f" && [[ "$nave" != "militare" ]]; then
    continue
  fi
  opzioni=()
  grep -q "nave_da_argv" "$f" && opzioni=(--nave "$nave")
  log="build/${nome}.log"
  t0=$(date +%s)
  if python3 "$f" "${opzioni[@]}" >"$log" 2>&1 && tail -n 1 "$log" | grep -q '^PASS'; then
    esito="PASS"
  else
    esito="FAIL"
    falliti=$((falliti + 1))
  fi
  dt=$(( $(date +%s) - t0 ))
  righe+=("$(printf '%-26s %-5s %5ss' "$nome" "$esito" "$dt")")
  printf '%-26s %-5s %5ss\n' "$nome" "$esito" "$dt"
done

echo "----------------------------------------"
if [[ ${#righe[@]} -eq 0 ]]; then
  echo "Nessun test trovato${filtro:+ con filtro '$filtro'}"
  exit 1
fi
if [[ $falliti -eq 0 ]]; then
  echo "TUTTI PASS (${#righe[@]} test)"
else
  echo "FALLITI: $falliti su ${#righe[@]} (vedi build/test_<nome>.log)"
fi
exit $(( falliti > 0 ))
