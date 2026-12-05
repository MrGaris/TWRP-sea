# TWRP-sea

Unofficial TWRP bring-up for Xiaomi Redmi Note 12S (`sea`, MediaTek MT6781).

> **Status: early bring-up. No tested flashable image exists yet. Do not flash experimental images.**

## Upstream baseline

| Component | Pinned branch |
|---|---|
| Device tree | [android_device_xiaomi_sea](https://github.com/mt6781-sea/android_device_xiaomi_sea/tree/lineage-24.0) — `lineage-24.0` |
| Kernel + DTB + vendor ramdisk modules | [android_device_xiaomi_sea-prebuilt](https://github.com/mt6781-sea/android_device_xiaomi_sea-prebuilt/tree/kernel_6.6) — `kernel_6.6` |
| Vendor blobs | [android_vendor_xiaomi_sea](https://github.com/mt6781-sea/android_vendor_xiaomi_sea/tree/lineage-24.0) — `lineage-24.0` |
| Kernel source | [android_kernel_xiaomi_mt6781](https://github.com/mt6781-sea/android_kernel_xiaomi_mt6781/tree/lineage-23.2) — `lineage-23.2` |
| MediaTek hardware | [android_hardware_mediatek](https://github.com/mt6781-sea/android_hardware_mediatek/tree/lineage-23.2) — `lineage-23.2` |

The current upstream device tree declares a build fingerprint based on **OS2.0.215.0.VHZMIXM / Android 15**. Its board configuration specifies boot header v3, 4096-byte pages and recovery resources moved to `vendor_boot`. The matching kernel/DTB bundle is provided separately by the `kernel_6.6` prebuilt repository.

See [docs/ANDROID15_BASELINE.md](docs/ANDROID15_BASELINE.md) and [manifests/sea-source.xml](manifests/sea-source.xml).

## Project implementation

The initial TWRP board files are under `device/xiaomi/sea`. They use the current device tree's boot parameters and vendor_boot placement as a starting point. The recovery fstab is conservative; logical partition management and FBE decryption are not yet claimed to work.

Vendor blobs are not copied wholesale into recovery. Only the minimal crypto/runtime libraries needed for decryption should be selected after inspecting the matching vendor branch.

## Build

The GitHub Actions workflow is gated by repository variable `TWRP_BUILD_ENABLED=true` and expects a preconfigured self-hosted Linux x86_64 runner. It syncs TWRP 12.1 and the pinned kernel prebuilt bundle, then attempts `vendorbootimage`.

A successful compile is not device validation. Verify boot, touch, ADB, MTP, data mounting, dynamic partitions, fastbootd and encryption/decryption before release. See [docs/BRINGUP.md](docs/BRINGUP.md).

## Safety

Independent community project, not an official Team Win release. Flashing can erase data or make the device unbootable. Keep exact stock firmware and a tested restore path.