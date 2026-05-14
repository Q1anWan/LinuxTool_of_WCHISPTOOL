#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

usage() {
	cat <<'USAGE'
Usage: scripts/make-ttyisp-link.sh /dev/ttyUSB0 [index]

Create /dev/ttyISP<index> for WCHISPTool_CMD serial ISP mode.
The default index is 0, producing /dev/ttyISP0.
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

target="$1"
index="${2:-0}"
[[ "$index" =~ ^[0-9]+$ ]] || die "index must be a non-negative integer"
[[ -e "$target" ]] || die "serial device does not exist: $target"

if [[ "$(id -u)" != "0" ]]; then
	exec sudo bash "$0" "$target" "$index"
fi

link="/dev/ttyISP$index"
if [[ -e "$link" && ! -L "$link" ]]; then
	die "$link exists and is not a symlink"
fi

ln -sfn "$target" "$link"
ls -l "$link"
