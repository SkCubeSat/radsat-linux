#!/bin/bash
LOG=/home/USER/radsat-output/crypto_rebuild.log
while true; do
  if grep -q '^BUILD_OK$' "$LOG" 2>/dev/null; then
    echo BUILD_OK
    grep -E 'uplink_crypto|uplink_aes_key' /home/USER/radsat-output/target/etc/kubos-config.toml
    ls -lah --time-style=long-iso /home/USER/radsat-output/images/kubos-linux.img \
      /home/USER/radsat-output/images/kubos-linux.img.gz 2>&1 | tail -5
    exit 0
  fi
  if grep -qE 'BUILD_FAILED|FINALIZE_FAILED|ERROR: uplink' "$LOG" 2>/dev/null; then
    echo FAILED
    tail -30 "$LOG"
    exit 1
  fi
  if ! pgrep -f '_restore_crypto_rebuild' >/dev/null; then
    echo PROCESS_GONE
    tail -30 "$LOG"
    exit 2
  fi
  echo "waiting $(date +%H:%M:%S) $(pgrep -af 'lzma|post-image|gzip|genimage' | head -2 | tr '\n' ' | ')"
  sleep 20
done
