#!/bin/bash
set -e
while pgrep -x lzma >/dev/null; do
  sleep 20
  sz=$(stat -c%s /home/USER/radsat-output/images/rootfs.tar.lzma 2>/dev/null || echo 0)
  echo "lzma still running, size=$sz"
done
echo LZMA_DONE
ls -la /home/USER/radsat-output/images/rootfs.tar.lzma
pgrep -af 'make |genimage|post-image|_finalize' | head -15 || true
tail -5 /home/USER/radsat-output/finalize.log || true
