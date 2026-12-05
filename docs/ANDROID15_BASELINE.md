# Android 15 / HyperOS baseline

Inspected upstream sources from the Redmi Note 12S development organization:

- Device tree: https://github.com/mt6781-sea/android_device_xiaomi_sea — branch `lineage-24.0`
- Vendor: https://github.com/mt6781-sea/android_vendor_xiaomi_sea — branch `lineage-24.0`
- Kernel/prebuilt bundle: https://github.com/mt6781-sea/android_device_xiaomi_sea-prebuilt — branch `kernel_6.6`
- Kernel source repository: https://github.com/mt6781-sea/android_kernel_xiaomi_mt6781 — branch `lineage-23.2`
- MediaTek hardware: https://github.com/mt6781-sea/android_hardware_mediatek — branch `lineage-23.2`

## Firmware version represented by this baseline

As of 2026-12-05, the latest listed Global stable firmware is **OS2.0.215.0.VHZMIXM** (Android 15, September 2026 security patch, released 2026-10-10). The latest listed EEA build is **OS2.0.211.0.VHZEUXM**. Match the device region; do not cross-flash Global and EEA packages just to match the version number. The upstream device tree's product fingerprint identifies the Global 2.0.215 build.

## Evidence from the current device tree

The `lineage-24.0` device tree's `lineage_sea.mk` declares this build identity:

`sea_global-user 15 ... OS2.0.215.0.VHZMIXM`

Its BoardConfig declares:
- boot header version 3;
- 4096-byte kernel page size;
- 64 MiB vendor_boot partition;
- 8 MiB dtbo partition;
- `BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true`;
- prebuilt kernel, DTB and DTBO under `device/xiaomi/sea-prebuilt`;
- recovery fstab at `rootdir/etc/fstab.mt6781`.

This is much stronger evidence than the old 2024 TWRP tree. It points to a vendor_boot-based recovery image, not the old header-v2 / 2048-byte setup.

## Fstab observations

The Android 15 fstab declares:
- `/data` as F2FS with inline encryption and metadata-encryption key directory `/metadata/vold/metadata_encryption`;
- `/metadata` as ext4;
- logical `system`, `system_ext`, `vendor`, `product`, `vendor_dlkm`, `odm_dlkm`, and `system_dlkm`;
- physical `boot`, `vendor_boot`, `dtbo`, and vbmeta partitions.

The recovery fstab in this repository is deliberately conservative. It is not yet a validated full dynamic-partition or decryption configuration.

## Important version caveats

- The upstream device tree's build fingerprint is OS2.0.215.0.VHZMIXM. That is the firmware baseline represented by that tree; it is not proof that every device currently runs that exact build.
- The `kernel_6.6` prebuilt bundle is the device tree's intended kernel/DTB source. The separate kernel-source repository has a different branch history; do not rebuild or replace the prebuilt kernel blindly.
- Vendor branch `lineage-24.0` is selected to match the device tree. Do not mix it with vendor branch `16.0` without verifying the Android release and blob provenance.
- Vendor blobs are not all needed in recovery. Only bring in the minimum libraries required for storage/crypto after inspecting the exact blob set and licenses.

## Current status

The initial TWRP board files use the current device-tree boot parameters and vendor_boot placement as a starting point. This is **not a completed build**. The recovery fstab, kernel modules, touch/display support, ADB/MTP, dynamic partitions and FBE decryption must be validated by building and booting on the phone.
