#!/bin/bash
# Prints the percent of VRAM in use, for waybar.
# amdgpu exposes this in sysfs to every user. Do not use sudo here: waybar has no terminal to ask
# for a password in, so each refresh counts as failed logins and pam_faillock locks the account.

best_total=0
for total_file in /sys/class/drm/card*/device/mem_info_vram_total; do
    [ -r "$total_file" ] || continue
    total=$(<"$total_file")
    # With more than one GPU, use the one with the most VRAM
    if [ "$total" -gt "$best_total" ]; then
        best_total=$total
        used=$(<"${total_file%_total}_used")
    fi
done

[ "$best_total" -gt 0 ] || exit 0
awk -v u="$used" -v t="$best_total" 'BEGIN { printf "%.1f%%\n", 100 * u / t }'
