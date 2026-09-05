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

echo "All MA530 kernel support tests passed."
