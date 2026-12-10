#!/bin/bash
# mighty-monitor - Day 1: Basic Health Check
# This script only READS info, it changes nothing.

DATE=$(date "+%Y-%m-%d %H:%M:%S")
LOGFILE=~/mighty-monitor/logs/health.log

echo "========== Health Check: $DATE ==========" >> "$LOGFILE"
echo "--- UPTIME ---" >> "$LOGFILE"
uptime >> "$LOGFILE"
echo "" >> "$LOGFILE"

echo "--- CPU (mpstat) ---" >> "$LOGFILE"
mpstat 1 1 | tail -n 5 >> "$LOGFILE"
echo "" >> "$LOGFILE"

echo "--- MEMORY (free -h) ---" >> "$LOGFILE"
free -h >> "$LOGFILE"
echo "" >> "$LOGFILE"

echo "--- DISK (df -h) ---" >> "$LOGFILE"
df -h >> "$LOGFILE"
echo "" >> "$LOGFILE"

echo "--- NETWORK ---" >> "$LOGFILE"
hostname -I >> "$LOGFILE"
ping -c 2 8.8.8.8 | grep -E "transmitted|time=" >> "$LOGFILE"
echo "" >> "$LOGFILE"

echo "Health check saved to $LOGFILE"
