#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

usage() {
	cat <<'USAGE'
Usage: scripts/ch584-usb-program.sh Target.hex [isp-program options]

Program CH584 through USB ISP using DOWN_CH584.INI.
Extra options are passed to scripts/isp-program.sh, for example:
  -p /dev/ch37x0
  -r
  --no-sudo
  --wait
USAGE
}

[[ $# -ge 1 ]] || {
	usage
	exit 2
}
[[ "${1:-}" != "-h" && "${1:-}" != "--help" ]] || {
	usage
	exit 0
}

firmware="$1"
shift
config="${WCHISP_CH584_CONFIG:-$REPO_ROOT/DOWN_CH584.INI}"
ensure_file "$config"

wait_timeout="${WCHISP_WAIT_TIMEOUT:-60}"
pass_args=()
while [[ $# -gt 0 ]]; do
	case "$1" in
	--wait)
		device="$(wait_for_isp_device "$wait_timeout")"
		pass_args+=(-p "$device" --no-sudo)
		shift
		;;
	--wait-timeout)
		[[ $# -ge 2 ]] || die "$1 requires seconds"
		wait_timeout="$2"
		shift 2
		;;
	*)
		pass_args+=("$1")
		shift
		;;
	esac
done

exec "$SCRIPT_DIR/isp-program.sh" -c "$config" -f "$firmware" "${pass_args[@]}"
