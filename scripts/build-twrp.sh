#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

[[ -f build/envsetup.sh ]] || {
  echo "Run this script from the root of a synced TWRP 14.1 source checkout." >&2
  exit 2
}
[[ -f device/xiaomi/sea/AndroidProducts.mk ]] || {
  echo "Missing TWRP-sea device tree at device/xiaomi/sea." >&2
  exit 2
}
[[ -s device/xiaomi/sea-prebuilt/kernel ]] || {
  echo "Missing matching sea-prebuilt kernel bundle." >&2
  exit 2
}

python3 "$SCRIPT_DIR/audit-tree.py" --prebuilt device/xiaomi/sea-prebuilt --stock-ramdisk device/xiaomi/sea/prebuilt/vendor_ramdisk_stock --stock-dtb device/xiaomi/sea/prebuilt/vendor_boot_stock_dtb.img --stock-dtbo-image device/xiaomi/sea/prebuilt/stock_dtbo.img

export ALLOW_MISSING_DEPENDENCIES=true
source build/envsetup.sh
lunch twrp_sea-eng
mka -j"${BUILD_JOBS:-2}" vendorbootimage

echo "Build command completed. Inspect vendor_boot.img; do not flash before device validation."
