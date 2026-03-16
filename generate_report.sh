#!/bin/bash
# Samuel Puerta 

LOG_DIR="${HOME}/system_monitor_logs"
METRICS_CSV="${LOG_DIR}/system_metrics.csv"
NET_CSV="${LOG_DIR}/network_metrics.csv"
PROC_CSV="${LOG_DIR}/process_metrics.csv"
REPORT_DIR="${LOG_DIR}/reports"

mkdir -p "$REPORT_DIR"

date_str=$(date '+%Y%m%d')
TXT_REPORT="${REPORT_DIR}/report_${date_str}.txt"
CSV_REPORT="${REPORT_DIR}/report_${date_str}.csv"
HTML_REPORT="${REPORT_DIR}/report_${date_str}.html"

target_date=$(date '+%Y-%m-%d')

generate_data() {
    uptime_val=$(uptime -p)
    load_val=$(uptime | awk -F'load average:' '{ print $2 }' | sed 's/^ *//')
    
    if [ -f "$METRICS_CSV" ]; then
        peak_mem_line=$(grep "$target_date" "$METRICS_CSV" | sort -t, -k3 -nr | head -n1)
        if [ -n "$peak_mem_line" ]; then
            peak_mem_ts=$(echo "$peak_mem_line" | cut -d',' -f1)
            peak_mem_val=$(echo "$peak_mem_line" | cut -d',' -f3)
            peak_mem="${peak_mem_val}MB a las ${peak_mem_ts}"
        else
            peak_mem="Sin datos para esta fecha"
        fi
    else
        peak_mem="Archivo origen no encontrado"
    fi
    
    if [ -f "$PROC_CSV" ]; then
        top_procs=$(grep -v '\-\-\-' "$PROC_CSV" | awk '
            { sum[$11] += $3; count[$11]++ }
            END {
                for (cmd in sum) {
                    if (count[cmd] > 0)
                        printf "%.2f %s\n", sum[cmd]/count[cmd], cmd
                }
            }' | sort -nr | head -n5 | awk '{print $2 " (" $1 "%)"}')
    else
        top_procs="Sin datos de procesos"
    fi
    
    if [ -f "$NET_CSV" ]; then
        net_summary=$(grep "$target_date" "$NET_CSV" | awk -F, '
            {
                iface=$2; tx=$3; rx=$4
                if (!(iface in min_tx)) { min_tx[iface]=tx; min_rx[iface]=rx }
                max_tx[iface]=tx; max_rx[iface]=rx
            }
            END {
                for(i in min_tx) {
                    sent_mb = (max_tx[i] - min_tx[i]) / 1048576
                    recv_mb = (max_rx[i] - min_rx[i]) / 1048576
                    printf "%s: Enviado %.2f MB, Recibido %.2f MB\n", i, sent_mb, recv_mb
                }
            }')
    else
        net_summary="Sin datos de red"
    fi
}

write_txt() {
    cat <<EOF > "$TXT_REPORT"
Reporte Diario del Sistema - $target_date
=============================================
1. Información General:
   Tiempo Activo (Uptime): $uptime_val
   Carga Promedio: $load_val

2. Uso de Memoria:
   Pico Máximo de Memoria: $peak_mem

3. Top 5 Procesos por CPU (Promedio del día):
$top_procs

4. Resumen de Tráfico de Red:
$net_summary
=============================================
EOF
    echo "Reporte TXT (Texto Plano) generado: $TXT_REPORT"
}

write_csv() {
    echo "Fecha,Uptime,Carga_Promedio,Pico_Memoria,Top_Procesos,Resumen_Red" > "$CSV_REPORT"
    
    top_procs_flat=$(echo "$top_procs" | tr '\n' ';' | sed 's/;$//')
    net_flat=$(echo "$net_summary" | tr '\n' ';' | sed 's/;$//')
    
    echo "$target_date,\"$uptime_val\",\"$load_val\",\"$peak_mem\",\"$top_procs_flat\",\"$net_flat\"" >> "$CSV_REPORT"
    echo "Reporte CSV generado: $CSV_REPORT"
}

write_html() {
    cat <<EOF > "$HTML_REPORT"
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <title>Reporte Diario de Sistema</title>
    <!-- CSS Estilo Básico Integrado -->
    <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f4f7f6; color: #333; margin: 0; padding: 20px; }
        .container { max-width: 800px; margin: auto; background: white; padding: 30px; border-radius: 8px; box-shadow: 0 4px 6px rgba(0,0,0,0.1); }
        h1 { color: #2c3e50; border-bottom: 2px solid #3498db; padding-bottom: 10px; }
        h2 { color: #2980b9; margin-top: 30px; }
        .section { background: #ecf0f1; padding: 15px; border-radius: 5px; margin-bottom: 20px; }
        pre { background: #272822; color: #f8f8f2; padding: 15px; border-radius: 5px; overflow-x: auto; }
    </style>
</head>
<body>
    <div class="container">
        <h1>Reporte Avanzado de Monitoreo de Recursos</h1>
        <p><strong>Fecha:</strong> $target_date</p>
        
        <div class="section">
            <h2>1. Información General</h2>
            <p><strong>Tiempo en Línea (Uptime):</strong> $uptime_val</p>
            <p><strong>Carga Promedio:</strong> $load_val</p>
        </div>

        <div class="section">
            <h2>2. Pico de Memoria del Día</h2>
            <p><strong>Registro:</strong> $peak_mem</p>
        </div>

        <div class="section">
            <h2>3. Top 5 Procesos por CPU (Promedio)</h2>
            <pre>$top_procs</pre>
        </div>

        <div class="section">
            <h2>4. Tráfico de Red Resumido</h2>
            <pre>$net_summary</pre>
        </div>
    </div>
</body>
</html>
EOF
    echo "Reporte HTML (Bonus) generado: $HTML_REPORT"
}

generate_data
write_txt
write_csv
write_html

echo "Fase de generación de reportes finalizada."
