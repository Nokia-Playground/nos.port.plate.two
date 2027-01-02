#!/system/bin/sh
# Write "ON\n" (3 bytes) to /dev/wlan to trigger built-in qcacld-3.0 hdd_driver_load().
i=0
while [ ! -c /dev/wlan ] && [ "$i" -lt 20 ]; do
    sleep 0.5
    i=$((i + 1))
done
if [ -c /dev/wlan ]; then
    echo ON > /dev/wlan
fi
