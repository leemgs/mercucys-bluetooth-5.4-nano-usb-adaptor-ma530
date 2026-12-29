#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only

set -euo pipefail

readonly REALTEK_REGEX='(^|[^[:alnum:]_])BTUSB_REALTEK([^[:alnum:]_]|$)'
readonly WBS_REGEX='(^|[^[:alnum:]_])BTUSB_WIDEBAND_SPEECH([^[:alnum:]_]|$)'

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

	# Ignore C comments before splitting initializer entries at closing braces.
	# Normalize line breaks so multiline USB_DEVICE macros are recognized.
	awk '
		{
			line = $0
			while (length(line)) {
				if (in_comment) {
					stop = index(line, "*/")
					if (!stop) break
					line = substr(line, stop + 2)
					in_comment = 0
				} else {
					block = index(line, "/*")
					single = index(line, "//")
					if (single && (!block || single < block)) {
						printf "%s", substr(line, 1, single - 1)
						break
					}
					if (!block) {
						printf "%s", line
						break
					}
					printf "%s ", substr(line, 1, block - 1)
					line = substr(line, block + 2)
					in_comment = 1
				}
			}
			printf "\n"
		}
	' "$source" | awk '
		BEGIN { RS = "}" }
		{
			entry = $0
			gsub(/[[:space:]]+/, " ", entry)
			while (match(entry, /USB_DEVICE *\( *0[xX]2[cC]4[eE] *, *0[xX]0115 *\)/)) {
				print substr(entry, RSTART)
				entry = substr(entry, RSTART + RLENGTH)
			}
		}
	'
}

check_support() {
	local root source entry count
	root="$(kernel_root "$1")"
	source="${root}/drivers/bluetooth/btusb.c"
	entry="$(matching_entry "$source")"
	count=0
	if [[ -n "$entry" ]]; then
		count="$(printf '%s\n' "$entry" | awk 'END { print NR }')"
	fi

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

validate_patch() (
	local source="$1" patch="$2" tmp
	tmp="$(mktemp -d)" || die "unable to create temporary validation tree"
	trap 'rm -rf -- "$tmp"' EXIT
	mkdir -p -- "$tmp/drivers/bluetooth"
	cp -- "$source" "$tmp/drivers/bluetooth/btusb.c"
	git -C "$tmp" apply "$patch" || die "patch could not be validated"
	check_support "$tmp" >/dev/null || die "patch does not add valid MA530 support"
)

apply_patch() {
	local root patch source script_dir repo_root output rc stats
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
	# git -C changes the working directory; resolve the caller-supplied path first.
	patch="$(cd -- "$(dirname -- "$patch")" && pwd)/$(basename -- "$patch")"
	command -v git >/dev/null 2>&1 || die "git is required"
	git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
		die "apply requires a Git Linux source tree"
	[[ -z "$(git -C "$root" status --short -- drivers/bluetooth/btusb.c)" ]] ||
		die "btusb.c has uncommitted changes; refusing to apply"
	[[ "$(git -C "$root" rev-parse --show-toplevel)" == "$root" ]] ||
		die "apply requires the root of the Linux Git source tree"
	stats="$(git -C "$root" apply --numstat "$patch")" ||
		die "unable to inspect patch"
	[[ "$stats" =~ ^[0-9]+$'\t'[0-9]+$'\t'drivers/bluetooth/btusb\.c$ ]] ||
		die "patch must modify only drivers/bluetooth/btusb.c"
	git -C "$root" apply --check "$patch" ||
		die "patch does not apply cleanly; use a patch made for this kernel version"
	validate_patch "$source" "$patch"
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
