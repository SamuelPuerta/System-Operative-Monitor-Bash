#!/bin/bash
# Samuel Puerta 

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

ADV_MONITOR="$DIR/advanced_system_monitor.sh"
ALERT_SYSTEM="$DIR/alert_system.sh"
GEN_REPORT="$DIR/generate_report.sh"

LOG_DIR="${HOME}/system_monitor_logs"
ALERTS_LOG="${LOG_DIR}/alerts.log"

run_daemon() {
    if pgrep -f "advanced_system_monitor.sh --daemon" >/dev/null; then
        echo "Monitor daemon is already running."
    else
        nohup bash "$ADV_MONITOR" --daemon > /dev/null 2>&1 &
        echo "Monitor daemon started in background (PID: $!)."
    fi
}

stop_daemon() {
    if pkill -f "advanced_system_monitor.sh --daemon"; then
        echo "Monitor daemon stopped."
    else
        echo "No monitor daemon found running."
    fi
}

view_realtime_stats() {
    echo "--- Real-time System Stats ---"
    bash "$ADV_MONITOR" --metrics
    bash "$ADV_MONITOR" --top cpu
    bash "$ADV_MONITOR" --net
    bash "$ADV_MONITOR" --leak-check
}

generate_reports() {
    bash "$GEN_REPORT"
}

check_alerts() {
    bash "$ALERT_SYSTEM" --check
}

view_alert_history() {
    if [ -f "$ALERTS_LOG" ]; then
        echo "--- Latest Alerts (Last 20) ---"
        tail -n 20 "$ALERTS_LOG"
    else
        echo "No alert history found at $ALERTS_LOG"
    fi
}

edit_config() {
    echo "Opening alert_system.sh in nano to configure thresholds..."
    read -p "Press [Enter] to continue..."
    nano "$ALERT_SYSTEM"
}

interactive_menu() {
    while true; do
        echo ""
        echo "======================================"
        echo "  Advanced System Monitor Dashboard"
        echo "======================================"
        echo "1. Start Monitoring Daemon"
        echo "2. Stop Monitoring Daemon"
        echo "3. View Real-time Stats"
        echo "4. Generate Daily Reports"
        echo "5. Check Alerts Immediately"
        echo "6. View Alert History"
        echo "7. Configure Alert Thresholds"
        echo "8. Exit"
        echo "======================================"
        read -p "Select an option [1-8]: " choice

        case $choice in
            1) run_daemon ;;
            2) stop_daemon ;;
            3) view_realtime_stats ;;
            4) generate_reports ;;
            5) check_alerts ;;
            6) view_alert_history ;;
            7) edit_config ;;
            8) echo "Goodbye!"; exit 0 ;;
            *) echo "Invalid option. Please try again." ;;
        esac
    done
}

case "$1" in
    --daemon)
        run_daemon
        ;;
    --report)
        generate_reports
        ;;
    --alert)
        check_alerts
        ;;
    --config)
        edit_config
        ;;
    *)
        interactive_menu
        ;;
esac
