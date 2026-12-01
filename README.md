# Linux Server Monitoring with Bash

A beginner-friendly Bash project that reports CPU, memory, disk, uptime, and
running-process information for a Linux server.

## What it checks

- **CPU:** samples Linux CPU counters in `/proc/stat` over one second. No
  `sysstat` installation is required.
- **Memory:** calculates used memory from `free`'s total and available values.
- **Disk:** checks usage of the root filesystem (`/`).
- **Uptime and processes:** reports `uptime -p` and the current process count.

The script prints `HEALTHY` when all resource metrics are at or below 80%, and
prints a warning if any metric is above 80%. A warning also makes the script
exit with status `1`, which is useful when scheduling or chaining commands.

## Requirements

- Linux with Bash
- Standard Linux utilities: `awk`, `date`, `df`, `free`, `hostname`, `ps`,
  `sleep`, and `uptime`

## Run the monitor

Clone or download this project, then enter its directory:

```bash
cd linux-monitoring
```

Make the script executable and run it:

```bash
chmod +x monitor.sh
./monitor.sh
```

Example output (your measurements will differ):

```text
====================================
       LINUX SERVER MONITOR
====================================
Server Hostname : ubuntu-server
Date            : 29-11-2026 10:30:00
CPU Usage       : 35%
Memory Usage    : 62%
Disk Usage      : 75%
Server Uptime   : up 5 days, 2 hours
Running Processes : 142

Server Status   : HEALTHY
```

## Save reports

Redirect output to a file. `>` replaces the file; `>>` appends to it:

```bash
./monitor.sh > server_report.log
./monitor.sh >> server_report.log
```

To include warning output and keep logging subsequent runs even if a run reports
high usage:

```bash
./monitor.sh >> server_report.log 2>&1 || true
```

## Schedule with cron

Open your user crontab:

```bash
crontab -e
```

Add a line to run the monitor every five minutes. Replace the example path with
the absolute path to this project's `monitor.sh`:

```cron
*/5 * * * * /home/username/linux-monitoring/monitor.sh >> /home/username/linux-monitoring/server_report.log 2>&1 || true
```

Cron runs with a limited environment, so use absolute paths for the script and
log. The `|| true` keeps the scheduled job from treating a high-usage report
(exit status `1`) as a failed cron command.

## Learn the commands

Try these commands individually to explore the data used by the script:

```bash
hostname
date
uptime
free -h
df -h /
ps -e
nproc
```

`nproc` shows the number of available processing units; the monitoring report
uses `/proc/stat` to calculate CPU utilization instead.

## Customizing thresholds

Edit `CPU_THRESHOLD`, `RAM_THRESHOLD`, and `DISK_THRESHOLD` near the top of
`monitor.sh`. The values are percentages; for example, change `80` to `90` to
warn only above 90%.
