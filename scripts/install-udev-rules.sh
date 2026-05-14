#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

usage() {
	cat <<'USAGE'
Usage: scripts/install-udev-rules.sh [options]

Install udev rules that allow non-root access to WCH CH37x ISP devices.

Options:
  --rules-file FILE  Rule file to install. Default: udev/60-wchisp.rules.
  --no-trigger       Reload rules only; do not trigger existing USB devices.
  -h, --help         Show this help.

After installation, unplug and replug the board if permissions do not change.
USAGE
}

rules_file="$REPO_ROOT/udev/60-wchisp.rules"
do_trigger=1
original_args=("$@")

while [[ $# -gt 0 ]]; do
	case "$1" in
	--rules-file)
		[[ $# -ge 2 ]] || die "$1 requires a file path"
		rules_file="$2"
		shift 2
		;;
	--no-trigger)
		do_trigger=0
		shift
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		die "unknown option: $1"
		;;
	esac
done

ensure_file "$rules_file"

if [[ "$(id -u)" != "0" ]]; then
	exec sudo bash "$0" "${original_args[@]}"
fi

install -D -m 0644 "$rules_file" /etc/udev/rules.d/60-wchisp.rules
udevadm control --reload-rules

if [[ "$do_trigger" == "1" ]]; then
	udevadm trigger --subsystem-match=usb --action=change || true
	udevadm trigger --subsystem-match=usbmisc --action=change || true
	udevadm trigger --subsystem-match=usbmisc --action=add || true
	udevadm settle || true
fi

note "installed /etc/udev/rules.d/60-wchisp.rules"
note "unplug and replug the CH584 ISP USB device if /dev/ch37x0 or permissions do not update immediately"
