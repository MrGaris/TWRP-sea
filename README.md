# TWRP-sea

Unofficial TWRP bring-up for Xiaomi Redmi Note 12S (`sea`, MediaTek MT6781).

> **Status: device-tree bring-up. No tested flashable image exists. Do not flash anything from this repository.**

## Source baseline

| Component | Pinned source |
|---|---|
| Android device tree / firmware fingerprint | [android_device_xiaomi_sea](https://github.com/mt6781-sea/android_device_xiaomi_sea/tree/lineage-24.0) |
| Kernel + DTB + DTBO + modules + headers | [android_device_xiaomi_sea-prebuilt](https://github.com/mt6781-sea/android_device_xiaomi_sea-prebuilt/tree/kernel_6.6) |
| Matching proprietary vendor blobs (audit reference) | [android_vendor_xiaomi_sea](https://github.com/mt6781-sea/android_vendor_xiaomi_sea/tree/lineage-24.0) |
| Separate kernel source (reference only) | [android_kernel_xiaomi_mt6781](https://github.com/mt6781-sea/android_kernel_xiaomi_mt6781/tree/lineage-23.2) |

The upstream `lineage-24.0` product fingerprint identifies `OS2.0.215.0.VHZMIXM` / Android 15. Its BoardConfig specifies boot header v3, 4096-byte pages, a 64 MiB vendor_boot partition, dynamic partitions and recovery resources in vendor_boot. It explicitly points to `device/xiaomi/sea-prebuilt` for kernel, DTB and DTBO.

The recovery build targets **TWRP 14.1**, based on Android 14.0.0_r67, which is newer than the previously configured TWRP 12.1 base and supports the `vendorbootimage` build target.

## Current implementation

- `device/xiaomi/sea/BoardConfig.mk`: boot header, vendor_boot recovery fragment, dynamic partition geometry and kernel module inputs.
- `device/xiaomi/sea/recovery.fstab`: logical partitions, metadata and Android 15 FBE metadata-encryption declaration.
- `recovery/root/first_stage_ramdisk/fstab.mt6781`: stock first-stage fstab copied from the matching Android 15 device tree.
- `recovery/root/system/etc/recovery.fstab`: TWRP runtime mount table.
- `recovery/root/system/etc/twrp.flags`: backup metadata for boot/vendor_boot/DTBO/VBMeta and backup-only sensitive calibration partitions.
- `recovery/root/system/etc/init/init.recovery.mt6781.rc`: device-specific recovery init configuration.
- `scripts/audit-tree.py`: static consistency checks and validation of every module referenced by the kernel bundle's recovery module list.

The prebuilt bundle contains device-specific panel/touch drivers (including `ft3418_i2c.ko`, `lct_tp.ko`, `xiaomi_touch.ko`), display modules and a dedicated `modules.load.recovery` list. The audit script verifies all listed modules exist.

## Explicitly not claimed yet

- FBE / metadata decryption: the fstab records the stock Android 15 encryption format, but compatible KeyMint/TEE integration has not been proven. The old TWRP tree's crypto flags and Android 13-era blobs are not blindly reused.
- Working touch, display, ADB, MTP, fastbootd, external SD/OTG and logical partition flashing.
- Booting the image on stock HyperOS.

## Build workflow

GitHub Actions is gated by repository variable `TWRP_BUILD_ENABLED=true` and requires a configured self-hosted Linux x86_64 runner. It runs static audits, syncs TWRP 14.1, fetches the pinned kernel prebuilt bundle, checks the recovery module references, and builds `vendorbootimage`.

A successful compile is not a successful device port. Boot and feature validation must happen before any release.

## Safety

Independent community project, not an official Team Win release. Do not flash experimental output. Keep exact matching stock firmware and a tested restore path.
