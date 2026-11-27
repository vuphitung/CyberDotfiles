import QtQuick
import Quickshell
import Quickshell.Wayland
import "../core"

// CyberShell — "ANAMORPHIC CINEMA" Pure-GPU Viewfinder Screenshot Overlay (v9.5)
// ARRI / Leica Cinema Monitor aesthetic · 100% pure GPU Rectangles/Text -> locked 60fps on Intel HD 520:
//   - Cinema HUD: Live X/Y optical telemetry + pulsing REC dot + anamorphic top/bottom framing hairlines
//   - Aiming: Dual counter-rotating aperture iris + horizontal anamorphic lens flare gleam + cardinal ticks
//   - Framing: Crystal-clear viewfinder + Rule-of-Thirds grid + center focus cross + 4 spring Leica brackets
//              + live Resolution & Aspect Ratio cinema stamp (16:9 / 21:9 / 4:3 / 1:1)
//   - Release: Tactile 105ms anamorphic shutter flash + bracket lock-in -> clean zero-artifact PNG capture
PanelWindow {
    id: shotWin

    required property ShellScreen targetScreen
    property bool open: false

    signal closeRequested()
    signal closedFinished()

    screen: targetScreen
    visible: true

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "cybershell-screenshot"

    readonly property color lensAccent: "#c4b5fd"
    readonly property color lensCyan: "#67e8f9"
    readonly property color lensCore: "#f8fafc"
    readonly property color veilColor: "#8c060810"

    property bool _entered: false
    property bool _dragging: false
    property bool _capturing: false
    property bool _shutterFlash: false

    property real startX: width * 0.5
    property real startY: height * 0.5
    property real curX: width * 0.5
    property real curY: height * 0.5

    readonly property real targetX: _dragging ? Math.min(startX, curX) : curX
    readonly property real targetY: _dragging ? Math.min(startY, curY) : curY
    readonly property real targetW: _dragging ? Math.abs(curX - startX) : 0
    readonly property real targetH: _dragging ? Math.abs(curY - startY) : 0

    // Soft liquid spring coordinates (pure GPU property animation — <1% CPU!)
    property real bx: targetX
    property real by: targetY
    property real bw: targetW
    property real bh: targetH

    Behavior on bx { enabled: MotionTokens.animationsEnabled; SpringAnimation { spring: 5.8; damping: 0.54; epsilon: 0.25 } }
    Behavior on by { enabled: MotionTokens.animationsEnabled; SpringAnimation { spring: 5.8; damping: 0.54; epsilon: 0.25 } }
    Behavior on bw { enabled: MotionTokens.animationsEnabled; SpringAnimation { spring: 5.0; damping: 0.46; epsilon: 0.25 } }
    Behavior on bh { enabled: MotionTokens.animationsEnabled; SpringAnimation { spring: 5.0; damping: 0.46; epsilon: 0.25 } }

    readonly property real x1: Math.max(0, Math.min(width, bx))
    readonly property real y1: Math.max(0, Math.min(height, by))
    readonly property real x2: Math.max(x1, Math.min(width, bx + bw))
    readonly property real y2: Math.max(y1, Math.min(height, by + bh))
    readonly property real boxW: x2 - x1
    readonly property real boxH: y2 - y1
    readonly property bool hasBox: _dragging && (boxW > 6 || boxH > 6)

    function formatAspect(w, h) {
        if (w < 8 || h < 8) return "";
        var r = w / h;
        if (Math.abs(r - 16 / 9) < 0.08) return "16:9";
        if (Math.abs(r - 21 / 9) < 0.12) return "21:9";
        if (Math.abs(r - 16 / 10) < 0.07) return "16:10";
        if (Math.abs(r - 4 / 3) < 0.07) return "4:3";
        if (Math.abs(r - 1.0) < 0.06) return "1:1";
        return r.toFixed(2) + ":1";
    }

    function pad4(n) {
        var s = String(Math.max(0, Math.round(n)));
        while (s.length < 4) s = "0" + s;
        return s;
    }

    property string _pendingGeo: ""

    Component.onCompleted: {
        keyCatcher.forceActiveFocus();
        enterKick.start();
    }

    onOpenChanged: {
        if (!open && !_capturing) {
            _entered = false;
            closeTimer.restart();
        }
    }

    Timer {
        id: enterKick
        interval: 16
        repeat: false
        onTriggered: shotWin._entered = true
    }

    Timer {
        id: closeTimer
        interval: MotionTokens.animationsEnabled ? 160 : 0
        repeat: false
        onTriggered: shotWin.closedFinished()
    }

    Timer {
        id: shutterTimer
        interval: MotionTokens.animationsEnabled ? 105 : 0
        repeat: false
        onTriggered: {
            shotWin._shutterFlash = false;
            shotWin.visible = false;
            shotWin.closeRequested();
            captureDelay.restart();
        }
    }

    Timer {
        id: captureDelay
        interval: 55
        repeat: false
        onTriggered: {
            if (shotWin._pendingGeo.length > 0) {
                var home = Quickshell.env("HOME") || "";
                Quickshell.execDetached([
                    "bash",
                    home + "/CyberDotfiles/scripts/screenshot.sh",
                    "region",
                    shotWin._pendingGeo
                ]);
            }
            shotWin.closedFinished();
        }
    }

    function commitCapture() {
        var rx = Math.round(targetX);
        var ry = Math.round(targetY);
        var rw = Math.round(targetW);
        var rh = Math.round(targetH);
        if (rw < 8 || rh < 8) {
            _dragging = false;
            return;
        }
        var monX = (targetScreen && typeof targetScreen.x === "number") ? targetScreen.x : 0;
        var monY = (targetScreen && typeof targetScreen.y === "number") ? targetScreen.y : 0;
        _pendingGeo = Math.round(monX + rx) + "," + Math.round(monY + ry) + " " + rw + "x" + rh;
        _capturing = true;
        _shutterFlash = true;
        shutterTimer.restart();
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        opacity: shotWin._entered ? 1.0 : 0.0
        Behavior on opacity {
            enabled: MotionTokens.animationsEnabled
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        Keys.onEscapePressed: shotWin.closeRequested()

        // ── 1. DARKROOM FOUR-VEIL MASK (Crystal clear inside viewfinder) ─────
        Rectangle { x: 0; y: 0; width: parent.width; height: shotWin.y1; color: shotWin.veilColor }
        Rectangle { x: 0; y: shotWin.y2; width: parent.width; height: Math.max(0, parent.height - shotWin.y2); color: shotWin.veilColor }
        Rectangle { x: 0; y: shotWin.y1; width: shotWin.x1; height: shotWin.boxH; color: shotWin.veilColor }
        Rectangle { x: shotWin.x2; y: shotWin.y1; width: Math.max(0, parent.width - shotWin.x2); height: shotWin.boxH; color: shotWin.veilColor }

        // ── 2. ANAMORPHIC CINEMA MONITOR EDGE HUD (TOP & BOTTOM FRAMING) ─────
        Item {
            anchors.fill: parent
            opacity: shotWin._entered ? 0.85 : 0.0
            Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            // Top cinema framing hairline
            Rectangle {
                anchors.top: parent.top
                anchors.topMargin: 20
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 32
                anchors.rightMargin: 32
                height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#00c4b5fd" }
                    GradientStop { position: 0.15; color: "#36c4b5fd" }
                    GradientStop { position: 0.85; color: "#3667e8f9" }
                    GradientStop { position: 1.0; color: "#0067e8f9" }
                }
            }

            // Bottom cinema framing hairline
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 20
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 32
                anchors.rightMargin: 32
                height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#0067e8f9" }
                    GradientStop { position: 0.15; color: "#3067e8f9" }
                    GradientStop { position: 0.85; color: "#30c4b5fd" }
                    GradientStop { position: 1.0; color: "#00c4b5fd" }
                }
            }

            // Top-left ARRI/Leica Optics Signature
            Row {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.topMargin: 28
                anchors.leftMargin: 36
                spacing: 8

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7; height: 7; radius: 4
                    color: shotWin._dragging ? "#fb7185" : shotWin.lensCyan
                    Behavior on color { ColorAnimation { duration: 150 } }
                    SequentialAnimation on opacity {
                        running: MotionTokens.animationsEnabled && shotWin.open
                        loops: Animation.Infinite
                        NumberAnimation { from: 1.0; to: 0.25; duration: 750; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.25; to: 1.0; duration: 750; easing.type: Easing.InOutSine }
                    }
                }

                Text {
                    text: shotWin._dragging ? "FRAMING · RAW" : "OPTICS · STANDBY"
                    font.family: DesignTokens.fontMono
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    font.letterSpacing: 2.2
                    color: "#cbd5e1"
                }
            }

            // Top-right Live Optical Coordinates
            Text {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 28
                anchors.rightMargin: 36
                text: "X " + shotWin.pad4(shotWin.curX) + "  ·  Y " + shotWin.pad4(shotWin.curY)
                font.family: DesignTokens.fontMono
                font.pixelSize: 10
                font.letterSpacing: 1.8
                color: "#94a3b8"
            }
        }

        // ── 3. AIMING MODE: DUAL-RING ANAMORPHIC LENS + HORIZONTAL FLARE ─────
        Item {
            anchors.fill: parent
            opacity: shotWin.hasBox ? 0.0 : 1.0
            visible: opacity > 0.01
            Behavior on opacity {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            // Horizontal optical axis hairline
            Rectangle {
                y: shotWin.y1
                x: shotWin.x1 - 260
                width: 520
                height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#0067e8f9" }
                    GradientStop { position: 0.5; color: "#44f8fafc" }
                    GradientStop { position: 1.0; color: "#0067e8f9" }
                }
            }

            // Vertical optical axis hairline
            Rectangle {
                x: shotWin.x1
                y: shotWin.y1 - 220
                width: 1
                height: 440
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#00c4b5fd" }
                    GradientStop { position: 0.5; color: "#3ef8fafc" }
                    GradientStop { position: 1.0; color: "#00c4b5fd" }
                }
            }

            // Signature Horizontal Anamorphic Cinema Lens Flare Streak
            Rectangle {
                y: shotWin.y1 - 1
                x: shotWin.x1 - 92
                width: 184
                height: 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#0067e8f9" }
                    GradientStop { position: 0.35; color: "#5567e8f9" }
                    GradientStop { position: 0.50; color: "#ccf8fafc" }
                    GradientStop { position: 0.65; color: "#55c4b5fd" }
                    GradientStop { position: 1.0; color: "#00c4b5fd" }
                }
            }

            // Dual-Ring Floating Cinema Aperture Reticle
            Item {
                x: shotWin.x1 - 32
                y: shotWin.y1 - 32
                width: 64
                height: 64

                // Outer luminous optical ring
                Rectangle {
                    anchors.fill: parent
                    radius: 32
                    color: "#12c4b5fd"
                    border.width: 1.2
                    border.color: "#77c4b5fd"
                    antialiasing: true
                }

                // 4 Cardinal Precision Tick Notches (N/S/E/W)
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -4; width: 1.5; height: 8; color: shotWin.lensCyan }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 4; width: 1.5; height: 8; color: shotWin.lensCyan }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; x: -4; width: 8; height: 1.5; color: shotWin.lensAccent }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; x: parent.width - 4; width: 8; height: 1.5; color: shotWin.lensAccent }

                // Outer rotating aperture diamond
                Rectangle {
                    anchors.centerIn: parent
                    width: 30; height: 30; radius: 7
                    color: "transparent"
                    border.width: 1.2
                    border.color: "#aa67e8f9"
                    antialiasing: true

                    RotationAnimation on rotation {
                        running: MotionTokens.animationsEnabled && shotWin.open && !shotWin.hasBox
                        from: 0; to: 360; duration: 11000; loops: Animation.Infinite
                    }
                }

                // Inner counter-rotating pearl diamond
                Rectangle {
                    anchors.centerIn: parent
                    width: 16; height: 16; radius: 4
                    color: "transparent"
                    border.width: 1.2
                    border.color: "#ddf8fafc"
                    antialiasing: true

                    RotationAnimation on rotation {
                        running: MotionTokens.animationsEnabled && shotWin.open && !shotWin.hasBox
                        from: 45; to: -315; duration: 7500; loops: Animation.Infinite
                    }
                }

                // Optical center pinpoint
                Rectangle {
                    anchors.centerIn: parent
                    width: 4; height: 4; radius: 2
                    color: shotWin.lensCore
                }
            }
        }

        // ── 4. CINEMA VIEWFINDER: GLOW AURA + 3x3 GRID + FOCUS CROSS + LEICA L-BRACKETS
        Item {
            id: viewfinder
            x: shotWin.x1
            y: shotWin.y1
            width: shotWin.boxW
            height: shotWin.boxH
            opacity: shotWin.hasBox ? 1.0 : 0.0
            visible: opacity > 0.01
            Behavior on opacity {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }

            // Soft outer cinema glow halo
            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                color: "transparent"
                border.width: 3
                border.color: shotWin._shutterFlash ? "#88f8fafc" : "#2467e8f9"
                Behavior on border.color { ColorAnimation { duration: 80 } }
            }

            // Main viewfinder frame + shutter flash wash
            Rectangle {
                anchors.fill: parent
                color: shotWin._shutterFlash ? "#52ffffff" : "transparent"
                border.width: 1
                border.color: shotWin._shutterFlash ? "#ffffff" : "#66c4b5fd"
                Behavior on color { ColorAnimation { duration: 75 } }
            }

            // Anamorphic horizontal light-streak bloom during shutter release!
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                height: shotWin._shutterFlash ? 6 : 0
                opacity: shotWin._shutterFlash ? 0.95 : 0.0
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#0067e8f9" }
                    GradientStop { position: 0.5; color: "#ffffffff" }
                    GradientStop { position: 1.0; color: "#00c4b5fd" }
                }
                Behavior on height { NumberAnimation { duration: 85; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 85 } }
            }

            // Rule-of-Thirds photography composition grid + center optical focus cross
            Item {
                anchors.fill: parent
                opacity: (viewfinder.width > 96 && viewfinder.height > 72) ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 160 } }

                Rectangle { x: parent.width / 3;     y: 0; width: 1; height: parent.height; color: "#1cffffff" }
                Rectangle { x: parent.width * 2 / 3; y: 0; width: 1; height: parent.height; color: "#1cffffff" }
                Rectangle { x: 0; y: parent.height / 3;     width: parent.width; height: 1; color: "#1cffffff" }
                Rectangle { x: 0; y: parent.height * 2 / 3; width: parent.width; height: 1; color: "#1cffffff" }

                // Center cinema focus crosshair (+)
                Rectangle { anchors.centerIn: parent; width: 18; height: 1; color: "#5567e8f9" }
                Rectangle { anchors.centerIn: parent; width: 1; height: 18; color: "#5567e8f9" }
                Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: "#88f8fafc" }

                // Subtle top & bottom framing center ticks
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 0; width: 1; height: 7; color: "#66f8fafc" }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 7; width: 1; height: 7; color: "#66f8fafc" }
            }

            // 4 Sculptural Cinema Corner L-Brackets (non-readonly property so Behavior works cleanly!)
            readonly property real brkLen: Math.min(26, Math.max(9, Math.min(width, height) * 0.25))
            property real brkPad: shotWin._shutterFlash ? 3 : -5

            Behavior on brkPad {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
            }

            // Top-Left L
            Rectangle { x: viewfinder.brkPad; y: viewfinder.brkPad; width: viewfinder.brkLen; height: 2.5; radius: 1.5; color: shotWin.lensCore }
            Rectangle { x: viewfinder.brkPad; y: viewfinder.brkPad; width: 2.5; height: viewfinder.brkLen; radius: 1.5; color: shotWin.lensCore }
            // Top-Right L
            Rectangle { x: viewfinder.width - viewfinder.brkPad - viewfinder.brkLen; y: viewfinder.brkPad; width: viewfinder.brkLen; height: 2.5; radius: 1.5; color: shotWin.lensCore }
            Rectangle { x: viewfinder.width - viewfinder.brkPad - 2.5; y: viewfinder.brkPad; width: 2.5; height: viewfinder.brkLen; radius: 1.5; color: shotWin.lensCore }
            // Bottom-Left L
            Rectangle { x: viewfinder.brkPad; y: viewfinder.height - viewfinder.brkPad - 2.5; width: viewfinder.brkLen; height: 2.5; radius: 1.5; color: shotWin.lensCore }
            Rectangle { x: viewfinder.brkPad; y: viewfinder.height - viewfinder.brkPad - viewfinder.brkLen; width: 2.5; height: viewfinder.brkLen; radius: 1.5; color: shotWin.lensCore }
            // Bottom-Right L
            Rectangle { x: viewfinder.width - viewfinder.brkPad - viewfinder.brkLen; y: viewfinder.height - viewfinder.brkPad - 2.5; width: viewfinder.brkLen; height: 2.5; radius: 1.5; color: shotWin.lensCore }
            Rectangle { x: viewfinder.width - viewfinder.brkPad - 2.5; y: viewfinder.height - viewfinder.brkPad - viewfinder.brkLen; width: 2.5; height: viewfinder.brkLen; radius: 1.5; color: shotWin.lensCore }
        }

        // Cinema Resolution + Aspect Ratio Stamp tucked cleanly below bottom-right bracket
        Row {
            visible: shotWin.hasBox && shotWin.targetW >= 16 && shotWin.targetH >= 16
            x: Math.max(14, Math.min(parent.width - implicitWidth - 14, shotWin.x2 - implicitWidth))
            y: (shotWin.y2 + 28 < parent.height) ? (shotWin.y2 + 12) : (shotWin.y1 - 24)
            spacing: 8

            Text {
                text: Math.round(shotWin.targetW) + " × " + Math.round(shotWin.targetH)
                font.family: DesignTokens.fontMono
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: shotWin.lensCore
            }
            Text {
                text: shotWin.formatAspect(shotWin.targetW, shotWin.targetH)
                font.family: DesignTokens.fontMono
                font.pixelSize: 10
                font.weight: Font.Medium
                color: shotWin.lensCyan
                anchors.baseline: parent.children[0].baseline
            }
        }

        // ── 5. POINTER INTERACTION ───────────────────────────────────────────
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.BlankCursor

            onPositionChanged: function(mouse) {
                shotWin.curX = mouse.x;
                shotWin.curY = mouse.y;
                if (!shotWin._dragging) {
                    shotWin.startX = mouse.x;
                    shotWin.startY = mouse.y;
                }
            }

            onPressed: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                    shotWin.closeRequested();
                    return;
                }
                shotWin._dragging = true;
                shotWin.startX = mouse.x;
                shotWin.startY = mouse.y;
                shotWin.curX = mouse.x;
                shotWin.curY = mouse.y;
            }

            onReleased: function(mouse) {
                if (mouse.button === Qt.LeftButton && shotWin._dragging) {
                    shotWin.curX = mouse.x;
                    shotWin.curY = mouse.y;
                    shotWin.commitCapture();
                }
            }
        }
    }
}
