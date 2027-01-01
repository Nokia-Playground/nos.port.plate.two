#!/vendor/bin/sh
# PL2 (SDM630, kernel 4.19) post-boot display cpuset & dynamic DDR bw_hwmon setup.

# 1. Ensure display cpuset targets big cluster (0-3) and move SF + HWC threads
#    off little cores (4-7) into /dev/cpuset/display and /dev/stune/top-app.
mkdir -p /dev/cpuset/display
chmod 0755 /dev/cpuset/display
echo 0-3 > /dev/cpuset/display/cpus
echo 0 > /dev/cpuset/display/mems

for proc in surfaceflinger android.hardware.graphics.composer@2.1-service; do
    for pid in $(pidof "$proc" 2>/dev/null); do
        for t in /proc/"$pid"/task/*; do
            tid=$(basename "$t")
            echo "$tid" > /dev/cpuset/display/tasks 2>/dev/null
            echo "$tid" > /dev/stune/top-app/tasks 2>/dev/null
        done
    done
done

# 2. Switch soc:qcom,cpu-cpu-ddr-bw to tuned bw_hwmon (4.19 path; init.qcom.post_boot.sh
#    only matched 4.4 soc:qcom,cpubw) so DDR scales down at idle while ramping quickly
#    under UI/PiP load.
BW=/sys/class/devfreq/soc:qcom,cpu-cpu-ddr-bw
if [ -d "$BW" ]; then
    echo bw_hwmon > "$BW/governor"
    sleep 0.2
    echo 381 > "$BW/min_freq"
    # Lower bw_hwmon/sample_ms BEFORE polling_interval (governor_bw_hwmon.c rejects
    # polling_interval < sample_ms with -EINVAL). Hold ramp-down longer (down_count=10,
    # decay_rate=20, down_thres=15, hyst_length=16) so 10 ms polling keeps fast ramp-up
    # and low idle residency without dropping DDR mid-animation between frames.
    if [ -d "$BW/bw_hwmon" ]; then
        echo 10 > "$BW/bw_hwmon/sample_ms"
        echo 30 > "$BW/bw_hwmon/io_percent"
        echo 5 > "$BW/bw_hwmon/up_thres"
        echo 150 > "$BW/bw_hwmon/up_scale"
        echo 15 > "$BW/bw_hwmon/down_thres"
        echo 10 > "$BW/bw_hwmon/down_count"
        echo 20 > "$BW/bw_hwmon/decay_rate"
        echo 200 > "$BW/bw_hwmon/guard_band_mbps"
        echo 20 > "$BW/bw_hwmon/hist_memory"
        echo 2 > "$BW/bw_hwmon/hyst_trigger_count"
        echo 16 > "$BW/bw_hwmon/hyst_length"
        echo 400 > "$BW/bw_hwmon/idle_mbps"
    fi
    echo 10 > "$BW/polling_interval"
fi

for c in 0 4; do
    LAT=/sys/class/devfreq/soc:qcom,cpu${c}-cpu-ddr-lat
    if [ -d "$LAT" ]; then
        echo 20 > "$LAT/polling_interval" 2>/dev/null
        echo 200 > "$LAT/mem_latency/ratio_ceil" 2>/dev/null
    fi
done
