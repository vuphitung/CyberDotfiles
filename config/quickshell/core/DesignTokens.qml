pragma Singleton

import QtQuick

// CyberShell — Liquid Frame: Dual Curated Palettes (Phase 2.7)
//   - Dark ("midnight-sakura"): Cosmic Obsidian + Luminous Lavender (#a78bfa) + Neon Sakura (#f472b6)
//   - Light ("warm-ivory"): Warm Cream (#f5efe6) + Deep Sakura Crimson (#a63a4b) + Rosewood (#734b47)
QtObject {
    id: root

    property string skin: "midnight-sakura"
    readonly property bool isLight: skin === "warm-ivory"

    // ── Geometry (logical px, multiples of 4px -> exact integers at 1.25x) ───
    readonly property int leftBarWidth: 48
    readonly property int frameThickness: 8
    readonly property int viewportRadius: 20
    readonly property int panelRadius: 20
    readonly property int junctionRadius: 20
    readonly property int cardRadius: 16
    readonly property int pillRadius: 12
    readonly property int buttonSize: 38
    readonly property int spacingSm: 6
    readonly property int spacingMd: 10
    readonly property int spacingLg: 16

    readonly property int wsCapsuleWidth: 26
    readonly property int wsActiveHeight: 24
    readonly property int wsInactiveHeight: 10
    readonly property int wsDotSize: 6
    readonly property int wsSpacing: 8

    readonly property int compactHeightThreshold: 760

    // ── Typography ───────────────────────────────────────────────────────────
    readonly property string fontUi: "Inter"
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property int fontSizeXs: 10
    readonly property int fontSizeSm: 12
    readonly property int fontSizeMd: 13
    readonly property int fontSizeLg: 15
    readonly property int fontSizeXl: 22

    // ── Curated Surface & Semantic Colors ────────────────────────────────────
    readonly property color frame:          isLight ? "#f5efe6" : "#0f1018"
    readonly property color surface:        isLight ? "#faf6f0" : "#141622"
    readonly property color surfaceCard:    isLight ? "#eae1d4" : "#1b1e2e"
    readonly property color surfaceRaised:  isLight ? "#dfd4c4" : "#25293e"
    readonly property color surfaceHover:   isLight ? "#d5c7b4" : "#2f344f"
    readonly property color scrim:          isLight ? "#40181820" : "#66000000"

    readonly property color primary:        isLight ? "#a63a4b" : "#a78bfa"
    readonly property color textOnPrimary:  isLight ? "#ffffff" : "#0f1018"
    readonly property color primarySoft:    isLight ? "#28a63a4b" : "#2ea78bfa"

    readonly property color accent:         isLight ? "#6347a6" : "#f472b6"
    readonly property color accentFill:     isLight ? "#dfd3fa" : "#ddd6fe"
    readonly property color textOnAccent:   isLight ? "#1b142c" : "#12101f"
    readonly property color accentSoft:     isLight ? "#266347a6" : "#2ef472b6"

    // Harmonious slider knob color (deep burgundy on Light, deep violet on Dark — never harsh black)
    readonly property color sliderKnob:     isLight ? "#7a2333" : "#4c3575"
    readonly property color sliderKnobIcon: "#ffffff"

    readonly property color textPrimary:    isLight ? "#3d2b29" : "#f3f4fa"
    readonly property color textSecondary:  isLight ? "#6e5653" : "#a6adc8"
    readonly property color textMuted:      isLight ? "#917a76" : "#717896"
    readonly property color iconWarm:       isLight ? "#734b47" : "#cdd6f4"
    readonly property color outlineSubtle:  isLight ? "#223d2b29" : "#26ffffff"

    readonly property color success:        isLight ? "#1f8f47" : "#4ade80"
    readonly property color warning:        "#fbbf24"
    readonly property color danger:         isLight ? "#c92a2a" : "#fb7185"

    function toggleSkin() {
        skin = (skin === "midnight-sakura") ? "warm-ivory" : "midnight-sakura";
    }
}
