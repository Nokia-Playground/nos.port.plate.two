#!/system/bin/sh
# Bounded kernel log + pstore archival to logdump (/mnt/pl2_log).
# Exits cleanly if logdump cannot be mounted so init never restart-loops it.

LOGDIR=/mnt/pl2_log
LOG="$LOGDIR/kmsg_boot.log"
PREV="$LOGDIR/kmsg_boot.prev.log"
MAX_LINES=12000

i=0
while ! grep -q " $LOGDIR " /proc/mounts 2>/dev/null; do
    mount -t ext4 -o rw,noatime,nodiratime /dev/block/by-name/logdump "$LOGDIR" 2>/dev/null \
        || mount -t ext4 -o rw,noatime,nodiratime /dev/block/mmcblk0p79 "$LOGDIR" 2>/dev/null
    if grep -q " $LOGDIR " /proc/mounts 2>/dev/null; then
        break
    fi
    i=$((i + 1))
    if [ "$i" -ge 5 ]; then
        exit 0
    fi
    sleep 1
done

# Archive any previous-boot ramoops/pstore dumps (captures crashes before post-fs).
for p in /sys/fs/pstore/console-ramoops-0 /sys/fs/pstore/console-ramoops /sys/fs/pstore/dmesg-ramoops-0; do
    if [ -f "$p" ]; then
        name=$(basename "$p")
        cp "$p" "$LOGDIR/prev_${name}.log" 2>/dev/null
    fi
done

if [ -f "$LOG" ]; then
    mv "$LOG" "$PREV" 2>/dev/null
fi

{
    echo "=== PL2 BOOT KMSG ==="
    echo "date: $(date 2>/dev/null)"
    echo "uname: $(uname -a 2>/dev/null)"
    echo "cmdline: $(cat /proc/cmdline 2>/dev/null)"
    echo "slot: $(getprop ro.boot.slot_suffix 2>/dev/null)"
    echo "security_patch: $(getprop ro.build.version.security_patch 2>/dev/null)"
    echo "--- dmesg ---"
    /system/bin/dmesg 2>/dev/null
    echo "--- live /proc/kmsg (cap ${MAX_LINES} lines) ---"
} > "$LOG"
sync

if [ ! -r /proc/kmsg ]; then
    exit 0
fi

count=0
while IFS= read -r line; do
    echo "$line" >> "$LOG"
    count=$((count + 1))
    if [ $((count % 25)) -eq 0 ]; then
        sync
    fi
    if [ "$count" -ge "$MAX_LINES" ]; then
        echo "--- capped at ${MAX_LINES} lines ---" >> "$LOG"
        sync
        break
    fi
done < /proc/kmsg
sync
