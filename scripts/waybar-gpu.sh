#!/usr/bin/env bash
# Zero-overhead AMD GPU usage, VRAM, and temperature reader for Waybar via sysfs

for dev in /sys/class/drm/card*/device; do
    if [[ -f "$dev/gpu_busy_percent" ]]; then
        usage="$(<"$dev/gpu_busy_percent")"
        vram_used="$(<"$dev/mem_info_vram_used")"
        vram_total="$(<"$dev/mem_info_vram_total")"
        temp_raw=0
        for t in "$dev"/hwmon/hwmon*/temp1_input; do
            [[ -f "$t" ]] && temp_raw="$(<"$t")" && break
        done

        temp_c=$(( temp_raw / 1000 ))
        vram_used_gib="$(awk -v u="$vram_used" 'BEGIN { printf "%.1f", u / 1073741824 }')"
        vram_total_gib="$(awk -v t="$vram_total" 'BEGIN { printf "%.1f", t / 1073741824 }')"

        printf '{"text": "󰢮  %s%%", "tooltip": "GPU: %s%%  |  Temp: %s°C\\nVRAM: %s GiB / %s GiB"}\n' \
            "$usage" "$usage" "$temp_c" "$vram_used_gib" "$vram_total_gib"
        exit 0
    fi
done

printf '{"text": "󰢮  N/A", "tooltip": "GPU no detectada"}\n'
