#!/system/bin/sh
# Bounded dmesg-polling kernel logger + pstore archival to logdump (/mnt/pl2_log).
# Polls `dmesg` instead of reading `/proc/kmsg` so it never races with `logd`.

LOGDIR=/mnt/pl2_log
LOG="$LOGDIR/kmsg_boot.log"
PREV="$LOGDIR/kmsg_boot.prev.log"
TMP="$LOGDIR/kmsg_boot.tmp"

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

for p in /sys/fs/pstore/console-ramoops-0 /sys/fs/pstore/console-ramoops /sys/fs/pstore/dmesg-ramoops-0; do
    if [ -f "$p" ]; then
        name=$(basename "$p")
        cp "$p" "$LOGDIR/prev_${name}.log" 2>/dev/null
    fi
done

if [ -f "$LOG" ]; then
    mv "$LOG" "$PREV" 2>/dev/null
fi

n=0
while [ "$n" -le 30 ]; do
    {
        echo "=== PL2 BOOT KMSG snapshot #$n ==="
        echo "date: $(date 2>/dev/null)"
        echo "uname: $(uname -a 2>/dev/null)"
        echo "cmdline: $(cat /proc/cmdline 2>/dev/null)"
        echo "slot: $(getprop ro.boot.slot_suffix 2>/dev/null)"
        echo "security_patch: $(getprop ro.build.version.security_patch 2>/dev/null)"
        echo "--- dmesg ---"
        /system/bin/dmesg 2>/dev/null
    } > "$TMP"
    mv "$TMP" "$LOG" 2>/dev/null
    sync
    n=$((n + 1))
    sleep 3
done
