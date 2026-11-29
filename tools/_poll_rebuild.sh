#!/bin/bash
LOG=/home/USER/radsat-output/config_rebuild.log
while true; do
  if grep -q '^BUILD_OK$' "$LOG" 2>/dev/null; then
    echo BUILD_OK
    tail -20 "$LOG"
    exit 0
  fi
  if grep -qE 'BUILD_FAILED|FINALIZE_FAILED' "$LOG" 2>/dev/null; then
    echo FAILED
    tail -40 "$LOG"
    exit 1
  fi
  if ! pgrep -f '_rebuild_config_image' >/dev/null; then
    echo PROCESS_GONE
    tail -40 "$LOG"
    exit 2
  fi
  stage=$(pgrep -af 'lzma|genimage|post-image|gzip|mkimage|make O=' | head -3 | tr '\n' ' | ')
  echo "waiting $(date +%H:%M:%S) $stage"
  sleep 20
done
