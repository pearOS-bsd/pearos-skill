#!/bin/sh
# guest half of refresh.sh:  refresh-guest.sh file|tar DEST   (the input is /root/refresh.bin)
set -e
WHAT="${1:?}"; DEST="${2:?}"
case "$DEST" in /*) ;; *) echo "destination must be absolute"; exit 1 ;; esac
L=/var/run/lower
mkdir -p "$L"
mount -p | grep -q "[[:space:]]$L[[:space:]]" || mount -t nullfs / "$L"	# nullfs does not cross mounts: the disk under /System/Library and /usr/lib
put() {
	case "$WHAT" in
	file)
		mkdir -p "$(dirname "$1")"
		cp /root/refresh.bin "$1.new"
		chmod 755 "$1.new"
		mv -f "$1.new" "$1"
		;;
	tar) mkdir -p "$1"; tar -xUf /root/refresh.bin -C "$1" ;;
	esac
}
put "$L$DEST"
case "$DEST/" in /System/Library/*|/usr/lib/*) put "$DEST" ;; esac
umount "$L"
sync
echo "refreshed $DEST"
