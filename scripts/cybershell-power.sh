#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════════════╗
# ║   CYBERSHELL — UNIFIED 3-MODE POWER PROFILE SWITCHER (v8.1)             ║
# ║   Single Source of Truth: $XDG_STATE_HOME/cyber/power                   ║
# ║   Zero `hyprctl reload` — applies live via `hyprctl eval`               ║
# ╚══════════════════════════════════════════════════════════════════════════╝
# Usage:
#   bash scripts/cybershell-power.sh eco|balanced|full|auto|cycle
#   bash scripts/cybershell-power.sh --auto-apply eco|balanced|full   (internal for power-auto.sh)

set -u

RT_DIR="${XDG_RUNTIME_DIR:-/tmp}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/cyber"
mkdir -p "$STATE_DIR"

USER_PREF_FILE="$STATE_DIR/power"
PROFILE_FILE="$RT_DIR/cyber-power-profile"
LEGACY_MODE_FILE="$RT_DIR/cyber-mode"

AUTO_INTERNAL=0
if [ "${1:-}" = "--auto-apply" ]; then
    AUTO_INTERNAL=1
    shift
fi

REQ="${1:-cycle}"

if [ "$REQ" = "cycle" ]; then
    CUR="$(cat "$PROFILE_FILE" 2>/dev/null || echo balanced)"
    case "$CUR" in
        eco|lite)     REQ="balanced" ;;
        balanced)     REQ="full" ;;
        *)            REQ="eco" ;;
    esac
fi

if [ "$REQ" = "auto" ]; then
    printf 'auto\n' > "$USER_PREF_FILE"
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    [ -x "$SCRIPT_DIR/power-auto.sh" ] && bash "$SCRIPT_DIR/power-auto.sh" apply
    exit 0
fi

case "$REQ" in
    eco|lite|power-saver)
        PROFILE="eco"
        LEGACY="lite"
        PPD="power-saver"
        HYPR_ANIM="false"
        LABEL="Tiết kiệm pin (Eco)"
        ;;
    balanced)
        PROFILE="balanced"
        LEGACY="balanced"
        PPD="balanced"
        HYPR_ANIM="true"
        LABEL="Cân bằng (Balanced)"
        ;;
    full|performance)
        PROFILE="full"
        LEGACY="full"
        PPD="performance"
        HYPR_ANIM="true"
        LABEL="Hiệu năng tối đa (Full)"
        ;;
    *)
        echo "Usage: $0 eco|balanced|full|auto|cycle" >&2
        exit 2
        ;;
esac

# Record explicit user choice so power-auto.sh NEVER overwrites it
if [ "$AUTO_INTERNAL" -eq 0 ]; then
    printf '%s\n' "$PROFILE" > "$USER_PREF_FILE"
fi

printf '%s\n' "$PROFILE" > "$PROFILE_FILE"
printf '%s\n' "$LEGACY"  > "$LEGACY_MODE_FILE"

# 1. Apply live to Hyprland 0.57+ Lua runtime (NO `hyprctl reload` stutter!)
if command -v hyprctl >/dev/null 2>&1 && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl eval "hl.config({ animations = { enabled = $HYPR_ANIM }, decoration = { blur = { enabled = false }, shadow = { enabled = false } } })" >/dev/null 2>&1 || true
fi

# 2. Sync power-profiles-daemon / tlp-pd if installed
if command -v powerprofilesctl >/dev/null 2>&1; then
    powerprofilesctl set "$PPD" >/dev/null 2>&1 || true
fi

# 3. Clean short notification
if command -v notify-send >/dev/null 2>&1; then
    notify-send -u low -t 1800 "CyberShell Power" "$LABEL" >/dev/null 2>&1 || true
fi

printf '%s\n' "$PROFILE"
