#!/system/bin/sh
# Save recovery diagnostics on the cache partition.
dir=/mnt/dbg
mkdir -p "$dir" || exit 1
attempt=0
while [ "$attempt" -lt 15 ]; do
    for block in /dev/block/by-name/cache /dev/block/platform/bootdevice/by-name/cache; do
        [ -b "$block" ] || continue
        mount -t ext4 -o rw,nosuid,nodev "$block" "$dir" && break 2
    done
    attempt=$((attempt + 1))
    sleep 1
done
if ! grep -q " $dir ext4 rw," /proc/mounts; then
    echo 'aera_dbglog: cache mount failed' > /dev/kmsg
    exit 1
fi

date > "$dir/aera_info.txt"
sync

# Snapshot of the on-disk fscrypt state: the encryption policy each /data
# directory really carries (version, modes, padding flags, key reference), the
# keys currently installed in the kernel, the crypto HAL services and the
# synthetic-password blobs of user 0. Written atomically every 5 seconds.
policies() {
    {
        date
        for d in /data /data/system_de/0 /data/system_ce/0 /data/user_de/0 \
                 /data/user/0 /data/misc_de/0 /data/misc_ce/0; do
            [ -d "$d" ] || continue
            echo "--- policy $d"
            fscryptpolicyget "$d" 2>&1
        done
        echo "--- kernel keys"
        cat /proc/keys 2>&1
        echo "--- crypto services"
        getprop 2>/dev/null | grep -E 'init\.svc\.(gatekeeper|keymaster|mobicore|keystore)'
        echo "--- spblob user 0"
        ls -l /data/system_de/0/spblob/ 2>&1
    } > "$dir/.aera_fscrypt.tmp" 2>&1 && mv -f "$dir/.aera_fscrypt.tmp" "$dir/aera_fscrypt.txt"
}

i=0
while [ "$i" -lt 1800 ]; do
    if [ $((i % 5)) -eq 0 ]; then
        policies
    fi
    if dmesg > "$dir/.aera_dmesg.tmp" 2>&1; then
        mv -f "$dir/.aera_dmesg.tmp" "$dir/aera_dmesg.txt"
    fi
    if [ -r /tmp/recovery.log ] && cat /tmp/recovery.log > "$dir/.aera_recovery.tmp"; then
        mv -f "$dir/.aera_recovery.tmp" "$dir/aera_recovery.log"
    fi
    # logd must be running for this (AERA_INCLUDE_LOGCAT + TARGET_USES_LOGD);
    # when it is, this catches every vold LOG(ERROR) and HAL linker error the
    # recovery log itself never shows. Skipped silently otherwise.
    if logcat -d -b all > "$dir/.aera_logcat.tmp" 2>/dev/null; then
        mv -f "$dir/.aera_logcat.tmp" "$dir/aera_logcat.txt"
    fi
    sync
    i=$((i + 1))
    sleep 1
done
