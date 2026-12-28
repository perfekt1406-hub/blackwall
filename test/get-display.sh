#!/bin/bash
# Fetch and unpack sway (headless display for the hidden test copy) into /tmp/swayroot without
# installing anything. Run as root in the VM. Signatures are checked; nothing touches the system.
set -u
mkdir -p /tmp/swaypk /tmp/swayroot; cd /tmp/swaypk
pacman -Swdd --noconfirm --cachedir /tmp/swaypk sway libliftoff wtype 2>&1 | tail -n 1
# the local package database may name a wlroots version the mirror no longer has
v=$(pacman -Si wlroots0.20 2>/dev/null | awk '/^Version/{print $3}'); f=wlroots0.20-$v-x86_64.pkg.tar.zst
for x in $f $f.sig; do [ -f $x ] || curl -sfL --max-time 60 -o $x "https://archive.archlinux.org/packages/w/wlroots0.20/$x" || { echo "download failed $x"; exit 1; }; done
for p in /tmp/swaypk/*.pkg.tar.zst; do pacman-key --verify "$p.sig" "$p" >/dev/null 2>&1 && echo "sig ok $(basename $p)" || { echo "SIG FAIL $p"; exit 1; }; bsdtar -xf "$p" -C /tmp/swayroot usr 2>/dev/null; done
echo "missing libraries: $(LD_LIBRARY_PATH=/tmp/swayroot/usr/lib ldd /tmp/swayroot/usr/bin/sway | grep -c 'not found')"
free -m | awk 'NR==2{print "vm avail MB:", $7}'
