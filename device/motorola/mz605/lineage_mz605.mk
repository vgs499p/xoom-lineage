# LineageOS 19.1 (Android 12L) for the Motorola Xoom, low-memory build
$(call inherit-product, $(SRC_TARGET_DIR)/product/go_defaults.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base.mk)
$(call inherit-product, device/motorola/mz605/device.mk)

PRODUCT_TYPE := go
$(call inherit-product, vendor/lineage/config/common_mini_tablet_wifionly.mk)

PRODUCT_NAME := lineage_mz605
PRODUCT_DEVICE := mz605
PRODUCT_BRAND := motorola
PRODUCT_MODEL := Xoom
PRODUCT_MANUFACTURER := motorola
