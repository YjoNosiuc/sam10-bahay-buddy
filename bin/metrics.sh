#!/bin/bash
# Automation 1 (every 5 min): publish disk/memory/site-up metrics and self-heal the stack.
source /opt/sam10/site.conf; export AWS_DEFAULT_REGION=$REGION
IID=$(cat /opt/sam10/state/iid)
D=$(grep -m1 ^DOMAIN_CLIENT= /opt/sam10/deploy/.env | cut -d/ -f3)
DISK=$(df / --output=pcent | tail -1 | tr -dc 0-9)
MEM=$(free | awk '/Mem:/{printf "%.1f",($2-$7)/$2*100}')
check(){ curl -fsS -m 8 -k --resolve $D:443:127.0.0.1 https://$D/health >/dev/null 2>&1; }
if check; then UP=1; else UP=0; fi
put(){ aws cloudwatch put-metric-data --namespace SAM10 --metric-data "[{\"MetricName\":\"$1\",\"Value\":$2,\"Unit\":\"$3\",\"Dimensions\":[{\"Name\":\"InstanceId\",\"Value\":\"$IID\"}]}]"; }
put DiskUsedPercent $DISK Percent; put MemoryUsedPercent $MEM Percent; put SiteUp $UP Count
echo "$(date -u +%FT%TZ) metrics disk=$DISK% mem=$MEM% up=$UP" >> /var/log/sam10/automation.log
if [ "$UP" = 0 ] && [ "$(systemctl is-active sam10)" = active ]; then  # never restart while the stack is still starting
  sleep 90
  if ! check; then
    echo "$(date -u +%FT%TZ) SELFHEAL app down twice, restarting stack" >> /var/log/sam10/automation.log
    systemctl restart sam10
  fi
fi
