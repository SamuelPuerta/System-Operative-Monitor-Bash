#!/bin/bash
# Samuel Puerta 

LOG_DIR="${HOME}/system_monitor_logs"
METRICS_CSV="${LOG_DIR}/system_metrics.csv"
NET_CSV="${LOG_DIR}/network_metrics.csv"
PROC_CSV="${LOG_DIR}/process_metrics.csv"

mkdir -p "$LOG_DIR"

if [ ! -f "$METRICS_CSV" ]; then
    echo "Timestamp,CPU_Usage(%),RAM_Used(MB),RAM_Total(MB),RAM_Usage(%)" > "$METRICS_CSV"
fi

if [ ! -f "$NET_CSV" ]; then
    echo "Timestamp,Interface,Bytes_Sent,Bytes_Received,Errors,Drops,Status" > "$NET_CSV"
fi

log_system_metrics() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2 + $4}')
    
    if [ -z "$cpu_usage" ]; then
        cpu_usage=$(vmstat 1 2 | tail -1 | awk '{print 100 - $15}')
    fi
    
    local ram_info=$(free -m | awk '/^Mem:/ {print $3","$2}')
    local ram_used=$(echo $ram_info | cut -d',' -f1)
    local ram_total=$(echo $ram_info | cut -d',' -f2)
    
    local ram_percent=$(awk "BEGIN {printf \"%.2f\", ($ram_used/$ram_total)*100}")
    
    echo "$timestamp,$cpu_usage,$ram_used,$ram_total,$ram_percent" >> "$METRICS_CSV"
    
    echo "--- Top CPU $timestamp ---" >> "$PROC_CSV"
    ps aux --sort=-%cpu | head -n 11 >> "$PROC_CSV" 
    
    echo "--- Top MEM $timestamp ---" >> "$PROC_CSV"
    ps aux --sort=-%mem | head -n 11 >> "$PROC_CSV"
    
    local interfaces=$(ip -o link show | awk -F': ' '{print $2}')
    for iface in $interfaces; do
        if [ "$iface" != "lo" ]; then
            local net_stats=$(grep "$iface:" /proc/net/dev)
            if [ -n "$net_stats" ]; then
                local rx_bytes=$(echo "$net_stats" | awk '{print $2}')
                local rx_errors=$(echo "$net_stats" | awk '{print $4}')
                local rx_drops=$(echo "$net_stats" | awk '{print $5}')
                
                local tx_bytes=$(echo "$net_stats" | awk '{print $10}')
                local tx_errors=$(echo "$net_stats" | awk '{print $12}')
                local tx_drops=$(echo "$net_stats" | awk '{print $13}')
                
                local status="DOWN"
                if ip link show "$iface" | grep -q 'state UP'; then
                    status="UP"
                fi
                
                local total_errors=$((rx_errors + tx_errors))
                local total_drops=$((rx_drops + tx_drops))
                
                echo "$timestamp,$iface,$tx_bytes,$rx_bytes,$total_errors,$total_drops,$status" >> "$NET_CSV"
            fi
        fi
    done
}

run_daemon() {
    echo "Iniciando monitor avanzado de sistema en modo demonio. Escribiendo logs cada 5 minutos..."
    while true; do
        log_system_metrics
        sleep 300
    done
}

calc_avg_memory() {
    local hours=${1:-1}
    
    local min_timestamp=$(date -d "-$hours hours" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date -v-${hours}H '+%Y-%m-%d %H:%M:%S' 2>/dev/null)
    
    awk -F, -v min_ts="$min_timestamp" '
        NR > 1 {
            if ($1 >= min_ts) {
                sum += $3
                count++
            }
        }
        END {
            if(count > 0) print sum/count
            else print 0
        }
    ' "$METRICS_CSV"
}

detect_memory_leaks() {
    local current_mem=$(free -m | awk '/^Mem:/ {print $3}')
    local avg_mem=$(calc_avg_memory 1)
    
    echo "Memoria Actual: ${current_mem}MB"
    echo "Promedio Última Hora: ${avg_mem}MB"
    
    local diff=$(echo "$current_mem - $avg_mem" | bc -l 2>/dev/null || awk "BEGIN {print $current_mem - $avg_mem}")
    
    if awk "BEGIN {exit !($diff > 200)}"; then
        echo "[ADVERTENCIA] ¡Probable fuga de memoria detectada! El uso actual es significativamente > 200MB por encima del promedio de 1 hora (${diff}MB extra)."
        return 1
    else
        echo "[OK] No se detectan fugas de memoria significativas."
        return 0
    fi
}

get_top_processes() {
    local sort_by=${1:-cpu} 
    echo "=== Top 10 Procesos por $sort_by ==="
    ps aux --sort=-%$sort_by | head -n 11
}

track_active_connections() {
    echo "=== Conexiones Activas Establecidas ==="
    netstat -antpl 2>/dev/null | grep ESTABLISHED || ss -antp 2>/dev/null | grep ESTAB
}

if [ "$1" == "--daemon" ]; then
    run_daemon
elif [ "$1" == "--metrics" ]; then
    log_system_metrics
    echo "Métricas registradas manualmente con éxito."
elif [ "$1" == "--leak-check" ]; then
    detect_memory_leaks
elif [ "$1" == "--top" ]; then
    get_top_processes "$2"
elif [ "$1" == "--net" ]; then
    track_active_connections
fi
