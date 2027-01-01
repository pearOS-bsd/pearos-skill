#!/bin/sh
# Put newer modules and libraries into a running test VM (testvm.sh).  The change stays in that VM's overlay across reboots.
#   sh refresh.sh PORT module darwinator.ko         /boot/modules/darwinator.ko (reboots the VM)
#   sh refresh.sh PORT file LOCAL /absolute/path    one file (library, daemon), replaced by rename
#   sh refresh.sh PORT tar LOCAL.tar /absolute/dir  unpack a tar (a framework folder) into the folder
# /System/Library and /usr/lib are memory copies made at each boot: the file is written to the disk under the mount and to the running copy.
set -e
PORT="${1:?port}"; WHAT="${2:?module|file|tar}"; SRC="${3:?local file}"
[ -f "$SRC" ] || { echo "no file $SRC"; exit 1; }
HERE="$(cd "$(dirname "$0")" && pwd)"
vm() { sh "$HERE/testvm.sh" ssh "$PORT" "$@"; }
guest() { vm "sh /root/refresh-guest.sh $*"; }
vm 'cat > /root/refresh-guest.sh' < "$HERE/refresh-guest.sh"
vm 'cat > /root/refresh.bin' < "$SRC"
case "$WHAT" in
module)
	guest file /boot/modules/darwinator.ko
	vm 'shutdown -r now'
	sleep 30
	n=0
	until vm true 2>/dev/null; do n=$((n+1)); [ "$n" -lt 60 ] || { echo "VM did not come back"; exit 1; }; sleep 10; done
	vm 'kldstat -v | grep darwinator.ko; sha256 -q /boot/modules/darwinator.ko'
	;;
file) guest file "${4:?destination path}" ;;
tar) guest tar "${4:?destination folder}" ;;
*) echo "module, file or tar"; exit 64 ;;
esac
