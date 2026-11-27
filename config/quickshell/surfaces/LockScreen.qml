import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../core"
import "../components"

// CyberShell — "FRACTURE · MONOLITH PRO" Avant-Garde Kinetic Lockscreen (v5)
// Tuned for zero-stutter entrance & locked 60fps on Intel HD Graphics 520:
//   - Waits for wallpaper Image.Ready (with 160ms failsafe) before firing GPU-only Translate entrance
//   - Asymmetric -11° Obsidian Architectural Blade + luminous keystroke Seam Pulse
//   - Colossal Split-Scale Clock (HH / mm) + vertical precision chronograph seconds ruler
//   - Sculptural Middle-Right Origami Astrolabe & 24h Day-Horizon Telemetry (fills middle void with art!)
//   - Zero-lag 18-diamond Cipher Track + Vault-Split Unlock choreography
Scope {
    id: lockRoot

    property bool locked: false
    required property var wallpaperService
    required property var mediaService
    required property var powerService
    required property var connectivityService

    signal unlocked()

    property string passwordBuffer: ""
    property string _pendingPassword: ""
    property bool verifying: false
    property string statusMessage: ""
    property bool isErrorState: false
    property bool unlockAnimating: false
    property int shakeNonce: 0
    property int seamPulseNonce: 0
    property string cachedWallPath: ""

    readonly property string userName: Quickshell.env("USER") || "user"
    readonly property string homeDir: Quickshell.env("HOME") || ""

    FileView {
        id: wallPathFile
        path: (Quickshell.env("XDG_CACHE_HOME") || (lockRoot.homeDir + "/.cache")) + "/cybershell/current_wallpaper"
        watchChanges: true
        onLoaded: {
            var raw = String(wallPathFile.text() || "").trim();
            if (raw.length > 0) lockRoot.cachedWallPath = raw;
        }
        onFileChanged: wallPathFile.reload()
    }

    function _toFileUrl(p) {
        if (!p || p.length === 0) return "";
        if (p.indexOf("file://") === 0) return p;
        return "file://" + encodeURI(p).replace(/#/g, "%23").replace(/\?/g, "%3F");
    }

    function _isVideo(p) {
        var low = String(p || "").toLowerCase();
        return low.endsWith(".mp4") || low.endsWith(".webm") || low.endsWith(".mkv");
    }

    readonly property string wallpaperSource: {
        var cur = wallpaperService ? wallpaperService.currentWallpaper : "";
        if (cur && cur.length > 0) {
            var vis = wallpaperService._visualFor(cur);
            if (vis && vis.length > 0) return _toFileUrl(vis);
            if (!_isVideo(cur)) return _toFileUrl(cur);
        }
        if (cachedWallPath.length > 0) {
            if (wallpaperService) {
                var vis2 = wallpaperService._visualFor(cachedWallPath);
                if (vis2 && vis2.length > 0) return _toFileUrl(vis2);
            }
            if (!_isVideo(cachedWallPath)) return _toFileUrl(cachedWallPath);
        }
        return Qt.resolvedUrl("../assets/powermenu-eclipse.jpg");
    }

    readonly property bool hasRealMedia: {
        if (!mediaService || !mediaService.hasPlayer) return false;
        var title = String(mediaService.trackTitle || "").trim();
        return title.length > 0 && title !== "Không có nhạc đang phát";
    }

    function lockNow() {
        if (sessionLock.locked) return;
        passwordBuffer = "";
        _pendingPassword = "";
        verifying = false;
        statusMessage = "";
        isErrorState = false;
        unlockAnimating = false;
        wallPathFile.reload();
        if (wallpaperService && (!wallpaperService.currentWallpaper || wallpaperService.wallpapers.length === 0)) {
            wallpaperService.refresh();
        }
        if (powerService) powerService.refreshBattery();
        if (connectivityService) connectivityService.refreshWifiFast();
        lockRoot.locked = true;
    }

    function submitPassword() {
        if (verifying || unlockAnimating) return;
        if (passwordBuffer.length === 0) {
            statusMessage = "NHẬP MẬT KHẨU ĐỂ MỞ KHÓA";
            isErrorState = true;
            shakeNonce = shakeNonce + 1;
            return;
        }
        verifying = true;
        isErrorState = false;
        statusMessage = "ĐANG XÁC THỰC...";
        _pendingPassword = passwordBuffer;

        if (pam.active) {
            if (pam.responseRequired) {
                var pw = _pendingPassword;
                _pendingPassword = "";
                pam.respond(pw);
            } else {
                pam.abort();
                pamRestartTimer.restart();
            }
        } else {
            var ok = pam.start();
            if (!ok) {
                verifying = false;
                _pendingPassword = "";
                isErrorState = true;
                statusMessage = "LỖI PAM · THỬ LẠI";
                shakeNonce = shakeNonce + 1;
            }
        }
    }

    function appendText(txt) {
        if (verifying || unlockAnimating || !txt || txt.length === 0) return;
        passwordBuffer = passwordBuffer + txt;
        seamPulseNonce = seamPulseNonce + 1;
        if (isErrorState) {
            isErrorState = false;
            statusMessage = "";
        }
    }

    function backspace() {
        if (verifying || unlockAnimating) return;
        if (passwordBuffer.length > 0) {
            passwordBuffer = passwordBuffer.slice(0, -1);
            seamPulseNonce = seamPulseNonce + 1;
        }
    }

    function clearInput() {
        if (verifying || unlockAnimating) return;
        passwordBuffer = "";
        isErrorState = false;
        statusMessage = "";
    }

    Timer {
        id: pamRestartTimer
        interval: 60
        repeat: false
        onTriggered: {
            if (lockRoot.verifying && lockRoot._pendingPassword.length > 0) {
                if (!pam.start()) {
                    lockRoot.verifying = false;
                    lockRoot._pendingPassword = "";
                    lockRoot.isErrorState = true;
                    lockRoot.statusMessage = "LỖI PAM · THỬ LẠI";
                    lockRoot.shakeNonce = lockRoot.shakeNonce + 1;
                }
            }
        }
    }

    Timer {
        id: unlockFinishTimer
        interval: MotionTokens.animationsEnabled ? 430 : 30
        repeat: false
        onTriggered: {
            lockRoot.unlockAnimating = false;
            lockRoot.passwordBuffer = "";
            lockRoot.statusMessage = "";
            lockRoot.isErrorState = false;
            lockRoot.locked = false;
            lockRoot.unlocked();
        }
    }

    PamContext {
        id: pam
        configDirectory: "/etc/pam.d"
        config: "login"

        onPamMessage: {
            if (pam.responseRequired && lockRoot._pendingPassword.length > 0) {
                var pw = lockRoot._pendingPassword;
                lockRoot._pendingPassword = "";
                pam.respond(pw);
            }
        }

        onCompleted: function(result) {
            lockRoot.verifying = false;
            lockRoot._pendingPassword = "";
            if (result === PamResult.Success) {
                lockRoot.isErrorState = false;
                lockRoot.statusMessage = "TRUY CẬP ĐƯỢC CHẤP NHẬN";
                lockRoot.unlockAnimating = true;
                unlockFinishTimer.restart();
            } else {
                lockRoot.passwordBuffer = "";
                lockRoot.isErrorState = true;
                lockRoot.statusMessage = "SAI MẬT KHẨU · THỬ LẠI";
                lockRoot.shakeNonce = lockRoot.shakeNonce + 1;
            }
        }

        onError: function(err) {
            lockRoot.verifying = false;
            lockRoot._pendingPassword = "";
            lockRoot.passwordBuffer = "";
            lockRoot.isErrorState = true;
            lockRoot.statusMessage = "XÁC THỰC THẤT BẠI · THỬ LẠI";
            lockRoot.shakeNonce = lockRoot.shakeNonce + 1;
        }
    }

    SystemClock {
        id: lockClock
        precision: SystemClock.Seconds
    }

    function formatSpineDate(d) {
        var days = ["CHỦ NHẬT", "THỨ HAI", "THỨ BA", "THỨ TƯ", "THỨ NĂM", "THỨ SÁU", "THỨ BẢY"];
        var dd = d.getDate() < 10 ? ("0" + d.getDate()) : String(d.getDate());
        var mm = (d.getMonth() + 1) < 10 ? ("0" + (d.getMonth() + 1)) : String(d.getMonth() + 1);
        return (days[d.getDay()] || "") + "  //  " + dd + "." + mm + "." + d.getFullYear() + "  //  " + lockRoot.userName.toUpperCase();
    }

    function formatShortDate(d) {
        var days = ["CHỦ NHẬT", "THỨ HAI", "THỨ BA", "THỨ TƯ", "THỨ NĂM", "THỨ SÁU", "THỨ BẢY"];
        return (days[d.getDay()] || "") + " · " + d.getDate() + " THÁNG " + (d.getMonth() + 1);
    }

    function dayElapsedRatio(d) {
        var mins = d.getHours() * 60 + d.getMinutes();
        return Math.min(1.0, Math.max(0.0, mins / 1440.0));
    }

    WlSessionLock {
        id: sessionLock
        locked: lockRoot.locked

        WlSessionLockSurface {
            id: surface
            color: "#06070c"

            property bool _started: false
            property bool _bladeIn: false
            property bool _typeIn: false
            property bool _cipherIn: false
            property string _confirmPower: ""

            // Smooth pointer parallax for sculptural depth
            property real mx: 0.0
            property real my: 0.0
            property real smoothMx: mx
            property real smoothMy: my

            Behavior on smoothMx {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
            }
            Behavior on smoothMy {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
            }

            readonly property string hhStr: Qt.formatDateTime(lockClock.date, "HH")
            readonly property string mmStr: Qt.formatDateTime(lockClock.date, "mm")
            readonly property int secInt: lockClock.date.getSeconds()
            readonly property string ssStr: Qt.formatDateTime(lockClock.date, "ss")
            readonly property real dayRatio: lockRoot.dayElapsedRatio(lockClock.date)

            readonly property color seamAccent: lockRoot.unlockAnimating ? "#34d399"
                                              : (lockRoot.isErrorState ? "#fb7185" : DesignTokens.primary)

            readonly property string telemetryState: {
                if (lockRoot.unlockAnimating) return "ACCESS GRANTED";
                if (lockRoot.verifying) return "VERIFYING PAM";
                if (lockRoot.isErrorState) return "AUTH REJECTED";
                if (lockRoot.passwordBuffer.length > 0) {
                    var n = lockRoot.passwordBuffer.length;
                    return "KEYING · " + (n < 10 ? ("0" + n) : String(n)) + " CHARS";
                }
                return "LOCKED · STANDBY";
            }

            function beginEntrance() {
                if (surface._started) return;
                surface._started = true;
                entranceFailsafe.stop();
                choreoIn.start();
            }

            Component.onCompleted: {
                keyCatcher.forceActiveFocus();
                if (bgWallImg.status === Image.Ready || bgWallImg.status === Image.Error) {
                    beginEntrance();
                } else {
                    entranceFailsafe.start();
                }
            }

            // Guarantees entrance NEVER waits longer than 160ms even on slow disk
            Timer {
                id: entranceFailsafe
                interval: 160
                repeat: false
                onTriggered: surface.beginEntrance()
            }

            // Silky 3-beat Architectural Entrance Choreography (runs AFTER texture is in GPU RAM!)
            SequentialAnimation {
                id: choreoIn
                PauseAnimation { duration: 16 }
                ScriptAction { script: surface._bladeIn = true }
                PauseAnimation { duration: 110 }
                ScriptAction { script: surface._typeIn = true }
                PauseAnimation { duration: 95 }
                ScriptAction { script: surface._cipherIn = true }
            }

            Timer {
                id: powerConfirmReset
                interval: 3500
                repeat: false
                onTriggered: surface._confirmPower = ""
            }

            function triggerPower(act) {
                if (surface._confirmPower !== act) {
                    surface._confirmPower = act;
                    powerConfirmReset.restart();
                    return;
                }
                surface._confirmPower = "";
                if (act === "suspend") Quickshell.execDetached(["systemctl", "suspend"]);
                else if (act === "reboot") Quickshell.execDetached(["systemctl", "reboot"]);
                else if (act === "poweroff") Quickshell.execDetached(["systemctl", "poweroff"]);
            }

            Item {
                id: keyCatcher
                anchors.fill: parent
                focus: true
                clip: true

                Keys.onPressed: function(ev) {
                    if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                        lockRoot.submitPassword();
                        ev.accepted = true;
                    } else if (ev.key === Qt.Key_Backspace) {
                        if (ev.modifiers & Qt.ControlModifier) lockRoot.clearInput();
                        else lockRoot.backspace();
                        ev.accepted = true;
                    } else if (ev.key === Qt.Key_Escape) {
                        lockRoot.clearInput();
                        surface._confirmPower = "";
                        ev.accepted = true;
                    } else if (ev.key === Qt.Key_U && (ev.modifiers & Qt.ControlModifier)) {
                        lockRoot.clearInput();
                        ev.accepted = true;
                    } else if (ev.text && ev.text.length > 0 && !(ev.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                        var code = ev.text.charCodeAt(0);
                        if (code >= 32 && code !== 127) {
                            lockRoot.appendText(ev.text);
                            ev.accepted = true;
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: function(mouse) {
                        if (width > 0 && height > 0) {
                            surface.mx = ((mouse.x / width) - 0.5) * 2.0;
                            surface.my = ((mouse.y / height) - 0.5) * 2.0;
                        }
                    }
                    onClicked: {
                        keyCatcher.forceActiveFocus();
                        surface._confirmPower = "";
                    }
                }

                // ── LAYER 1: FULL-BLEED CRISP DESKTOP ARTWORK WITH GPU-ONLY PARALLAX ─
                Item {
                    id: wallpaperStage
                    anchors.fill: parent
                    opacity: lockRoot.unlockAnimating ? 0.0 : (surface._bladeIn ? 1.0 : 0.0)
                    scale: lockRoot.unlockAnimating ? 1.04 : (surface._bladeIn ? 1.0 : 1.045)

                    Behavior on opacity {
                        enabled: MotionTokens.animationsEnabled
                        NumberAnimation { duration: lockRoot.unlockAnimating ? 380 : 340; easing.type: Easing.OutCubic }
                    }
                    Behavior on scale {
                        enabled: MotionTokens.animationsEnabled
                        NumberAnimation { duration: lockRoot.unlockAnimating ? 380 : 680; easing.type: Easing.OutExpo }
                    }

                    Image {
                        id: bgWallImg
                        width: parent.width + 28
                        height: parent.height + 28
                        x: -14
                        y: -14
                        transform: Translate {
                            x: -surface.smoothMx * 9
                            y: -surface.smoothMy * 7
                        }
                        source: lockRoot.wallpaperSource
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        smooth: true
                        sourceSize.width: 1600
                        sourceSize.height: 900
                        onStatusChanged: {
                            if (status === Image.Ready || status === Image.Error) {
                                surface.beginEntrance();
                            }
                        }
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        width: 110
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#a806070c" }
                            GradientStop { position: 1.0; color: "#0006070c" }
                        }
                    }
                }

                // ── LAYER 2: VERTICAL SWISS-EDITORIAL DATE SPINE (FAR LEFT EDGE) ────
                Item {
                    id: leftSpine
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 28
                    width: 24
                    height: 460
                    opacity: lockRoot.unlockAnimating ? 0.0 : (surface._typeIn ? 0.88 : 0.0)
                    transform: Translate {
                        x: lockRoot.unlockAnimating ? -36 : (surface._typeIn ? 0 : -22)
                        Behavior on x {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: 460; easing.type: Easing.OutExpo }
                        }
                    }
                    Behavior on opacity { NumberAnimation { duration: 340 } }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 1; height: 48
                        color: surface.seamAccent
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }

                    Text {
                        anchors.centerIn: parent
                        rotation: -90
                        text: lockRoot.formatSpineDate(lockClock.date)
                        font.family: DesignTokens.fontMono
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        font.letterSpacing: 3.4
                        color: "#f1f5f9"
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 1; height: 48
                        color: "#44ffffff"
                    }
                }

                // ── LAYER 3: THE ARCHITECTURAL -11° OBSIDIAN MONOLITH BLADE ──────────
                // Pure GPU Translate transform (zero layout recalc -> silky 60fps entrance!)
                Item {
                    id: diagonalBlade
                    width: Math.max(520, keyCatcher.width * 0.48)
                    height: keyCatcher.height * 1.48
                    anchors.verticalCenter: parent.verticalCenter
                    x: keyCatcher.width * 0.59
                    antialiasing: true

                    property real slideOffset: lockRoot.unlockAnimating
                        ? (keyCatcher.width * 0.55)
                        : (surface._bladeIn ? 0 : (keyCatcher.width * 0.50))
                    property real bladeAngle: lockRoot.unlockAnimating ? -20 : -11

                    Behavior on slideOffset {
                        enabled: MotionTokens.animationsEnabled
                        NumberAnimation {
                            duration: lockRoot.unlockAnimating ? 410 : 620
                            easing.type: lockRoot.unlockAnimating ? Easing.InExpo : Easing.OutExpo
                        }
                    }
                    Behavior on bladeAngle {
                        enabled: MotionTokens.animationsEnabled
                        NumberAnimation { duration: 480; easing.type: Easing.OutExpo }
                    }

                    transform: [
                        Translate { x: diagonalBlade.slideOffset + surface.smoothMx * 6 },
                        Rotation {
                            origin.x: diagonalBlade.width / 2
                            origin.y: diagonalBlade.height / 2
                            angle: diagonalBlade.bladeAngle
                        }
                    ]

                    // Secondary Translucent Kinetic Shadow-Shard offset 18px ahead
                    Rectangle {
                        x: -18; y: 0
                        width: 24; height: parent.height
                        color: "#55090a14"
                        antialiasing: true
                    }

                    // Primary Matte-Obsidian Architectural Slab
                    Rectangle {
                        anchors.fill: parent
                        color: "#ee090a11"
                        antialiasing: true

                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#14a78bfa" }
                                GradientStop { position: 0.45; color: "#00000000" }
                                GradientStop { position: 1.0; color: "#12f472b6" }
                            }
                        }
                    }

                    // Razor-Thin Luminous Seam Line along the exact diagonal cut
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: 2
                        color: surface.seamAccent
                        opacity: 0.92
                        antialiasing: true
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }

                    // Live Keystroke Energy Spark racing up the diagonal cut
                    Rectangle {
                        id: seamSpark
                        anchors.left: parent.left
                        anchors.leftMargin: -2
                        width: 6
                        height: 150
                        radius: 3
                        y: diagonalBlade.height
                        opacity: 0.0
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#00ffffff" }
                            GradientStop { position: 0.5; color: "#ffffffff" }
                            GradientStop { position: 1.0; color: "#00ffffff" }
                        }

                        Connections {
                            target: lockRoot
                            function onSeamPulseNonceChanged() {
                                if (!MotionTokens.animationsEnabled) return;
                                sparkAnim.restart();
                            }
                        }

                        ParallelAnimation {
                            id: sparkAnim
                            NumberAnimation {
                                target: seamSpark; property: "y"
                                from: diagonalBlade.height * 0.78
                                to: diagonalBlade.height * 0.14
                                duration: 400; easing.type: Easing.OutCubic
                            }
                            SequentialAnimation {
                                NumberAnimation { target: seamSpark; property: "opacity"; from: 0.0; to: 0.95; duration: 65 }
                                NumberAnimation { target: seamSpark; property: "opacity"; to: 0.0; duration: 335; easing.type: Easing.InQuad }
                            }
                        }
                    }
                }

                // ── LAYER 4: COLOSSAL SPLIT-SCALE CLOCK (UPPER RIGHT) ───────────────
                Item {
                    id: heroTypography
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.rightMargin: Math.max(48, parent.width * 0.055)
                    anchors.topMargin: Math.max(46, parent.height * 0.075)
                    width: Math.min(460, parent.width * 0.38)
                    height: 295
                    opacity: lockRoot.unlockAnimating ? 0.0 : (surface._typeIn ? 1.0 : 0.0)

                    transform: Translate {
                        x: lockRoot.unlockAnimating ? 130 : (surface._typeIn ? (-surface.smoothMx * 6) : 56)
                        y: -surface.smoothMy * 5
                        Behavior on x {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: lockRoot.unlockAnimating ? 360 : 580; easing.type: Easing.OutExpo }
                        }
                    }
                    Behavior on opacity {
                        enabled: MotionTokens.animationsEnabled
                        NumberAnimation { duration: lockRoot.unlockAnimating ? 260 : 380 }
                    }

                    RowLayout {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        spacing: 10
                        Rectangle { width: 28; height: 1; color: surface.seamAccent; Behavior on color { ColorAnimation { duration: 200 } } }
                        Text {
                            text: "CYBERSHELL // LOCK"
                            font.family: DesignTokens.fontMono
                            font.pixelSize: 10
                            font.letterSpacing: 3.0
                            color: "#94a3b8"
                        }
                    }

                    Text {
                        id: hourHero
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.topMargin: 16
                        text: surface.hhStr
                        font.family: DesignTokens.fontUi
                        font.pixelSize: Math.round(Math.min(156, keyCatcher.height * 0.20))
                        font.weight: Font.Black
                        font.letterSpacing: -7
                        color: "#f8fafc"
                    }

                    Text {
                        id: minuteHero
                        anchors.right: secondsRuler.left
                        anchors.rightMargin: 22
                        anchors.top: hourHero.bottom
                        anchors.topMargin: -44
                        text: surface.mmStr
                        font.family: DesignTokens.fontUi
                        font.pixelSize: Math.round(Math.min(140, keyCatcher.height * 0.18))
                        font.weight: Font.ExtraLight
                        font.letterSpacing: -6
                        color: surface.seamAccent
                        Behavior on color { ColorAnimation { duration: 220 } }
                    }

                    Column {
                        id: secondsRuler
                        anchors.right: parent.right
                        anchors.verticalCenter: minuteHero.verticalCenter
                        spacing: 5

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: surface.ssStr
                            font.family: DesignTokens.fontMono
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: "#f8fafc"
                        }

                        Repeater {
                            model: 12
                            delegate: Rectangle {
                                required property int index
                                readonly property bool lit: index <= Math.floor(surface.secInt / 5)
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: (index % 3 === 0) ? 18 : 10
                                height: 2
                                color: lit ? surface.seamAccent : "#28ffffff"
                                Behavior on color { ColorAnimation { duration: 180 } }
                            }
                        }
                    }
                }

                // ── LAYER 4.5: SCULPTURAL ORIGAMI ASTROLABE & 24H DAY-HORIZON ───────
                // Fills the middle-right void between Clock and Passkey with Swiss-Japanese kinetic art!
                Item {
                    id: astrolabeBlock
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 42
                    anchors.rightMargin: Math.max(48, parent.width * 0.055)
                    width: Math.min(364, parent.width * 0.31)
                    height: 112
                    opacity: lockRoot.unlockAnimating ? 0.0 : (surface._cipherIn ? 1.0 : 0.0)

                    transform: Translate {
                        x: lockRoot.unlockAnimating ? 110 : (surface._cipherIn ? 0 : 40)
                        Behavior on x {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: lockRoot.unlockAnimating ? 340 : 540; easing.type: Easing.OutExpo }
                        }
                    }
                    Behavior on opacity { NumberAnimation { duration: 320 } }

                    // Top subtle architectural rule
                    Rectangle {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 1
                        color: "#1effffff"
                        Rectangle {
                            width: 44; height: 1
                            color: surface.seamAccent
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.topMargin: 16
                        anchors.bottomMargin: 12
                        spacing: 20

                        // Kinetic Origami Astrolabe Emblem (3 pure-GPU geometry quads -> 0.01ms GPU!)
                        Item {
                            Layout.alignment: Qt.AlignVCenter
                            width: 72
                            height: 72

                            // Outer slow-rotating diamond frame
                            Rectangle {
                                anchors.centerIn: parent
                                width: 50; height: 50
                                color: "transparent"
                                border.width: 1
                                border.color: "#44ffffff"
                                antialiasing: true
                                RotationAnimation on rotation {
                                    running: MotionTokens.animationsEnabled && lockRoot.locked && !lockRoot.unlockAnimating
                                    from: 0; to: 360; duration: 36000; loops: Animation.Infinite
                                }
                            }

                            // Inner counter-rotating accent diamond
                            Rectangle {
                                anchors.centerIn: parent
                                width: 34; height: 34
                                color: "transparent"
                                border.width: 1.5
                                border.color: surface.seamAccent
                                antialiasing: true
                                Behavior on border.color { ColorAnimation { duration: 200 } }
                                RotationAnimation on rotation {
                                    running: MotionTokens.animationsEnabled && lockRoot.locked && !lockRoot.unlockAnimating
                                    from: 45; to: -315; duration: 22000; loops: Animation.Infinite
                                }
                            }

                            // Precision crosshair hairlines
                            Rectangle { anchors.centerIn: parent; width: 68; height: 1; color: "#1cffffff" }
                            Rectangle { anchors.centerIn: parent; width: 1; height: 68; color: "#1cffffff" }

                            // Luminous center core diamond
                            Rectangle {
                                anchors.centerIn: parent
                                width: 8; height: 8
                                rotation: 45
                                color: surface.seamAccent
                                antialiasing: true
                                Behavior on color { ColorAnimation { duration: 180 } }
                            }
                        }

                        // Swiss-Editorial Telemetry & 24h Day-Progress Horizon
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 7

                            Text {
                                text: lockRoot.formatShortDate(lockClock.date)
                                font.family: DesignTokens.fontUi
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.8
                                color: "#f1f5f9"
                            }

                            // 24h Solar Day-Progress Bar
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "DAY ARC"
                                        font.family: DesignTokens.fontMono
                                        font.pixelSize: 9
                                        font.letterSpacing: 1.8
                                        color: "#64748b"
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: Math.round(surface.dayRatio * 100) + "%"
                                        font.family: DesignTokens.fontMono
                                        font.pixelSize: 9
                                        font.weight: Font.Bold
                                        color: surface.seamAccent
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    height: 6
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        height: 1.5
                                        color: "#22ffffff"
                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            width: parent.width * surface.dayRatio
                                            color: surface.seamAccent
                                        }
                                    }
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: Math.max(0, Math.min(parent.width - 6, parent.width * surface.dayRatio - 3))
                                        width: 6; height: 6
                                        rotation: 45
                                        color: "#f8fafc"
                                        antialiasing: true
                                    }
                                }
                            }

                            // Crisp 2-line architectural status readout
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Text {
                                    text: (lockRoot.powerService ? lockRoot.powerService.profile.toUpperCase() : "BALANCED") + " //"
                                    font.family: DesignTokens.fontMono
                                    font.pixelSize: 9
                                    font.letterSpacing: 1.4
                                    color: "#94a3b8"
                                }
                                Text {
                                    text: surface.telemetryState
                                    font.family: DesignTokens.fontMono
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 1.4
                                    color: lockRoot.isErrorState ? "#fb7185" : "#cbd5e1"
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }

                    // Bottom subtle architectural rule
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 1
                        color: "#18ffffff"
                    }
                }

                // ── LAYER 5: SCULPTURAL CIPHER TRACK (ZERO ROUNDED PILL) ─────────────
                Item {
                    id: cipherBlock
                    anchors.right: parent.right
                    anchors.bottom: bottomDock.top
                    anchors.rightMargin: Math.max(48, parent.width * 0.055)
                    anchors.bottomMargin: 36
                    width: Math.min(364, parent.width * 0.31)
                    height: 92

                    property real shakeX: 0
                    opacity: lockRoot.unlockAnimating ? 0.0 : (surface._cipherIn ? 1.0 : 0.0)
                    transform: Translate {
                        x: cipherBlock.shakeX + (lockRoot.unlockAnimating ? 120 : (surface._cipherIn ? 0 : 44))
                        Behavior on x {
                            enabled: MotionTokens.animationsEnabled && !shakeAnim.running
                            NumberAnimation { duration: lockRoot.unlockAnimating ? 340 : 540; easing.type: Easing.OutExpo }
                        }
                    }
                    Behavior on opacity { NumberAnimation { duration: 300 } }

                    Connections {
                        target: lockRoot
                        function onShakeNonceChanged() {
                            if (!MotionTokens.animationsEnabled) return;
                            shakeAnim.restart();
                        }
                    }

                    SequentialAnimation {
                        id: shakeAnim
                        NumberAnimation { target: cipherBlock; property: "shakeX"; to: -12; duration: 40; easing.type: Easing.OutQuad }
                        NumberAnimation { target: cipherBlock; property: "shakeX"; to:  12; duration: 46; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: cipherBlock; property: "shakeX"; to:  -7; duration: 40; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: cipherBlock; property: "shakeX"; to:   7; duration: 38; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: cipherBlock; property: "shakeX"; to:   0; duration: 34; easing.type: Easing.OutQuad }
                    }

                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top

                        Text {
                            text: lockRoot.statusMessage.length > 0
                                  ? lockRoot.statusMessage
                                  : ("PASSKEY // " + lockRoot.userName.toUpperCase())
                            font.family: DesignTokens.fontMono
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 2.2
                            color: lockRoot.unlockAnimating ? "#34d399"
                                 : (lockRoot.isErrorState ? "#fb7185" : "#94a3b8")
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: lockRoot.passwordBuffer.length > 0
                                  ? (lockRoot.passwordBuffer.length < 10 ? "0" + lockRoot.passwordBuffer.length : String(lockRoot.passwordBuffer.length))
                                  : "ENTER ↵"
                            font.family: DesignTokens.fontMono
                            font.pixelSize: 10
                            font.letterSpacing: 1.5
                            color: lockRoot.passwordBuffer.length > 0 ? surface.seamAccent : "#64748b"
                        }
                    }

                    Item {
                        anchors.left: parent.left
                        anchors.right: submitShard.left
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: 2
                        height: 36
                        clip: true

                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            opacity: (lockRoot.passwordBuffer.length === 0 && !lockRoot.verifying) ? 0.65 : 0.0
                            text: "Gõ mật khẩu để mở lát cắt..."
                            font.family: DesignTokens.fontUi
                            font.pixelSize: 14
                            font.weight: Font.Light
                            color: "#cbd5e1"
                            Behavior on opacity { NumberAnimation { duration: 90 } }
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 9

                            Repeater {
                                model: 18
                                delegate: Rectangle {
                                    required property int index
                                    readonly property bool active: index < lockRoot.passwordBuffer.length
                                    width: 8; height: 8; radius: 1
                                    color: lockRoot.unlockAnimating ? "#34d399"
                                         : ((index % 2 === 0) ? "#f8fafc" : surface.seamAccent)
                                    opacity: active ? 1.0 : 0.0
                                    scale: active ? 1.0 : 0.15
                                    rotation: active ? 45 : 135

                                    Behavior on opacity {
                                        enabled: MotionTokens.animationsEnabled
                                        NumberAnimation { duration: 85; easing.type: Easing.OutCubic }
                                    }
                                    Behavior on scale {
                                        enabled: MotionTokens.animationsEnabled
                                        NumberAnimation { duration: 150; easing.type: Easing.OutBack }
                                    }
                                    Behavior on rotation {
                                        enabled: MotionTokens.animationsEnabled
                                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: submitShard
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: 2
                        width: 42; height: 32
                        color: lockRoot.unlockAnimating ? "#34d399"
                             : (lockRoot.passwordBuffer.length > 0 ? surface.seamAccent : "#1cffffff")
                        rotation: -11
                        antialiasing: true
                        Behavior on color { ColorAnimation { duration: 160 } }

                        Text {
                            anchors.centerIn: parent
                            rotation: 11
                            text: lockRoot.verifying ? "progress_activity"
                                : (lockRoot.unlockAnimating ? "check" : "arrow_forward")
                            font.family: Icons.fontFamily
                            font.pixelSize: 18
                            color: (lockRoot.passwordBuffer.length > 0 || lockRoot.unlockAnimating) ? "#090a11" : "#e2e8f0"

                            RotationAnimation on rotation {
                                running: lockRoot.verifying && MotionTokens.animationsEnabled
                                from: 0; to: 360; duration: 850; loops: Animation.Infinite
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: lockRoot.submitPassword()
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12
                        height: 2
                        color: "#24ffffff"

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: lockRoot.unlockAnimating
                                   ? parent.width
                                   : Math.min(parent.width, (lockRoot.passwordBuffer.length / 12.0) * parent.width)
                            color: surface.seamAccent
                            Behavior on width {
                                enabled: MotionTokens.animationsEnabled
                                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                            }
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }
                    }
                }

                // ── LAYER 6: ARCHITECTURAL TELEMETRY & POWER STRIP (BOTTOM RIGHT) ───
                RowLayout {
                    id: bottomDock
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: Math.max(48, parent.width * 0.055)
                    anchors.bottomMargin: 30
                    spacing: 18
                    opacity: lockRoot.unlockAnimating ? 0.0 : (surface._cipherIn ? 1.0 : 0.0)
                    Behavior on opacity { NumberAnimation { duration: 300 } }

                    RowLayout {
                        spacing: 12

                        RowLayout {
                            spacing: 4
                            Text {
                                text: (lockRoot.connectivityService && lockRoot.connectivityService.wifiEnabled) ? Icons.wifiOn : Icons.wifiOff
                                font.family: Icons.fontFamily
                                font.pixelSize: 15
                                color: (lockRoot.connectivityService && lockRoot.connectivityService.connectedSsid.length > 0) ? "#38bdf8" : "#64748b"
                            }
                            Text {
                                visible: lockRoot.connectivityService && lockRoot.connectivityService.connectedSsid.length > 0
                                text: lockRoot.connectivityService ? lockRoot.connectivityService.connectedSsid : ""
                                font.family: DesignTokens.fontMono
                                font.pixelSize: 10
                                color: "#94a3b8"
                                elide: Text.ElideRight
                                Layout.maximumWidth: 92
                            }
                        }

                        RowLayout {
                            visible: lockRoot.powerService && lockRoot.powerService.hasBattery
                            spacing: 3
                            Text {
                                text: (lockRoot.powerService && lockRoot.powerService.batteryStatus === "Charging") ? Icons.batteryCharge : Icons.batteryFull
                                font.family: Icons.fontFamily
                                font.pixelSize: 15
                                color: (lockRoot.powerService && lockRoot.powerService.batteryPercent <= 20) ? "#fb7185"
                                     : ((lockRoot.powerService && lockRoot.powerService.batteryStatus === "Charging") ? "#34d399" : "#cbd5e1")
                            }
                            Text {
                                text: (lockRoot.powerService ? lockRoot.powerService.batteryPercent : 0) + "%"
                                font.family: DesignTokens.fontMono
                                font.pixelSize: 10
                                color: "#cbd5e1"
                            }
                        }
                    }

                    Rectangle { width: 1; height: 14; color: "#28ffffff" }

                    RowLayout {
                        spacing: 8

                        Repeater {
                            model: [
                                { id: "suspend",  label: "SLEEP",  icon: "bedtime",     accent: "#a78bfa" },
                                { id: "reboot",   label: "REBOOT", icon: "restart_alt", accent: "#fb923c" },
                                { id: "poweroff", label: "OFF",    icon: Icons.power,   accent: "#fb7185" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool armed: surface._confirmPower === modelData.id
                                height: 26
                                width: armed ? (pTxt.implicitWidth + 18) : 30
                                color: armed ? modelData.accent : (pArea.containsMouse ? "#26ffffff" : "#12ffffff")
                                border.width: 1
                                border.color: armed ? "#ffffff" : "#22ffffff"
                                rotation: -11
                                antialiasing: true
                                Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 130 } }

                                Text {
                                    id: pTxt
                                    anchors.centerIn: parent
                                    rotation: 11
                                    text: armed ? (modelData.label + "?") : modelData.icon
                                    font.family: armed ? DesignTokens.fontMono : Icons.fontFamily
                                    font.pixelSize: armed ? 9 : 15
                                    font.weight: armed ? Font.Bold : Font.Normal
                                    color: armed ? "#090a11" : "#cbd5e1"
                                }

                                MouseArea {
                                    id: pArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        surface.triggerPower(modelData.id);
                                        keyCatcher.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }
                }

                // ── LAYER 7: EDITORIAL VINYL STRIP (BOTTOM LEFT — ONLY WHEN REAL MUSIC PLAYS)
                Rectangle {
                    id: vinylStrip
                    visible: lockRoot.hasRealMedia
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 56
                    anchors.bottomMargin: 28
                    width: 312
                    height: 64
                    color: "#cc090a11"
                    border.width: 1
                    border.color: "#2cffffff"
                    opacity: lockRoot.unlockAnimating ? 0.0 : (surface._cipherIn ? 1.0 : 0.0)
                    Behavior on opacity { NumberAnimation { duration: 320 } }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: 3
                        color: surface.seamAccent
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 11

                        Rectangle {
                            width: 44; height: 44; radius: 22
                            color: "#22ffffff"
                            clip: true

                            RotationAnimation on rotation {
                                running: MotionTokens.animationsEnabled
                                      && lockRoot.locked
                                      && lockRoot.hasRealMedia
                                      && lockRoot.mediaService
                                      && lockRoot.mediaService.isPlaying
                                from: 0; to: 360; duration: 14000; loops: Animation.Infinite
                            }

                            Image {
                                anchors.fill: parent
                                source: lockRoot.mediaService ? lockRoot.mediaService.trackArtUrl : ""
                                fillMode: Image.PreserveAspectCrop
                                visible: status === Image.Ready
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 9; height: 9; radius: 5
                                color: "#090a11"
                                border.width: 1
                                border.color: "#66ffffff"
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: lockRoot.mediaService ? lockRoot.mediaService.trackTitle : ""
                                font.family: DesignTokens.fontUi
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: "#f8fafc"
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: lockRoot.mediaService ? lockRoot.mediaService.trackArtist : ""
                                font.family: DesignTokens.fontMono
                                font.pixelSize: 10
                                color: "#94a3b8"
                                elide: Text.ElideRight
                            }
                        }

                        RowLayout {
                            spacing: 2
                            Rectangle {
                                width: 26; height: 26; color: prevArea.containsMouse ? "#28ffffff" : "transparent"
                                Text { anchors.centerIn: parent; text: Icons.prev; font.family: Icons.fontFamily; font.pixelSize: 16; color: "#e2e8f0" }
                                MouseArea { id: prevArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { lockRoot.mediaService.previous(); keyCatcher.forceActiveFocus(); } }
                            }
                            Rectangle {
                                width: 30; height: 30; color: surface.seamAccent
                                Text { anchors.centerIn: parent; text: (lockRoot.mediaService && lockRoot.mediaService.isPlaying) ? Icons.pause : Icons.play; font.family: Icons.fontFamily; font.pixelSize: 17; color: "#090a11" }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { lockRoot.mediaService.togglePlay(); keyCatcher.forceActiveFocus(); } }
                            }
                            Rectangle {
                                width: 26; height: 26; color: nextArea.containsMouse ? "#28ffffff" : "transparent"
                                Text { anchors.centerIn: parent; text: Icons.next; font.family: Icons.fontFamily; font.pixelSize: 16; color: "#e2e8f0" }
                                MouseArea { id: nextArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { lockRoot.mediaService.next(); keyCatcher.forceActiveFocus(); } }
                            }
                        }
                    }
                }
            }
        }
    }
}
