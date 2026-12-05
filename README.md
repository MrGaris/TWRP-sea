# TWRP-sea

Unofficial TWRP bring-up for Xiaomi Redmi Note 12S (`sea`, MediaTek MT6781).

> **Status: device-tree bring-up. No tested flashable image exists. Do not flash anything from this repository.**

## Audited and pinned sources

| Component | Branch / revision |
|---|---|
| Android device tree / firmware fingerprint | [lineage-24.0](https://github.com/mt6781-sea/android_device_xiaomi_sea/tree/lineage-24.0) — `e438b0a2ee3faa99505e391945b8df5e5dd4ce19` |
| Kernel + DTB + DTBO + modules + headers | [kernel_6.6](https://github.com/mt6781-sea/android_device_xiaomi_sea-prebuilt/tree/kernel_6.6) — `94cdd26216be3c34a643431e2fcb027efc5db091` |
| Vendor blobs (audit reference only) | [lineage-24.0](https://github.com/mt6781-sea/android_vendor_xiaomi_sea/tree/lineage-24.0) — `e0079558e63ffb25aac678e5f006e12a43ca310a` |
| TWRP build manifest | [twrp-14.1](https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp/tree/twrp-14.1) — `cb31ddec08f495d3f70631b22140642d0045ba0d` |

The upstream `lineage-24.0` product fingerprint identifies `OS2.0.215.0.VHZMIXM` / Android 15. Its BoardConfig specifies boot header v3, 4096-byte pages, a 64 MiB vendor_boot partition, dynamic partitions and recovery resources moved into vendor_boot. It directly points to `device/xiaomi/sea-prebuilt` for kernel, DTB and DTBO.

The recovery build targets **TWRP 14.1**, based on Android 14.0.0_r67. The workflow checks the pinned manifest and prebuilt commit before proceeding.

## Current implementation

- `device/xiaomi/sea/BoardConfig.mk`: header-v3 baseline, recovery resources moved into the default vendor_boot ramdisk, A/B partition set, dynamic partition geometry and kernel module inputs.
- `device/xiaomi/sea/device.mk`: copies the extracted stock platform vendor ramdisk and the TWRP recovery files into their build destinations.
- `device/xiaomi/sea/recovery.fstab`: logical partitions, metadata and Android 15 FBE metadata-encryption declaration.
- `device/xiaomi/sea/reference/fstab.mt6781`: reference copy of the upstream first-stage fstab, used to verify the extracted stock ramdisk. It is deliberately not copied a second time into the ramdisk.
- `recovery/root/system/etc/recovery.fstab`: TWRP runtime mount table.
- `recovery/root/system/etc/twrp.flags`: backup metadata for boot/init_boot/vendor_boot/DTBO/VBMeta and backup-only sensitive calibration partitions.
- `recovery/root/system/etc/init/init.recovery.mt6781.rc`: device-specific recovery init configuration.
- `scripts/prepare-stock-vendor-ramdisk.sh`: extracts the platform ramdisk and DTB from the exact stock `vendor_boot.img`, preserves the exact stock vendor command line in a generated ignored makefile, compares the stock first-stage fstab, and requires both the extracted DTB and stock `dtbo.img` to match the pinned kernel prebuilt; currently accepts only a single header-v3 ramdisk and stops on header v4.
- `scripts/audit-tree.py`: checks the device tree, stock ramdisk staging and every module referenced by the kernel bundle.

## Static checks already performed

- All seven dynamic logical partitions are present in the recovery fstab.
- Build-time and runtime recovery fstab copies are identical.
- The recovery fstab carries the same Android 15 FBE metadata/key-directory declaration as the upstream fstab.
- The prebuilt bundle has kernel, DTB, 8 MiB DTBO, kernel headers and vendor ramdisk modules.
- All **159** entries in `modules.load.recovery` and all **153** entries in `modules.load` resolve to existing module files.
- A/B partition topology and partition sizes match the upstream device tree.
- The stock vendor_boot preparation step will verify 4096-byte pages, the extracted stock command line, exact first-stage fstab, and DTB/DTBO equality against the pinned kernel bundle.
- Sensitive calibration partitions are marked for backup only, not exposed as wipeable UI entries.

**Not yet verified:** the stock `vendor_boot.img` header version and contents. The stock platform vendor ramdisk is not in the public kernel prebuilt repo, so the image build is deliberately blocked until it is extracted from the exact firmware package/device.

## Why the stock vendor ramdisk is required

The upstream tree uses boot header v3 and moves recovery resources into the vendor_boot ramdisk. We therefore do **not** enable a separate recovery ramdisk fragment yet: that is a different header-v4 layout. Instead, the current path preserves the stock platform ramdisk and merges TWRP recovery resources into it. If the real stock image turns out to be header v4, the preparation script stops; the fragment table must then be preserved explicitly rather than flattened.

The extracted stock files are ignored by Git at `device/xiaomi/sea/prebuilt/vendor_ramdisk_stock/`; do not upload proprietary firmware contents to the public repository.

## Explicitly not claimed yet

- FBE / metadata decryption: the fstab records the stock Android 15 encryption format, but compatible KeyMint/TEE integration has not been proven.
- Working touch, display, ADB, MTP, fastbootd, external SD/OTG and logical partition flashing.
- Booting the image on stock HyperOS.

## Build workflow

GitHub Actions is gated by both repository variables `TWRP_BUILD_ENABLED=true` and `STOCK_VENDOR_BOOT_READY=true`. The self-hosted runner must also have `STOCK_VENDOR_BOOT_IMAGE` and `STOCK_DTBO_IMAGE` set to local paths for the exact stock images. The workflow extracts and audits the stock platform ramdisk before allowing the vendor_boot build.

A successful compile is not a successful device port. Boot and feature validation must happen before any release.

## Safety

Independent community project, not an official Team Win release. Do not flash experimental output. Keep exact matching stock firmware and a tested restore path.
