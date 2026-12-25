#
# SPDX-License-Identifier: Apache-2.0
#
# OPPO F11 (CPH1911, MT6771) - AERA bring-up with FBE decryption.

LOCAL_PATH := device/oppo/CPH1911

# Prebuilt 4 KiB-page ELF files must not be rejected by the 16 KiB page-size check.
PRODUCT_CHECK_PREBUILT_MAX_PAGE_SIZE := false

PRODUCT_COPY_FILES += \
    system/core/libprocessgroup/profiles/task_profiles.json:recovery/root/system/etc/task_profiles.json

# Stock Mali GPU bring-up: sets the ro.aera.gpu.* properties before exec'ing
# recovery (the init rc starts the stock allocator@4.0 service).
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/recovery/root/system/bin/cph1911-gpu-launch.sh:recovery/root/system/bin/cph1911-gpu-launch.sh

$(call inherit-product, $(SRC_TARGET_DIR)/product/updatable_apex.mk)

PRODUCT_SOONG_NAMESPACES += $(LOCAL_PATH)

# Legacy non-A/B, no dynamic partitions. The stock vendor is Android 11 (VNDK 30), but the
# device shipped with Android 9, so the shipping level has to stay 28 (as in the android-12.1
# branch): vold picks the fscrypt policy flags from ro.product.first_api_level, and with 30 it
# builds v1 policies with 16-byte filename padding that do not match the 4-byte-padding
# policies /data was encrypted with, so FS_IOC_SET_ENCRYPTION_POLICY fails with EEXIST and
# fscrypt_init_user0() aborts before the PIN prompt.
PRODUCT_SHIPPING_API_LEVEL := 28
PRODUCT_TARGET_VNDK_VERSION := 30

# AERA_* device configuration moved into BoardConfig.mk: the AERA translation
# layer (bootable/recovery/aera_config.mk + vendor/recovery/aera_soong_config.mk)
# runs from build/make/core/config.mk right after the device BoardConfig, so a
# product .mk file was too late for those values (aera_CPH1911.mk removed).

PRODUCT_PACKAGES_ENG += \
    tzdata_twrp

# MTP by default in recovery
PRODUCT_SYSTEM_PROPERTIES += \
    ro.sys.usb.storage.type=mtp

PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    persist.sys.usb.config=mtp
