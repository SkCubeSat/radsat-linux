#!/bin/bash
# Prove how BR2 string options expand in a real Buildroot recipe context.
set -e
OUT=/home/USER/radsat-output
BR=/home/USER/code/buildroot-2025.02.14
DST=/home/USER/code/radsat-linux
cd "$BR"
# Use printvars and also a forced recipe via kubos package
make O="$OUT" BR2_EXTERNAL="$DST" -f - <<'EOF' 2>/dev/null || true
EOF

# Create a temporary override by running make with a test target injected
# Simpler: use buildroot's own mechanism
cat > /tmp/test_expand.mk <<'EOF'
include $(O)/.config
# .config is not makefile-safe for all lines; use auto.conf
include $(O)/build/buildroot-config/auto.conf
test:
	@echo 'RAW_BUS=$(BR2_KUBOS_ANALOG_IC_BUS)'
	@echo 'RAW_IP=$(BR2_KUBOS_CNN_IP)'
	@python3 -c "import os; print('repr bus', repr('$(BR2_KUBOS_ANALOG_IC_BUS)'))"
EOF

# auto.conf may need CONFIG_ prefix stripped - Buildroot uses BR2_ directly
make -f /tmp/test_expand.mk O="$OUT" test

echo '=== fix fragments in place ==='
FRAG="$OUT/host/arm-buildroot-linux-gnueabihf/sysroot/etc/kubos"
# Collapse doubled quotes: ""foo"" -> "foo"
python3 - <<PY
from pathlib import Path
frag = Path("$FRAG")
for p in frag.iterdir():
    if not p.is_file():
        continue
    text = p.read_text()
    fixed = text.replace('""', '"')
    if fixed != text:
        p.write_text(fixed)
        print(f"fixed {p.name}")
    else:
        print(f"ok     {p.name}")
PY
echo '=== sample after fix ==='
cat "$FRAG/analog-ic-service"
cat "$FRAG/fram-service"
echo '=== also strip CR from any CRLF fragments ==='
sed -i 's/\r$//' "$FRAG"/*
