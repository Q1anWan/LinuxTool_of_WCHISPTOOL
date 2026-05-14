#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

usage() {
	cat <<'USAGE'
Usage: scripts/build-driver.sh [options]

Build the WCH ch37x USB ISP kernel module and place it at driver/ch37x.ko.

Options:
  -k, --kernel-release KREL  Build for a specific kernel release.
  --keep-build              Keep the temporary kernel build directory.
  --clean                   Remove generated driver/ch37x.ko and exit.
  -h, --help                Show this help.
USAGE
}

kernel_release="$(uname -r)"
keep_build=0
clean_only=0

while [[ $# -gt 0 ]]; do
	case "$1" in
	-k | --kernel-release)
		[[ $# -ge 2 ]] || die "$1 requires a kernel release"
		kernel_release="$2"
		shift 2
		;;
	--keep-build)
		keep_build=1
		shift
		;;
	--clean)
		clean_only=1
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

module_out="$REPO_ROOT/driver/ch37x.ko"

if [[ "$clean_only" == "1" ]]; then
	rm -f "$module_out"
	note "removed $module_out"
	exit 0
fi

kernel_build="/lib/modules/$kernel_release/build"
[[ -d "$kernel_build" ]] || die "kernel headers not found: $kernel_build"
ensure_file "$REPO_ROOT/driver/ch37x.c"
ensure_file "$REPO_ROOT/driver/Makefile"

build_dir="$(mktemp -d "${TMPDIR:-/tmp}/wchisp-driver.XXXXXX")"
cleanup() {
	if [[ "$keep_build" == "1" ]]; then
		note "kept build directory: $build_dir"
	else
		rm -rf "$build_dir"
	fi
}
trap cleanup EXIT

cp -f "$REPO_ROOT/driver/ch37x.c" "$REPO_ROOT/driver/Makefile" "$build_dir/"
make -C "$kernel_build" M="$build_dir" modules
cp -f "$build_dir/ch37x.ko" "$module_out"
chmod 0644 "$module_out"

note "built $module_out"
if command -v modinfo >/dev/null 2>&1; then
	modinfo "$module_out" || true
fi
