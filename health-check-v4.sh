#!/bin/bash
# mighty-monitor - Day 2: Health Check + ALARMS
DATE=$(date "+%Y-%m-%d %H:%M:%S")
LOGFILE=~/mighty-monitor/logs/health.log

echo "========== Health Check: $DATE ==========" >> "$LOGFILE"

# --- DISK ALARM: warn if / is over 80% ---
DISK_USE=$(df -h / | awk 'NR==2 {print $5}' | tr -d '%')
echo "DISK / is ${DISK_USE}% full" >> "$LOGFILE"
if [ "$DISK_USE" -gt 80 ]; then
  echo "⚠️ ALARM: Disk / is OVER 80% - $DISK_USE%" >> "$LOGFILE"
else
  echo "✅ OK: Disk is fine" >> "$LOGFILE"
fi

# --- MEMORY ALARM: warn if available is low ---
echo "" >> "$LOGFILE"
free -h >> "$LOGFILE"

# --- CPU ---
echo "" >> "$LOGFILE"
echo "--- CPU ---" >> "$LOGFILE"
mpstat 1 1 | tail -n 2 >> "$LOGFILE"

# --- LAST 5 ERRORS FROM LOG ---
echo "" >> "$LOGFILE"
echo "--- LAST 5 ERRORS ---" >> "$LOGFILE"
grep -i "error" /var/log/syslog 2>/dev/null | tail -n 5 >> "$LOGFILE"

echo "Health check v2 saved to $LOGFILE"

# --- DAY 4: NTP / TIME CHECK ---
echo "" >> "$LOGFILE"
echo "--- NTP / TIME ---" >> "$LOGFILE"
date >> "$LOGFILE"
timedatectl | grep -E "System clock synchronized|NTP service|Time zone" >> "$LOGFILE"
chronyc tracking 2>/dev/null | grep -E "Reference ID|Stratum|System time|Last offset|Root delay" >> "$LOGFILE"

# --- DAY 5: DOCKER CHECK ---
echo "" >> "$LOGFILE"
echo "--- DOCKER ---" >> "$LOGFILE"
if ! command -v docker >/dev/null 2>&1; then
  echo "Docker: not installed" >> "$LOGFILE"
else
  echo "Docker version: $(docker --version 2>/dev/null)" >> "$LOGFILE"
  RUNNING=$(docker ps -q 2>/dev/null | wc -l)
  TOTAL=$(docker ps -a -q 2>/dev/null | wc -l)
  echo "Containers running: $RUNNING" >> "$LOGFILE"
  echo "Containers total: $TOTAL" >> "$LOGFILE"
  if [ "$RUNNING" -eq 0 ] && [ "$TOTAL" -gt 0 ]; then
    echo "⚠️ ALARM: No containers running, but $TOTAL exist (all stopped)" >> "$LOGFILE"
  elif [ "$TOTAL" -eq 0 ]; then
    echo "ℹ️ INFO: No containers on this machine" >> "$LOGFILE"
  else
    echo "✅ OK: $RUNNING / $TOTAL containers running" >> "$LOGFILE"
  fi
fi
