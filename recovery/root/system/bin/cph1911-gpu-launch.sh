#!/system/bin/sh
# SPDX-License-Identifier: Apache-2.0
#
# Stage the OPPO F11's own ColorOS 11 graphics stack before AERA starts.
#
# This is selene's boot-only GPU approach (GlitchedBlue's selene-AERA
# bb521601) adapted to this device: the F11 has no dynamic partitions, so
# `vendor` and `system` are real, dedicated ext4 partitions and are mounted
# directly read-only at private mount points — no LP metadata parsing and no
# loop devices, the recovery binary and its ramdisk /vendor, /system stay
# untouched.
#
# Mount layout:
#
#   /gpu/stock-vendor/lib64/{*.so, egl/*.so, hw/*.so}   stock vendor partition
#   /gpu/stock-system/system/lib64/*.so                 stock system partition (SAR)
#
# `ro.aera.gpu.mali_driver` and `hwcomposer` name /gpu/stock-vendor directly;
# /gpu/lib64 holds soname symlinks and the embedded gralloc1 shim (staged by
# cph1911-gpu-libraries.sh). There is deliberately no bind mount and no use
# of /vendor itself: bionic checks the *realpath* of every driver-namespace
# library against ro.aera.gpu.mali_permitted_paths, and the ramdisk /vendor
# (Trustonic TEE stack) is later shadowed by the fstab-mounted stock one at
# an unpredictable time — a private mount is stable for the whole session.
#
# SELinux is switched to Permissive before staging and left there: the stock
# hwcomposer and the mali_gralloc allocator talk to /dev/ion and the mtkfb
# display nodes from inside the recovery process, which the shipped recovery
# policy does not allow for. Nothing on the mounted partitions is modified —
# both mounts are read-only.
#
# This script runs from `on post-fs` in init.recovery.mt6771.rc, before init
# starts any service class, and `exec` makes init wait for it. It must NOT
# exec /system/bin/recovery: init starts the recovery service itself. If
# anything here fails, AERA keeps the software renderer and the reason is in
# the log below.

export PATH=/system/bin:/sbin:/vendor/bin
LOG=/tmp/aera-gpu-boot.log
: > "$LOG"

log() { echo "$*" >> "$LOG"; }

VENDOR_DEV=/dev/block/by-name/vendor
SYSTEM_DEV=/dev/block/by-name/system
VENDOR_MOUNT=/gpu/stock-vendor
SYSTEM_MOUNT=/gpu/stock-system

wait_for() {
    n=0
    while [ "$n" -lt 20 ]; do
        [ -e "$1" ] && return 0
        sleep 0.5
        n=$((n + 1))
    done
    return 1
}

mount_ro() {
    dev=$1
    target=$2
    if grep -qs " $target " /proc/mounts; then
        log "already mounted: $target"
        return 0
    fi
    wait_for "$dev" || { log "device $dev never appeared"; return 1; }
    if ! mount -t ext4 -o ro "$dev" "$target" >>"$LOG" 2>&1; then
        log "could not mount $dev at $target"
        return 1
    fi
    log "mounted $dev -> $target (read-only)"
    return 0
}

# The kernel's ION driver registers as a misc device very early in boot, but
# recovery's ueventd never creates the node: /dev/mali0 gets one, /dev/ion
# does not (the /dev/ion line in vendor/etc/ueventd.rc only sets permissions
# for a node that is never created). The stock mali_gralloc allocator that the
# gralloc1 shim fronts opens /dev/ion for scanout buffers: open() returns
# ENOENT, mt_ion_open/ion_open fail, AERA logs "Mali: scanout allocation
# failed" and keeps the software renderer. The misc minor is dynamic, so
# resolve major:minor at runtime. mknod is the actual fix; asking ueventd to
# re-emit its uevent is just a cheaper first attempt.
ensure_ion_node() {
    [ -c /dev/ion ] && return 0

    # First ask ueventd to recreate the misc node
    for u in /sys/class/misc/ion/uevent /sys/devices/virtual/misc/ion/uevent; do
        [ -w "$u" ] && echo add > "$u" 2>/dev/null
    done
    sleep 0.2
    [ -c /dev/ion ] && return 0

    # Otherwise read major:minor from sysfs, or fall back to /proc
    dev=
    for f in /sys/class/misc/ion/dev /sys/devices/virtual/misc/ion/dev; do
        if [ -r "$f" ]; then
            dev=$(cat "$f" 2>/dev/null)
            [ -n "$dev" ] && break
        fi
    done
    if [ -z "$dev" ]; then
        # /proc/misc lists "<minor> <name>"; the misc major comes from
        # /proc/devices (normally 10). Parsed in pure shell - awk is not
        # guaranteed to exist in the recovery ramdisk.
        ion_minor=
        if [ -r /proc/misc ]; then
            while read -r num name || [ -n "$num" ]; do
                [ "$name" = "ion" ] && { ion_minor=$num; break; }
            done < /proc/misc
        fi
        ion_major=
        if [ -r /proc/devices ]; then
            while read -r num name || [ -n "$num" ]; do
                [ "$name" = "misc" ] && { ion_major=$num; break; }
            done < /proc/devices
        fi
        [ -n "$ion_minor" ] && dev="${ion_major:-10}:$ion_minor"
    fi

    major=${dev%%:*}
    minor=${dev##*:}
    if [ -z "$major" ] || [ -z "$minor" ] || [ "$major" = "$dev" ]; then
        log "could not determine ION major/minor (dev='$dev')"
        return 1
    fi

    mknod /dev/ion c "$major" "$minor" 2>>"$LOG"
    chmod 0666 /dev/ion 2>>"$LOG"
    log "created /dev/ion $major:$minor"
    [ -c /dev/ion ]
}

mkdir -p /gpu "$VENDOR_MOUNT" "$SYSTEM_MOUNT"

vendor_ok=0
system_ok=0
if mount_ro "$VENDOR_DEV" "$VENDOR_MOUNT"; then
    vendor_ok=1
fi
if mount_ro "$SYSTEM_DEV" "$SYSTEM_MOUNT"; then
    system_ok=1
fi

# The F11's ROM is system-as-root: the partition root contains a `system/`
# subdirectory, so the libraries live at $SYSTEM_MOUNT/system/lib64. A legacy
# layout would put them at $SYSTEM_MOUNT/lib64; probe both.
system_libs=
if [ -f "$SYSTEM_MOUNT/system/lib64/libnativewindow.so" ]; then
    system_libs="$SYSTEM_MOUNT/system"
elif [ -f "$SYSTEM_MOUNT/lib64/libnativewindow.so" ]; then
    system_libs="$SYSTEM_MOUNT"
else
    log "no libnativewindow.so under $SYSTEM_MOUNT (system mount ok=$system_ok)"
fi

stack_ok=0
if [ "$vendor_ok" = 1 ] && [ -n "$system_libs" ] &&
    [ -f "$VENDOR_MOUNT/lib64/egl/libGLES_mali.so" ] &&
    [ -f "$VENDOR_MOUNT/lib64/hw/hwcomposer.mt6771.so" ]; then
    stack_ok=1
else
    log "ROM graphics stack incomplete (vendor mount ok=$vendor_ok, system libs=$system_libs)"
fi

old_enforce=$(getenforce 2>/dev/null)
setenforce 0 2>>"$LOG"
log "SELinux: $old_enforce -> $(getenforce 2>/dev/null) (vendor HALs need Permissive)"

# Needs to run after setenforce 0: the mknod/uevent writes are not allowed
# for the recovery domain under the shipped (enforcing) policy. Runs before
# the library staging so the allocator can open the node as soon as the
# gralloc1 shim is loaded.
if ensure_ion_node; then
    log "/dev/ion: $(ls -l /dev/ion 2>/dev/null)"
    log "ION sysfs dev: $(cat /sys/class/misc/ion/dev 2>/dev/null || cat /sys/devices/virtual/misc/ion/dev 2>/dev/null || echo '?')"
else
    log "WARN: /dev/ion missing - mali gralloc scanout will fail (software renderer)"
fi

if [ "$stack_ok" = 1 ]; then
    log "using ROM vendor ($VENDOR_MOUNT) and ROM system ($system_libs)"
    if AERA_GPU_VENDOR="$VENDOR_MOUNT" AERA_GPU_SYSTEM="$system_libs" \
        sh /system/bin/cph1911-gpu-libraries.sh >>"$LOG" 2>&1; then
        log "staged: $(ls /gpu/lib64 2>/dev/null | wc -l) libraries in /gpu/lib64"
    else
        log "library staging failed"
    fi
else
    log "GPU backend will fall back to software rendering"
fi

log "done"
