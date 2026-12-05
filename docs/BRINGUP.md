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
From the exact installed firmware, identify boot.img, vendor_boot.img (if present), init_boot.img (if present), recovery.img (if present), dtbo.img, vbmeta images, fstab files and super partition metadata. Keep originals and hashes private; do not upload proprietary images or keys to this public repository.

Use matching Android image tools (unpack_bootimg.py / mkbootimg) to inspect header version, page size, kernel, ramdisk, DTB, vendor ramdisk fragments, command line and image sizes.

## Decide image destination
The old reference sets TW_HAS_NO_RECOVERY_PARTITION := true. This does not establish whether the current firmware expects recovery ramdisk in boot, vendor_boot or another image. Confirm from stock images and partition layout before choosing exactly one:
- bootimage
- vendorbootimage
- recoveryimage

## Fstab, filesystems and encryption
Derive recovery fstab from the live partition map and matching firmware fstab. Verify block paths, logical partition names, filesystem types, metadata encryption and encryption policies.

TW_INCLUDE_CRYPTO_FBE flags do not prove decryption works. Test with an actual screen lock and encrypted user data:
1. Recovery boots without formatting data.
2. /data mounts.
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

Never use fastboot format userdata, fastboot erase userdata, or guessed partition destinations as troubleshooting. Do not test restore/flash on the only copy of important data.
