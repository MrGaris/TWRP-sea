# Android 15 source and compatibility audit

## Upstream relationship

The device tree `mt6781-sea/android_device_xiaomi_sea` branch `lineage-24.0` directly sets:

- `DEVICE_PATH := device/xiaomi/sea`
- `KERNEL_PATH := device/xiaomi/sea-prebuilt`
- `BOARD_BOOT_HEADER_VERSION := 3`
- `BOARD_KERNEL_PAGESIZE := 4096`
- `BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 67108864`
- `BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true`
- `TARGET_RECOVERY_FSTAB := device/xiaomi/sea/rootdir/etc/fstab.mt6781`

It references the `kernel`, `dtb.img`, `dtbo.img`, kernel headers and module lists from the prebuilt repository. The prebuilt branch `kernel_6.6` contains all those assets and `vendor_ramdisk/modules.load.recovery`. This is a direct dependency, not a guess based on repository names.

The same device tree's product fingerprint is `sea_global-user 15 ... OS2.0.215.0.VHZMIXM`. This is the Global Android 15 firmware baseline represented by that branch. The separate kernel-source branch `lineage-23.2` is not used to build this recovery; the workflow consumes the device tree's kernel-6.6 prebuilt bundle.

## TWRP source branch

The build uses `minimal-manifest-twrp/platform_manifest_twrp_aosp` branch `twrp-14.1`, based on Android 14.0.0_r67. Its manifest README documents `vendorbootimage` as the target for devices whose recovery ramdisk lives in vendor_boot. TWRP 12.1 was removed from the workflow because it is the older Android 12.1 base.

## Fstab and encryption

The Android 15 source fstab declares:

- Logical `system`, `system_ext`, `vendor`, `product`, `vendor_dlkm`, `odm_dlkm`, and `system_dlkm`.
- Physical `metadata` as ext4.
- `userdata` as F2FS with inline encryption, AES-256-XTS / AES-256-CTS, v2 metadata, and key directory `/metadata/vold/metadata_encryption`.
- Physical `boot`, `vendor_boot`, `dtbo`, `vbmeta`, `vbmeta_system`, `vbmeta_vendor`, and other firmware partitions.

The recovery fstab carries the logical partition and data-encryption declarations. This does **not** prove TWRP can decrypt user data: that also needs compatible userspace crypto, KeyMint/Keymaster and TEE dependencies and a real-device test. The old 2024 TWRP tree targets Android 13-era firmware and contains legacy boot parameters; its crypto flags are not treated as proof of Android 15 compatibility.

## Vendor audit

The `lineage-24.0` vendor repository contains proprietary Keymaster 4.1 and Gatekeeper service binaries plus TEE support libraries. The inspected vendor tree does not expose a straightforward set of standalone recovery-ready KeyMint libraries. We therefore do not copy its entire proprietary blob set into recovery or claim decryption support. The old tree's TA binaries and Android 13 libraries are also not imported.

## Recovery boot layout

The device tree moves recovery resources into vendor_boot. TWRP's Android 14.1 manifest supports building `vendorbootimage`. The device BoardConfig sets both:

- `BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true`
- `BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT := true`

The second flag is required to include a recovery ramdisk fragment in vendor_boot; it was missing from the initial skeleton.

## Remaining device-side evidence

The repository does not yet contain a live partition dump from the target phone. Before any flashable release, compare the actual device's `getprop`, `/proc/partitions`, `/dev/block/by-name`, `mount`, active slot and stock `vendor_boot.img` layout. Validate by booting the recovery without writing partitions, then test touch, ADB, MTP, data mount, fastbootd and restore.
