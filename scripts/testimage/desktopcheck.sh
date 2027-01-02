#!/bin/sh
# Boot-to-desktop check of a running test VM (testvm.sh): run it after EVERY change of the kernel, darwinator, a framework or a daemon.
#   sh desktopcheck.sh PORT [SHOT.png]
# Fails when a desktop process is missing, is restarted or crashes, or when the screen has no Finder menu bar (iso/tools/screen_check.py).
# Variables: WAIT (seconds watched, default 60), ISO (checkout of pearOS-bsd/iso, default ~/pearOS/iso)
PORT="${1:?port}"; HERE="$(cd "$(dirname "$0")" && pwd)"; ISO="${ISO:-$HOME/pearOS/iso}"
T="$(mktemp -d)"; SHOT="${2:-$T/desktop.png}"; fail=0
{ echo "WAIT=${WAIT:-60}"; cat "$HERE/desktopcheck-guest.sh"; } | sh "$HERE/testvm.sh" ssh "$PORT" 'sh -s' || fail=1
sh "$HERE/testvm.sh" ssh "$PORT" 'sh -c "WS_SOCKET=/var/run/WindowServer.sock wsshot /tmp/shot.ppm >&2; cat /tmp/shot.ppm"' > "$T/shot.ppm"
python3 "$ISO/tools/screen_check.py" "$T/shot.ppm" "$SHOT" desktop >/dev/null || { echo "FAIL: no desktop with a menu bar on the screen ($SHOT)"; fail=1; }
[ $fail = 0 ] && echo "DESKTOP OK" || echo "DESKTOP CHECK FAILED"
exit $fail
