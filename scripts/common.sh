#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"

die() {
	printf 'error: %s\n' "$*" >&2
	exit 1
}

note() {
	printf '%s\n' "$*" >&2
}

ensure_file() {
	local path="$1"
	[[ -f "$path" ]] || die "missing file: $path"
}

arch_dir() {
	local arch="${1:-$(uname -m)}"

	case "$arch" in
	x86_64 | amd64)
		printf 'x64\n'
		;;
	aarch64 | arm64)
		printf 'aarch64\n'
		;;
	armv7l | armv6l | armhf)
		printf 'arm-gnueabihf\n'
		;;
	arm*)
		printf 'arm-gnueabi\n'
		;;
	mips64*)
		printf 'mips64\n'
		;;
	mips*)
		printf 'mips32\n'
		;;
	*)
		die "unsupported CPU architecture: $arch"
		;;
	esac
}

tool_path() {
	local dir="${WCHISP_ARCH_DIR:-$(arch_dir)}"
	printf '%s/bin/%s/WCHISPTool_CMD\n' "$REPO_ROOT" "$dir"
}

dynamic_lib_dir() {
	local dir="${WCHISP_ARCH_DIR:-$(arch_dir)}"
	local path="$REPO_ROOT/lib/$dir/dynamic"

	[[ -d "$path" ]] && printf '%s\n' "$path"
}

ensure_tool() {
	local tool="${1:-$(tool_path)}"

	ensure_file "$tool"
	if [[ ! -x "$tool" ]]; then
		chmod +x "$tool" || die "cannot mark tool executable: $tool"
	fi
	printf '%s\n' "$tool"
}

default_isp_device() {
	local dev

	shopt -s nullglob
	for dev in /dev/ch37x[0-9]* /dev/usb/ch37x[0-9]* /dev/ttyISP0; do
		if [[ -e "$dev" ]]; then
			printf '%s\n' "$dev"
			return 0
		fi
	done

	printf '/dev/ch37x0\n'
}

wait_for_isp_device() {
	local timeout="${1:-60}"
	local start now dev

	printf '\a' >&2
	note "请现在让板卡进入 ISP/BOOT 模式，或重新插拔 USB。脚本会等待 ${timeout}s，检测到设备后立即继续。"
	start="$(date +%s)"

	while true; do
		for dev in /dev/ch37x[0-9]* /dev/usb/ch37x[0-9]*; do
			if [[ -e "$dev" && -r "$dev" && -w "$dev" ]]; then
				note "detected ISP device: $dev"
				printf '%s\n' "$dev"
				return 0
			fi
		done

		now="$(date +%s)"
		if (( now - start >= timeout )); then
			die "timed out waiting for WCH ISP USB device"
		fi
		sleep 0.1
	done
}

run_as_root() {
	if [[ "${WCHISP_NO_SUDO:-0}" == "1" || "$(id -u)" == "0" ]]; then
		"$@"
	else
		sudo "$@"
	fi
}

arg_device() {
	local arg

	while [[ $# -gt 0 ]]; do
		arg="$1"
		shift
		case "$arg" in
		-p | --device)
			[[ $# -gt 0 ]] && printf '%s\n' "$1"
			return 0
			;;
		-p=* | --device=*)
			printf '%s\n' "${arg#*=}"
			return 0
			;;
		esac
	done
}

can_access_isp_device() {
	local device

	device="$(arg_device "$@" || true)"
	[[ -n "$device" && -e "$device" && -r "$device" && -w "$device" ]]
}

should_run_without_sudo() {
	[[ "${WCHISP_NO_SUDO:-0}" == "1" || "$(id -u)" == "0" ]] || can_access_isp_device "$@"
}

run_isp_tool() {
	local tool lib

	tool="$(ensure_tool)"
	lib="$(dynamic_lib_dir || true)"

	if [[ -n "$lib" ]]; then
		if should_run_without_sudo "$@"; then
			LD_LIBRARY_PATH="$lib:${LD_LIBRARY_PATH:-}" "$tool" "$@"
		else
			sudo env "LD_LIBRARY_PATH=$lib:${LD_LIBRARY_PATH:-}" "$tool" "$@"
		fi
	else
		if should_run_without_sudo "$@"; then
			"$tool" "$@"
		else
			sudo "$tool" "$@"
		fi
	fi
}
