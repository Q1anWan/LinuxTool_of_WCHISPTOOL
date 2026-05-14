#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

printf 'Kernel: %s\n' "$(uname -r)"

if grep -q '^ch37x ' /proc/modules; then
	printf 'ch37x module: loaded\n'
else
	printf 'ch37x module: not loaded\n'
fi

printf '\nUSB BOOT devices, expected VID:PID 1a86:55e0 or 4348:55e0:\n'
usb_found=0
if command -v lsusb >/dev/null 2>&1; then
	while IFS= read -r line; do
		[[ -n "$line" ]] || continue
		printf '  %s\n' "$line"
		usb_found=1
	done < <(lsusb -d 1a86:55e0 2>/dev/null || true)
	while IFS= read -r line; do
		[[ -n "$line" ]] || continue
		printf '  %s\n' "$line"
		usb_found=1
	done < <(lsusb -d 4348:55e0 2>/dev/null || true)
else
	printf '  lsusb is not installed; scanning /sys/bus/usb/devices instead.\n'
	for dev in /sys/bus/usb/devices/*; do
		[[ -r "$dev/idVendor" && -r "$dev/idProduct" ]] || continue
		vid="$(<"$dev/idVendor")"
		pid="$(<"$dev/idProduct")"
		if [[ "$pid" == "55e0" && ( "$vid" == "1a86" || "$vid" == "4348" ) ]]; then
			printf '  %s %s:%s\n' "$(basename "$dev")" "$vid" "$pid"
			usb_found=1
		fi
	done
fi
[[ "$usb_found" == "1" ]] || printf '  none found\n'

printf '\nUSB ISP character nodes:\n'
shopt -s nullglob
usb_nodes=(/dev/ch37x[0-9]* /dev/usb/ch37x[0-9]*)
if [[ "${#usb_nodes[@]}" -gt 0 ]]; then
	ls -l "${usb_nodes[@]}" 2>/dev/null
	printf '\nUSB ISP node access for current user:\n'
	for node in "${usb_nodes[@]}"; do
		if [[ -r "$node" && -w "$node" ]]; then
			printf '  ok: %s is readable and writable\n' "$node"
		else
			printf '  no: %s is not writable by %s; install udev rules or use sudo\n' "$node" "$(id -un)"
		fi
	done
else
	printf '  none found\n'
fi

printf '\nSerial candidates:\n'
serial_nodes=(/dev/ttyISP[0-9]* /dev/ttyUSB[0-9]* /dev/ttyACM[0-9]*)
if [[ "${#serial_nodes[@]}" -gt 0 ]]; then
	ls -l "${serial_nodes[@]}"
else
	printf '  none found\n'
fi
