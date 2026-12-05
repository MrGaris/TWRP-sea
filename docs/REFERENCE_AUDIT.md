# Reference device tree audit

Reference: https://github.com/mt6781-sea/twrp_device_xiaomi_sea (main).

## BoardConfig.mk
- arm64 target and MediaTek mt6781 platform.
- Uses prebuilt kernel and DTB; match both to the installed firmware before use.
- Hard-codes boot header version 2, 2048-byte page size and offsets; verify against stock images.
- Describes system/vendor as EROFS and userdata as F2FS; confirm with firmware fstab and live partition map.
- Defines dynamic partition sizes/groups; verify against super metadata.
- Sets TW_HAS_NO_RECOVERY_PARTITION := true; actual image destination remains unverified.
- Enables FBE build flags; this does not guarantee Android 15 decryption.
- Sets PLATFORM_SECURITY_PATCH to 2127-12-31 and later overrides it to 2099-12-31; sets PLATFORM_VERSION to 99.87.36. Do not retain these fake anti-rollback values.

## device.mk
- Enables Virtual A/B and includes virtual_ab_ota.mk and gsi_keys.mk.
- Sets shipping API / target VNDK to 31 (Android 12-era values).
- Adds update-engine, boot-control, gatekeeper, health, fastbootd and keymaster-related packages. Presence of packages/libraries alone does not establish runtime compatibility.

## Product
- Product name: twrp_sea
- Lunch target: twrp_sea-eng

## Decisions
1. Revalidate all image and partition assumptions on the exact Android 15 firmware.
2. Do not ship old prebuilt kernel/DTB without matching evidence.
3. Remove fake security patch/platform version workarounds.
4. Do not claim FBE, MTP, backup/restore or fastbootd until tested on-device.
5. Keep build gate disabled until the recovery image destination is confirmed.
