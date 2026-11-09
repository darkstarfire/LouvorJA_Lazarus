#!/bin/bash
# Roda LouvorJA ate capturar EXCEPTFRAME (crash intermitente)
cd /home/logan/Downloads/src/desktop/port_lazarus || exit 1
for i in $(seq 1 ${RUNS:-8}); do
  pkill -x LouvorJA 2>/dev/null
  sleep 1
  rm -f .louvorja.lock database.db-journal
  LOG=/tmp/opencode/crashloop_$i.log
  setsid env LOUVORJA_DIR_CONFIG=/tmp/opencode/ljcfg2/ \
    LOUVORJA_DIR_DADOS=/tmp/opencode/ljdados2/ \
    LOUVORJA_DIR_TEMP=/tmp/opencode/ljtmp2/ \
    DISPLAY=:0 ./LouvorJA > "$LOG" 2>&1 &
  APP=$!
  # espera ate 110s pelo crash
  for t in $(seq 1 110); do
    sleep 1
    if grep -q EXCEPTADDR "$LOG" 2>/dev/null; then
      echo "=== CRASH na run $i (t=${t}s):"
      grep -A 15 'UNHANDLED' "$LOG"
      pkill -x LouvorJA 2>/dev/null
      exit 0
    fi
    if ! kill -0 $APP 2>/dev/null && ! pgrep -x LouvorJA >/dev/null; then
      echo "=== run $i terminou sem crash (t=${t}s): $(grep -c 'after run' "$LOG") after-run"
      break
    fi
  done
  pkill -x LouvorJA 2>/dev/null
  sleep 1
done
echo "=== nenhuma run crashou"
exit 1
