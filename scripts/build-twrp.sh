#!/usr/bin/env bash
set -euo pipefail

[[ -f build/envsetup.sh ]] || {
  echo "Run this script from the root of a synced TWRP source checkout." >&2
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
[[ -s device/xiaomi/sea-prebuilt/dtb.img ]] || {
  echo "Missing matching sea-prebuilt DTB." >&2
  exit 2
}

source build/envsetup.sh
lunch twrp_sea-eng
mka -j"${BUILD_JOBS:-2}" vendorbootimage

echo "Build command completed. Inspect vendor_boot.img and test boot without flashing."
