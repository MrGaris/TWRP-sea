#!/usr/bin/env bash
set -euo pipefail
: "${TWRP_BUILD_TARGET:?Set TWRP_BUILD_TARGET to the verified image target}"
case "$TWRP_BUILD_TARGET" in
  bootimage|vendorbootimage|recoveryimage) ;;
  *) echo "Invalid image target: $TWRP_BUILD_TARGET" >&2; exit 2 ;;
esac
[[ -f build/envsetup.sh ]] || { echo "Run from the root of a synced TWRP source checkout." >&2; exit 2; }
[[ -f device/xiaomi/sea/AndroidProducts.mk ]] || { echo "Device tree is not installed." >&2; exit 2; }
source build/envsetup.sh
lunch twrp_sea-eng
mka -j"${BUILD_JOBS:-2}" "$TWRP_BUILD_TARGET"
