$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_base.mk)
$(call inherit-product, vendor/twrp/config/common.mk)
$(call inherit-product, device/xiaomi/sea/device.mk)

PRODUCT_DEVICE := sea
PRODUCT_NAME := twrp_sea
PRODUCT_BRAND := Redmi
PRODUCT_MODEL := Redmi Note 12S
PRODUCT_MANUFACTURER := Xiaomi
PRODUCT_GMS_CLIENTID_BASE := android-xiaomi
