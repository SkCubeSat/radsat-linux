#!/bin/bash
LOG=/home/USER/radsat-output/finalize.log
while true; do
  if grep -q 'BUILD_OK' "$LOG" 2>/dev/null; then
    echo BUILD_OK
    tail -30 "$LOG"
    exit 0
  fi
  if grep -qE 'BUILD_FAILED|FINALIZE_FAILED' "$LOG" 2>/dev/null; then
    echo BUILD_FAILED
    tail -50 "$LOG"
    exit 1
  fi
  # also exit if finalize script gone and no make
  if ! pgrep -f '_finalize_only.sh' >/dev/null && ! pgrep -f 'make O=/home/USER/radsat-output' >/dev/null; then
    echo BUILD_PROCESS_EXITED
    tail -40 "$LOG"
    exit 2
  fi
  sleep 15
  echo "waiting... $(date +%H:%M:%S) $(pgrep -af 'post-image|genimage|gzip|mkimage' | head -3 | tr '\n' ' | ')"
done
