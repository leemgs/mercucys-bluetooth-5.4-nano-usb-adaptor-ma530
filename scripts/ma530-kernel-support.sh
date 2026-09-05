#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only

set -euo pipefail

readonly MA530_ID_REGEX='USB_DEVICE[[:space:]]*\([[:space:]]*0x2c4e[[:space:]]*,[[:space:]]*0x0115[[:space:]]*\)'
readonly REALTEK_REGEX='BTUSB_REALTEK'
readonly WBS_REGEX='BTUSB_WIDEBAND_SPEECH'

usage() {
	cat <<'EOF'
Usage: scripts/ma530-kernel-support.sh check <linux-source>
       scripts/ma530-kernel-support.sh apply <linux-source> [patch]

check  Verify that btusb has exactly one MA530 entry with the Realtek and
       wideband-speech flags.
apply  Apply the repository's v7.0 backport patch after safety checks.

Exit status: 0=supported/success, 1=unsupported, 2=invalid input or unsafe.
EOF
}

die() {
	printf 'error: %s\n' "$*" >&2
	exit 2
}

kernel_root() {
	local root="$1"

	root="$(cd -- "$root" 2>/dev/null && pwd)" ||
		die "Linux source directory not found: $1"
	[[ -f "${root}/drivers/bluetooth/btusb.c" ]] ||
		die "not a Linux source tree (missing drivers/bluetooth/btusb.c): ${root}"
	printf '%s\n' "$root"
}

matching_entry() {
	local source="$1"

	awk '
		/USB_DEVICE[[:space:]]*\([[:space:]]*0x2c4e[[:space:]]*,[[:space:]]*0x0115[[:space:]]*\)/ {
			entry = $0
			while (entry !~ /},/ && getline > 0)
				entry = entry " " $0
			print entry
		}
	' "$source"
}

check_support() {
	local root source entry count
	root="$(kernel_root "$1")"
	source="${root}/drivers/bluetooth/btusb.c"
	entry="$(matching_entry "$source")"
	count="$(printf '%s\n' "$entry" | grep -Ec "$MA530_ID_REGEX" || true)"

	if [[ "$count" -eq 0 ]]; then
		printf 'unsupported: %s has no Mercusys MA530 (2c4e:0115) entry\n' "$source"
		return 1
	fi
	[[ "$count" -eq 1 ]] || die "duplicate MA530 entries found in ${source}"
	grep -Eq "$REALTEK_REGEX" <<<"$entry" ||
		die "MA530 entry does not select BTUSB_REALTEK"
	grep -Eq "$WBS_REGEX" <<<"$entry" ||
		die "MA530 entry does not select BTUSB_WIDEBAND_SPEECH"

	printf 'supported: %s contains one MA530 Realtek wideband-speech entry\n' "$source"
}

apply_patch() {
	local root patch source script_dir repo_root output rc
	root="$(kernel_root "$1")"
	script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
	repo_root="$(cd -- "${script_dir}/.." && pwd)"
	patch="${2:-${repo_root}/patches/0001-Bluetooth-btusb-Add-support-for-Mercusys-MA530.patch}"
	source="${root}/drivers/bluetooth/btusb.c"

	if output="$(check_support "$root" 2>&1)"; then
		printf 'already supported: no changes made to %s\n' "$source"
		return 0
	else
		rc=$?
		[[ "$rc" -eq 1 ]] || die "$output"
	fi
	[[ -f "$patch" ]] || die "patch file not found: ${patch}"
	command -v git >/dev/null 2>&1 || die "git is required"
	git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
		die "apply requires a Git Linux source tree"
	[[ -z "$(git -C "$root" status --short -- drivers/bluetooth/btusb.c)" ]] ||
		die "btusb.c has uncommitted changes; refusing to apply"
	git -C "$root" apply --check "$patch" ||
		die "patch does not apply cleanly; use a patch made for this kernel version"
	git -C "$root" apply "$patch"
	check_support "$root"
}

if [[ $# -eq 1 && ( "$1" == "-h" || "$1" == "--help" ) ]]; then
	usage
	exit 0
fi

[[ $# -ge 2 ]] || {
	usage >&2
	exit 2
}

command="$1"
shift
case "$command" in
check)
	[[ $# -eq 1 ]] || die "check expects one Linux source directory"
	check_support "$1"
	;;
apply)
	[[ $# -ge 1 && $# -le 2 ]] || die "apply expects a Linux source directory and optional patch"
	apply_patch "$@"
	;;
*)
	usage >&2
	die "unknown command: ${command}"
	;;
esac
