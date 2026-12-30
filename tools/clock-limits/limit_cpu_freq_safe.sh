#!/bin/sh
# limit_cpu_freq_safe.sh — cap CPU frequency per cpufreq policy.
#
# Usage:
#   sudo ./limit_cpu_freq_safe.sh -90        # cap at 90% of cpuinfo_max_freq
#   sudo ./limit_cpu_freq_safe.sh --restore  # restore to cpuinfo_max_freq
#   ./limit_cpu_freq_safe.sh -90 --dry-run   # preview only (no root needed)
#
# Safety: percent mode never raises an existing lower limit.
# Every write is read back and verified.

usage() {
    echo "Usage: sudo $0 -PERCENT | sudo $0 --restore [--dry-run]"
    echo "Example: sudo $0 -90"
    exit 1
}

dry_run=0
mode=""
percent=""

for arg in "$@"; do
    case "$arg" in
        --dry-run) dry_run=1 ;;
        --restore) mode="restore" ;;
        -[0-9]*)
            if [ -n "$mode" ]; then usage; fi
            mode="percent"
            percent=${arg#-}
            ;;
        *) usage ;;
    esac
done

if [ -z "$mode" ]; then usage; fi

if [ "$mode" = "percent" ]; then
    case "$percent" in
        ''|*[!0-9]*) echo "Percentage must be a number from 1 to 100." >&2; exit 1 ;;
    esac
    if [ "$percent" -lt 1 ] || [ "$percent" -gt 100 ]; then
        echo "Percentage must be between 1 and 100." >&2; exit 1
    fi
fi

if [ "$dry_run" -eq 0 ] && [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root (unless --dry-run)." >&2
    exit 1
fi

failures=0
policies=0

for policy in /sys/devices/system/cpu/cpufreq/policy*; do
    [ -d "$policy" ] || continue
    policies=$((policies + 1))

    max_file="$policy/cpuinfo_max_freq"
    min_file="$policy/cpuinfo_min_freq"
    limit_file="$policy/scaling_max_freq"

    [ -r "$max_file" ] || { echo "$policy: cannot read $max_file" >&2; failures=$((failures + 1)); continue; }
    [ -r "$min_file" ] || { echo "$policy: cannot read $min_file" >&2; failures=$((failures + 1)); continue; }
    [ -r "$limit_file" ] || { echo "$policy: cannot read $limit_file" >&2; failures=$((failures + 1)); continue; }

    max=$(cat "$max_file") || continue
    min=$(cat "$min_file") || continue
    current=$(cat "$limit_file") || continue

    case "$max:$min:$current" in
        ''|*[!0-9:]*)
            echo "$policy: Invalid frequency value." >&2; failures=$((failures + 1)); continue ;;
    esac

    if [ "$mode" = "restore" ]; then
        target=$max
    else
        target=$((max * percent / 100))
        if [ "$target" -lt "$min" ]; then target=$min; fi
    fi

    # Percent mode: never raise an existing lower limit.
    if [ "$mode" = "percent" ] && [ "$current" -lt "$max" ] && [ "$target" -gt "$current" ]; then
        echo "$policy: already limited to $((current / 1000)) MHz (below requested $((target / 1000)) MHz) — kept."
        continue
    fi

    if [ "$target" -eq "$current" ]; then
        echo "$policy: already at $((target / 1000)) MHz."
        continue
    fi

    if [ "$dry_run" -eq 1 ]; then
        echo "$policy: would set $((current / 1000)) MHz -> $((target / 1000)) MHz"
        continue
    fi

    if [ ! -w "$limit_file" ]; then
        echo "$policy: $limit_file is not writable." >&2; failures=$((failures + 1)); continue
    fi

    if ! printf '%s\n' "$target" > "$limit_file"; then
        echo "$policy: Failed to set the maximum frequency." >&2; failures=$((failures + 1)); continue
    fi

    # Read back and verify (kernel may snap to a nearby available frequency).
    verified=$(cat "$limit_file") || { echo "$policy: read-back failed." >&2; failures=$((failures + 1)); continue; }
    case "$verified" in
        ''|*[!0-9]*) echo "$policy: Invalid read-back value." >&2; failures=$((failures + 1)); continue ;;
    esac
    if [ "$verified" -gt "$target" ]; then
        echo "$policy: read-back $((verified / 1000)) MHz exceeds requested $((target / 1000)) MHz." >&2
        failures=$((failures + 1)); continue
    fi
    echo "$policy: $((current / 1000)) MHz -> $((verified / 1000)) MHz (requested $((target / 1000)) MHz)."
done

if [ "$policies" -eq 0 ]; then
    echo "No cpufreq policy directories found." >&2
    exit 1
fi

if [ "$failures" -ne 0 ]; then
    echo "Done with $failures failure(s)." >&2
    exit 1
fi
echo "Done."
exit 0
