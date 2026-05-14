#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

usage() {
	cat <<'USAGE'
Usage: scripts/debug-isp-enum.sh [options]

Trace how WCHISPTool_CMD enumerates /dev/ch37x* devices.

Options:
  -p, --device PATH   Device passed to WCHISPTool_CMD. Default: auto.
  -c, --config FILE   Config file. Default: DOWN_CH584.INI.
  -o, --output FILE   strace output file. Default: /tmp/wchisp-enum.strace.
  --wait              Prompt and wait for a short-lived ISP USB device.
  -h, --help          Show this help.
USAGE
}

device=""
config="$REPO_ROOT/DOWN_CH584.INI"
trace_out="/tmp/wchisp-enum.strace"
do_wait=0
wait_timeout="${WCHISP_WAIT_TIMEOUT:-60}"

while [[ $# -gt 0 ]]; do
	case "$1" in
	-p | --device)
		[[ $# -ge 2 ]] || die "$1 requires a device"
		device="$2"
		shift 2
		;;
	-c | --config)
		[[ $# -ge 2 ]] || die "$1 requires a config file"
		config="$2"
		shift 2
		;;
	-o | --output)
		[[ $# -ge 2 ]] || die "$1 requires an output file"
		trace_out="$2"
		shift 2
		;;
	--wait)
		do_wait=1
		shift
		;;
	--wait-timeout)
		[[ $# -ge 2 ]] || die "$1 requires seconds"
		wait_timeout="$2"
		shift 2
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

command -v strace >/dev/null 2>&1 || die "strace is required"
tool="$(ensure_tool)"
ensure_file "$config"

if [[ "$do_wait" == "1" ]]; then
	waited_device="$(wait_for_isp_device "$wait_timeout")"
	if [[ -z "$device" ]]; then
		device="$waited_device"
	fi
elif [[ -z "$device" ]]; then
	device="$(default_isp_device)"
fi

note "device nodes:"
ls -l /dev/ch37x* /dev/wchisp 2>/dev/null || true
note
note "WCH USB ISP devices:"
lsusb -d 1a86:55e0 2>/dev/null || true
lsusb -d 4348:55e0 2>/dev/null || true
note
note "running strace, output: $trace_out"

set +e
strace -f -yy -s 200 \
	-e trace=access,open,openat,ioctl,read,write,close \
	-o "$trace_out" \
	"$tool" -p "$device" -c "$config" -v boot
status=$?
set -e

note
note "tool exit code: $status"
note
note "enumeration syscalls:"
if command -v rg >/dev/null 2>&1; then
	rg -n '(/dev/ch37x|/dev/wchisp|ioctl|ENOENT|ENODEV|EACCES|EPERM|EINVAL)' "$trace_out" | sed -n '1,260p' || true
else
	grep -nE '(/dev/ch37x|/dev/wchisp|ioctl|ENOENT|ENODEV|EACCES|EPERM|EINVAL)' "$trace_out" | sed -n '1,260p' || true
fi

exit "$status"
