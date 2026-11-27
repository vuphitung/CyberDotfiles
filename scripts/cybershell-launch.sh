#!/usr/bin/env bash
# CyberShell — Liquid Frame Launcher & Reloader
# Usage:
#   bash scripts/cybershell-launch.sh            # Start CyberShell (skip if already running)
#   bash scripts/cybershell-launch.sh --restart  # Cleanly restart CyberShell

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SHELL_QML="$HOME/.config/quickshell/shell.qml"
LOG_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/cybershell"
LOG_FILE="$LOG_DIR/cybershell.log"
mkdir -p "$LOG_DIR"

RESTART=0
[[ "${1:-}" == "--restart" || "${1:-}" == "-r" ]] && RESTART=1

if ! command -v qs >/dev/null 2>&1; then
    echo "❌ Chưa cài đặt 'quickshell' (lệnh qs). Cài bằng: yay -S quickshell (hoặc paru -S quickshell)" >&2
    exit 1
fi

if [[ "$RESTART" -eq 1 ]]; then
    pkill -f "quickshell.*shell\.qml" >/dev/null 2>&1 || true
    pkill -f "qs.*shell\.qml" >/dev/null 2>&1 || true
    sleep 0.25
elif pgrep -f "shell\.qml" >/dev/null 2>&1; then
    echo "ℹ️ CyberShell đang chạy sẵn. Dùng --restart để khởi động lại."
    exit 0
fi

# Low-overhead GPU render loop for Intel iGPUs (HD 520+) and Wayland
export QSG_RENDER_LOOP="${QSG_RENDER_LOOP:-basic}"
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-wayland}"
export CYBERSHELL_EXCLUSIVE="${CYBERSHELL_EXCLUSIVE:-1}"

setsid qs -p "$SHELL_QML" 9>&- >>"$LOG_FILE" 2>&1 < /dev/null &
sleep 0.4

if pgrep -f "shell\.qml" >/dev/null 2>&1; then
    echo "✅ CyberShell đã khởi chạy (log: $LOG_FILE)"
else
    echo "❌ CyberShell không khởi động được. Xem log: $LOG_FILE" >&2
    exit 1
fi
