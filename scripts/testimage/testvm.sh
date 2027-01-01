#!/bin/sh
# Private test VM over the shared pearOS test image (a writable UFS disk; not an ISO).
#   sh testvm.sh start NAME PORT     overlay ~/.pear/work/NAME/vm/test.qcow2 (kept if it exists), boot, wait for ssh
#   sh testvm.sh ssh PORT 'CMD'      root shell command
#   sh testvm.sh stop NAME PORT      power off
# Variables: BASE (the image), CACHE (the Mac cache disk), SMBIOS (wsbsd-ci: alex signs in by itself; wsbsd-gl: login window), RAM (MB), CPUS, GPU (gl: virgl), QEMUEXTRA (more qemu arguments)
set -e
BASE="${BASE:-$HOME/.pear/testimage/pearos-test.qcow2}"
CACHE="${CACHE:-$HOME/.pear/isotest/cache7.img}"
KEY="$HOME/fbsd-vm/id_ed25519"
vm_ssh() {
	_p="$1"; shift
	ssh -i "$KEY" -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=20 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -p "$_p" root@localhost "$@"
}
case "$1" in
start)
	NAME="${2:?name}"; PORT="${3:?port}"; W="$HOME/.pear/work/$NAME/vm"
	[ -r "$BASE" ] || { echo "no test image: $BASE"; exit 1; }
	mkdir -p "$W"
	[ -f "$W/test.qcow2" ] || qemu-img create -q -f qcow2 -b "$BASE" -F qcow2 "$W/test.qcow2"
	[ -f "$W/vars.fd" ] || cp /usr/share/OVMF/OVMF_VARS_4M.fd "$W/vars.fd"
	# GPU=gl: virtio-vga-gl (virgl, the host GPU renders); default: 2D virtio-vga
	GPUARGS="-vga virtio -display none"
	[ "$GPU" != gl ] || GPUARGS="-vga none -device virtio-vga-gl,xres=1920,yres=1080 -display egl-headless,rendernode=/dev/dri/renderD128"
	qemu-system-x86_64 -name "pear-$NAME" -accel kvm -cpu host -m "${RAM:-6144}" -smp "${CPUS:-4}" -machine q35 $GPUARGS \
		-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file="$W/vars.fd" \
		-drive if=none,id=u,file="$W/test.qcow2",format=qcow2 -device ich9-ahci,id=ahci -device ide-hd,drive=u,bus=ahci.0,bootindex=1 \
		-drive if=none,id=c,file="$CACHE",format=raw,readonly=on -device virtio-blk-pci,drive=c \
		-device qemu-xhci -device usb-kbd -device usb-tablet -smbios "type=1,product=${SMBIOS:-wsbsd-ci}" \
		-netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22" -device virtio-net-pci,netdev=n0 \
		-monitor "unix:$W/mon.sock,server,nowait" -chardev "socket,id=ser,path=$W/serial.sock,server=on,wait=off,logfile=$W/serial.log" -serial chardev:ser \
		-pidfile "$W/qemu.pid" $QEMUEXTRA -daemonize
	n=0
	until vm_ssh "$PORT" true 2>/dev/null; do
		n=$((n+1)); [ "$n" -lt 60 ] || { echo "no ssh after 10 minutes; see $W/serial.log"; exit 1; }
		sleep 10
	done
	echo "up: ssh port $PORT, files in $W"
	;;
ssh)
	PORT="${2:?port}"; shift 2; vm_ssh "$PORT" "$@"
	;;
stop)
	NAME="${2:?name}"; PORT="${3:?port}"; vm_ssh "$PORT" 'shutdown -p now' || echo "ssh failed: use the monitor socket ~/.pear/work/$NAME/vm/mon.sock"
	;;
*)
	echo "usage: testvm.sh start NAME PORT | ssh PORT CMD | stop NAME PORT"; exit 64
	;;
esac
