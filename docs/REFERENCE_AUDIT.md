# Reference device tree audit

Reference: https://github.com/mt6781-sea/twrp_device_xiaomi_sea (main).

## BoardConfig.mk
- arm64 target and MediaTek mt6781 platform.
- Uses prebuilt kernel and DTB; match both to the installed firmware before use.
- Hard-codes boot header version 2, 2048-byte page size and offsets; these are legacy values and must not be copied to the current Android 15 tree.
- Describes system/vendor as EROFS and userdata as F2FS; confirm with firmware fstab and live partition map.
- Defines dynamic partition sizes/groups; verify against super metadata.
- Sets `TW_HAS_NO_RECOVERY_PARTITION := true`; this alone does not establish the correct image destination.
- Enables FBE build flags; this does not guarantee Android 15 decryption.
- Sets `PLATFORM_SECURITY_PATCH` to fake future dates and `PLATFORM_VERSION` to a fake value. Do not retain these workarounds.

## device.mk
- Enables Virtual A/B and includes virtual_ab_ota.mk and gsi_keys.mk.
- Sets shipping API / target VNDK to Android 12-era values.
- Adds update-engine, boot-control, gatekeeper, health, fastbootd and keymaster-related packages. Presence of packages/libraries alone does not establish runtime compatibility.

## Product
- Product name: `twrp_sea`
- Lunch target: `twrp_sea-eng`

## Decisions for current bring-up
1. Use the current `lineage-24.0` device tree and matching `kernel_6.6` prebuilt, not the old kernel/header values.
2. Use TWRP 14.1 and vendor_boot as indicated by the current Android 15 tree.
3. Preserve the exact stock platform vendor ramdisk and verify header version, page size, command line, fstab and DTB before building.
4. Do not reuse old crypto flags, Keymaster/TEE blobs or TA binaries as proof of Android 15 decryption.
5. Keep image build gated until the exact stock vendor_boot input passes the preparation and static audit.
