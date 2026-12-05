# Minimal recovery product configuration for Redmi Note 12S (sea).
LOCAL_PATH := $(call my-dir)

# Dynamic super partition support for TWRP/fastbootd.
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Preserve the original platform vendor ramdisk from the exact stock
# vendor_boot.img. The preparation script extracts it into this directory.
# Recovery resources are merged into this same ramdisk by
# BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT (header-v3 layout).
ifneq ($(wildcard $(LOCAL_PATH)/prebuilt/vendor_ramdisk_stock/first_stage_ramdisk/fstab.mt6781),)
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(LOCAL_PATH)/prebuilt/vendor_ramdisk_stock,$(TARGET_COPY_OUT_VENDOR_RAMDISK))
endif

# Explicitly stage TWRP/device-specific files into the recovery root. The
# build system then merges these into the default vendor ramdisk.
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(LOCAL_PATH)/recovery/root,$(TARGET_COPY_OUT_RECOVERY)/root)
