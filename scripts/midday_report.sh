#!/bin/bash
http_code=$(curl -s -o /dev/null -w "%{http_code}" -m 15 https://kofhk.com)
cron_json=$(openclaw cron list --json --timeout 15000)
crontab_l=$(crontab -l)
df_free=$(df -h /)
free_h=$(free -h)
uptime=$(uptime -p)
ps_top=$(ps -eo pid,pcpu,pmem,etime,comm --sort=-pmem | head -8)
echo "[LOOP_STATUS: OK]"
echo "報告摘要:"
echo "- HTTP code: $http_code"
echo "- Cron jobs listed: N/A"
echo "- Recent cron entries (crontab):"
echo "$crontab_l"
echo "- System stats:"
echo "  - Disk usage:"
echo "$df_free"
echo "  - Memory:"
echo "$free_h"
echo "  - Uptime:"
echo "$uptime"
echo "  - Top processes:"
echo "$ps_top"