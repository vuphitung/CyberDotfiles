pragma Singleton

import QtQuick

// CyberShell — Liquid Frame: Unified Liquid-Extrusion Spring Motion Tokens (v8.3)
// Inspired by pocket-dots' single-variable physical reveal & dual-axis spring morphing:
//   - Drawers extrude solidly FROM the frame edge (clip: true, 100% opaque shell) via a
//     continuous 0..1 `reveal` SpringAnimation so they NEVER pop in or fade away prematurely.
//   - Switching Wi-Fi / Bluetooth / Battery / Tray morphs width & height smoothly in-place.
QtObject {
    id: root

    property bool liteMode: true
    property bool reducedMotion: false

    readonly property bool animationsEnabled: !reducedMotion

    // ── Legacy / Bézier Durations ────────────────────────────────────────────
    readonly property int hoverDuration:     reducedMotion ? 0 : (liteMode ? 80  : 110)
    readonly property int workspaceDuration: reducedMotion ? 0 : (liteMode ? 140 : 180)
    readonly property int drawerEnter:       reducedMotion ? 0 : (liteMode ? 320 : 360)
    readonly property int drawerExit:        reducedMotion ? 0 : (liteMode ? 320 : 360)
    readonly property int highlightMove:     reducedMotion ? 0 : (liteMode ? 160 : 200)

    readonly property int easeOut:      Easing.OutCubic
    readonly property int easeOutCubic: Easing.OutCubic
    readonly property int easeIn:       Easing.InCubic

    // ── Unified Physics-Spring Constants (tuned for visible silky 60fps glide) ─
    // Tight: width morph, crisp indicators — arrives decisively with minimal overshoot
    readonly property real sprTight: 5.0
    readonly property real dmpTight: 0.58

    // Panel extrusion (0..1 reveal): lush, tactile glide out from the frame & smooth pull back in
    readonly property real sprPanel: 3.1
    readonly property real dmpPanel: 0.48

    // Loose: organic height morph between Wi-Fi / Bluetooth / Battery / Tray
    readonly property real sprLoose: 3.2
    readonly property real dmpLoose: 0.42

    // Clean stop thresholds so GPU idles at 0% immediately upon rest
    readonly property real eppPx:    0.25
    readonly property real eppScale: 0.002

    // ── Staggered Content Cross-Fade (used inside morphing LeftFlyout) ───────
    readonly property int  contentOut:       reducedMotion ? 0 : 95
    readonly property int  contentStagger:   reducedMotion ? 0 : 85
    readonly property int  contentIn:        reducedMotion ? 0 : 175
    readonly property real contentTravel:    18
    readonly property real contentScaleFrom: 0.965
}
