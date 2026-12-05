#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 4 ]]; then
  echo "Usage: $0 <stock-vendor_boot.img> <unpack_bootimg.py> <output-dir> <stock-dtbo.img>" >&2
  exit 2
fi

IMAGE="$(realpath "$1")"
UNPACK="$(realpath "$2")"
OUT="$3"
STOCK_DTBO="$(realpath "$4")"

[[ -s "$IMAGE" ]] || { echo "Stock vendor_boot image is missing or empty." >&2; exit 2; }
IMAGE_SIZE="$(stat -c %s "$IMAGE")"
if (( IMAGE_SIZE > 67108864 )); then echo "STOP: stock vendor_boot exceeds the 64 MiB partition size." >&2; exit 3; fi
[[ -s "$UNPACK" ]] || { echo "unpack_bootimg.py is missing." >&2; exit 2; }
[[ -s "$STOCK_DTBO" ]] || { echo "Stock dtbo.img is missing or empty." >&2; exit 2; }
DTBO_SIZE="$(stat -c %s "$STOCK_DTBO")"
if (( DTBO_SIZE != 8388608 )); then echo "STOP: stock dtbo.img is not exactly 8 MiB." >&2; exit 3; fi
command -v python3 >/dev/null
command -v lz4 >/dev/null
command -v cpio >/dev/null
command -v sha256sum >/dev/null

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/unpacked"

python3 "$UNPACK" --boot_img "$IMAGE" --out "$TMP/unpacked" > "$TMP/info.txt"
cat "$TMP/info.txt"

# This board currently follows the upstream header-v3/single-ramdisk layout.
# Header v4 has multiple typed fragments and needs a different, fragment-aware
# BoardConfig; never silently flatten those fragments into one ramdisk.
if ! grep -q "vendor boot image header version: 3" "$TMP/info.txt"; then
  echo "STOP: stock vendor_boot is not header v3. Do not use this single-ramdisk preparation path." >&2
  echo "Keep the extracted report and implement a header-v4 fragment-preserving configuration." >&2
  exit 3
fi

# Preserve the exact vendor command line from this stock image. The generated
# makefile is ignored by Git and included by BoardConfig.mk before lunch.
CMDLINE="$(sed -n 's/^vendor command line args: //p' "$TMP/info.txt")"
if [[ -z "$CMDLINE" ]]; then
  echo "STOP: stock vendor_boot command line is empty." >&2
  exit 3
fi
mkdir -p "$(dirname "$OUT")"
python3 - "$CMDLINE" "$(dirname "$OUT")/vendor_boot_cmdline.mk" "$(dirname "$OUT")/vendor_boot_cmdline.txt" <<'PY'
from pathlib import Path
import sys

cmdline = sys.argv[1].strip()
escaped = cmdline.replace("\\", "\\\\").replace("$", "$$").replace("#", "\\#")
Path(sys.argv[2]).write_text(f"BOARD_KERNEL_CMDLINE := {escaped}\n")
Path(sys.argv[3]).write_text(cmdline + "\n")
PY

if ! grep -q "page size: 0x00001000" "$TMP/info.txt"; then
  echo "STOP: stock vendor_boot page size is not 4096 bytes." >&2
  exit 3
fi
[[ -s "$TMP/unpacked/dtb" ]] || { echo "STOP: stock vendor_boot DTB is missing." >&2; exit 3; }
mkdir -p "$(dirname "$OUT")"
cp "$TMP/unpacked/dtb" "$(dirname "$OUT")/vendor_boot_stock_dtb.img"
cp "$STOCK_DTBO" "$(dirname "$OUT")/stock_dtbo.img"

RAMDISK="$TMP/unpacked/vendor_ramdisk"
[[ -s "$RAMDISK" ]] || { echo "unpack_bootimg did not produce vendor_ramdisk." >&2; exit 3; }

# Redmi Note 12S uses an LZ4-compressed vendor ramdisk in this baseline.
lz4 -t "$RAMDISK" >/dev/null
lz4 -d -c "$RAMDISK" > "$TMP/vendor_ramdisk.cpio"

rm -rf "$OUT"
mkdir -p "$OUT"
(
  cd "$OUT"
  cpio -idm --no-absolute-filenames < "$TMP/vendor_ramdisk.cpio"
)

# The pinned kernel prebuilt supplies the matching 6.6 modules and load lists.
# Remove stock module payloads so the build system can install the audited set
# once, without duplicate paths or stale modules from another kernel build.
find "$OUT" -type f -name '*.ko' -delete
find "$OUT" -type f \( -name 'modules.load*' -o -name 'modules.dep*' -o -name 'modules.alias' -o -name 'modules.softdep' \) -delete

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
EXPECTED_FSTAB="$SCRIPT_DIR/../device/xiaomi/sea/reference/fstab.mt6781"
if [[ ! -s "$OUT/first_stage_ramdisk/fstab.mt6781" ]]; then
  echo "STOP: expected first_stage_ramdisk/fstab.mt6781 was not found in stock vendor ramdisk." >&2
  echo "Inspect the extracted tree before proceeding; do not build with an incomplete vendor ramdisk." >&2
  exit 4
fi
if ! cmp -s "$OUT/first_stage_ramdisk/fstab.mt6781" "$EXPECTED_FSTAB"; then
  echo "STOP: stock vendor ramdisk fstab differs from the pinned Android 15 device-tree fstab." >&2
  diff -u "$EXPECTED_FSTAB" "$OUT/first_stage_ramdisk/fstab.mt6781" || true
  exit 5
fi

echo
echo "Prepared stock vendor ramdisk at: $OUT"
echo "Stock image SHA-256: $(sha256sum "$IMAGE" | awk '{print $1}')"
echo "Stock vendor_boot DTB saved to: $(dirname "$OUT")/vendor_boot_stock_dtb.img"
echo "Stock DTBO saved to: $(dirname "$OUT")/stock_dtbo.img"
echo "Extracted first-stage fstab: $OUT/first_stage_ramdisk/fstab.mt6781"
echo "Removed stock .ko/module-list files; the pinned kernel_6.6 bundle will supply them."
echo "This preserves the stock platform ramdisk files, but still requires a real-device boot test."
