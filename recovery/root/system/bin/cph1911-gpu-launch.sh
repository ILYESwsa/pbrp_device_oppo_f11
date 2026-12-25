#!/system/bin/sh
# OPPO F11 (CPH1911) — stock Mali GPU bring-up for AERA recovery.
# The fstab-mounted stock /vendor already provides the whole graphics stack:
#   /vendor/lib64/egl/libGLES_mali.so                      (EGL/GLES driver)
#   /vendor/lib64/libnativewindow.so + libui + gralloctypes (gralloc4 client)
#   /vendor/lib64/hw/android.hardware.graphics.mapper@4.0-impl-mediatek.so
#   /vendor/bin/hw/android.hardware.graphics.allocator@4.0-service
# Only the allocator needs a process (hwbinder); the mapper import path and
# the EGL driver run in-process inside the linker namespace.
# The ramdisk /vendor is shadowed by the stock /vendor after it is mounted,
# which is exactly what this script wants (the TEE services in the other rc
# file run from the ramdisk's own copies and are unaffected).

export PATH=/system/bin:/sbin:/vendor/bin

setprop ro.aera.gpu.mali_driver /vendor/lib64/egl/libGLES_mali.so
setprop ro.aera.gpu.mali_libraries /vendor/lib64:/vendor/lib64/egl:/vendor/lib64/hw
setprop ro.aera.gpu.nativewindow /vendor/lib64/libnativewindow.so
setprop ro.aera.gpu.mali_permitted_paths /vendor
setprop ro.aera.gpu.mali_buffers 2

# The allocator@4.0 service is started by init (init.recovery.mt6771.rc,
# gated on hwservicemanager.ready) — same pattern as the TEE stack. The
# first AHardwareBuffer_allocate retries internally if the service is still
# registering; no explicit wait is needed (recovery's main loop starts after
# this exec anyway).

exec /system/bin/recovery
