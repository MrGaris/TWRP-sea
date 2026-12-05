# Android 15 source and compatibility audit

## Immutable source revisions

- Device tree `mt6781-sea/android_device_xiaomi_sea`, branch `lineage-24.0`: commit `e438b0a2ee3faa99505e391945b8df5e5dd4ce19`.
- Kernel bundle `mt6781-sea/android_device_xiaomi_sea-prebuilt`, branch `kernel_6.6`: commit `94cdd26216be3c34a643431e2fcb027efc5db091`.
- Vendor blobs `mt6781-sea/android_vendor_xiaomi_sea`, branch `lineage-24.0`: commit `e0079558e63ffb25aac678e5f006e12a43ca310a`.
- TWRP manifest `minimal-manifest-twrp/platform_manifest_twrp_aosp`, branch `twrp-14.1`: commit `cb31ddec08f495d3f70631b22140642d0045ba0d`.

The workflow checks the TWRP manifest and kernel prebuilt commit IDs before building. The local manifest pins the prebuilt by commit SHA.

## Upstream device-tree relationship

The device tree `lineage-24.0` directly sets:

- `DEVICE_PATH := device/xiaomi/sea`
- `KERNEL_PATH := device/xiaomi/sea-prebuilt`
- `BOARD_BOOT_HEADER_VERSION := 3`
- `BOARD_KERNEL_PAGESIZE := 4096`
- `BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 67108864`
- `BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true`
- `TARGET_RECOVERY_FSTAB := device/xiaomi/sea/rootdir/etc/fstab.mt6781`

It references the kernel, DTB, DTBO, kernel headers and module lists from the prebuilt repository. The separate kernel-source branch `lineage-23.2` is not used to build this recovery; the workflow consumes the device tree's kernel-6.6 prebuilt bundle.

The product fingerprint is `sea_global-user 15 ... OS2.0.215.0.VHZMIXM`, so this source set represents the Global Android 15 firmware baseline.

## TWRP source branch and vendor_boot build support

The build uses TWRP `twrp-14.1`, based on Android 14.0.0_r67. Its manifest README documents `vendorbootimage` as the build target for devices whose recovery ramdisk is in vendor_boot.

The Android 14 build system explicitly supports:
- `BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT`
- `BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT`

Both are set. The latter was missing from the initial skeleton and is necessary for a standalone recovery ramdisk fragment in vendor_boot.

## Fstab, A/B and dynamic partitions

The Android 15 source fstab declares:

- Logical `system`, `system_ext`, `vendor`, `product`, `vendor_dlkm`, `odm_dlkm`, and `system_dlkm`.
- Physical `metadata` as ext4.
- `userdata` as F2FS with inline encryption, AES-256-XTS / AES-256-CTS, v2 metadata, and key directory `/metadata/vold/metadata_encryption`.
- Physical `boot`, `init_boot`, `vendor_boot`, `dtbo`, `vbmeta`, `vbmeta_system`, and `vbmeta_vendor`.

The TWRP fstab carries all seven logical partitions and the Android 15 data-encryption declaration. The A/B partition set in BoardConfig matches the upstream list. The TWRP partition flags include init_boot and vendor_boot; vbmeta_system and vbmeta_vendor are marked slot-aware. Sensitive calibration partitions are backup-only and are not exposed as wipeable entries.

## Kernel prebuilt integrity

The pinned `kernel_6.6` bundle contains:
- `kernel`, `dtb.img`, `dtbo.img`;
- `kernel-headers/Makefile`;
- `vendor_ramdisk/modules.load` and `modules.load.recovery`;
- 165 files in `vendor_ramdisk`.

A direct file-list comparison found no missing modules: all 159 recovery-list entries and all 153 normal-load entries exist in the same directory. The DTBO image is 8 MiB, matching the upstream partition-size declaration.

## Recovery file staging

The device-specific fstab, TWRP flags, first-stage fstab and recovery init fragment live under `recovery/root`. `device.mk` now explicitly copies that subtree into `recovery/root` in the output. Without this copy rule, the files could exist in Git but never reach the built ramdisk.

## Vendor and encryption audit

The `lineage-24.0` vendor repository contains proprietary Keymaster 4.1 and Gatekeeper service binaries plus TEE support libraries. The inspected tree does not expose a straightforward, complete set of standalone recovery-ready KeyMint libraries and trusted applications. We therefore do not copy its entire proprietary blob set into recovery or claim decryption support. The old tree's TA binaries and Android 13 libraries are not imported.

The fstab encryption declaration is only a mount-table description. Actual decryption also requires compatible recovery userspace crypto, KeyMint/Keymaster and TEE integration, and successful testing against the exact stock firmware.

## Remaining device-side evidence

The repository does not yet contain a live partition dump from the target phone. Before any flashable release, compare the actual device's `getprop`, `/proc/partitions`, `/dev/block/by-name`, `mount`, active slot and stock `vendor_boot.img` layout. Validate by booting the recovery without writing partitions, then test touch, ADB, MTP, data mount, fastbootd and restore.
