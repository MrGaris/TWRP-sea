# Android 15 source and compatibility audit

## Immutable source revisions

- Device tree `mt6781-sea/android_device_xiaomi_sea`, branch `lineage-24.0`: commit `e438b0a2ee3faa99505e391945b8df5e5dd4ce19`.
- Kernel bundle `mt6781-sea/android_device_xiaomi_sea-prebuilt`, branch `kernel_6.6`: commit `94cdd26216be3c34a643431e2fcb027efc5db091`.
- Vendor blobs `mt6781-sea/android_vendor_xiaomi_sea`, branch `lineage-24.0`: commit `e0079558e63ffb25aac678e5f006e12a43ca310a`.
- TWRP manifest `minimal-manifest-twrp/platform_manifest_twrp_aosp`, branch `twrp-14.1`: commit `cb31ddec08f495d3f70631b22140642d0045ba0d`.

The workflow checks the TWRP manifest and kernel prebuilt commit IDs before building, and verifies the extracted stock vendor_boot DTB against the pinned kernel prebuilt. The local manifest pins the prebuilt by commit SHA.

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

## TWRP source branch and vendor_boot layout

The build uses TWRP `twrp-14.1`, based on Android 14.0.0_r67. Its manifest supports the `vendorbootimage` target.

The Android 14 build system supports two distinct approaches:
- `BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT`: merges recovery resources into the default vendor ramdisk.
- `BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT`: adds a separate recovery ramdisk fragment.

The upstream sea tree sets the first flag and declares boot header v3. It does not set the second flag. AOSP's vendor-boot documentation says multiple typed ramdisk fragments require header v4. Therefore this project deliberately does **not** enable a separate recovery fragment until the actual stock `vendor_boot.img` is inspected.

## Stock vendor ramdisk preservation (blocking dependency)

The kernel prebuilt repository contains kernel modules and module load lists, but not the complete stock platform vendor ramdisk. Building a new `vendor_boot.img` without preserving the platform ramdisk could break normal Android boot.

The project now requires the exact stock `vendor_boot.img` from the target firmware. `scripts/prepare-stock-vendor-ramdisk.sh`:
1. Uses AOSP `unpack_bootimg.py` to inspect and unpack the image.
2. Accepts only a single header-v3 vendor ramdisk in this initial path.
3. Decompresses and extracts the platform ramdisk.
4. Removes its kernel modules and module lists so the pinned kernel-6.6 bundle supplies those files consistently.
5. Preserves the exact stock vendor command line in an ignored generated makefile included by BoardConfig.
6. Requires `first_stage_ramdisk/fstab.mt6781` and compares it byte-for-byte with `device/xiaomi/sea/reference/fstab.mt6781`.
7. Extracts the stock DTB and requires it to match the pinned prebuilt `dtb.img` byte-for-byte.
8. Requires the exact stock `dtbo.img` and compares it byte-for-byte with the pinned prebuilt `dtbo.img`.

The extracted tree is copied into `vendor_ramdisk/` by `device.mk`; TWRP recovery resources are merged by `BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT`. The reference fstab is kept outside `recovery/root` so it cannot create a duplicate first-stage fstab entry when the two ramdisk trees are merged. The extracted proprietary files are ignored by Git and must not be committed.

If the stock image reports header v4, the script intentionally stops. In that case all stock ramdisk fragments, names, types, board IDs, DTB and vendor bootconfig must be preserved and rebuilt as fragments. Do not flatten a header-v4 image into a single ramdisk.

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

The device-specific fstab, TWRP flags, first-stage fstab and recovery init fragment live under `recovery/root`. `device.mk` explicitly copies that subtree into the recovery ramdisk. It also copies the extracted stock platform vendor ramdisk to the default vendor ramdisk output. Without both staging rules, the files could exist in Git but never reach the built image.

## Vendor and encryption audit

The `lineage-24.0` vendor repository contains proprietary Keymaster 4.1 and Gatekeeper service binaries plus TEE support libraries. The inspected tree does not expose a straightforward, complete set of standalone recovery-ready KeyMint libraries and trusted applications. We therefore do not copy its entire proprietary blob set into recovery or claim decryption support. The old tree's TA binaries and Android 13 libraries are not imported.

The fstab encryption declaration is only a mount-table description. Actual decryption also requires compatible recovery userspace crypto, KeyMint/Keymaster and TEE integration, and successful testing against the exact stock firmware.

## Remaining device-side evidence

The repository does not yet contain the target phone's stock `vendor_boot.img`. Before any image build, inspect that exact file and confirm its header version, ramdisk layout, page size, DTB, bootconfig and partition size. Before any flashable release, compare the actual device's `getprop`, `/proc/partitions`, `/dev/block/by-name`, `mount`, active slot and stock image layout. Validate by booting recovery without writing partitions, then test touch, ADB, MTP, data mount, fastbootd and restore.
