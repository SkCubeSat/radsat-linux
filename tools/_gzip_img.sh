#!/bin/bash
set -euo pipefail
IMGDIR=/home/USER/radsat-output/images
rm -f "$IMGDIR/kubos-linux.img.gz"
echo "gzipping kubos-linux.img ($(date -Is))..."
gzip -k -9 -c "$IMGDIR/kubos-linux.img" > "$IMGDIR/kubos-linux.img.gz"
ls -lah --time-style=long-iso "$IMGDIR/kubos-linux.img" "$IMGDIR/kubos-linux.img.gz" "$IMGDIR/kubos-linux.tar.gz"
echo GZIP_OK
