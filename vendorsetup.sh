#!/bin/bash
#
# AERA Recovery environment for the OPPO F11 (CPH1911). Same layout as the selene (MT6768) AERA tree.
# Usage: export AERA_BUILD_DEVICE=CPH1911 BEFORE sourcing build/envsetup.sh (AERA wiki).

FDEVICE="CPH1911"

aera_get_target_device() {
    local chkdev
    chkdev=$(echo "$BASH_SOURCE" | grep -w "$FDEVICE")
    if [ -n "$chkdev" ]; then
        AERA_BUILD_DEVICE="$FDEVICE"
    else
        chkdev=$(set | grep BASH_ARGV | grep -w "$FDEVICE")
        [ -n "$chkdev" ] && AERA_BUILD_DEVICE="$FDEVICE"
    fi
}

if [ -z "$1" ] && [ -z "$AERA_BUILD_DEVICE" ]; then
    aera_get_target_device
fi

if [ "$1" = "$FDEVICE" ] || [ "$AERA_BUILD_DEVICE" = "$FDEVICE" ]; then
    export LC_ALL="C"
    export AERA_PRODUCT_PREFIX=AERA
    export AERA_BUILD_STATUS=Unofficial
    export AERA_BUILD_TYPE=Alpha
    export AERA_MAINTAINER="ILYESwsa"
    # Stock Android 11 vendor under an Android 16 recovery: the treble check would always fail.
    export AERA_NO_TREBLE_COMPATIBILITY_CHECK=1
    export AERA_VANILLA_BUILD=1
    export AERA_ENABLE_ROOT_MANAGER=0
    export AERA_ALLOW_EARLY_SETTINGS_LOAD=1
    export AERA_USE_UPDATED_MAGISKBOOT=1
    # Decryption (ported from the 12.1 OrangeFox tree's vendorsetup exports):
    # keep the UI as-is after entering the PIN instead of reloading, and let
    # the settings/misc dirs resolve through the decrypted /data media.
    export AERA_NO_RELOAD_AFTER_DECRYPTION=1
    export AERA_FIX_DECRYPTION_ON_DATA_MEDIA=1
    # Read by the vendor packaging script (AERA_A16.sh) from the ENVIRONMENT with a
    # strict `= 1` check — a BoardConfig make variable never reaches it. Same as marie.
    export AERA_EXCLUDE_NANO_EDITOR=1
    # Ramdisk budget: the gzipped ramdisk must stay under 32 MiB (loaded at
    # 0x55000000, LK sits at 0x57000000). AERA copies its 1.35 MB /sbin/bash
    # prebuilt by default, but nothing needs it: /sbin/sh stays busybox
    # (AERA_USE_BASH_SHELL is never set) and no script in the ramdisk has a
    # bash shebang. Measured on the 8dd6111 build's cpio: 33,555,152 ->
    # 32,836,310 B packed with bash + bashrc dropped (701 KiB under budget).
    # The kernel only supports gzip initramfs (CONFIG_RD_GZIP in the prebuilt
    # Image.gz-dtb IKCONFIG), so content must shrink, not the compressor.
    export AERA_REMOVE_BASH=1
    export AERA_SETTINGS_ROOT_DIRECTORY=/data/recovery
    export AERA_MISCELLANEOUS_ROOT_DIRECTORY=/sdcard
    # OPPO F11 (CPH1911)
    export TARGET_DEVICE_ALT="CPH1911,OP4883,OP4863"
    export AERA_TARGET_DEVICES="$TARGET_DEVICE_ALT"
    unset AERA_MAINTAINER_PATCH_VERSION
fi
