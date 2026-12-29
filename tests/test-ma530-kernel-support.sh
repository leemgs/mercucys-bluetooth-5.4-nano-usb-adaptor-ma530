#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only

set -euo pipefail

readonly REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly TOOL="${REPO_ROOT}/scripts/ma530-kernel-support.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

make_tree() {
	local name="$1"
	mkdir -p "${tmp}/${name}/drivers/bluetooth"
	git -C "${tmp}/${name}" init -q
}

make_tree unsupported
cat >"${tmp}/unsupported/drivers/bluetooth/btusb.c" <<'EOF'
static const struct usb_device_id quirks_table[] = {
	{ USB_DEVICE(0x2357, 0x0604), .driver_info = BTUSB_REALTEK |
						     BTUSB_WIDEBAND_SPEECH },
};
EOF
if "$TOOL" check "${tmp}/unsupported"; then
	echo "unsupported fixture unexpectedly passed" >&2
	exit 1
fi

make_tree supported
cat >"${tmp}/supported/drivers/bluetooth/btusb.c" <<'EOF'
static const struct usb_device_id quirks_table[] = {
	{ USB_DEVICE(0x2c4e, 0x0115), .driver_info = BTUSB_REALTEK |
						     BTUSB_WIDEBAND_SPEECH },
};
EOF
"$TOOL" check "${tmp}/supported"

make_tree duplicate
cat >"${tmp}/duplicate/drivers/bluetooth/btusb.c" <<'EOF'
static const struct usb_device_id quirks_table[] = {
	{ USB_DEVICE(0x2c4e, 0x0115), .driver_info = BTUSB_REALTEK |
						     BTUSB_WIDEBAND_SPEECH },
	{ USB_DEVICE(0x2c4e, 0x0115), .driver_info = BTUSB_REALTEK |
						     BTUSB_WIDEBAND_SPEECH },
};
EOF
set +e
"$TOOL" check "${tmp}/duplicate"
rc=$?
set -e
[[ "$rc" -eq 2 ]] || {
	echo "duplicate fixture returned ${rc}, expected 2" >&2
	exit 1
}

expect_status() {
	local expected="$1" root="$2" rc=0
	"$TOOL" check "$root" || rc=$?
	[[ "$rc" -eq "$expected" ]] || {
		echo "$root returned $rc, expected $expected" >&2
		exit 1
	}
}

make_tree commented
cat >"${tmp}/commented/drivers/bluetooth/btusb.c" <<'EOF'
/* { USB_DEVICE(0x2c4e, 0x0115), .driver_info = BTUSB_REALTEK |
      BTUSB_WIDEBAND_SPEECH }, */
static const struct usb_device_id quirks_table[] = {
	// { USB_DEVICE(0x2c4e, 0x0115), .driver_info = BTUSB_REALTEK | BTUSB_WIDEBAND_SPEECH },
	{ USB_DEVICE(0x2357, 0x0604), .driver_info = BTUSB_REALTEK | BTUSB_WIDEBAND_SPEECH },
};
EOF
expect_status 1 "${tmp}/commented"

make_tree multiline
cat >"${tmp}/multiline/drivers/bluetooth/btusb.c" <<'EOF'
static const struct usb_device_id quirks_table[] = {
	{ USB_DEVICE(
		0x2C4E, 0x0115),
		.driver_info = BTUSB_REALTEK | BTUSB_WIDEBAND_SPEECH },
};
EOF
expect_status 0 "${tmp}/multiline"

make_tree missing_flags
cat >"${tmp}/missing_flags/drivers/bluetooth/btusb.c" <<'EOF'
static const struct usb_device_id quirks_table[] = {
	{ USB_DEVICE(0x2c4e, 0x0115), .driver_info = BTUSB_REALTEK /* BTUSB_WIDEBAND_SPEECH */ },
	{ USB_DEVICE(0x2357, 0x0604), .driver_info = BTUSB_REALTEK | BTUSB_WIDEBAND_SPEECH },
};
EOF
expect_status 2 "${tmp}/missing_flags"

make_tree compact
cat >"${tmp}/compact/drivers/bluetooth/btusb.c" <<'EOF'
static const struct usb_device_id quirks_table[] = {
	{ USB_DEVICE(0x2c4e, 0x0115), .driver_info = BTUSB_REALTEK | BTUSB_WIDEBAND_SPEECH }, { USB_DEVICE(0x2c4e, 0x0115), .driver_info = BTUSB_REALTEK | BTUSB_WIDEBAND_SPEECH },
};
EOF
expect_status 2 "${tmp}/compact"

# A custom patch path is relative to the caller, not the kernel Git tree.
make_tree relative_patch
cp "${tmp}/unsupported/drivers/bluetooth/btusb.c" "${tmp}/relative_patch/drivers/bluetooth/btusb.c"
git -C "${tmp}/relative_patch" add drivers/bluetooth/btusb.c
git -C "${tmp}/relative_patch" -c user.name=Test -c user.email=test@example.invalid commit -qm fixture
cp "${tmp}/supported/drivers/bluetooth/btusb.c" "${tmp}/relative_patch/drivers/bluetooth/btusb.c"
git -C "${tmp}/relative_patch" diff -- drivers/bluetooth/btusb.c >"${tmp}/custom.patch"
git -C "${tmp}/relative_patch" restore drivers/bluetooth/btusb.c
(cd "$tmp" && "$TOOL" apply relative_patch custom.patch)
expect_status 0 "${tmp}/relative_patch"

# An invalid custom patch must not modify the real tree before validation.
make_tree invalid_patch
cp "${tmp}/unsupported/drivers/bluetooth/btusb.c" "${tmp}/invalid_patch/drivers/bluetooth/btusb.c"
printf 'unchanged\n' >"${tmp}/invalid_patch/README"
git -C "${tmp}/invalid_patch" add .
git -C "${tmp}/invalid_patch" -c user.name=Test -c user.email=test@example.invalid commit -qm fixture
printf '\n/* unrelated change */\n' >>"${tmp}/invalid_patch/drivers/bluetooth/btusb.c"
git -C "${tmp}/invalid_patch" diff >"${tmp}/invalid.patch"
git -C "${tmp}/invalid_patch" restore drivers/bluetooth/btusb.c
rc=0
"$TOOL" apply "${tmp}/invalid_patch" "${tmp}/invalid.patch" || rc=$?
[[ "$rc" -eq 2 && -z "$(git -C "${tmp}/invalid_patch" status --porcelain)" ]]
cp "${tmp}/supported/drivers/bluetooth/btusb.c" "${tmp}/invalid_patch/drivers/bluetooth/btusb.c"
printf 'unrelated change\n' >>"${tmp}/invalid_patch/README"
git -C "${tmp}/invalid_patch" diff >"${tmp}/multi-file.patch"
git -C "${tmp}/invalid_patch" restore .
rc=0
"$TOOL" apply "${tmp}/invalid_patch" "${tmp}/multi-file.patch" || rc=$?
[[ "$rc" -eq 2 && -z "$(git -C "${tmp}/invalid_patch" status --porcelain)" ]]

echo "All MA530 kernel support tests passed."
