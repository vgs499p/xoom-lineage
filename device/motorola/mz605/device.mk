# The Xoom came with Android 3.0: no separate vendor partition
PRODUCT_SHIPPING_API_LEVEL := 11
PRODUCT_CHARACTERISTICS := tablet
PRODUCT_AAPT_CONFIG := normal large xlarge mdpi
PRODUCT_AAPT_PREF_CONFIG := mdpi

PRODUCT_VENDOR_PROPERTIES += \
    ro.sf.lcd_density=160 \
    ro.opengles.version=131072 \
    debug.renderengine.backend=gles

# Mainline Linux has no ashmem
PRODUCT_SYSTEM_PROPERTIES += \
    sys.use_memfd=true

PRODUCT_PACKAGES += \
    xoom-native-test \
    xoom-nosimd-test
