#!/bin/sh
# Rotate a single file under /var/log (symlink to /home/system/log).
# Usage: log-rotate.sh <basename>   e.g.  log-rotate.sh monit.log
#
# Canonical path for monit/rsyslog: /etc/kubos/log-rotate.sh
set +e

NAME=$1
[ -n "$NAME" ] || exit 1

LOGDIR=/var/log
MAX_COUNT=9

# BusyBox: no GNU sort -h; keep archives capped.
ARCHIVE_COUNT=$(find "$LOGDIR"/ -maxdepth 1 -name "$NAME.*" 2>/dev/null | wc -l)
if [ "$ARCHIVE_COUNT" -ge "$MAX_COUNT" ]; then
	OLDEST=$(find "$LOGDIR"/ -maxdepth 1 -name "$NAME.*" 2>/dev/null | sort | sed -n '1p')
	[ -n "$OLDEST" ] && rm -f "$OLDEST"
fi

if [ -f "$LOGDIR/$NAME" ]; then
	mv -f "$LOGDIR/$NAME" "$LOGDIR/$NAME.$(date +%Y.%m.%d-%H.%M.%S)"
fi
touch "$LOGDIR/$NAME"
exit 0
