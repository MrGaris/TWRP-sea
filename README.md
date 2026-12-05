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

The upstream `lineage-24.0` product fingerprint identifies `OS2.0.215.0.VHZMIXM` / Android 15. Its BoardConfig specifies boot header v3, 4096-byte pages, a 64 MiB vendor_boot partition, dynamic partitions and recovery resources in vendor_boot. It directly points to `device/xiaomi/sea-prebuilt` for kernel, DTB and DTBO.

The recovery build targets **TWRP 14.1**, based on Android 14.0.0_r67. The workflow checks the pinned manifest and prebuilt commit before proceeding.

## Current implementation

- `device/xiaomi/sea/BoardConfig.mk`: boot header, vendor_boot recovery fragment, A/B partition set, dynamic partition geometry and kernel module inputs.
- `device/xiaomi/sea/device.mk`: explicitly copies the complete `recovery/root` subtree into the recovery ramdisk.
- `device/xiaomi/sea/recovery.fstab`: logical partitions, metadata and Android 15 FBE metadata-encryption declaration.
- `recovery/root/first_stage_ramdisk/fstab.mt6781`: stock first-stage fstab copied from the matching Android 15 device tree.
- `recovery/root/system/etc/recovery.fstab`: TWRP runtime mount table.
- `recovery/root/system/etc/twrp.flags`: backup metadata for boot/init_boot/vendor_boot/DTBO/VBMeta and backup-only sensitive calibration partitions.
- `recovery/root/system/etc/init/init.recovery.mt6781.rc`: device-specific recovery init configuration.
- `scripts/audit-tree.py`: static consistency checks and validation of every module referenced by the kernel bundle's recovery module list.

## Static checks already performed

- All seven dynamic logical partitions are present in the recovery fstab.
- Build-time and runtime recovery fstab copies are identical.
- The recovery fstab carries the same Android 15 FBE metadata/key-directory declaration as the upstream fstab.
- The prebuilt bundle has kernel, DTB, 8 MiB DTBO, kernel headers and vendor ramdisk modules.
- All **159** entries in `modules.load.recovery` and all **153** entries in `modules.load` resolve to existing module files.
- Both vendor_boot placement flags are present, and the A/B partition set matches the upstream device tree.
- Sensitive calibration partitions are marked for backup only, not exposed as wipeable UI entries.

These are repository consistency checks, not device tests.

## Explicitly not claimed yet

- FBE / metadata decryption: the fstab records the stock Android 15 encryption format, but compatible KeyMint/TEE integration has not been proven. The old TWRP tree's crypto flags and Android 13-era blobs are not blindly reused.
- Working touch, display, ADB, MTP, fastbootd, external SD/OTG and logical partition flashing.
- Booting the image on stock HyperOS.

## Build workflow

GitHub Actions is gated by repository variable `TWRP_BUILD_ENABLED=true` and requires a configured self-hosted Linux x86_64 runner. It runs static audits, syncs the pinned TWRP 14.1 manifest, fetches the pinned kernel prebuilt bundle, checks recovery module references, and builds `vendorbootimage`.

A successful compile is not a successful device port. Boot and feature validation must happen before any release.

## Safety

Independent community project, not an official Team Win release. Do not flash experimental output. Keep exact matching stock firmware and a tested restore path.
