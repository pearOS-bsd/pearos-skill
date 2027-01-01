#!/bin/sh
set -e
mkdir -p /root/testimg/iso
cd /root/testimg
fetch -q -o iso.tgz https://github.com/pearOS-bsd/iso/archive/main.tar.gz
tar -xzf iso.tgz -C iso --strip-components=1
: > build.log
SKIP_SOFTWARE=1 ROOT_ONLY=1 PEAR_FRESH=1 WORK=/root/testimg/work OUT=/root/testimg/out sh iso/build.sh >> build.log 2>&1 && r=0 || r=$?
echo EXIT $r >> build.log
