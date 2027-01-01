#!/system/bin/sh
# Bounded logcat + props snapshot to logdump (/mnt/pl2_log).
# Starts in post-fs and periodically snapshots getprop while streaming logcat.

LOGDIR=/mnt/pl2_log
LOG="$LOGDIR/logcat_boot.log"
PREV="$LOGDIR/logcat_boot.prev.log"
PROPS="$LOGDIR/props_boot.log"

i=0
while ! grep -q " $LOGDIR " /proc/mounts 2>/dev/null; do
    mount -t ext4 -o rw,noatime,nodiratime /dev/block/by-name/logdump "$LOGDIR" 2>/dev/null \
        || mount -t ext4 -o rw,noatime,nodiratime /dev/block/mmcblk0p79 "$LOGDIR" 2>/dev/null
    if grep -q " $LOGDIR " /proc/mounts 2>/dev/null; then
        break
    fi
    i=$((i + 1))
    if [ "$i" -ge 10 ]; then
        exit 0
    fi
    sleep 1
done

{
    echo "=== PL2 BOOT PROPS (post-fs) ==="
    echo "uname: $(uname -a 2>/dev/null)"
    echo "date: $(date 2>/dev/null)"
    /system/bin/getprop 2>/dev/null
} > "$PROPS"
sync

if [ -f "$LOG" ]; then
    mv "$LOG" "$PREV" 2>/dev/null
fi
rm -f "${LOG}.1" 2>/dev/null

(
    sleep 20
    {
        echo "=== PL2 BOOT PROPS (+20s) ==="
        echo "date: $(date 2>/dev/null)"
        /system/bin/getprop 2>/dev/null
    } > "$LOGDIR/props_late.tmp"
    mv "$LOGDIR/props_late.tmp" "$LOGDIR/props_late.log" 2>/dev/null
    sync
) &

w=0
while [ ! -S /dev/socket/logd ] && [ "$w" -lt 20 ]; do
    w=$((w + 1))
    sleep 1
done
if [ ! -S /dev/socket/logd ]; then
    echo "logd socket missing after ${w}s" > "$LOGDIR/logcat_boot.status"
    sync
    exit 0
fi
echo "logd socket ready after ${w}s" > "$LOGDIR/logcat_boot.status"
sync

# Hard cap at 2 x 4 MiB = 8 MiB max.
exec /system/bin/logcat -b all -v threadtime -f "$LOG" -r 4096 -n 1
