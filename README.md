# TWRP-sea

Unofficial TWRP bring-up for Xiaomi Redmi Note 12S (codename sea, MediaTek MT6781).

> **Status: bring-up only. No verified flashable image is available yet. Do not flash experimental images.**

## Goals
- ADB and MTP
- Mount and decrypt /data on supported Android 15 firmware
- Dynamic partitions and fastbootd
- Verified backup, restore and flashing

## Hardware
| Item | Value |
|---|---|
| Device | Redmi Note 12S |
| Codename | sea (some old trees also assert ocean) |
| SoC | MediaTek Helio G96 / MT6781 |
| Architecture | arm64 |
| Display | 1080 x 2400 |

## Reference and audit
Initial reference: https://github.com/mt6781-sea/twrp_device_xiaomi_sea

The reference tree is Android 13 / MIUI 14-era. It is not evidence of Android 15 / HyperOS 2 compatibility. Its boot header, page size, offsets, prebuilt kernel/DTB, fstab and recovery destination must be checked against the exact firmware installed on the target phone.

The reference BoardConfig also overrides the security patch to 2099-12-31 and sets platform version 99.87.36 as an anti-rollback workaround. Those fake values must not be carried forward.

See docs/BRINGUP.md and docs/REFERENCE_AUDIT.md.

## Build
The Actions build is gated until a validated device tree is added and repository variable TWRP_BUILD_ENABLED is set to true. It expects a self-hosted Linux x86_64 runner with repo, Java 11, Python 3, Git and Android build dependencies. Standard hosted runners may not have enough disk/RAM for a full source build.

After bring-up, use Actions -> TWRP build and select the image target proven by stock image analysis: bootimage, vendorbootimage or recoveryimage. Do not guess.

## Safety
Independent community project, not an official Team Win release. Flashing can erase data or brick a device. Keep stock firmware and a tested restore path.
