#!/usr/bin/env bash

set -o pipefail

readonly CPU_THRESHOLD=80
readonly RAM_THRESHOLD=80
readonly DISK_THRESHOLD=80

fail() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

for command_name in awk date df free hostname ps sleep uptime; do
    command -v "$command_name" >/dev/null 2>&1 ||
        fail "required command not found: $command_name"
done

read_cpu_counters() {
    awk '$1 == "cpu" {
        idle = $5 + $6
        total = 0
        for (i = 2; i <= 9; i++) {
            total += $i
        }
        printf "%.0f %.0f\n", total, idle
        found = 1
        exit
    }
    END {
        if (!found) {
            exit 1
        }
    }' /proc/stat
}

cpu_before=$(read_cpu_counters) || fail "could not read CPU counters from /proc/stat"
sleep 1
cpu_after=$(read_cpu_counters) || fail "could not read CPU counters from /proc/stat"

cpu_usage=$(awk -v before="$cpu_before" -v after="$cpu_after" '
    BEGIN {
        split(before, b, " ")
        split(after, a, " ")
        total = a[1] - b[1]
        idle = a[2] - b[2]
        if (total <= 0 || idle < 0 || idle > total) {
            exit 1
        }
        printf "%.0f", (total - idle) * 100 / total
    }
') || fail "could not calculate CPU usage"

ram_usage=$(free | awk '
    $1 == "Mem:" {
        if ($2 !~ /^[0-9]+$/ || $7 !~ /^[0-9]+$/ || $2 <= 0 || $7 > $2) {
            exit 1
        }
        printf "%.0f", ($2 - $7) * 100 / $2
        found = 1
        exit
    }
    END {
        if (!found) {
            exit 1
        }
    }
') || fail "could not calculate memory usage"

disk_usage=$(df -P / | awk '
    NR == 2 {
        usage = $5
        sub(/%$/, "", usage)
        if (usage !~ /^[0-9]+$/) {
            exit 1
        }
        print usage
        found = 1
        exit
    }
    END {
        if (!found) {
            exit 1
        }
    }
') || fail "could not calculate disk usage for /"

process_count=$(ps -e --no-headers | awk 'END { print NR }') ||
    fail "could not count running processes"

hostname_value=$(hostname) || fail "could not read hostname"
date_value=$(date '+%d-%m-%Y %H:%M:%S') || fail "could not read current date"
uptime_value=$(uptime -p) || fail "could not read system uptime"

printf '%s\n' \
    '====================================' \
    '       LINUX SERVER MONITOR' \
    '====================================' \
    "Server Hostname : $hostname_value" \
    "Date            : $date_value" \
    "CPU Usage       : ${cpu_usage}%" \
    "Memory Usage    : ${ram_usage}%" \
    "Disk Usage      : ${disk_usage}%" \
    "Server Uptime   : $uptime_value" \
    "Running Processes : $process_count"

if (( cpu_usage > CPU_THRESHOLD || ram_usage > RAM_THRESHOLD || disk_usage > DISK_THRESHOLD )); then
    printf '\nServer Status   : WARNING - resource usage exceeded a configured threshold\n'
    exit 1
fi

printf '\nServer Status   : HEALTHY\n'
