#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

usage() {
	cat <<'USAGE'
Usage: scripts/build-tool.sh [options]

Build WCHISPTool_CMD from src/IspCmdTool.cpp.

Options:
  --arch-dir DIR    Use one of x64, aarch64, arm-gnueabi, arm-gnueabihf,
                   mips32, or mips64. Default is detected from uname -m.
  -o, --output PATH Output binary path. Default is bin/<arch>/WCHISPTool_CMD.
  --dynamic         Link against lib/<arch>/dynamic/libwch55xisp-3.9.0.so.
                   Static linking is the default.
  -h, --help       Show this help.
USAGE
}

arch="${WCHISP_ARCH_DIR:-$(arch_dir)}"
link_mode="static"
output=""

while [[ $# -gt 0 ]]; do
	case "$1" in
	--arch-dir)
		[[ $# -ge 2 ]] || die "$1 requires an architecture directory"
		arch="$2"
		shift 2
		;;
	-o | --output)
		[[ $# -ge 2 ]] || die "$1 requires an output path"
		output="$2"
		shift 2
		;;
	--dynamic)
		link_mode="dynamic"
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

command -v g++ >/dev/null 2>&1 || die "g++ is required"
src="$REPO_ROOT/src/IspCmdTool.cpp"
ensure_file "$src"

if [[ -z "$output" ]]; then
	output="$REPO_ROOT/bin/$arch/WCHISPTool_CMD"
fi
mkdir -p "$(dirname -- "$output")"

lib_base="$REPO_ROOT/lib/$arch/$link_mode"
include_dir="$lib_base"
ensure_file "$include_dir/LinuxTypes.H"
ensure_file "$include_dir/Utils.H"
ensure_file "$include_dir/WCH55XISPDLL.H"

if [[ "$link_mode" == "static" ]]; then
	lib_file="$lib_base/libwch55xisp-3.9.0.a"
	ensure_file "$lib_file"
	g++ "$src" -I "$include_dir" "$lib_file" -o "$output"
else
	lib_file="$lib_base/libwch55xisp-3.9.0.so"
	ensure_file "$lib_file"
	g++ "$src" -I "$include_dir" -L "$lib_base" -Wl,-rpath,"$lib_base" -l:libwch55xisp-3.9.0.so -o "$output"
fi

chmod +x "$output"
note "built $output"
