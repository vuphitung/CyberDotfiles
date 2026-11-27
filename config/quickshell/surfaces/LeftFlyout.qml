import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import "../core"
import "../components"
import "../services"

// Module F: Seamless Left-Bottom Extruded Flyout (Wi-Fi · Bluetooth · 3 Power Profiles).
// Uses shared SlideDrawer (edge: "left") for identical silky glide-in & glide-out,
// instant <40ms Wi-Fi list (--rescan no), zero emoji icons (100% MaterialIcon),
// and crisp white active icons (DesignTokens.textOnPrimary).
PanelWindow {
    id: flyout

    required property ShellScreen targetScreen
    required property ConnectivityAdapter connectivity
    required property PowerModeAdapter powerMode
    property string mode: "wifi"
    property var trayItem: null
    property var _menuStack: []
    property bool open: false

    signal closeRequested()
    signal closedFinished()

    property string _pwTargetSsid: ""
    readonly property var _activeMenuHandle: (_menuStack.length > 0)
        ? _menuStack[_menuStack.length - 1]
        : (trayItem && trayItem.menu ? trayItem.menu : null)
    readonly property int trayMenuContentHeight: {
        var cnt = (trayMenuOpener.children && trayMenuOpener.children.values) ? trayMenuOpener.children.values.length : 0;
        var extra = (_menuStack.length > 0 ? 44 : 0) + 46;
        return Math.round(cnt * 34 + extra);
    }

    QsMenuOpener {
        id: trayMenuOpener
        menu: flyout._activeMenuHandle
    }

    onTrayItemChanged: _menuStack = []

    screen: targetScreen
    visible: true

    anchors {
        left: true
        bottom: true
    }
    margins.left: DesignTokens.leftBarWidth
    margins.bottom: DesignTokens.frameThickness

    readonly property int drawerWidth: mode === "power" ? 284 : (mode === "tray" ? 286 : 344)
    readonly property int drawerHeight: {
        if (mode === "power") return 162;
        if (mode === "tray") return Math.max(132, Math.min(410, trayMenuContentHeight));
        if (mode === "wifi") return _pwTargetSsid.length > 0 ? 416 : 368;
        return 332;
    }

    implicitWidth: 344 + DesignTokens.junctionRadius + 4
    implicitHeight: 416 + DesignTokens.junctionRadius + 4
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (_pwTargetSsid.length > 0 && open) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "cybershell-left-flyout"

    mask: Region {
        item: maskTarget
    }

    function refreshCurrentMode() {
        _pwTargetSsid = "";
        if (mode === "wifi") connectivity.refreshWifiFast();
        else if (mode === "bluetooth") connectivity.refreshBluetooth();
        else if (mode === "power") powerMode.refreshBattery();
    }

    Timer {
        id: refreshDelayTimer
        interval: MotionTokens.animationsEnabled ? 90 : 0
        repeat: false
        onTriggered: if (flyout.open) flyout.refreshCurrentMode()
    }

    Component.onCompleted: refreshDelayTimer.restart()
    onModeChanged: if (open) refreshDelayTimer.restart()
    onOpenChanged: {
        if (open) {
            refreshDelayTimer.restart();
        } else {
            refreshDelayTimer.stop();
            leaveTimer.stop();
            _pwTargetSsid = "";
        }
    }

    Timer {
        id: leaveTimer
        interval: 420
        repeat: false
        onTriggered: {
            if (flyout.open && !flyHover.hovered && flyout._pwTargetSsid.length === 0) {
                flyout.closeRequested();
            }
        }
    }

    Item {
        id: maskTarget
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: body.width + DesignTokens.junctionRadius
        height: body.height + DesignTokens.junctionRadius

        HoverHandler {
            id: flyHover
            onHoveredChanged: {
                if (hovered) leaveTimer.stop();
                else leaveTimer.restart();
            }
        }

        SlideDrawer {
            anchors.fill: parent
            edge: "left"
            open: flyout.open
            travelDistance: flyout.drawerWidth + DesignTokens.junctionRadius
            onClosedFinished: flyout.closedFinished()

            InvertedCorner {
                x: 0
                anchors.bottom: body.top
                anchors.bottomMargin: -1
                radius: DesignTokens.junctionRadius
                orientation: "bottom-left"
                color: DesignTokens.frame
            }

            Rectangle {
                id: body
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                width: flyout.drawerWidth
                height: flyout.drawerHeight
                clip: true
                color: DesignTokens.frame
                topLeftRadius: 0
                bottomLeftRadius: 0
                bottomRightRadius: 0
                topRightRadius: 20

                Behavior on width {
                    enabled: MotionTokens.animationsEnabled
                    SpringAnimation {
                        spring: MotionTokens.sprTight
                        damping: MotionTokens.dmpTight
                        epsilon: MotionTokens.eppPx
                    }
                }
                Behavior on height {
                    enabled: MotionTokens.animationsEnabled
                    SpringAnimation {
                        spring: MotionTokens.sprLoose
                        damping: MotionTokens.dmpLoose
                        epsilon: MotionTokens.eppPx
                    }
                }

                // ── VIEW 1: MODERN WI-FI (Instant load, zero emoji, Connected Hero Card)
                FlyoutFace {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10
                    active: flyout.mode === "wifi"

                    // Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        MaterialIcon {
                            icon: flyout.connectivity.wifiEnabled ? Icons.wifiOn : Icons.wifiOff
                            iconSize: 22
                            filled: flyout.connectivity.wifiEnabled
                            color: flyout.connectivity.wifiEnabled ? DesignTokens.primary : DesignTokens.textMuted
                        }
                        Text {
                            text: "Wi-Fi"
                            font.family: DesignTokens.fontUi
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            color: DesignTokens.textPrimary
                        }
                        Item { Layout.fillWidth: true }

                        IconButton {
                            implicitWidth: 30; implicitHeight: 30
                            iconName: Icons.refresh
                            iconSize: 18
                            iconColor: DesignTokens.iconWarm
                            onClicked: flyout.connectivity.rescanWifi()
                        }

                        Rectangle {
                            implicitWidth: 48; implicitHeight: 26; radius: 13
                            color: flyout.connectivity.wifiEnabled ? DesignTokens.primary : DesignTokens.surfaceCard
                            border.width: flyout.connectivity.wifiEnabled ? 0 : 1
                            border.color: DesignTokens.outlineSubtle

                            Text {
                                anchors.centerIn: parent
                                text: flyout.connectivity.wifiEnabled ? "ON" : "OFF"
                                font.family: DesignTokens.fontMono
                                font.pixelSize: 11
                                font.bold: true
                                color: flyout.connectivity.wifiEnabled ? DesignTokens.textOnPrimary : DesignTokens.textSecondary
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: flyout.connectivity.toggleWifi()
                            }
                        }
                    }

                    // Connected Hero Card (shown prominently when connected)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 58
                        radius: 14
                        visible: flyout.connectivity.wifiEnabled && flyout.connectivity.connectedSsid.length > 0
                        color: DesignTokens.primarySoft
                        border.width: 1
                        border.color: DesignTokens.primary

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Rectangle {
                                width: 36; height: 36; radius: 11
                                color: DesignTokens.primary

                                MaterialIcon {
                                    anchors.centerIn: parent
                                    icon: Icons.wifiOn
                                    iconSize: 20
                                    filled: true
                                    color: DesignTokens.textOnPrimary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: flyout.connectivity.connectedSsid
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: DesignTokens.textPrimary
                                }
                                Text {
                                    text: "Đang kết nối · " + flyout.connectivity.connectedMeta
                                    font.family: DesignTokens.fontMono
                                    font.pixelSize: 10
                                    color: DesignTokens.primary
                                }
                            }

                            Rectangle {
                                implicitWidth: 46; implicitHeight: 26; radius: 8
                                color: discMouse.containsMouse ? DesignTokens.primary : DesignTokens.frame

                                Text {
                                    anchors.centerIn: parent
                                    text: "Ngắt"
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: discMouse.containsMouse ? DesignTokens.textOnPrimary : DesignTokens.primary
                                }
                                MouseArea {
                                    id: discMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: flyout.connectivity.disconnectWifi(flyout.connectivity.connectedSsid)
                                }
                            }
                        }
                    }

                    // Status message banner (connecting / scanning)
                    Text {
                        Layout.fillWidth: true
                        visible: flyout.connectivity.wifiStatusMsg.length > 0
                        elide: Text.ElideRight
                        text: flyout.connectivity.wifiStatusMsg
                        font.family: DesignTokens.fontMono
                        font.pixelSize: 11
                        color: DesignTokens.primary
                    }

                    // Inline Password Input
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: 10
                        visible: flyout._pwTargetSsid.length > 0
                        color: DesignTokens.surfaceCard
                        border.width: 1
                        border.color: DesignTokens.accent

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            spacing: 6

                            MaterialIcon { icon: Icons.lock; iconSize: 16; color: DesignTokens.accent }

                            TextInput {
                                id: pwInput
                                Layout.fillWidth: true
                                echoMode: TextInput.Password
                                color: DesignTokens.textPrimary
                                font.family: DesignTokens.fontUi
                                font.pixelSize: 12
                                clip: true

                                Text {
                                    visible: pwInput.text.length === 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Mật khẩu cho " + flyout._pwTargetSsid + "..."
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: 11
                                    color: DesignTokens.textMuted
                                }

                                Keys.onEscapePressed: { pwInput.text = ""; flyout._pwTargetSsid = ""; }
                                Keys.onReturnPressed: {
                                    flyout.connectivity.connectWifi(flyout._pwTargetSsid, pwInput.text);
                                    pwInput.text = "";
                                    flyout._pwTargetSsid = "";
                                }
                            }

                            Rectangle {
                                implicitWidth: 50; implicitHeight: 24; radius: 7
                                color: DesignTokens.primary
                                Text {
                                    anchors.centerIn: parent
                                    text: "Vào"
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: DesignTokens.textOnPrimary
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        flyout.connectivity.connectWifi(flyout._pwTargetSsid, pwInput.text);
                                        pwInput.text = "";
                                        flyout._pwTargetSsid = "";
                                    }
                                }
                            }
                        }
                    }

                    // Available Networks List (crisp MaterialIcon tiles, zero emoji)
                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 7
                        model: flyout.connectivity.wifiModel

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: 52
                            radius: 13
                            color: wRowMouse.containsMouse ? DesignTokens.surfaceHover : DesignTokens.surfaceCard
                            border.width: 1
                            border.color: DesignTokens.outlineSubtle

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                // Crisp MaterialIcon signal tile
                                Rectangle {
                                    width: 34; height: 34; radius: 10
                                    color: DesignTokens.surfaceRaised

                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        icon: model.secured ? Icons.wifiLock : Icons.wifiOn
                                        iconSize: 19
                                        filled: model.signal >= 70
                                        color: DesignTokens.iconWarm
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: model.ssid
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: DesignTokens.textPrimary
                                    }
                                    Row {
                                        spacing: 5
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: model.subtitle
                                            font.family: DesignTokens.fontMono
                                            font.pixelSize: 10
                                            color: DesignTokens.textSecondary
                                        }
                                        MaterialIcon {
                                            visible: model.secured
                                            anchors.verticalCenter: parent.verticalCenter
                                            icon: Icons.lock
                                            iconSize: 12
                                            color: DesignTokens.textMuted
                                        }
                                    }
                                }

                                Rectangle {
                                    implicitWidth: 58; implicitHeight: 24; radius: 7
                                    color: wRowMouse.containsMouse ? DesignTokens.primarySoft : DesignTokens.surfaceRaised

                                    Text {
                                        anchors.centerIn: parent
                                        text: "Kết nối"
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                        color: wRowMouse.containsMouse ? DesignTokens.primary : DesignTokens.textSecondary
                                    }
                                }
                            }

                            MouseArea {
                                id: wRowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: function(m) {
                                    if (m.button === Qt.RightButton && model.secured) {
                                        flyout._pwTargetSsid = model.ssid;
                                        pwInput.forceActiveFocus();
                                    } else {
                                        flyout.connectivity.connectWifi(model.ssid, "");
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Chuột phải để nhập mật khẩu"
                            font.family: DesignTokens.fontUi
                            font.pixelSize: 10
                            color: DesignTokens.textMuted
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: flyout.connectivity.wifiInterface + " · Live"
                            font.family: DesignTokens.fontMono
                            font.pixelSize: 10
                            color: DesignTokens.textSecondary
                        }
                    }
                }

                // ── VIEW 2: BLUETOOTH ────────────────────────────────────────
                FlyoutFace {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10
                    active: flyout.mode === "bluetooth"

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        MaterialIcon {
                            icon: flyout.connectivity.btPowered ? Icons.btOn : Icons.btOff
                            iconSize: 22
                            filled: flyout.connectivity.btPowered
                            color: flyout.connectivity.btPowered ? DesignTokens.accent : DesignTokens.textMuted
                        }
                        Text {
                            text: "Bluetooth"
                            font.family: DesignTokens.fontUi
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            color: DesignTokens.textPrimary
                        }
                        Item { Layout.fillWidth: true }

                        IconButton {
                            implicitWidth: 30; implicitHeight: 30
                            iconName: Icons.refresh
                            iconSize: 18
                            iconColor: DesignTokens.iconWarm
                            onClicked: flyout.connectivity.scanBluetooth()
                        }

                        Rectangle {
                            implicitWidth: 48; implicitHeight: 26; radius: 13
                            color: flyout.connectivity.btPowered ? DesignTokens.accent : DesignTokens.surfaceCard
                            border.width: flyout.connectivity.btPowered ? 0 : 1
                            border.color: DesignTokens.outlineSubtle

                            Text {
                                anchors.centerIn: parent
                                text: flyout.connectivity.btPowered ? "ON" : "OFF"
                                font.family: DesignTokens.fontMono
                                font.pixelSize: 11
                                font.bold: true
                                color: flyout.connectivity.btPowered ? "#ffffff" : DesignTokens.textSecondary
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: flyout.connectivity.toggleBluetooth()
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: flyout.connectivity.btStatusMsg.length > 0
                              ? flyout.connectivity.btStatusMsg
                              : (flyout.connectivity.btPowered
                                 ? (flyout.connectivity.btScanning ? "Đang quét thiết bị..." : "Nhấn thiết bị để kết nối / ngắt")
                                 : "Bluetooth đang tắt")
                        font.family: DesignTokens.fontMono
                        font.pixelSize: 11
                        color: DesignTokens.textSecondary
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 8
                        model: flyout.connectivity.btModel

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: 52
                            radius: 13
                            color: model.connected ? DesignTokens.accentSoft : (bRowMouse.containsMouse ? DesignTokens.surfaceHover : DesignTokens.surfaceCard)
                            border.width: 1
                            border.color: model.connected ? DesignTokens.accent : DesignTokens.outlineSubtle

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 12
                                spacing: 10

                                Rectangle {
                                    width: 34; height: 34; radius: 10
                                    color: model.connected ? DesignTokens.accent : DesignTokens.surfaceRaised

                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        icon: model.connected ? Icons.btConnected : Icons.btOn
                                        iconSize: 19
                                        filled: model.connected
                                        color: model.connected ? "#ffffff" : DesignTokens.iconWarm
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: model.name
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: DesignTokens.textPrimary
                                    }
                                    Text {
                                        text: model.subtitle
                                        font.family: DesignTokens.fontMono
                                        font.pixelSize: 10
                                        color: model.connected ? DesignTokens.accent : DesignTokens.textSecondary
                                    }
                                }

                                Text {
                                    text: model.connected ? "Ngắt" : "Kết nối"
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: model.connected ? DesignTokens.accent : DesignTokens.textSecondary
                                }
                            }

                            MouseArea {
                                id: bRowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: flyout.connectivity.toggleBtDevice(model.mac, model.connected, model.name)
                            }
                        }
                    }
                }

                // ── VIEW 3: REAL 3-MODE POWER PROFILES (Crisp white active icon!)
                FlyoutFace {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10
                    active: flyout.mode === "power"

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        MaterialIcon {
                            icon: flyout.powerMode.batteryStatus === "Charging" ? Icons.batteryCharge : Icons.batteryFull
                            iconSize: 18
                            filled: true
                            color: DesignTokens.primary
                        }
                        Text {
                            text: flyout.powerMode.hasBattery
                                  ? ("Pin: " + flyout.powerMode.batteryPercent + "% · " + flyout.powerMode.batteryStatus)
                                  : "AC Power"
                            font.family: DesignTokens.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: DesignTokens.textSecondary
                        }
                    }

                    Text {
                        text: "Chế độ: " + flyout.powerMode.profileDisplayName
                        font.family: DesignTokens.fontUi
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: DesignTokens.textPrimary
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 56
                        radius: 28
                        color: DesignTokens.surfaceCard

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 6

                            Repeater {
                                model: [
                                    { id: "eco",      icon: Icons.powerEco,      label: "Tiết kiệm" },
                                    { id: "balanced", icon: Icons.powerBalanced, label: "Cân bằng" },
                                    { id: "full",     icon: Icons.powerFull,     label: "Full" }
                                ]

                                delegate: Item {
                                    required property var modelData
                                    readonly property bool active: flyout.powerMode.profile === modelData.id

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: active ? 44 : 40
                                        height: active ? 44 : 40
                                        radius: width / 2
                                        color: active ? DesignTokens.primary : (pmMouse.containsMouse ? DesignTokens.surfaceRaised : "transparent")

                                        MaterialIcon {
                                            anchors.centerIn: parent
                                            icon: modelData.icon
                                            iconSize: 22
                                            filled: active
                                            color: active ? DesignTokens.textOnPrimary : DesignTokens.iconWarm
                                        }
                                    }

                                    MouseArea {
                                        id: pmMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: flyout.powerMode.setProfile(modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }

                // ── SYSTEM TRAY CONTEXT MENU (QsMenuOpener + Submenus + Back, like soramane 00:11) ──
                FlyoutFace {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6
                    active: flyout.mode === "tray"

                    // Compact app header
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        spacing: 8
                        Text {
                            text: (flyout.trayItem && flyout.trayItem.title && flyout.trayItem.title.length > 0)
                                ? flyout.trayItem.title
                                : ((flyout.trayItem && flyout.trayItem.id) ? flyout.trayItem.id : "Menu")
                            font.family: DesignTokens.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: DesignTokens.textSecondary
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 3
                        model: trayMenuOpener.children

                        delegate: Item {
                            id: menuRow
                            required property var modelData
                            width: ListView.view.width
                            height: modelData.isSeparator ? 10 : 32

                            // Separator line
                            Rectangle {
                                visible: modelData.isSeparator
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                height: 1
                                color: DesignTokens.outlineSubtle
                            }

                            // Menu Action / Submenu Item
                            Rectangle {
                                visible: !modelData.isSeparator
                                anchors.fill: parent
                                radius: 10
                                color: (modelData.enabled && rowMa.containsMouse) ? DesignTokens.surfaceHover : "transparent"
                                Behavior on color { enabled: MotionTokens.animationsEnabled; ColorAnimation { duration: 100 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    // Optional icon or check/radio state
                                    Item {
                                        width: 16; height: 16
                                        visible: (modelData.icon && modelData.icon.length > 0) || modelData.buttonType !== QsMenuButtonType.None
                                        Image {
                                            anchors.centerIn: parent
                                            width: 15; height: 15
                                            source: modelData.icon || ""
                                            sourceSize.width: 15; sourceSize.height: 15
                                            smooth: true
                                            visible: modelData.icon && modelData.icon.length > 0
                                        }
                                        MaterialIcon {
                                            anchors.centerIn: parent
                                            visible: (!modelData.icon || modelData.icon.length === 0) && modelData.buttonType !== QsMenuButtonType.None
                                            icon: modelData.buttonType === QsMenuButtonType.RadioButton
                                                ? (modelData.checkState === Qt.Checked ? "radio_button_checked" : "radio_button_unchecked")
                                                : (modelData.checkState === Qt.Checked ? "check_box" : "check_box_outline_blank")
                                            iconSize: 15
                                            color: modelData.checkState === Qt.Checked ? DesignTokens.primary : DesignTokens.textMuted
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.text || ""
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: modelData.enabled ? DesignTokens.textPrimary : DesignTokens.textMuted
                                        elide: Text.ElideRight
                                    }

                                    MaterialIcon {
                                        visible: modelData.hasChildren
                                        icon: "chevron_right"
                                        iconSize: 16
                                        color: DesignTokens.textMuted
                                    }
                                }

                                MouseArea {
                                    id: rowMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: modelData.enabled
                                    cursorShape: modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        if (modelData.hasChildren) {
                                            var nextStack = flyout._menuStack.slice();
                                            nextStack.push(modelData);
                                            flyout._menuStack = nextStack;
                                        } else {
                                            modelData.triggered();
                                            flyout._menuStack = [];
                                            flyout.closeRequested();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // "< Back" button when inside a submenu (just like soramane 00:12!)
                    Rectangle {
                        visible: flyout._menuStack.length > 0
                        Layout.fillWidth: true
                        height: 32
                        radius: 10
                        color: backMa.containsMouse ? DesignTokens.surfaceHover : DesignTokens.surfaceCard
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            spacing: 6
                            MaterialIcon { icon: "chevron_left"; iconSize: 16; color: DesignTokens.primary }
                            Text {
                                text: "Quay lại"
                                font.family: DesignTokens.fontUi
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: DesignTokens.primary
                            }
                        }
                        MouseArea {
                            id: backMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var prevStack = flyout._menuStack.slice();
                                prevStack.pop();
                                flyout._menuStack = prevStack;
                            }
                        }
                    }
                }
            }

            InvertedCorner {
                anchors.left: body.right
                anchors.leftMargin: -1
                anchors.bottom: parent.bottom
                radius: DesignTokens.junctionRadius
                orientation: "bottom-left"
                color: DesignTokens.frame
            }
        }
    }
}
