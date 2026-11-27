import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import "../core"
import "../components"
import "../services"

// Module A: Full Left vertical sidebar (48px logical width) using Material Symbols Rounded.
PanelWindow {
    id: bar

    required property ShellScreen targetScreen
    required property HyprlandAdapter hyprland
    required property PowerModeAdapter powerMode
    required property SystemStatsAdapter sysStats
    property bool reserveSpace: false
    property bool launcherOpen: false
    property bool topHubOpen: false

    signal toggleLauncherRequested()
    signal openTopHubRequested(int tabIndex)
    signal openLeftFlyoutRequested(string mode)
    signal openTrayMenuRequested(var trayItem)
    signal togglePowerMenuRequested()

    screen: targetScreen
    visible: !(hyprland.hasAnyFullscreen && hyprland.isMonitorFullscreen(targetScreen ? targetScreen.name : ""))

    anchors {
        left: true
        top: true
        bottom: true
    }

    implicitWidth: DesignTokens.leftBarWidth
    color: DesignTokens.frame

    exclusionMode: ExclusionMode.Ignore
    Binding {
        target: bar
        property: "exclusiveZone"
        value: DesignTokens.leftBarWidth
        when: bar.reserveSpace
    }

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "cybershell-leftbar"

    readonly property bool compactMode: height < DesignTokens.compactHeightThreshold
    property double _lastWheelMs: 0

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

    function launchLegacyWlogout() {
        Quickshell.execDetached([
            "sh", "-c",
            "if command -v wlogout >/dev/null 2>&1; then exec wlogout; "
            + "elif command -v notify-send >/dev/null 2>&1; then notify-send -u low 'CyberShell' 'wlogout chưa khả dụng'; fi"
        ]);
    }

    Loader {
        active: clockMouse.containsMouse && bar.visible
        sourceComponent: Component {
            PopupWindow {
                visible: true
                anchor.window: bar
                anchor.rect.x: bar.width + 6
                anchor.rect.y: clockBox.mapToItem(null, 0, 0).y + Math.round((clockBox.height - implicitHeight) / 2)
                implicitWidth: dateLabel.implicitWidth + 20
                implicitHeight: 30
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: DesignTokens.pillRadius
                    color: DesignTokens.surfaceRaised
                    border.width: 1
                    border.color: DesignTokens.outlineSubtle

                    Text {
                        id: dateLabel
                        anchors.centerIn: parent
                        text: Qt.formatDateTime(sysClock.date, "ddd, dd/MM/yyyy")
                        font.family: DesignTokens.fontUi
                        font.pixelSize: DesignTokens.fontSizeSm
                        color: DesignTokens.iconWarm
                    }
                }
            }
        }
    }



    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: DesignTokens.spacingSm
        anchors.bottomMargin: DesignTokens.spacingSm
        spacing: DesignTokens.spacingSm

        // ── 1. TOP: Launcher Emblem (Click: App Launcher · Right-click: Top Hub)
        IconButton {
            id: logoBtn
            Layout.alignment: Qt.AlignHCenter
            active: bar.launcherOpen
            onClicked: bar.toggleLauncherRequested()
            onRightClicked: bar.openTopHubRequested(0)

            Text {
                anchors.centerIn: parent
                text: "󰣇"
                font.family: DesignTokens.fontMono
                font.pixelSize: 20
                color: DesignTokens.primary
            }
        }

        // ── 2. WORKSPACE CAPSULE (100% Exact Reference Image #2 Style: Borderless Blush Pill + Monochrome Filled Icons) ──
        Rectangle {
            id: wsRail
            Layout.alignment: Qt.AlignHCenter
            readonly property int padV: 6
            readonly property int slotGap: 4

            function slotHeightFor(wsId) {
                var info = bar.hyprland.workspaceApps[wsId];
                var cnt = (info && info.icons) ? info.icons.length : 0;
                if (cnt <= 1) return 26;
                return cnt * 20 + 8;
            }

            function slotYFor(targetWsId) {
                var yy = padV;
                for (var k = 1; k < targetWsId; k++) {
                    yy += slotHeightFor(k) + slotGap;
                }
                return yy;
            }

            implicitWidth: 32
            implicitHeight: wsColumn.implicitHeight + padV * 2
            radius: 16
            color: DesignTokens.isLight ? "#f4e6e1" : DesignTokens.surfaceCard
            clip: true

            Behavior on implicitHeight {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }

            // Solid bold gliding circle/pill wrapping the active workspace (exact image #2!)
            Rectangle {
                id: activeWsPill
                x: 3
                y: wsRail.slotYFor(bar.hyprland.activeWorkspaceId)
                width: wsRail.width - 6
                height: wsRail.slotHeightFor(bar.hyprland.activeWorkspaceId)
                radius: 13
                color: DesignTokens.primary

                Behavior on y {
                    enabled: MotionTokens.animationsEnabled
                    NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                }
                Behavior on height {
                    enabled: MotionTokens.animationsEnabled
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }
            }

            Column {
                id: wsColumn
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: wsRail.padV
                width: parent.width
                spacing: wsRail.slotGap

                Repeater {
                    model: bar.hyprland.workspaceCount

                    delegate: Item {
                        id: wsSlot
                        required property int index
                        readonly property int wsId: index + 1
                        readonly property bool isActive: bar.hyprland.activeWorkspaceId === wsId
                        readonly property bool isUrgent: (bar.hyprland.urgentMask & (1 << wsId)) !== 0
                        readonly property var appInfo: bar.hyprland.workspaceApps[wsId]
                        readonly property var iconList: (appInfo && appInfo.icons) ? appInfo.icons : []

                        width: wsColumn.width
                        height: wsRail.slotHeightFor(wsId)

                        Behavior on height {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                        }

                        // Subtle hover circle for inactive workspaces
                        Rectangle {
                            visible: !wsSlot.isActive && wsMa.containsMouse
                            anchors.centerIn: parent
                            width: wsRail.width - 6
                            height: parent.height
                            radius: 13
                            color: DesignTokens.surfaceHover
                        }

                        // Occupied -> stack crisp SOLID MONOCHROME Material icons (exact image #2 palette!)
                        Column {
                            visible: wsSlot.iconList.length > 0
                            anchors.centerIn: parent
                            spacing: 2

                            Repeater {
                                model: wsSlot.iconList
                                delegate: MaterialIcon {
                                    required property var modelData
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    icon: modelData.glyph || "web_asset"
                                    iconSize: wsSlot.iconList.length > 1 ? 15 : 16
                                    filled: true
                                    iconWeight: 600
                                    color: wsSlot.isUrgent
                                        ? DesignTokens.danger
                                        : (wsSlot.isActive ? DesignTokens.textOnPrimary : DesignTokens.textPrimary)
                                }
                            }
                        }

                        // Empty + Active -> crisp bold workspace number inside the solid circle
                        Text {
                            visible: wsSlot.iconList.length === 0 && wsSlot.isActive
                            anchors.centerIn: parent
                            text: String(wsSlot.wsId)
                            font.family: DesignTokens.fontMono
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: DesignTokens.textOnPrimary
                        }

                        // Empty + Inactive -> clean soft dot (exact image #2!)
                        Rectangle {
                            visible: wsSlot.iconList.length === 0 && !wsSlot.isActive
                            anchors.centerIn: parent
                            width: 6; height: 6; radius: 3
                            color: DesignTokens.textMuted
                            opacity: wsMa.containsMouse ? 0.8 : 0.42
                        }

                        MouseArea {
                            id: wsMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.hyprland.activateWorkspace(wsSlot.wsId)
                        }
                    }
                }
            }

            WheelHandler {
                onWheel: function(event) {
                    var now = Date.now();
                    if (now - bar._lastWheelMs < 90) return;
                    bar._lastWheelMs = now;
                    if (event.angleDelta.y > 0) bar.hyprland.cycleWorkspace(-1);
                    else if (event.angleDelta.y < 0) bar.hyprland.cycleWorkspace(1);
                }
            }
        }

        // ── 3. CENTER: Vertical Active Window Title + Desktop Icon ───────────
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Row {
                visible: !bar.compactMode
                anchors.centerIn: parent
                rotation: -90
                spacing: 6

                MaterialIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Icons.desktop
                    iconSize: 15
                    color: DesignTokens.textSecondary
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(180, Math.max(40, bar.height * 0.24))
                    elide: Text.ElideRight
                    text: bar.hyprland.activeAppTitle
                    font.family: DesignTokens.fontUi
                    font.pixelSize: DesignTokens.fontSizeSm
                    font.weight: Font.Medium
                    color: DesignTokens.textSecondary
                }
            }
        }

        // ── 4. SYSTEM TRAY (Icons stay on LeftBar; clicking opens sliding frame-integrated menu!)
        Item {
            Layout.alignment: Qt.AlignHCenter
            visible: SystemTray.items && SystemTray.items.values && SystemTray.items.values.length > 0
            implicitWidth: 28
            implicitHeight: trayCol.implicitHeight

            Column {
                id: trayCol
                anchors.centerIn: parent
                spacing: 6

                Repeater {
                    model: SystemTray.items

                    delegate: Item {
                        required property var modelData
                        readonly property bool isMonoApplet: {
                            var id = String(modelData.id || "").toLowerCase();
                            return id.indexOf("nm-") !== -1 || id.indexOf("network") !== -1
                                || id.indexOf("blueman") !== -1 || id.indexOf("bluetooth") !== -1
                                || id.indexOf("fcitx") !== -1 || id.indexOf("ibus") !== -1
                                || id.indexOf("input") !== -1;
                        }
                        width: 26
                        height: 26

                        Rectangle {
                            anchors.fill: parent
                            radius: 8
                            color: trayItemMa.containsMouse ? DesignTokens.surfaceHover : "transparent"
                            Behavior on color { enabled: MotionTokens.animationsEnabled; ColorAnimation { duration: 100 } }
                        }

                        Image {
                            id: trayImg
                            anchors.centerIn: parent
                            width: 18; height: 18
                            source: modelData.icon || ""
                            sourceSize.width: 18; sourceSize.height: 18
                            smooth: true
                            visible: !(DesignTokens.isLight && parent.isMonoApplet)
                        }

                        MultiEffect {
                            anchors.fill: trayImg
                            source: trayImg
                            visible: DesignTokens.isLight && parent.isMonoApplet
                            colorization: 1.0
                            colorizationColor: DesignTokens.iconWarm
                        }

                        MouseArea {
                            id: trayItemMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.RightButton || modelData.onlyMenu) {
                                    if (modelData.hasMenu && modelData.menu) {
                                        bar.openTrayMenuRequested(modelData);
                                    } else {
                                        var pt = mapToItem(null, width, 0);
                                        modelData.display(bar, Math.round(pt.x) + 6, Math.round(pt.y));
                                    }
                                } else {
                                    modelData.activate();
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── 5. CALENDAR BUTTON (Opens TopHub Dashboard) ──────────────────────
        IconButton {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 34
            implicitHeight: 34
            iconName: Icons.calendar
            iconSize: 19
            iconColor: bar.topHubOpen ? DesignTokens.primary : DesignTokens.iconWarm
            active: bar.topHubOpen
            onClicked: bar.openTopHubRequested(0)
        }

        // ── 6. STACKED CLOCK (HH / mm, click to toggle Dark/Light skin) ──────
        Rectangle {
            id: clockBox
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: DesignTokens.buttonSize
            implicitHeight: 42
            radius: DesignTokens.pillRadius
            color: clockMouse.containsMouse ? DesignTokens.surfaceRaised : "transparent"

            Column {
                anchors.centerIn: parent
                spacing: 0

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(sysClock.date, "HH")
                    font.family: DesignTokens.fontMono
                    font.pixelSize: 14
                    font.bold: true
                    color: DesignTokens.textPrimary
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(sysClock.date, "mm")
                    font.family: DesignTokens.fontMono
                    font.pixelSize: 14
                    font.bold: true
                    color: DesignTokens.primary
                }
            }

            MouseArea {
                id: clockMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: DesignTokens.toggleSkin()
            }
        }

        // ── 7. QUICK CONNECTIVITY CAPSULE (Wi-Fi · Bluetooth · Performance) ──
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 32
            implicitHeight: 98
            radius: 16
            color: DesignTokens.surfaceRaised

            Column {
                anchors.centerIn: parent
                spacing: 6

                // Wi-Fi (Click: mở bảng Wi-Fi nối khung · Chuột phải: bật/tắt nhanh)
                Item {
                    width: 26; height: 26
                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: bar.sysStats.wifiEnabled ? Icons.wifiOn : Icons.wifiOff
                        iconSize: 18
                        filled: bar.sysStats.wifiEnabled
                        color: bar.sysStats.wifiEnabled ? DesignTokens.iconWarm : DesignTokens.textMuted
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: function(m) {
                            if (m.button === Qt.RightButton) bar.sysStats.toggleWifi();
                            else bar.openLeftFlyoutRequested("wifi");
                        }
                    }
                }

                // Bluetooth (Click: mở bảng Bluetooth nối khung)
                Item {
                    width: 26; height: 26
                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: bar.sysStats.btEnabled ? Icons.btOn : Icons.btOff
                        iconSize: 18
                        filled: bar.sysStats.btEnabled
                        color: bar.sysStats.btEnabled ? DesignTokens.accent : DesignTokens.textSecondary
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.openLeftFlyoutRequested("bluetooth")
                    }
                }

                // Power Profile (Click: mở bảng 3 chế độ Tiết kiệm / Cân bằng / Full)
                Item {
                    width: 26; height: 26
                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: bar.powerMode.profile === "full"
                              ? Icons.powerFull
                              : (bar.powerMode.profile === "balanced" ? Icons.powerBalanced : Icons.powerEco)
                        iconSize: 18
                        filled: bar.powerMode.profile === "full"
                        color: bar.powerMode.profile === "full" ? DesignTokens.primary : DesignTokens.iconWarm
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.openLeftFlyoutRequested("power")
                    }
                }
            }
        }

        // ── 8. POWER BUTTON (wlogout) ────────────────────────────────────────
        IconButton {
            id: powerBtn
            Layout.alignment: Qt.AlignHCenter
            iconName: Icons.power
            danger: true
            iconSize: 20
            onClicked: bar.togglePowerMenuRequested()
        }
    }
}
