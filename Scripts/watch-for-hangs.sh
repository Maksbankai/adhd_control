#!/usr/bin/env bash
# Runs next to the UI tests. When the app in the simulator keeps a core busy, or answers nothing for long,
# this says where: a stack sample goes to build/hangs/. Written for /bin/bash 3.2.
set -u
OUT=build/hangs
mkdir -p "$OUT"
BUSY=0; LAST=""; SINCE=$(date +%s); SAMPLES=0; TAKEN=0
while true; do
  sleep 10
  PID="$(pgrep -f 'Steady.app/Steady$' | head -1)"
  [ -n "$PID" ] || { BUSY=0; LAST=""; continue; }
  NOW=$(date +%s)
  if [ "$PID" != "$LAST" ]; then LAST="$PID"; SINCE=$NOW; BUSY=0; TAKEN=0; fi
  CPU="$(ps -o %cpu= -p "$PID" | tr -d ' ' | cut -d. -f1)"
  AGE=$((NOW - SINCE))
  echo "$(date -u +%H:%M:%S) pid=$PID age=${AGE}s cpu=${CPU:-?} load=$(sysctl -n vm.loadavg)" >> "$OUT/cpu.txt"
  if [ "${CPU:-0}" -ge 85 ]; then BUSY=$((BUSY + 1)); else BUSY=0; fi
  # Busy for 40 s, or one test with the same process for three minutes: longer than any of them needs.
  if [ "$SAMPLES" -lt 6 ] && [ "$TAKEN" -lt 2 ] && { [ "$BUSY" -ge 4 ] || [ "$AGE" -ge 180 ]; }; then
    SAMPLES=$((SAMPLES + 1)); TAKEN=$((TAKEN + 1)); BUSY=0
    sample "$PID" 3 -mayDie -file "$OUT/sample-$SAMPLES.txt" > /dev/null 2>&1
  fi
done
