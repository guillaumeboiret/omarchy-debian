#!/bin/bash
# Omarchy Debian port: Asahi kernel 7.1 from the bananas "trixie-proposed" suite (the trixie
# build that Debian's Asahi maintainer stages before it reaches trixie-bananas), plus m1n1 1.5.2
# from trixie-backports, which that kernel needs.
#   sudo ~/.local/share/omarchy/debian/kernel-proposed.sh             install
#   sudo ~/.local/share/omarchy/debian/kernel-proposed.sh --rollback  back to trixie-bananas' kernel
#
# Why: on 6.17.9 any sleep breaks HDMI until a reboot. Every HDMI plug after an s2idle sleep
# failed link training (dcpext 289c00000 goes silent), every plug before one worked (journal
# 2026-11-20..30). Known DCP/PHY suspend bug upstream; 7.1 carries a year of DCP work, incl.
# "Power DCP off when HDMI port is not connected" and the 10 s DCP poweron timeout.
#
# m1n1: kernel 7.1's phy-apple-atc refuses to probe unless m1n1 wrote apple,tunable-common-a and
# -common-b into the device tree (m1n1 >= 1.5.2; 1.4.21 only writes apple,tunable-common). That
# PHY carries the HDMI port and the USB-C ports. 1.5.2 still writes the old name for 6.17.
#
# update-m1n1 embeds the device trees of the NEWEST installed Asahi kernel into the ESP's
# m1n1/boot.bin, so the 6.17 entry left in GRUB ("Advanced options") boots with 7.1 device trees
# and may lose USB-C/HDMI/audio. The boot.bin from before the first install is kept as
# m1n1/boot.bin.pre-kernel-proposed on the ESP. If 7.1 does not boot: from macOS, mount the
# Linux ESP, copy boot.bin.pre-kernel-proposed over m1n1/boot.bin, boot 6.17 and run --rollback.

set -euo pipefail

sources=/etc/apt/sources.list.d/bananas-proposed.sources
pin=/etc/apt/preferences.d/kernel-proposed.pref
esp_m1n1=/boot/efi/m1n1
backup=$esp_m1n1/boot.bin.pre-kernel-proposed

# Installed packages of the 7.x kernel (linux-base-asahi only exists from 7.1 on).
newer_kernel_packages() {
  dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'linux-*asahi' 2>/dev/null |
    awk '$1 ~ /^.i/ && ($2 == "linux-base-asahi" || $2 ~ /^linux-(image|base|binary|modules)-7\..*-asahi$/) {print $2}'
}

rollback() {
  rm -f "$sources" "$pin"
  apt-get update -q
  apt-get install -y --allow-downgrades linux-image-asahi/trixie-bananas
  local newer
  mapfile -t newer < <(newer_kernel_packages)
  if (( ${#newer[@]} )); then
    apt-get purge -y "${newer[@]}"
  fi
  update-m1n1
  echo "Back on the trixie-bananas kernel ($(dpkg-query -W -f='${Version}' linux-image-asahi))."
  echo "m1n1 stays at $(dpkg-query -W -f='${Version}' m1n1) (it supports both kernels). Reboot."
}

install_kernel() {
  if [[ -f $esp_m1n1/boot.bin && ! -e $backup ]]; then
    cp -p "$esp_m1n1/boot.bin" "$backup"
    echo "Saved the current m1n1 as $backup"
  fi

  cat >"$sources" <<'SRC'
# Asahi kernel staged for trixie (debian/kernel-proposed.sh). Only the kernel comes from here:
# /etc/apt/preferences.d/kernel-proposed.pref keeps everything else on trixie-bananas.
Types: deb
URIs: https://bananas-archive.debian.net/bananas-archive
Suites: trixie-proposed-bananas
Components: main
Signed-By: /etc/apt/keyrings/bananas-archive-keyring.gpg
SRC

  cat >"$pin" <<'PIN'
# debian/kernel-proposed.sh: the Asahi kernel from trixie-proposed-bananas beats trixie-bananas
# (pinned 1050); nothing else is taken from that suite. m1n1 >= 1.5.2 from trixie-backports is
# required by that kernel's Type-C PHY driver. Run kernel-proposed.sh --rollback to undo.
Package: /^linux-(image|base|binary|modules)-(asahi|[0-9.]+\+deb13[0-9.]*-asahi)$/
Pin: release n=trixie-proposed-bananas
Pin-Priority: 1100

Package: *
Pin: release n=trixie-proposed-bananas
Pin-Priority: 100

Package: m1n1
Pin: release n=trixie-backports
Pin-Priority: 1100
PIN

  # The display driver is the module appledrm from 7.1 on (apple_dcp before), and it loads from
  # the initramfs: keep the notch rows (default/hypr/notch-fullscreen.lua) under both names.
  cat >/etc/modprobe.d/asahi-notch.conf <<'CONF'
options apple_dcp show_notch=1
options appledrm show_notch=1
CONF

  apt-get update -q
  # m1n1 first, so the kernel's update-m1n1 hook already packs the new m1n1 with the 7.1 DTBs.
  apt-get install -y m1n1
  apt-get install -y linux-image-asahi
  update-initramfs -u -k all
  update-m1n1

  echo
  dpkg-query -W -f='${Package} ${Version}\n' m1n1 linux-image-asahi
  grep -o "menuentry '[^']*Linux [0-9][^']*'" /boot/grub/grub.cfg | sed "s/^menuentry /GRUB: /"
  if grep -aq 'apple,tunable-common-a' "$esp_m1n1/boot.bin"; then
    echo "m1n1/boot.bin has the new m1n1 (writes apple,tunable-common-a/-b)."
    echo "Done. Reboot to start the new kernel (it is the default GRUB entry)."
  else
    echo "WARNING: m1n1/boot.bin does not contain the new m1n1. Do not reboot: check update-m1n1." >&2
    exit 1
  fi
}

if (( EUID != 0 )); then
  echo "Run with sudo." >&2
  exit 1
elif [[ ${1:-} == "--rollback" ]]; then
  rollback
else
  install_kernel
fi
