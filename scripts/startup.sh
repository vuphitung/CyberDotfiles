#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════════════╗
# ║   CYBERDOTFILES — SESSION STARTUP ORCHESTRATOR (scripts/startup.sh)     ║
# ║   Hyprland 0.57+ Lua Native · CyberShell Liquid Frame (Quickshell)      ║
# ╚══════════════════════════════════════════════════════════════════════════╝

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/cyberdotfiles"
LOG_FILE="$LOG_DIR/startup.log"
LOCK_FILE="$LOG_DIR/startup.lock"

mkdir -p "$LOG_DIR" "$HOME/Pictures/Screenshots" "$HOME/Pictures/Wallpapers"

exec 9>"$LOCK_FILE"
if ! flock -n 9; then
    exit 0
fi

log_msg() {
    printf '[%s] %s\n' "$(date +'%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG_FILE"
}

spawn_once() {
    local proc_match="$1"
    shift
    local bin="$1"
    if ! command -v "$bin" >/dev/null 2>&1; then
        log_msg "SKIP: '$bin' not installed."
        return 0
    fi
    if pgrep -x "$proc_match" >/dev/null 2>&1; then
        log_msg "OK: '$proc_match' already running."
        return 0
    fi
    log_msg "START: $*"
    setsid "$@" 9>&- >>"$LOG_FILE" 2>&1 < /dev/null &
}

log_msg "================ CYBERDOTFILES SESSION START ================"

# 1. Sync Wayland / IME environment to D-Bus & systemd user session
if command -v dbus-update-activation-environment >/dev/null 2>&1; then
    dbus-update-activation-environment --systemd \
        WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP \
        HYPRLAND_INSTANCE_SIGNATURE XCURSOR_THEME XCURSOR_SIZE \
        HYPRCURSOR_THEME HYPRCURSOR_SIZE XMODIFIERS QT_IM_MODULE GTK_IM_MODULE SDL_IM_MODULE \
        >>"$LOG_FILE" 2>&1 || true
fi

# 2. Polkit authentication agent
if systemctl --user list-unit-files hyprpolkitagent.service >/dev/null 2>&1; then
    systemctl --user start hyprpolkitagent.service >>"$LOG_FILE" 2>&1 || true
elif [ -x /usr/lib/hyprpolkitagent/hyprpolkitagent ]; then
    spawn_once "hyprpolkitagent" /usr/lib/hyprpolkitagent/hyprpolkitagent
elif command -v hyprpolkitagent >/dev/null 2>&1; then
    spawn_once "hyprpolkitagent" hyprpolkitagent
fi

# 3. Wallpaper daemon (awww / swww) + restore last wallpaper
if command -v awww-daemon >/dev/null 2>&1; then
    spawn_once "awww-daemon" awww-daemon
elif command -v swww-daemon >/dev/null 2>&1; then
    spawn_once "swww-daemon" swww-daemon
fi
if [ -x "$SCRIPT_DIR/cybershell-wallpaper.sh" ]; then
    bash "$SCRIPT_DIR/cybershell-wallpaper.sh" restore 9>&- >>"$LOG_FILE" 2>&1 &
fi

# 4. Launch CyberShell Liquid Frame (Quickshell — replaces Waybar, Rofi, SwayNC, Wlogout)
if [ -x "$SCRIPT_DIR/cybershell-launch.sh" ]; then
    log_msg "START: CyberShell Liquid Frame"
    bash "$SCRIPT_DIR/cybershell-launch.sh" 9>&- >>"$LOG_FILE" 2>&1 &
fi

# 5. Input Method (Fcitx5), Idle Daemon (Hypridle) & Clipboard Watcher
if command -v fcitx5 >/dev/null 2>&1 && ! pgrep -x "fcitx5" >/dev/null 2>&1; then
    fcitx5 -d 9>&- >>"$LOG_FILE" 2>&1 &
fi

spawn_once "hypridle" hypridle

if command -v wl-paste >/dev/null 2>&1 && command -v cliphist >/dev/null 2>&1; then
    if ! pgrep -f "wl-paste.*cliphist store" >/dev/null 2>&1; then
        setsid wl-paste --type text --watch cliphist store 9>&- >>"$LOG_FILE" 2>&1 < /dev/null &
        setsid wl-paste --type image --watch cliphist store 9>&- >>"$LOG_FILE" 2>&1 < /dev/null &
    fi
fi

# 6. Automatic battery/power profile watcher
if [ -x "$SCRIPT_DIR/power-auto.sh" ] && ! pgrep -f "power-auto.sh" >/dev/null 2>&1; then
    setsid bash "$SCRIPT_DIR/power-auto.sh" 9>&- >>"$LOG_FILE" 2>&1 < /dev/null &
fi

log_msg "================ CYBERDOTFILES SESSION READY ================"
