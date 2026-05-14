#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

usage() {
	cat <<'USAGE'
Usage: scripts/sign-driver-secureboot.sh [options]

Sign driver/ch37x.ko with a local Machine Owner Key for Secure Boot systems.

Options:
  --enroll      Run "sudo mokutil --import" after signing. This requires a
                reboot and MOK enrollment from the firmware prompt.
  --key-dir DIR Store or reuse MOK files in DIR.
                Default: .module-signing
  -h, --help    Show this help.

Typical flow:
  ./scripts/sign-driver-secureboot.sh --enroll
  reboot
  sudo ./scripts/install-driver.sh --no-build
USAGE
}

enroll=0
key_dir="$REPO_ROOT/.module-signing"

while [[ $# -gt 0 ]]; do
	case "$1" in
	--enroll)
		enroll=1
		shift
		;;
	--key-dir)
		[[ $# -ge 2 ]] || die "$1 requires a directory"
		key_dir="$2"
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

command -v openssl >/dev/null 2>&1 || die "openssl is required"
sign_file="/usr/src/linux-headers-$(uname -r)/scripts/sign-file"
[[ -x "$sign_file" ]] || die "kernel sign-file helper not found: $sign_file"

module="$REPO_ROOT/driver/ch37x.ko"
ensure_file "$module"

mkdir -p "$key_dir"
chmod 0700 "$key_dir"
priv="$key_dir/MOK.priv"
der="$key_dir/MOK.der"

if [[ ! -f "$priv" || ! -f "$der" ]]; then
	openssl req -new -x509 -newkey rsa:2048 \
		-keyout "$priv" \
		-outform DER \
		-out "$der" \
		-nodes \
		-days 36500 \
		-subj "/CN=WCH ISP ch37x local module signing/"
	chmod 0600 "$priv"
	chmod 0644 "$der"
	note "created local MOK key pair in $key_dir"
else
	note "reusing local MOK key pair in $key_dir"
fi

"$sign_file" sha256 "$priv" "$der" "$module"
note "signed $module"

if command -v mokutil >/dev/null 2>&1; then
	mokutil --test-key "$der" || true
else
	note "mokutil is not installed; install it or disable Secure Boot before loading the module"
fi

if [[ "$enroll" == "1" ]]; then
	command -v mokutil >/dev/null 2>&1 || die "mokutil is required for --enroll"
	run_as_root mokutil --import "$der"
	cat <<'MSG'

MOK import has been requested.
Reboot now, choose "Enroll MOK" in the blue MOK Manager screen, enter the
password you just set, then boot back into Linux and run:

  sudo ./scripts/install-driver.sh --no-build

MSG
fi
