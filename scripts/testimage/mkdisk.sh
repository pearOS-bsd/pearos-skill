#!/bin/sh
# In the FreeBSD build VM, after ROOT_ONLY=1 build.sh: the root tree -> a bootable UFS disk (GPT: ESP + root), qcow2.  Test VMs only.
set -e
T=/root/testimg
R=$T/work/root
[ -x "$R/usr/libexec/pearos/boot/early" ] || { echo "no root tree at $R"; exit 1; }
# writable root: /private/var, keychains and /Library stay on disk
printf '/dev/gpt/pearosroot\t/\tufs\trw\t1\t1\n' > "$R/private/etc/fstab"
# swap: the desktop does not fit in RAM alone (the kernel killed Dock and lsd: failed to reclaim memory)
printf '/dev/gpt/pearosswap\tnone\tswap\tsw\t0\t0\n' >> "$R/private/etc/fstab"
# AppKit's *.data of the owner's Mac (macdeps/framework-resources.sh) when the cache disk is older than that: $T/akdata, local images only, never in a repository
for f in $T/akdata/*.data; do
	[ -f "$f" ] || continue
	for d in Versions/C/Resources Resources; do cp "$f" "$R/System/Library/Frameworks/AppKit.framework/$d/"; done
done
sed -i '' 's#^vfs.root.mountfrom=.*#vfs.root.mountfrom="ufs:/dev/gpt/pearosroot"#' "$R/boot/loader.conf"
grep -q 'ufs:/dev/gpt/pearosroot' "$R/boot/loader.conf"
# test image only: root may log in with the key of ssh.enable
sed -i '' 's/PermitRootLogin=no/PermitRootLogin=yes/' "$R/usr/libexec/pearos/boot/sshd"
grep -q 'PermitRootLogin=yes' "$R/usr/libexec/pearos/boot/sshd"
cp $T/testimage.txt "$R/usr/share/pearos/testimage.txt"
mkdir -p $T/esp/EFI/BOOT $T/esp/EFI/freebsd
cp "$R/boot/loader.efi" $T/esp/EFI/BOOT/BOOTX64.EFI
cp "$R/boot/loader.efi" $T/esp/EFI/freebsd/loader.efi
cp $T/ssh.enable $T/esp/ssh.enable
makefs -t msdos -o fat_type=16 -o volume_label=EFISYS -s 64m $T/esp.img $T/esp
makefs -t ffs -B little -o version=2,label=pearosroot,softupdates=1 -s 16g $T/root.ufs "$R"
mkimg -s gpt -f qcow2 -p efi/efiboot:=$T/esp.img -p freebsd-ufs/pearosroot:=$T/root.ufs -p freebsd-swap/pearosswap::4G -o $T/pearos-test.qcow2
du -h $T/pearos-test.qcow2
