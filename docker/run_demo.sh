#!/usr/bin/env bash
# Headless NBS demo: runs the paper's Next-Best-Sense planner (MCDM aggregation) and the
# random-frontier baseline on bundled maps/tag layouts, then checks the results.
set -u
cd /nbs
OUT=${OUT:-/tmp/nbs_demo}
mkdir -p "$OUT"
DEMO_MAPS=${DEMO_MAPS:-"inbeng inb3123"}
# weights: IG TD ST RFID BS (README example)
W=${W:-"0.1 0.6 0.1 0.1 0.1"}

declare -A START=( [inbeng]="55 41" [inb3123]="105 78" [inbatrium]="127 99" [ncfm]="38 95" [orebro]="97 100" )
declare -A RANGE=( [inbeng]=12 [inb3123]=6 [inbatrium]=9 [ncfm]=12 [orebro]=6 )
TAGCFG=${TAGCFG:-2}

fail=0
for m in $DEMO_MAPS; do
  for algo in mcdm_online_exploration random_frontier; do
    tag="${m}_${algo}"
    rm -f "$OUT"/*_"$tag".csv
    echo "================ [demo] $algo on $m (weights IG TD ST RFID BS = $W) ================"
    t0=$(date +%s)
    timeout ${RUN_TIMEOUT:-1200} ./build/$algo ./Images/${m}_small.pgm 1 ${START[$m]} 180 ${RANGE[$m]} 180 0.99 0 1 \
        ./config/tag_${m}_${TAGCFG}.yaml 902e6 0 $W \
        "$OUT/result_$tag.csv" "$OUT/coverage_$tag.csv" "$OUT/distance_$tag.csv" 1 "$OUT/accuracy_$tag.csv" 1 \
        > "$OUT/stdout_$tag.txt" 2>&1
    rc=$?
    t1=$(date +%s)
    sed -n '/^Building radar/p; /^---------/,$p' "$OUT/stdout_$tag.txt" | grep -v "^Saving debug" | head -40
    echo "[demo] $tag exit=$rc wall=$((t1-t0))s"
    if [ -s "$OUT/result_$tag.csv" ]; then
      echo "[demo] $tag result.csv: $(tail -1 "$OUT/result_$tag.csv")"
    else
      echo "[demo] $tag: no result csv"; fail=1
    fi
    [ -s "$OUT/accuracy_$tag.csv" ] && echo "[demo] $tag accuracy.csv: $(tail -1 "$OUT/accuracy_$tag.csv")"
    grep -q "FINAL: MAP EXPLORED" "$OUT/stdout_$tag.txt" || { echo "[demo] $tag: map not fully explored"; fail=1; }
  done
done
if [ $fail -eq 0 ]; then echo "[demo] RESULT: PASS"; else echo "[demo] RESULT: FAIL"; fi
exit $fail
