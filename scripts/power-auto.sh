#!/usr/bin/env bash
# CyberDotfiles v8.1 — Non-Intrusive Battery Auto-Power Watcher
# Respects user's manual choice in $XDG_STATE_HOME/cyber/power!
# Only auto-switches between eco (<=30% discharging) and balanced when preference is "auto".
# NEVER runs `hyprctl reload` — delegates live updates to `cybershell-power.sh --auto-apply`.

set -u

LOW=30
BACK=35
RT="${XDG_RUNTIME_DIR:-/tmp}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/cyber"
USER_PREF="$STATE_DIR/power"
PROFILE_FILE="$RT/cyber-power-profile"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$STATE_DIR"

apply() {
    local pref="auto"
    [ -r "$USER_PREF" ] && pref="$(tr -d '[:space:]' < "$USER_PREF" 2>/dev/null || echo auto)"

    # If user explicitly picked eco / balanced / full, NEVER overwrite their choice!
    if [ "$pref" = "eco" ] || [ "$pref" = "balanced" ] || [ "$pref" = "full" ]; then
        local cur="$(cat "$PROFILE_FILE" 2>/dev/null || echo "")"
        if [ "$cur" != "$pref" ]; then
            bash "$SCRIPT_DIR/cybershell-power.sh" --auto-apply "$pref" >/dev/null 2>&1 || true
        fi
        return 0
    fi

    # Auto policy based on battery state
    local st="Unknown" cap=100 cur target="balanced" b
    for b in /sys/class/power_supply/BAT*; do
        if [ -r "$b/capacity" ]; then
            st="$(<"$b/status")"
            cap="$(<"$b/capacity")"
            break
        fi
    done

    cur="$(cat "$PROFILE_FILE" 2>/dev/null || echo balanced)"
    if [ "$st" = "Discharging" ]; then
        if [ "$cap" -le "$LOW" ] || { [ "$cur" = "eco" ] && [ "$cap" -lt "$BACK" ]; }; then
            target="eco"
        fi
    fi

    [ "$target" = "$cur" ] && return 0
    bash "$SCRIPT_DIR/cybershell-power.sh" --auto-apply "$target" >/dev/null 2>&1 || true
}

case "${1:-daemon}" in
    apply)
        apply
        ;;
    toggle)
        bash "$SCRIPT_DIR/cybershell-power.sh" cycle
        ;;
    daemon)
        exec 7>"$RT/cyber_power_auto.lock"
        flock -n 7 || exit 0
        apply
        while true; do
            read -r -t 60 _ <&3 || true
            sleep 1
            apply
        done 3< <(stdbuf -oL udevadm monitor -u -s power_supply 2>/dev/null 7>&-)
        ;;
esac
