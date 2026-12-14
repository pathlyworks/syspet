#!/usr/bin/env bash
# SysPet without Docker: runs the same three scripts as plain background processes
# and serves the web page with Python's built-in web server.
#
#   ./syspet.sh start     start collector, brain, guard dog and the web page
#   ./syspet.sh stop      stop all of them
#   ./syspet.sh status    show what is running
#   ./syspet.sh logs      follow the screen output (alerts) of all parts; Ctrl+C to leave
#   ./syspet.sh reset     stop and delete the history, alerts and baselines
#
# Needs: bash, gawk/awk, procps (ps), iproute2 (ss), python3. All are in Ubuntu/WSL.
# The project sheet still asks for `docker compose up` in the demo: this is an extra way to run it.

set -u
cd "$(dirname "$0")"
RUN=run                    # pid files and logs
DATA=web/data              # the web server serves web/, so the page finds data/ next to it
PORT=${PORT:-8080}

start() {
    if [ -s "$RUN/collector.pid" ] && kill -0 "$(cat "$RUN/collector.pid")" 2>/dev/null; then
        echo "SysPet is already running (./syspet.sh stop first)"; exit 1
    fi
    for cmd in awk ps ss python3; do
        command -v "$cmd" >/dev/null || { echo "missing: $cmd (sudo apt install -y gawk procps iproute2 python3)"; exit 1; }
    done
    mkdir -p "$RUN" "$DATA"
    # Load the same settings Docker uses, then change the paths for running directly on this machine.
    set -a; . ./syspet.conf; set +a
    export DATA_DIR="$PWD/$DATA" HOST_ROOT=/ AUTH_LOG=/var/log/auth.log
    export WATCH_FILES="/etc/passwd /etc/group /etc/hosts /etc/crontab"
    export IGNORE_PORTS="tcp:$PORT"
    bash collector/collect.sh > "$RUN/collector.log" 2>&1 & echo $! > "$RUN/collector.pid"
    sleep 1
    bash brain/brain.sh       > "$RUN/brain.log"     2>&1 & echo $! > "$RUN/brain.pid"
    bash guard/guard.sh       > "$RUN/guard.log"     2>&1 & echo $! > "$RUN/guard.pid"
    python3 -m http.server "$PORT" --directory web > "$RUN/web.log" 2>&1 & echo $! > "$RUN/web.pid"
    sleep 1
    status
    echo "Open http://localhost:$PORT   (alerts: ./syspet.sh logs, stop: ./syspet.sh stop)"
}

stop() {
    local p
    for p in web guard brain collector; do
        if [ -s "$RUN/$p.pid" ]; then
            kill "$(cat "$RUN/$p.pid")" 2>/dev/null && echo "stopped $p"
            rm -f "$RUN/$p.pid"
        fi
    done
}

status() {
    local p
    for p in collector brain guard web; do
        if [ -s "$RUN/$p.pid" ] && kill -0 "$(cat "$RUN/$p.pid")" 2>/dev/null; then
            echo "  $p: running (pid $(cat "$RUN/$p.pid"))"
        else
            echo "  $p: stopped"
        fi
    done
}

case "${1:-}" in
    start)  start ;;
    stop)   stop ;;
    status) status ;;
    logs)   tail -n 20 -f "$RUN"/collector.log "$RUN"/brain.log "$RUN"/guard.log ;;
    reset)  stop; rm -rf "$RUN" "$DATA"/*.json "$DATA"/*.log "$DATA"/*.csv "$DATA"/*.tmp "$DATA"/guard; echo "history deleted" ;;
    *)      echo "usage: ./syspet.sh start | stop | status | logs | reset"; exit 1 ;;
esac
