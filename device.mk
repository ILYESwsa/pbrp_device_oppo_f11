#
# SPDX-License-Identifier: Apache-2.0
#
# OPPO F11 (CPH1911, MT6771) - AERA bring-up with FBE decryption.

LOCAL_PATH := device/oppo/CPH1911

# Prebuilt 4 KiB-page ELF files must not be rejected by the 16 KiB page-size check.
PRODUCT_CHECK_PREBUILT_MAX_PAGE_SIZE := false

PRODUCT_COPY_FILES += \
    system/core/libprocessgroup/profiles/task_profiles.json:recovery/root/system/etc/task_profiles.json

# Boot-only GPU rendering, the selene approach (bb521601) on this device's
# real partitions: init.recovery.mt6771.rc runs cph1911-gpu-launch.sh at
# `on post-fs`, which mounts the stock vendor/system read-only at
# /gpu/stock-* and stages their graphics libraries into /gpu/lib64 via
# cph1911-gpu-libraries.sh. The properties below name those paths for the
# AERA Mali backend (bootable/recovery switched to apkreader's mali-testing
# branch by CI); gralloc.mt6771.so is AERA's gralloc1 shim over the stock
# mali_gralloc allocator, embedded in the ramdisk at /sbin by the build.
PRODUCT_PACKAGES += libaera_gralloc1
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/recovery/root/system/bin/cph1911-gpu-launch.sh:recovery/root/system/bin/cph1911-gpu-launch.sh \
    $(LOCAL_PATH)/recovery/root/system/bin/cph1911-gpu-libraries.sh:recovery/root/system/bin/cph1911-gpu-libraries.sh

PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
    ro.aera.gpu.mali_driver=/gpu/stock-vendor/lib64/egl/libGLES_mali.so \
    ro.aera.gpu.mali_libraries=/gpu/lib64 \
    ro.aera.gpu.gralloc=/gpu/lib64/hw/gralloc.mt6771.so \
    ro.aera.gpu.hwcomposer=/gpu/stock-vendor/lib64/hw/hwcomposer.mt6771.so \
    ro.aera.gpu.mali_permitted_paths=/gpu:/gpu/stock-vendor:/gpu/stock-system:/vendor:/system \
    ro.aera.gpu.hwc_acquire_fence_ownership=composer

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
