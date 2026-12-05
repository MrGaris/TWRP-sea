#!/usr/bin/env bash
set -euo pipefail

[[ -f build/envsetup.sh ]] || {
  echo "Run this script from the root of a synced TWRP 14.1 source checkout." >&2
  exit 2
}
[[ -f device/xiaomi/sea/AndroidProducts.mk ]] || {
  echo "Missing TWRP-sea device tree." >&2
  exit 2
}
[[ -s device/xiaomi/sea-prebuilt/kernel ]] || {
  echo "Missing matching sea-prebuilt kernel bundle." >&2
  exit 2
}

python3 device/xiaomi/sea/../../../../scripts/audit-tree.py --prebuilt device/xiaomi/sea-prebuilt 2>/dev/null || {
  echo "Note: run scripts/audit-tree.py from the TWRP-sea repository before building." >&2
}

export ALLOW_MISSING_DEPENDENCIES=true
source build/envsetup.sh
lunch twrp_sea-eng
mka -j"${BUILD_JOBS:-2}" vendorbootimage

echo "Build command completed. Inspect vendor_boot.img; do not flash before device validation."
