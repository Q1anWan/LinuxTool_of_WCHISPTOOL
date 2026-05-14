#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

usage() {
	cat <<'USAGE'
Usage: scripts/install-driver.sh [options]

Install driver/ch37x.ko into the running kernel module tree and load it.

Options:
  --no-build    Use the existing driver/ch37x.ko.
  --no-load     Install and depmod only, do not modprobe.
  --no-reload   Do not unload an already loaded ch37x module.
  --debug       Load ch37x with debug=1 for USB transfer logging.
  -h, --help    Show this help.
USAGE
}

original_args=("$@")
do_build=1
do_load=1
do_reload=1
load_debug=0

while [[ $# -gt 0 ]]; do
	case "$1" in
	--no-build)
		do_build=0
		shift
		;;
	--no-load)
		do_load=0
		shift
		;;
	--no-reload)
		do_reload=0
		shift
		;;
	--debug)
		load_debug=1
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

if [[ "$do_build" == "1" ]]; then
	"$SCRIPT_DIR/build-driver.sh"
fi

module_src="$REPO_ROOT/driver/ch37x.ko"
ensure_file "$module_src"

if [[ "$(id -u)" != "0" ]]; then
	exec sudo bash "$0" --no-build "${original_args[@]}"
fi

module_dst="/lib/modules/$(uname -r)/kernel/drivers/usb/misc/ch37x.ko"

if lsmod | grep -q '^ch37x '; then
	if [[ "$do_reload" == "1" ]]; then
		rmmod ch37x
	else
		note "ch37x is already loaded; leaving the live module untouched"
	fi
fi

install -D -m 0644 "$module_src" "$module_dst"
depmod -a

if [[ "$do_load" == "1" ]]; then
	modprobe_args=(ch37x)
	if [[ "$load_debug" == "1" ]]; then
		modprobe_args+=(debug=1)
	fi
	if ! modprobe_output="$(modprobe "${modprobe_args[@]}" 2>&1)"; then
		printf '%s\n' "$modprobe_output" >&2
		if printf '%s\n' "$modprobe_output" | grep -qi 'Key was rejected'; then
			cat >&2 <<'MSG'

Secure Boot rejected the unsigned ch37x kernel module.
Either disable Secure Boot in firmware, or sign and enroll this module:

  ./scripts/sign-driver-secureboot.sh --enroll
  reboot
  sudo ./scripts/install-driver.sh --no-build

MSG
		fi
		exit 1
	fi
fi

note "installed $module_dst"
