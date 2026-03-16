#!/bin/bash
# Samuel Puerta 

LOG_DIR="${HOME}/system_monitor_logs"
ALERTS_LOG="${LOG_DIR}/alerts.log"
ALERT_STATE_DIR="/tmp/system_monitor_states"

RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

mkdir -p "$LOG_DIR"
mkdir -p "$ALERT_STATE_DIR"

log_alert() {
    local level=$1
    local message=$2
    local alert_id=$3
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local current_time=$(date +%s)
    local state_file="${ALERT_STATE_DIR}/alert_${alert_id}.ts"
    
    if [ -f "$state_file" ]; then
        local last_alert_time=$(cat "$state_file")
        local time_diff=$((current_time - last_alert_time))
        
        if [ "$time_diff" -lt 300 ]; then
            return
        fi
    fi
    
    echo "$current_time" > "$state_file"
    
    echo "[$timestamp] [$level] $message" >> "$ALERTS_LOG"
    
    if [ "$level" == "CRITICAL" ]; then
        echo -e "${RED}[CRITICAL] ${message}${NC}"
    elif [ "$level" == "WARNING" ]; then
        echo -e "${YELLOW}[WARNING] ${message}${NC}"
    else
        echo "[$level] $message"
    fi
}

check_ram() {
    local ram_info=$(free -m | awk '/^Mem:/ {print $3","$2}')
    local ram_used=$(echo $ram_info | cut -d',' -f1)
    local ram_total=$(echo $ram_info | cut -d',' -f2)
    local ram_percent=$(awk "BEGIN {printf \"%d\", ($ram_used/$ram_total)*100}")
    
    if [ "$ram_percent" -gt 90 ]; then
        log_alert "WARNING" "RAM usage is critically high: ${ram_percent}%" "ram_usage"
    fi
}

check_cpu_load() {
    local load=$(uptime | awk -F'load average:' '{ print $2 }' | cut -d, -f1 | awk '{print $1}')
    local threshold=5.0
    local state_file="${ALERT_STATE_DIR}/cpu_load_count"
    
    local count=0
    if [ -f "$state_file" ]; then
        count=$(cat "$state_file")
    fi
    
    if awk "BEGIN {exit !($load > $threshold)}"; then
        count=$((count + 1))
        echo "$count" > "$state_file"
        
        if [ "$count" -ge 3 ]; then
            log_alert "CRITICAL" "CPU Load average > 5 for 3 consecutive checks. Current: $load" "cpu_load"
            echo "0" > "$state_file"
        fi
    else
        echo "0" > "$state_file"
    fi
}

check_disk() {
    local disk_usage=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
    if [ "$disk_usage" -gt 85 ]; then
        log_alert "WARNING" "Root disk usage > 85%: ${disk_usage}%" "root_disk"
    fi
}

check_network() {
    local interfaces=$(ip -o link show | grep -v "lo" | awk -F': ' '{print $2}')
    for iface in $interfaces; do
        if ! ip route show dev "$iface" | grep -q "linkdown" 2>/dev/null; then
             local operstate=$(cat "/sys/class/net/$iface/operstate" 2>/dev/null || echo "unknown")
             if [ "$operstate" == "down" ]; then
                 log_alert "WARNING" "Network interface $iface is DOWN" "net_$iface"
             fi
        fi
    done
}

run_all_checks() {
    check_ram
    check_cpu_load
    check_disk
    check_network
}

if [ "$1" == "--check" ]; then
    run_all_checks
    echo "Checks completed. View history in $ALERTS_LOG"
else
    run_all_checks
fi
