#!/bin/bash
set -euo pipefail

: "${RADSAT_OUT:?set RADSAT_OUT to the Buildroot output directory}"
: "${RADSAT_SRC:?set RADSAT_SRC to the radsat-linux checkout}"

export PATH="${RADSAT_OUT}/host/bin:/usr/bin:/bin${PATH:+:$PATH}"
MKIMAGE=${MKIMAGE:-$RADSAT_OUT/build/uboot-1.1.0/tools/mkimage}
OUT=${SAMPLE_KPACK_OUT:-/tmp/sample-kpack}
IMG=$RADSAT_OUT/images
DEST=${RADSAT_ARTIFACT_DIR:-$OUT}

mkdir -p "$OUT" "$DEST"
cp "$IMG/beaglebone-black.dtb" "$OUT/"
sed 's/\r$//' "$RADSAT_SRC/tools/kpack-sample.its" > "$OUT/kpack.its"

cd "$OUT"
"$MKIMAGE" -E -f kpack.its kpack-sample.itb
"$MKIMAGE" -l kpack-sample.itb
cp -v kpack-sample.itb "$DEST/kpack-sample.itb"
ls -lh "$DEST/kpack-sample.itb"
sha256sum "$DEST/kpack-sample.itb"
