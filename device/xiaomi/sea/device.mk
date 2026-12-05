# Minimal recovery product configuration for Redmi Note 12S (sea).
LOCAL_PATH := $(call my-dir)

# The recovery image is delivered as a vendor_boot recovery ramdisk.
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Explicitly stage device-specific files into the recovery ramdisk. Merely
# keeping files under recovery/root is not sufficient without this copy rule.
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(LOCAL_PATH)/recovery/root,recovery/root)
