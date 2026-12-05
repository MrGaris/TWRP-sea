#!/usr/bin/env python3
"""Static consistency checks for TWRP-sea; this script never accesses a device."""
from pathlib import Path
import argparse
import hashlib
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
ERRORS = []

def require(condition, message):
    if not condition:
        ERRORS.append(message)

def read(path):
    try:
        return path.read_text()
    except OSError as exc:
        ERRORS.append(f"Cannot read {path}: {exc}")
        return ""

parser = argparse.ArgumentParser()
parser.add_argument("--prebuilt", type=Path, help="Path to cloned sea-prebuilt kernel bundle")
parser.add_argument("--stock-ramdisk", type=Path, help="Extracted stock platform vendor ramdisk directory")
parser.add_argument("--stock-dtb", type=Path, help="DTB extracted from stock vendor_boot")
parser.add_argument("--stock-dtbo-image", type=Path, help="DTBO image from the exact stock firmware")
args = parser.parse_args()

board = read(ROOT / "device/xiaomi/sea/BoardConfig.mk")
for token in (
    "BOARD_BOOT_HEADER_VERSION := 3",
    "BOARD_KERNEL_PAGESIZE := 4096",
    "BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2 rcu_nocbs=all rcutree.enable_rcu_lazy log_buf_len=1024K sysctl.kernel.sched_pelt_multiplier=2 androidboot.serialconsole=0",
    "include $(wildcard $(DEVICE_PATH)/prebuilt/vendor_boot_cmdline.mk)",
    "BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true",
    "BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 67108864",
    "BOARD_USES_GENERIC_KERNEL_IMAGE := true",
    "TARGET_FORCE_PREBUILT_KERNEL := true",
    "TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery.fstab",
    "AB_OTA_UPDATER := true",
    "BOARD_SUPER_PARTITION_SIZE := 7516192768",
    "BOARD_MEDIATEK_DYNAMIC_PARTITIONS_SIZE := 7511998464",
):
    require(token in board, f"BoardConfig missing: {token}")

require("androidboot.selinux=permissive" not in board,
        "Do not force permissive SELinux in the recovery boot command line")

device_mk = read(ROOT / "device/xiaomi/sea/device.mk")
require("find-copy-subdir-files" in device_mk and "recovery/root" in device_mk,
        "device.mk must stage recovery/root files into the recovery ramdisk")
require("prebuilt/vendor_ramdisk_stock" in device_mk and "TARGET_COPY_OUT_VENDOR_RAMDISK" in device_mk,
        "device.mk must restore the extracted stock platform vendor ramdisk")
require("TARGET_COPY_OUT_RECOVERY" in device_mk,
        "device.mk must stage recovery files using TARGET_COPY_OUT_RECOVERY")
require("BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT" not in board,
        "Do not enable a separate recovery fragment until stock vendor_boot header v4 is verified")
product_mk = read(ROOT / "device/xiaomi/sea/twrp_sea.mk")
require("device/xiaomi/sea/device.mk" in product_mk, "TWRP product does not inherit device.mk")

workflow = read(ROOT / ".github/workflows/twrp-build.yml")
require("-b twrp-14.1" in workflow, "Workflow must use TWRP 14.1 for Android 14+ firmware")
require("vendorbootimage" in workflow, "Workflow must build vendorbootimage")
require("ALLOW_MISSING_DEPENDENCIES=true" in workflow, "Workflow must set ALLOW_MISSING_DEPENDENCIES")

fstab = read(ROOT / "device/xiaomi/sea/recovery.fstab")
runtime_fstab = read(ROOT / "device/xiaomi/sea/recovery/root/system/etc/recovery.fstab")
require(fstab.strip() == runtime_fstab.strip(), "Build and runtime recovery fstabs differ")
for logical in ("system", "system_ext", "vendor", "product", "vendor_dlkm", "odm_dlkm", "system_dlkm"):
    require(re.search(rf"^{logical}\s+", fstab, re.M) is not None,
            f"Recovery fstab missing logical partition {logical}")
for token in ("/data", "/metadata", "/vendor_boot", "/boot", "/init_boot", "/dtbo", "/vbmeta", "/vbmeta_system", "/vbmeta_vendor"):
    require(token in fstab, f"Recovery fstab missing {token}")
require("keydirectory=/metadata/vold/metadata_encryption" in fstab,
        "Recovery fstab lacks metadata-encryption key directory")
require("fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized" in fstab,
        "Recovery fstab does not match Android 15 FBE declaration")

first_stage = read(ROOT / "device/xiaomi/sea/reference/fstab.mt6781")
require("/dev/block/by-name/vendor_boot /vendor_boot" in first_stage,
        "Stock first-stage fstab missing vendor_boot")
require("fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized" in first_stage,
        "Stock first-stage fstab encryption flags differ from expected Android 15 layout")

flags = read(ROOT / "device/xiaomi/sea/recovery/root/system/etc/twrp.flags")
for block_name in re.findall(r"/dev/block/by-name/([A-Za-z0-9_]+)", fstab + "\n" + flags):
    require(f"/dev/block/by-name/{block_name}" in first_stage,
            f"Recovery/TWRP fstab references unknown by-name partition {block_name}")
for token in ("/boot", "/init_boot", "/vendor_boot", "/dtbo", "/vbmeta", "/vbmeta_system", "/vbmeta_vendor"):
    require(token in flags, f"TWRP flags missing {token}")
for token in ("/protect_f", "/protect_s", "/nvdata", "/nvcfg", "/nvram", "/persist"):
    require(token in flags, f"TWRP backup flags missing sensitive partition {token}")
sensitive = "\n".join(line for line in flags.splitlines()
                      if any(x in line for x in ("/protect_", "/nvdata", "/nvcfg", "/nvram", "/persist")))
require("wipeingui" not in sensitive,
        "Sensitive calibration partitions must not be exposed as wipeable")

if args.stock_ramdisk:
    require(args.stock_dtb is not None, "Stock DTB path is required whenever stock ramdisk is supplied")
    require(args.stock_dtbo_image is not None, "Stock DTBO image is required whenever stock ramdisk is supplied")
    stock = args.stock_ramdisk.resolve()
    require(stock.is_dir(), f"Stock vendor ramdisk directory missing: {stock}")
    require((stock / "first_stage_ramdisk/fstab.mt6781").is_file(),
            "Stock vendor ramdisk is missing first_stage_ramdisk/fstab.mt6781")
    require(any(p.is_file() for p in stock.rglob("*")),
            "Stock vendor ramdisk directory is empty")
    require(not any(stock.rglob("*.ko")),
            "Stock vendor ramdisk still contains kernel modules; use the pinned prebuilt modules instead")
    require(not any(p.name.startswith("modules.") for p in stock.rglob("*")),
            "Stock vendor ramdisk still contains stale modules.* metadata")
    require(not any(p.is_symlink() for p in stock.rglob("*")),
            "Stock vendor ramdisk contains symlinks; the current copy rule needs a symlink-preserving implementation")
    require(not any(not p.is_file() and not p.is_dir() and not p.is_symlink() for p in stock.rglob("*")),
            "Stock vendor ramdisk contains special files that PRODUCT_COPY_FILES cannot safely stage")
    generated_cmdline = stock.parent / "vendor_boot_cmdline.mk"
    source_cmdline = stock.parent / "vendor_boot_cmdline.txt"
    require(generated_cmdline.is_file() and generated_cmdline.stat().st_size > 0,
            "Generated vendor_boot_cmdline.mk is missing")
    require(source_cmdline.is_file() and source_cmdline.stat().st_size > 0,
            "Extracted stock vendor boot command line is missing")
    if generated_cmdline.is_file():
        require("BOARD_KERNEL_CMDLINE :=" in generated_cmdline.read_text(),
                "Generated vendor boot command line makefile is malformed")
else:
    print("WARN: stock vendor ramdisk not supplied; image build is BLOCKED until it is extracted from the exact stock vendor_boot.img.")

if args.prebuilt:
    prebuilt = args.prebuilt.resolve()
    for rel in ("kernel", "dtb.img", "dtbo.img", "kernel-headers/Makefile",
                "vendor_ramdisk/modules.load", "vendor_ramdisk/modules.load.recovery"):
        path = prebuilt / rel
        require(path.is_file() and path.stat().st_size > 0, f"Prebuilt bundle missing/empty: {rel}")

    module_dir = prebuilt / "vendor_ramdisk"
    for list_name in ("modules.load", "modules.load.recovery"):
        list_path = module_dir / list_name
        if list_path.is_file():
            for module in (line.strip() for line in list_path.read_text().splitlines()):
                if module and not (module_dir / module).is_file():
                    ERRORS.append(f"{list_name} references missing module: {module}")

    if args.stock_dtb:
        stock_dtb = args.stock_dtb.resolve()
        dtb = prebuilt / "dtb.img"
        require(stock_dtb.is_file() and stock_dtb.stat().st_size > 0,
                "Stock vendor_boot DTB was not extracted")
        if stock_dtb.is_file() and dtb.is_file():
            stock_hash = hashlib.sha256(stock_dtb.read_bytes()).hexdigest()
            prebuilt_hash = hashlib.sha256(dtb.read_bytes()).hexdigest()
            require(stock_hash == prebuilt_hash,
                    "Stock vendor_boot DTB differs from pinned kernel prebuilt dtb.img")

    dtbo = prebuilt / "dtbo.img"
    if dtbo.is_file():
        require(dtbo.stat().st_size == 8388608,
                "Prebuilt dtbo.img size differs from upstream 8 MiB BoardConfig value")
    if args.stock_dtbo_image:
        stock_dtbo = args.stock_dtbo_image.resolve()
        require(stock_dtbo.is_file() and stock_dtbo.stat().st_size == 8388608,
                "Stock DTBO image is missing or not 8 MiB")
        if stock_dtbo.is_file() and dtbo.is_file():
            stock_hash = hashlib.sha256(stock_dtbo.read_bytes()).hexdigest()
            prebuilt_hash = hashlib.sha256(dtbo.read_bytes()).hexdigest()
            require(stock_hash == prebuilt_hash,
                    "Stock dtbo.img differs from pinned kernel prebuilt dtbo.img")

for error in ERRORS:
    print(f"FAIL: {error}")
if ERRORS:
    print(f"Static audit failed: {len(ERRORS)} issue(s).")
    sys.exit(1)
print("Static audit passed. This does not prove boot, touch, USB, mounting or decryption.")
