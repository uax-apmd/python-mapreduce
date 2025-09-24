#!/usr/bin/env bash
set -euo pipefail

# Uso: ./run_job.sh DATA.jsonl M R mapper.py reducer.py [combiner.py]
DATA="${1:?}"; M="${2:?}"; R="${3:?}"
MAPPER="${4:?}"; REDUCER="${5:?}"
COMBINER="${6:-}"   # opcional

# Config de combiner oportunista (como Hadoop)
: "${RANDOMIZE_COMBINER:=}"     # si vacío y hay combiner -> se activa
: "${MAX_COMBINER_PASSES:=2}"   # máximo nº de pasadas aleatorias
: "${SEED:=}"                   # semilla opcional para reproducibilidad

if [[ -n "$SEED" ]]; then
  RANDOM=$((SEED % 32767))
fi
if [[ -n "$COMBINER" && -z "${RANDOMIZE_COMBINER}" ]]; then
  RANDOMIZE_COMBINER=1
fi

# 0) Prep
rm -rf chunks shuffle output
mkdir -p chunks shuffle output

# 1) Split portátil en M trozos por líneas (funciona en macOS/Linux)
TOTAL_LINES=$(wc -l < "$DATA" | tr -d ' ')
PER_CHUNK=$(( (TOTAL_LINES + M - 1) / M ))
split -l "$PER_CHUNK" "$DATA" "chunks/x"

# 2) Para cada chunk: mapper -> (combiner 0..N veces) -> partitioner
i=0
for CH in chunks/x*; do
  mid="m$(printf "%02d" "$i")"
  outdir="shuffle/$mid"
  mkdir -p "$outdir"

  (
    # Ejecuta mapper y guarda en tmp
    tmp="$(mktemp)"; trap 'rm -f "$tmp" "$tmp.c"' EXIT
    cat "$CH" | python3 "$MAPPER" > "$tmp"

    if [[ -n "$COMBINER" ]]; then
      # Decide nº de pasadas de combiner para ESTE mapper
      if [[ "${RANDOMIZE_COMBINER:-}" == "1" ]]; then
        passes=$(( RANDOM % (MAX_COMBINER_PASSES + 1) ))   # 0..MAX
      else
        passes=1
      fi

      # Aplica combiner 'passes' veces, ordenando por key entre pasadas
      if (( passes > 0 )); then
        LC_ALL=C sort -t$'\t' -k1,1 -o "$tmp" "$tmp"
        for ((p=1; p<=passes; p++)); do
          python3 "$COMBINER" < "$tmp" > "$tmp.c"
          mv "$tmp.c" "$tmp"
          # Re-ordenar por key para asegurar agrupación antes de otra pasada
          LC_ALL=C sort -t$'\t' -k1,1 -o "$tmp" "$tmp"
        done
      fi
    fi

    # Particionar por hash(key) % R
    python3 "$(dirname "$0")/partitioner.py" \
      --reducers "$R" --outdir "$outdir" < "$tmp"
  ) &

  i=$((i+1))
done
wait

# 3) Shuffle & Reduce: juntar particiones homólogas, ordenar por key y reducir
for (( pid=0; pid<R; pid++ )); do
  part=$(printf "part-%05d" "$pid")
  ( cat shuffle/*/"$part" 2>/dev/null | LC_ALL=C sort -t$'\t' -k1,1 | python3 "$REDUCER" > "output/$part" ) &
done
wait

echo "OK -> salida en ./output/part-00000 ... part-$(printf "%05d" $((R-1)))"
