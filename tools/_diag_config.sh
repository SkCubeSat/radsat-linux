#!/bin/bash
OUT=/home/USER/radsat-output
echo '=== .config string samples ==='
grep -E 'BR2_KUBOS_(ANALOG|CNN|FRAM|MRAM|NOVATEL).*(_BUS|_IP|_UART|_SPI|_I2C|_FW)' "$OUT/.config" | head -40
echo '=== fragment samples ==='
for f in analog-ic-service cnn-service fram-service mram-service; do
  echo "-- $f --"
  cat "$OUT/build/"*/staging 2>/dev/null
  find "$OUT" -path '*/kubos-config-fragments/*' -name "$f" 2>/dev/null | head -3
done
FRAG=$(find "$OUT" -type d -name 'kubos-config-fragments' 2>/dev/null | head -1)
echo "FRAG=$FRAG"
if [[ -n "$FRAG" ]]; then
  ls "$FRAG"
  echo '--- analog ---'
  cat "$FRAG"/analog-ic-service 2>/dev/null || true
  echo '--- fram ---'
  cat "$FRAG"/fram-service 2>/dev/null || true
fi
echo '=== disk space ==='
df -h /home/USER/radsat-output /home/USER
echo '=== extract tar listing ==='
tar -tzf "$OUT/images/kubos-linux.tar.gz" | head
echo '=== img inside tar size ==='
tar -tvzf "$OUT/images/kubos-linux.tar.gz" | head
# recover img if missing
if [[ ! -f "$OUT/images/kubos-linux.img" ]]; then
  echo 'kubos-linux.img missing — extracting from tar.gz'
  tar -xzf "$OUT/images/kubos-linux.tar.gz" -C "$OUT/images"
  ls -lah --time-style=long-iso "$OUT/images/kubos-linux.img"
fi
