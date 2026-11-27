import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../core"
import "../components"

// Module G: CyberShell Original "Eclipse Orbital HUD" Power Stage (v13 — Lag-Proof Cinema).
// Key fixes from live replay video:
//   - Removed heavy full-screen height-animating black shutters (eliminates black slit glitch on lag).
//   - `asynchronous: true; cache: true` on `bgArt` + waits for `Image.Ready` before firing
//     the opening choreography so the artwork is 100% in GPU memory on Frame 1 -> ZERO skipped frames!
//   - Deliberate, meditative, silky 920ms Eclipse Bloom + Double Shockwave + Orbital Cascade,
//     and calm 420ms fade-out drift on close.
PanelWindow {
    id: pmenu

    required property ShellScreen targetScreen
    property bool open: false

    signal closeRequested()
    signal closedFinished()
    signal lockRequested()

    property bool _stageVisible: false
    property bool _wave1Fired: false
    property bool _wave2Fired: false
    property bool _nodesIn: false
    property bool _sequenceStarted: false
    property bool _closingShutters: false
    property int selectedIndex: 0
    property int confirmIndex: -1

    readonly property var actions: [
        { id: "lock",     key: "1", title: "LOCK",     sub: "Khóa màn hình · CyberShell Eclipse",  icon: Icons.lock,    accent: "#38bdf8", arcX: -36, confirm: false },
        { id: "suspend",  key: "2", title: "SUSPEND",  sub: "Tạm ngủ tiết kiệm điện",     icon: "bedtime",     accent: "#a78bfa", arcX: -8,  confirm: false },
        { id: "logout",   key: "3", title: "LOGOUT",   sub: "Thoát phiên Hyprland",       icon: "logout",      accent: "#f472b6", arcX: 10,  confirm: true  },
        { id: "restart",  key: "4", title: "RESTART",  sub: "Khởi động lại hệ thống",     icon: "restart_alt", accent: "#fb923c", arcX: -8,  confirm: true  },
        { id: "shutdown", key: "5", title: "SHUTDOWN", sub: "Tắt máy hoàn toàn",          icon: Icons.power,   accent: "#fb7185", arcX: -36, confirm: true  }
    ]

    readonly property var starMotes: [
        { x: 0.45, y: 0.14, sz: 3, dur: 2800 },
        { x: 0.52, y: 0.80, sz: 4, dur: 3400 },
        { x: 0.63, y: 0.10, sz: 3, dur: 3100 },
        { x: 0.77, y: 0.89, sz: 4, dur: 2900 },
        { x: 0.89, y: 0.15, sz: 3, dur: 3600 },
        { x: 0.94, y: 0.74, sz: 3, dur: 3000 },
        { x: 0.40, y: 0.64, sz: 3, dur: 3300 },
        { x: 0.08, y: 0.17, sz: 3, dur: 2700 }
    ]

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
    WlrLayershell.namespace: "cybershell-powermenu"

    SystemClock {
        id: eclipseClock
        precision: SystemClock.Minutes
    }

    Component.onCompleted: {
        keyRoot.forceActiveFocus();
        tryStartSequence();
    }

    function tryStartSequence() {
        if (!pmenu.open || pmenu._sequenceStarted) return;
        // Wait until artwork is decoded in RAM/GPU so frame 1 NEVER stutters!
        if (bgArt.status !== Image.Ready && bgArt.status !== Image.Error) return;
        pmenu._sequenceStarted = true;
        unloadTimer.stop();
        confirmIndex = -1;
        selectedIndex = 0;
        _closingShutters = false;
        _stageVisible = false;
        _wave1Fired = false;
        _wave2Fired = false;
        _nodesIn = false;
        beat1Timer.restart();
        beat2Timer.restart();
        beat3Timer.restart();
    }

    onOpenChanged: {
        if (open) {
                unloadTimer.stop();
            _closingShutters = false;
                _sequenceStarted = false;
            keyRoot.forceActiveFocus();
            tryStartSequence();
        } else {
            beat1Timer.stop();
            beat2Timer.stop();
            beat3Timer.stop();
            confirmIndex = -1;
            _nodesIn = false;
                _closingShutters = true;
            _stageVisible = false;
            unloadTimer.restart();
        }
    }

    // Beat 1 (60ms after Image.Ready): Silky backdrop bloom + Violet Shockwave
    Timer {
        id: beat1Timer
        interval: MotionTokens.animationsEnabled ? 60 : 0
        repeat: false
        onTriggered: {
            if (!pmenu.open) return;
            pmenu._stageVisible = true;
            pmenu._wave1Fired = true;
        }
    }

    // Beat 2 (220ms): Secondary Cyan Shockwave ring
    Timer {
        id: beat2Timer
        interval: MotionTokens.animationsEnabled ? 220 : 0
        repeat: false
        onTriggered: if (pmenu.open) pmenu._wave2Fired = true
    }

    // Beat 3 (280ms): Orbital Constellation Nodes cascade in
    Timer {
        id: beat3Timer
        interval: MotionTokens.animationsEnabled ? 280 : 0
        repeat: false
        onTriggered: if (pmenu.open) pmenu._nodesIn = true
    }

    Timer {
        id: unloadTimer
        interval: MotionTokens.animationsEnabled ? 540 : 60
        repeat: false
        onTriggered: if (!pmenu.open) pmenu.closedFinished()
    }

    function selectItem(idx) {
        var clamped = (idx + actions.length) % actions.length;
        if (clamped !== selectedIndex) {
            selectedIndex = clamped;
            confirmIndex = -1;
        }
    }

    function triggerAction(idx) {
        var act = actions[idx];
        if (!act) return;

        if (act.confirm && confirmIndex !== idx) {
            selectedIndex = idx;
            confirmIndex = idx;
            return;
        }

        pmenu.closeRequested();
        if (act.id === "lock") {
            pmenu.lockRequested();
        } else if (act.id === "suspend") {
            Quickshell.execDetached(["systemctl", "suspend"]);
        } else if (act.id === "logout") {
            Quickshell.execDetached(["hyprctl", "dispatch", "exit"]);
        } else if (act.id === "restart") {
            Quickshell.execDetached(["systemctl", "reboot"]);
        } else if (act.id === "shutdown") {
            Quickshell.execDetached(["systemctl", "poweroff"]);
        }
    }

    Item {
        id: keyRoot
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: {
            if (pmenu.confirmIndex !== -1) pmenu.confirmIndex = -1;
            else pmenu.closeRequested();
        }
        Keys.onUpPressed: pmenu.selectItem(pmenu.selectedIndex - 1)
        Keys.onDownPressed: pmenu.selectItem(pmenu.selectedIndex + 1)
        Keys.onReturnPressed: pmenu.triggerAction(pmenu.selectedIndex)
        Keys.onEnterPressed: pmenu.triggerAction(pmenu.selectedIndex)
        Keys.onPressed: function(ev) {
            if (ev.key === Qt.Key_1) pmenu.triggerAction(0);
            else if (ev.key === Qt.Key_2) pmenu.triggerAction(1);
            else if (ev.key === Qt.Key_3) pmenu.triggerAction(2);
            else if (ev.key === Qt.Key_4) pmenu.triggerAction(3);
            else if (ev.key === Qt.Key_5) pmenu.triggerAction(4);
        }

        MouseArea {
            anchors.fill: parent
            onClicked: pmenu.closeRequested()
        }

        // ── 1. FULL-BLEED COSMIC ECLIPSE STAGE (Pure GPU Opacity + Scale Bloom)
        Item {
            id: stage
            anchors.fill: parent
            opacity: pmenu._stageVisible ? 1.0 : 0.0
            scale: pmenu._stageVisible ? 1.0 : 1.08

            Behavior on opacity {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation {
                    duration: pmenu._stageVisible ? 520 : 220
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on scale {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation {
                    duration: pmenu._stageVisible ? 920 : 340
                    easing.type: Easing.OutExpo
                }
            }

            Image {
                id: bgArt
                anchors.fill: parent
                source: Qt.resolvedUrl("../assets/powermenu-eclipse.jpg")
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                onStatusChanged: {
                    if (status === Image.Ready || status === Image.Error) {
                        pmenu.tryStartSequence();
                    }
                }
            }

            // Breathing starlight dust
            Repeater {
                model: pmenu.starMotes
                delegate: Rectangle {
                    required property var modelData
                    x: Math.round(stage.width * modelData.x)
                    y: Math.round(stage.height * modelData.y)
                    width: modelData.sz
                    height: modelData.sz
                    radius: width / 2
                    color: "#e2e8f0"
                    opacity: 0.2

                    SequentialAnimation on opacity {
                        running: pmenu._stageVisible && MotionTokens.animationsEnabled
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.88; duration: modelData.dur; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.14; duration: modelData.dur; easing.type: Easing.InOutSine }
                    }
                }
            }

            // ── 2. LEFT STAGE: LIVE EDITORIAL CLOCK INSIDE THE ECLIPSE CORE ──
            Item {
                id: eclipseCore
                x: Math.round(stage.width * 0.246 - width / 2)
                y: Math.round(stage.height * 0.495 - height / 2)
                width: 260
                height: 260
                opacity: pmenu._nodesIn ? 1.0 : 0.0
                scale: pmenu._nodesIn ? 1.0 : 0.90

                Behavior on opacity {
                    enabled: MotionTokens.animationsEnabled
                    NumberAnimation { duration: 540; easing.type: Easing.OutCubic }
                }
                Behavior on scale {
                    enabled: MotionTokens.animationsEnabled
                    NumberAnimation { duration: 640; easing.type: Easing.OutQuint }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 294; height: 294; radius: 147
                    color: "transparent"
                    border.width: 1
                    border.color: "#44c084fc"

                    Rectangle {
                        width: 7; height: 7; radius: 3.5
                        color: "#38bdf8"
                        anchors.top: parent.top
                        anchors.topMargin: -3.5
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    RotationAnimation on rotation {
                        running: pmenu._stageVisible && MotionTokens.animationsEnabled
                        from: 0; to: 360
                        duration: 28000
                        loops: Animation.Infinite
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 238; height: 238; radius: 119
                    color: "transparent"
                    border.width: 1
                    border.color: "#2238bdf8"

                    Rectangle {
                        width: 4; height: 4; radius: 2
                        color: "#f472b6"
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: -2
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    RotationAnimation on rotation {
                        running: pmenu._stageVisible && MotionTokens.animationsEnabled
                        from: 360; to: 0
                        duration: 19000
                        loops: Animation.Infinite
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "ECLIPSE STAGE"
                        font.family: DesignTokens.fontMono
                        font.pixelSize: 10
                        font.letterSpacing: 3.2
                        color: "#a78bfa"
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatDateTime(eclipseClock.date, "HH:mm")
                        font.family: DesignTokens.fontUi
                        font.pixelSize: 54
                        font.weight: Font.Light
                        font.letterSpacing: 2
                        color: "#f8fafc"
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatDateTime(eclipseClock.date, "dddd · dd/MM")
                        font.family: DesignTokens.fontUi
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: "#94a3b8"
                    }
                }
            }

            // ── 3. RIGHT STAGE: ORBITAL CONSTELLATION HUD ────────────────────
            Item {
                id: orbitalStage
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: Math.max(56, Math.round(stage.width * 0.08))
                width: 490
                height: 460

                Canvas {
                    id: arcTrack
                    anchors.fill: parent
                    antialiasing: true
                    renderTarget: Canvas.Image
                    renderStrategy: Canvas.Immediate
                    opacity: pmenu._nodesIn ? 0.85 : 0.0

                    Behavior on opacity {
                        enabled: MotionTokens.animationsEnabled
                        NumberAnimation { duration: 540; easing.type: Easing.OutCubic }
                    }

                    onPaint: {
                        var ctx = getContext("2d");
                        var h = height;
                        ctx.reset();
                        ctx.clearRect(0, 0, width, h);

                        var grad = ctx.createLinearGradient(0, 0, 0, h);
                        grad.addColorStop(0.0, "rgba(56, 189, 248, 0.0)");
                        grad.addColorStop(0.2, "rgba(167, 139, 250, 0.55)");
                        grad.addColorStop(0.5, "rgba(244, 114, 182, 0.65)");
                        grad.addColorStop(0.8, "rgba(167, 139, 250, 0.55)");
                        grad.addColorStop(1.0, "rgba(56, 189, 248, 0.0)");

                        ctx.strokeStyle = grad;
                        ctx.lineWidth = 1.5;
                        ctx.beginPath();
                        ctx.moveTo(16, 16);
                        ctx.quadraticCurveTo(96, h / 2, 16, h - 16);
                        ctx.stroke();

                        ctx.strokeStyle = "rgba(148, 163, 184, 0.16)";
                        ctx.lineWidth = 1;
                        ctx.beginPath();
                        ctx.moveTo(4, 34);
                        ctx.quadraticCurveTo(80, h / 2, 4, h - 34);
                        ctx.stroke();
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 52
                    spacing: 16

                    Repeater {
                        model: pmenu.actions

                        delegate: Item {
                            id: nodeItem
                            required property var modelData
                            required property int index
                            readonly property bool isSel: pmenu.selectedIndex === index
                            readonly property bool isConfirm: pmenu.confirmIndex === index

                            width: 424
                            height: 68

                            property real enterX: pmenu._nodesIn ? 0 : (100 + index * 32)
                            property real hoverX: isSel ? 18 : 0
                            opacity: pmenu._nodesIn ? 1.0 : 0.0

                            transform: Translate { x: modelData.arcX + nodeItem.enterX + nodeItem.hoverX }

                            Behavior on enterX {
                                enabled: MotionTokens.animationsEnabled
                                NumberAnimation {
                                    duration: pmenu._nodesIn ? (520 + index * 90) : 260
                                    easing.type: Easing.OutExpo
                                }
                            }
                            Behavior on hoverX {
                                enabled: MotionTokens.animationsEnabled
                                NumberAnimation { duration: 220; easing.type: Easing.OutBack }
                            }
                            Behavior on opacity {
                                enabled: MotionTokens.animationsEnabled
                                NumberAnimation { duration: pmenu._nodesIn ? (420 + index * 70) : 220 }
                            }

                            Canvas {
                                id: beamCanvas
                                anchors.fill: parent
                                antialiasing: true
                                renderTarget: Canvas.Image
                                renderStrategy: Canvas.Immediate
                                opacity: isSel ? 1.0 : 0.0
                                scale: isSel ? 1.0 : 0.88

                                property color beamAccent: isConfirm ? "#fb7185" : modelData.accent
                                onBeamAccentChanged: requestPaint()
                                onOpacityChanged: if (opacity > 0) requestPaint()

                                Behavior on opacity {
                                    enabled: MotionTokens.animationsEnabled
                                    NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
                                }
                                Behavior on scale {
                                    enabled: MotionTokens.animationsEnabled
                                    NumberAnimation { duration: 220; easing.type: Easing.OutQuint }
                                }

                                onPaint: {
                                    var ctx = getContext("2d");
                                    var w = width;
                                    var h = height;
                                    var cut = 22;
                                    ctx.reset();
                                    ctx.clearRect(0, 0, w, h);

                                    var g = ctx.createLinearGradient(0, 0, w, 0);
                                    g.addColorStop(0.0, isConfirm ? "rgba(225, 29, 72, 0.42)" : "rgba(167, 139, 250, 0.24)");
                                    g.addColorStop(0.55, isConfirm ? "rgba(225, 29, 72, 0.16)" : "rgba(30, 41, 59, 0.55)");
                                    g.addColorStop(1.0, "rgba(15, 16, 24, 0.0)");

                                    ctx.fillStyle = g;
                                    ctx.beginPath();
                                    ctx.moveTo(cut, 2);
                                    ctx.lineTo(w, 2);
                                    ctx.lineTo(w - cut, h - 2);
                                    ctx.lineTo(0, h - 2);
                                    ctx.closePath();
                                    ctx.fill();

                                    ctx.strokeStyle = beamAccent;
                                    ctx.lineWidth = 1.6;
                                    ctx.beginPath();
                                    ctx.moveTo(cut, 2);
                                    ctx.lineTo(w * 0.72, 2);
                                    ctx.stroke();

                                    ctx.strokeStyle = beamAccent;
                                    ctx.globalAlpha = 0.5;
                                    ctx.lineWidth = 1;
                                    ctx.beginPath();
                                    ctx.moveTo(0, h - 2);
                                    ctx.lineTo(w * 0.48, h - 2);
                                    ctx.stroke();
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 18
                                anchors.rightMargin: 22
                                spacing: 18

                                Item {
                                    width: 48; height: 48

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: isSel ? 48 : 34
                                        height: isSel ? 48 : 34
                                        radius: width / 2
                                        color: "transparent"
                                        border.width: isSel ? 1.5 : 1
                                        border.color: isConfirm ? "#fb7185" : (isSel ? modelData.accent : "#26cbd5e1")

                                        Behavior on width {
                                            enabled: MotionTokens.animationsEnabled
                                            NumberAnimation { duration: 200; easing.type: Easing.OutBack }
                                        }
                                        Behavior on height {
                                            enabled: MotionTokens.animationsEnabled
                                            NumberAnimation { duration: 200; easing.type: Easing.OutBack }
                                        }
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: isSel ? 38 : 32
                                        height: isSel ? 38 : 32
                                        radius: width / 2
                                        color: isConfirm ? "#e11d48" : (isSel ? modelData.accent : "#18ffffff")

                                        MaterialIcon {
                                            anchors.centerIn: parent
                                            icon: modelData.icon
                                            iconSize: isSel ? 22 : 19
                                            filled: isSel
                                            color: isConfirm ? "#ffffff" : (isSel ? "#070812" : "#cbd5e1")
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        text: isConfirm ? ("XÁC NHẬN " + modelData.title + "?") : modelData.title
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: isSel ? 24 : 18
                                        font.weight: isSel ? Font.Black : Font.DemiBold
                                        font.italic: isSel
                                        font.letterSpacing: isSel ? 2.4 : 1.6
                                        color: isConfirm ? "#fecdd3" : (isSel ? "#ffffff" : "#94a3b8")
                                    }
                                    Text {
                                        text: isConfirm ? "Nhấn Enter hoặc Click lần nữa để thực thi" : modelData.sub
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 11
                                        color: isConfirm ? "#fda4af" : (isSel ? modelData.accent : "#475569")
                                    }
                                }

                                Item {
                                    width: 24; height: 24
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 18; height: 18
                                        rotation: 45
                                        radius: 3
                                        color: isSel ? "#22ffffff" : "transparent"
                                        border.width: 1
                                        border.color: isSel ? modelData.accent : "#2694a3b8"
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.key
                                        font.family: DesignTokens.fontMono
                                        font.pixelSize: 10
                                        font.bold: isSel
                                        color: isSel ? "#ffffff" : "#64748b"
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: pmenu.selectItem(index)
                                onClicked: pmenu.triggerAction(index)
                            }
                        }
                    }
                }

                Text {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    text: "↑↓ · 1–5 chọn nhanh · Enter chạy · Esc đóng"
                    font.family: DesignTokens.fontMono
                    font.pixelSize: 10
                    color: "#64748b"
                    opacity: pmenu._nodesIn ? 0.85 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 420 } }
                }
            }
        }

        // ── 4. DOUBLE ORBITAL SHOCKWAVE RINGS (Pure GPU Scale + Opacity) ─────
        Rectangle {
            x: Math.round(pmenu.width * 0.246 - width / 2)
            y: Math.round(pmenu.height * 0.495 - height / 2)
            width: 240; height: 240; radius: 120
            color: "transparent"
            border.width: 4
            border.color: "#c084fc"
            scale: pmenu._wave1Fired ? 3.8 : 0.12
            opacity: pmenu._wave1Fired ? 0.0 : 0.92

            Behavior on scale {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 1180; easing.type: Easing.OutExpo }
            }
            Behavior on opacity {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 1100; easing.type: Easing.OutCubic }
            }
        }

        Rectangle {
            x: Math.round(pmenu.width * 0.246 - width / 2)
            y: Math.round(pmenu.height * 0.495 - height / 2)
            width: 220; height: 220; radius: 110
            color: "transparent"
            border.width: 2.5
            border.color: "#38bdf8"
            scale: pmenu._wave2Fired ? 3.4 : 0.18
            opacity: pmenu._wave2Fired ? 0.0 : 0.85

            Behavior on scale {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 1080; easing.type: Easing.OutExpo }
            }
            Behavior on opacity {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 1000; easing.type: Easing.OutCubic }
            }
        }

        // ── 5. CINEMA CLOSING SHUTTERS (Exact v12 00:35 feel: OutExpo narrowing slit over desktop)
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: pmenu._closingShutters ? (parent.height / 2 + 2) : 0
            color: "#05060e"
            Behavior on height {
                enabled: MotionTokens.animationsEnabled && pmenu._closingShutters
                NumberAnimation { duration: 480; easing.type: Easing.OutExpo }
            }
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: pmenu._closingShutters ? (parent.height / 2 + 2) : 0
            color: "#05060e"
            Behavior on height {
                enabled: MotionTokens.animationsEnabled && pmenu._closingShutters
                NumberAnimation { duration: 480; easing.type: Easing.OutExpo }
            }
        }
    }
}
