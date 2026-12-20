#
# SPDX-License-Identifier: Apache-2.0
#
# Recovery tree for OPPO F11 (CPH1911, MT6771). TWRP (TWRP-Test twrp-16.0).
# Ported from the android-12.1 OrangeFox/TWRP tree (credits: see README).
# Decryption is OFF on purpose: the first goal is only to boot.
#

DEVICE_PATH := device/oppo/CPH1911

# Build hacks needed by recovery-only trees
ALLOW_MISSING_DEPENDENCIES := true
BUILD_BROKEN_MISSING_REQUIRED_MODULES := true
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
BUILD_BROKEN_PLUGIN_VALIDATION := soong-libaosprecovery_defaults soong-libguitwrp_defaults soong-libminuitwrp_defaults soong-vold_defaults

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a73
TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a53


# Assert
TARGET_OTA_ASSERT_DEVICE := CPH1911

# Bootloader / platform
TARGET_BOOTLOADER_BOARD_NAME := mt6771
TARGET_NO_BOOTLOADER := true
TARGET_BOARD_PLATFORM := mt6771
TARGET_BOARD_PLATFORM_GPU := Mali-G72 MP3

# Kernel: prebuilt gzip kernel with appended dtb (4.14), boot header v2
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2
BOARD_BOOTIMG_HEADER_VERSION := 2
BOARD_BOOT_HEADER_VERSION := 2
BOARD_KERNEL_IMAGE_NAME := Image.gz-dtb
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/Image.gz-dtb
BOARD_PREBUILT_DTBIMAGE_DIR := $(DEVICE_PATH)/prebuilt/dtb
BOARD_PREBUILT_DTBOIMAGE := $(DEVICE_PATH)/prebuilt/dtbo.img
BOARD_KERNEL_SEPARATED_DTBO := true
BOARD_INCLUDE_RECOVERY_DTBO := true

BOARD_KERNEL_BASE := 0x40078000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_RAMDISK_OFFSET := 0x14f88000
BOARD_KERNEL_TAGS_OFFSET := 0x13f88000
BOARD_SECOND_OFFSET := 0xbff88000
BOARD_DTB_OFFSET := 0x13f88000
BOARD_MKBOOTIMG_ARGS += --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)
BOARD_MKBOOTIMG_ARGS += --second_offset $(BOARD_SECOND_OFFSET)
BOARD_MKBOOTIMG_ARGS += --dtb_offset $(BOARD_DTB_OFFSET)
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOTIMG_HEADER_VERSION)

# Legacy NON-A/B device with a separate recovery partition. Declared explicitly (same as the marie tree):
# the v3 ramdisk contained update_engine_sideload, which TWRP only adds when AB_OTA_UPDATER is true.
AB_OTA_UPDATER := false
BOARD_USES_RECOVERY_AS_BOOT := false

# The TWRP recovery binary links against the boot control client even on A-only
# devices. The relink must ship the full dependency chain, not just the top
# library: libboot_control_client.so needs android.hardware.boot-V1-ndk.so and
# libandroidfw.so needs libincfs.so - the a2a0b2a image shipped only
# libboot_control_client.so, so the dynamic linker still refused to start
# recovery (verified by walking the DT_NEEDED closure of the built image).
#
# The 54b4890 image hit the same trap through the crypto stack:
# TW_INCLUDE_CRYPTO relinks recovery (+544 KB of keystore2/keymaster/gatekeeper
# HIDL deps) and adds libsysutils.so to its DT_NEEDED (libtar.so needs it too),
# but ships neither. The linker then killed recovery at every start - the dmesg
# from the flashed build shows init restarting 'recovery' every ~5 s (32 times)
# while the panel stayed on the LK logo. libsysutils was the only unresolved
# library in the full 153-ELF DT_NEEDED closure of that image.
TARGET_RECOVERY_DEVICE_MODULES += \
    libboot_control_client \
    android.hardware.boot-V1-ndk \
    libincfs \
    libsysutils

TW_RECOVERY_ADDITIONAL_RELINK_LIBRARY_FILES += \
    $(TARGET_OUT_SHARED_LIBRARIES)/libboot_control_client.so \
    $(TARGET_OUT_SHARED_LIBRARIES)/android.hardware.boot-V1-ndk.so \
    $(TARGET_OUT_SHARED_LIBRARIES)/libincfs.so \
    $(TARGET_OUT_SHARED_LIBRARIES)/libsysutils.so

# The stock ROM is system-as-root, but unlike android-12.1 (which set
# BOARD_BUILD_SYSTEM_ROOT_IMAGE := true), this must NOT be set here: Android 16
# removed the flag (it is a KATI_obsolete_var and aborts the build) because
# system-as-root is the only systemimage layout left. TWRP detects the ROM
# layout at runtime from the mounted system's build.prop; the declaration for
# installers lives in system.prop (ro.build.system_root_image) and the raw
# image view of system is /system_image in twrp.flags.

# Partitions
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_BOOTIMAGE_PARTITION_SIZE := 33554432
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 67108864

BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_COPY_OUT_VENDOR := vendor
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := false
BOARD_HAS_LARGE_FILESYSTEM := true
BOARD_ROOT_EXTRA_FOLDERS := metadata my_product my_heytap my_company my_preload my_stock my_carrier my_region my_engineering my_manifest

# Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/root/system/etc/recovery.fstab
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_SCREEN_WIDTH := 1080
TARGET_SCREEN_HEIGHT := 2340
TW_STATUS_ICONS_ALIGN := center
RECOVERY_SDCARD_ON_DATA := true
TW_SKIP_ADDITIONAL_FSTAB := true
BOARD_USES_MTP := true

# AVB
BOARD_AVB_ENABLE := true
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA2048
BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 1
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1

# OS version / patch level. No decryption here, so spoofing the patch level is harmless.
PLATFORM_SECURITY_PATCH := 2099-12-31
VENDOR_SECURITY_PATCH := 2099-12-31
PLATFORM_VERSION := 16
# The boot header's os_version comes from PLATFORM_VERSION_LAST_STABLE; 16 matches this
# recovery (the v4 image used 12.0.0 to mirror stock, v5 builds advertise 16.0.0).
# Do NOT use BOARD_RECOVERY_MKBOOTIMG_ARGS here: when it is set AOSP stops using BOARD_MKBOOTIMG_ARGS for the
# recovery image, which silently dropped header v2, the ramdisk/tags offsets and the dtb/dtbo in the v4 build.
PLATFORM_VERSION_LAST_STABLE := 16

# Reference-tree flags (lighthouse/infiniti) that apply here
# MediaTek: the health-service battery path is broken on MTK (TWRP build notes), use the legacy sysfs path
TW_USE_LEGACY_BATTERY_SERVICES := true

# Decryption: ON — Trustonic TEE stack ported from the android-12.1 tree
# (keymaster 3.0 + mobicore + OPPO cryptoeng blobs under recovery/root/, rc
# wiring in init.recovery.mt6771.rc). TW_INCLUDE_CRYPTO pulls the keystore2 /
# vold_prepare_subdirs / fscryptpolicyget modules into the build; keystore2's
# km_compat layer wraps the HIDL keymaster 3.0 service as AIDL KeyMint.
# The F11 shipped Android 9 with FBE v1 policies (fstab: aes-256-xts:aes-256-cts:v1).
TW_INCLUDE_CRYPTO := true
TW_INCLUDE_CRYPTO_FBE := true
TW_USE_FSCRYPT_POLICY := 1
TW_EXCLUDE_NANO := true

# UI / hardware (1080x2340 LCD, waterdrop notch, fbdev)
TW_DEVICE_VERSION := ILYESwsa
TARGET_SCREEN_DENSITY := 420
TW_EXTRA_LANGUAGES := false
TW_FRAMERATE := 60
TW_SCREEN_BLANK_ON_BOOT := true
TW_INPUT_BLACKLIST := "hbtp_vm"
TW_BRIGHTNESS_PATH := "/sys/class/leds/lcd-backlight/brightness"
TW_MAX_BRIGHTNESS := 2047
TW_DEFAULT_BRIGHTNESS := 800
TW_EXCLUDE_DEFAULT_USB_INIT := true
TW_EXCLUDE_APEX := true

# MTP. The MediaTek kernel provides MTP through /dev/mtp_usb (configfs function
# mtp.gs0), not through FunctionFS. TWRP's MTP server opens that node once as a
# "control" descriptor and then opens it again with O_RDWR in
# MtpDevHandle::start(). The kernel driver allows a single opener, so the second
# open failed with EBUSY and the first start logged
# "E:[MTP] Failed to start usb driver!" before the retry 0.8 s later succeeded.
# /dev/null stands in for the control descriptor: it is only stored and is
# replaced by the real node before anything is read or written, so the real node
# is opened exactly once and MTP starts on the first attempt. (The log then
# says "Using '/dev/null' for MTP device.", which is expected.)
USB_MTP_DEVICE := /dev/null

# Boot mode. twrpfastboot=1 is only for `fastboot boot` testing, never for flashing:
#   make ... F11_RAMBOOT_TEST=1
TW_NO_FASTBOOT_BOOT := true
ifeq ($(F11_RAMBOOT_TEST),1)
    BOARD_KERNEL_CMDLINE += twrpfastboot=1
endif

# Tools
TW_USE_TOOLBOX := true
TW_INCLUDE_RESETPROP := true
TARGET_USES_MKE2FS := true

# Logging
TARGET_USES_LOGD := true
# Ship logd + logcat + init.recovery.logd.rc (TWRP_INCLUDE_LOGCAT). With only TARGET_USES_LOGD set, the rc never ships,
# logd never starts, and every vold LOG(ERROR) / HAL linker error from the
# crypto stack is silently dropped: the 2026-12-03 boot showed
# fscrypt_init_user0 failing three times with zero error detail in the logs.
TWRP_INCLUDE_LOGCAT := true

# MTK build properties (ro.hardware etc.), like the selene tree
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
