pragma Singleton

import QtQuick

// CyberShell — Centralized Material Symbols Rounded Icon Map
QtObject {
    id: root

    readonly property string fontFamily: "Material Symbols Rounded"

    // ── Navigation ───────────────────────────────────────────────────────────
    readonly property string launcher:      "apps"
    readonly property string dashboard:     "space_dashboard"
    readonly property string media:         "music_note"
    readonly property string performance:   "speed"
    readonly property string workspaces:    "workspaces"
    readonly property string calendar:      "calendar_month"
    readonly property string desktop:       "desktop_windows"

    // ── System & Connectivity ────────────────────────────────────────────────
    readonly property string wifiOn:        "wifi"
    readonly property string wifiOff:       "wifi_off"
    readonly property string wifiLock:      "wifi_lock"
    readonly property string btOn:          "bluetooth"
    readonly property string btConnected:   "bluetooth_connected"
    readonly property string btOff:         "bluetooth_disabled"
    readonly property string power:         "power_settings_new"
    readonly property string bolt:          "bolt"
    readonly property string settings:      "settings"
    readonly property string refresh:       "refresh"
    readonly property string lock:          "lock"

    // ── Power Profiles (3 modes + battery) ───────────────────────────────────
    readonly property string powerEco:      "energy_savings_leaf"
    readonly property string powerBalanced: "balance"
    readonly property string powerFull:     "rocket_launch"
    readonly property string batteryFull:   "battery_full"
    readonly property string batteryCharge: "battery_charging_full"

    // ── Volume & Brightness ──────────────────────────────────────────────────
    readonly property string volumeUp:      "volume_up"
    readonly property string volumeDown:    "volume_down"
    readonly property string volumeMute:    "volume_off"
    readonly property string brightnessHigh:"light_mode"
    readonly property string brightnessMid: "brightness_6"
    readonly property string brightnessLow: "brightness_4"

    // ── Hardware Telemetry ───────────────────────────────────────────────────
    readonly property string cpu:           "memory"
    readonly property string ram:           "sd_storage"
    readonly property string disk:          "hard_drive"
    readonly property string temp:          "device_thermostat"

    // ── Media Playback ───────────────────────────────────────────────────────
    readonly property string play:          "play_arrow"
    readonly property string pause:         "pause"
    readonly property string prev:          "skip_previous"
    readonly property string next:          "skip_next"

    // ── Notifications & Actions ──────────────────────────────────────────────
    readonly property string notifOn:       "notifications"
    readonly property string notifOff:      "notifications_off"
    readonly property string info:          "info"
    readonly property string search:        "search"
    readonly property string close:         "close"
    readonly property string expandMore:    "keyboard_arrow_down"
    readonly property string expandLess:    "keyboard_arrow_up"
    readonly property string deleteAll:     "clear_all"

    function brightnessIcon(pct) {
        if (pct >= 66) return brightnessHigh;
        if (pct >= 33) return brightnessMid;
        return brightnessLow;
    }

    function volumeIcon(pct, muted) {
        if (muted || pct <= 0) return volumeMute;
        if (pct < 50) return volumeDown;
        return volumeUp;
    }
}
