# Redmi Note 12S bring-up checklist

## Collect information from the exact phone

Boot Android normally, enable USB debugging, then run:

```sh
mkdir -p sea-stock-info
adb shell getprop > sea-stock-info/getprop.txt
adb shell cat /proc/cmdline > sea-stock-info/proc-cmdline.txt
adb shell cat /proc/partitions > sea-stock-info/proc-partitions.txt
adb shell ls -l /dev/block/by-name > sea-stock-info/by-name.txt
adb shell mount > sea-stock-info/mounts.txt
adb shell cat /proc/mounts > sea-stock-info/proc-mounts.txt
adb shell getprop ro.build.version.release > sea-stock-info/android-release.txt
adb shell getprop ro.build.version.security_patch > sea-stock-info/security-patch.txt
adb shell getprop ro.boot.slot_suffix > sea-stock-info/slot.txt
```

Some properties may be unavailable. Record errors instead of guessing. Remove serial numbers and other personal identifiers before sharing logs publicly.

## Stock images required for analysis

The current Android 15 source tree points to `vendor_boot` as the recovery-resource destination. The exact installed firmware's `vendor_boot.img` is now a mandatory input before building.

Also identify `boot.img`, `init_boot.img`, `dtbo.img`, vbmeta images and super metadata. Keep original images and hashes private; do not upload proprietary images or keys to the public repository.

Use the TWRP/AOSP `unpack_bootimg.py` to inspect vendor_boot header version, page size, kernel/ramdisk metadata, DTB, vendor command line and ramdisk fragments. The current preparation script accepts only a single header-v3 ramdisk. If the stock image is header v4, stop and implement fragment-preserving packaging; never flatten the fragments.

## Current image destination

The upstream `lineage-24.0` device tree sets `BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true`, boot header v3 and a 64 MiB vendor_boot partition. The current TWRP tree follows that single-ramdisk layout and preserves the stock platform vendor ramdisk before merging TWRP recovery resources.

This remains provisional until the actual stock `vendor_boot.img` has been inspected and its first-stage fstab, vendor command line and DTB match the pinned source baseline.

## Fstab, filesystems and encryption

Derive recovery fstab from the live partition map and matching firmware fstab. Verify block paths, logical partition names, filesystem types, metadata encryption and encryption policies.

FBE flags do not prove decryption works. Test with an actual screen lock and encrypted user data:
1. Recovery boots without formatting data.
2. `/data` mounts.
3. Correct credential decrypts user data.
4. Internal storage is visible.
5. Android still boots and user data remains intact.

If decryption is unsupported, document that limitation honestly.

## Dynamic partitions and release tests

Verify super metadata and logical partition groups. Test listing/mounting before any write operation. Before release, verify:
- [ ] Boot, touchscreen, display, rotation, brightness and buttons
- [ ] ADB connection
- [ ] MTP transfer in both directions
- [ ] Internal storage mount
- [ ] FBE decryption or documented limitation
- [ ] Dynamic partitions and fastbootd
- [ ] Backup and restore on non-critical test data
- [ ] Correct image destination and partition size
- [ ] recovery.log and dmesg captured

Never use `fastboot format userdata`, `fastboot erase userdata`, or guessed partition destinations as troubleshooting. Do not test restore/flash on the only copy of important data.
