import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../core"
import "../components"
import "../services"

// Module B: Top Hub extruded seamlessly from the top 8px frame.
// FIX: `mask: Region { item: maskTarget }` binds to a STATIC non-transformed Item
// so clicking all 4 tabs & hover-exit auto-close ALWAYS work 100% reliably on Wayland!
PanelWindow {
    id: hub

    required property ShellScreen targetScreen
    required property HyprlandAdapter hyprland
    required property PowerModeAdapter powerMode
    required property SystemStatsAdapter sysStats
    required property MediaAdapter media
    property int activeTab: 0
    property bool open: false

    signal closeRequested()
    signal closedFinished()

    property bool _shown: false
    property bool _closingPending: false
    property real _reveal: _shown ? 1.0 : 0.0

    Behavior on _reveal {
        enabled: MotionTokens.animationsEnabled
        SpringAnimation {
            spring: MotionTokens.sprPanel
            damping: MotionTokens.dmpPanel
            epsilon: MotionTokens.eppScale
        }
    }

    on_RevealChanged: {
        if (!hub.open && hub._closingPending && _reveal <= 0.015) {
            hub._closingPending = false;
            unloadTimer.stop();
            hub.closedFinished();
        }
    }

    screen: targetScreen
    visible: true

    anchors {
        top: true
    }
    margins.top: DesignTokens.frameThickness

    readonly property int panelWidth: 744
    readonly property int panelHeight: 376

    implicitWidth: panelWidth + DesignTokens.junctionRadius * 2 + 8
    implicitHeight: panelHeight + 8
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "cybershell-tophub"

    // STATIC non-transformed mask -> 100% reliable clicks & hover-out on Wayland!
    mask: Region {
        item: maskTarget
    }

    SystemClock {
        id: hubClock
        precision: SystemClock.Minutes
    }

    Component.onCompleted: {
        openKick.start();
        initialIdleClose.start();
    }

    onOpenChanged: {
        if (open) {
            _closingPending = false;
            unloadTimer.stop();
            if (!openKick.running) _shown = true;
            initialIdleClose.restart();
        } else {
            openKick.stop();
            initialIdleClose.stop();
            leaveTimer.stop();
            _shown = false;
            if (!MotionTokens.animationsEnabled || _reveal <= 0.015) {
                _closingPending = false;
                hub.closedFinished();
            } else {
                _closingPending = true;
                unloadTimer.restart();
            }
        }
    }

    Timer {
        id: openKick
        interval: MotionTokens.animationsEnabled ? 48 : 0
        repeat: false
        onTriggered: if (hub.open) hub._shown = true
    }

    Timer {
        id: unloadTimer
        interval: 680
        repeat: false
        onTriggered: {
            if (!hub.open && hub._closingPending) {
                hub._closingPending = false;
                hub.closedFinished();
            }
        }
    }

    Timer {
        id: initialIdleClose
        interval: 2200
        repeat: false
        onTriggered: {
            if (hub.open && !hubHover.hovered) hub.closeRequested();
        }
    }

    Timer {
        id: leaveTimer
        interval: 320
        repeat: false
        onTriggered: {
            if (hub.open && !hubHover.hovered) hub.closeRequested();
        }
    }

    readonly property var calendarCells: {
        var now = hubClock.date;
        var y = now.getFullYear();
        var m = now.getMonth();
        var today = now.getDate();
        var first = new Date(y, m, 1);
        var startOffset = (first.getDay() + 6) % 7;
        var daysInMonth = new Date(y, m + 1, 0).getDate();
        var prevDays = new Date(y, m, 0).getDate();
        var cells = [];
        for (var i = 0; i < 42; i++) {
            var dayNum;
            var inMonth = false;
            var isToday = false;
            if (i < startOffset) {
                dayNum = prevDays - startOffset + i + 1;
            } else if (i < startOffset + daysInMonth) {
                dayNum = i - startOffset + 1;
                inMonth = true;
                isToday = (dayNum === today);
            } else {
                dayNum = i - startOffset - daysInMonth + 1;
            }
            cells.push({ day: dayNum, inMonth: inMonth, isToday: isToday });
        }
        return cells;
    }

    // Static hit-box anchored at open position (never transformed)
    Item {
        id: maskTarget
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: hub.panelWidth + DesignTokens.junctionRadius * 2
        height: hub.panelHeight
        clip: true

        HoverHandler {
            id: hubHover
            onHoveredChanged: {
                if (hovered) {
                    initialIdleClose.stop();
                    leaveTimer.stop();
                } else {
                    leaveTimer.restart();
                }
            }
        }

        // Animated visual container
        Item {
            id: hubContainer
            anchors.fill: parent
            transform: [
                Scale {
                    origin.x: hubContainer.width / 2
                    origin.y: 0
                    xScale: 1.0
                    yScale: 0.86 + 0.14 * hub._reveal
                },
                Translate {
                    y: -(hub.panelHeight + 12) * (1.0 - hub._reveal)
                }
            ]

            InvertedCorner {
                x: 1
                y: 0
                radius: DesignTokens.junctionRadius
                orientation: "top-right"
                color: DesignTokens.frame
            }

            Rectangle {
                id: hubBody
                x: DesignTokens.junctionRadius
                y: 0
                width: hub.panelWidth
                height: hub.panelHeight
                color: DesignTokens.frame
                topLeftRadius: 0
                topRightRadius: 0
                bottomLeftRadius: DesignTokens.panelRadius
                bottomRightRadius: DesignTokens.panelRadius

                // ── TAB BAR ──────────────────────────────────────────────────
                RowLayout {
                    id: tabBar
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 8
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    height: 46
                    spacing: 8

                    Repeater {
                        model: [
                            { icon: Icons.dashboard,   label: "Dashboard" },
                            { icon: Icons.media,       label: "Media" },
                            { icon: Icons.performance, label: "Performance" },
                            { icon: Icons.workspaces,  label: "Workspaces" }
                        ]

                        delegate: Item {
                            required property var modelData
                            required property int index
                            readonly property bool selected: hub.activeTab === index

                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                color: selected ? DesignTokens.surfaceCard : (tabMouse.containsMouse ? DesignTokens.surfaceRaised : "transparent")
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: 2

                                MaterialIcon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    icon: modelData.icon
                                    iconSize: 19
                                    filled: selected
                                    color: selected ? DesignTokens.primary : DesignTokens.textSecondary
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.label
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: DesignTokens.fontSizeSm
                                    font.weight: selected ? Font.DemiBold : Font.Medium
                                    color: selected ? DesignTokens.primary : DesignTokens.textSecondary
                                }
                            }

                            Rectangle {
                                visible: selected
                                width: 44; height: 2; radius: 1
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                color: DesignTokens.primary
                            }

                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: hub.activeTab = index
                            }
                        }
                    }
                }

                Rectangle {
                    id: divider
                    anchors.top: tabBar.bottom
                    anchors.topMargin: 8
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    height: 1
                    color: DesignTokens.outlineSubtle
                }

                // ── TAB CONTENT AREA (Smooth horizontal carousel slide between 4 tabs!)
                Item {
                    id: contentArea
                    anchors.top: divider.bottom
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 12
                    anchors.bottomMargin: 14
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    clip: true

                    Item {
                        id: tabTrack
                        y: 0
                        height: contentArea.height
                        width: contentArea.width * 4
                        x: -hub.activeTab * contentArea.width

                        Behavior on x {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
                        }

                    // ── TAB 0: DASHBOARD ─────────────────────────────────────
                    Item {
                        x: 0; y: 0
                        width: contentArea.width; height: contentArea.height

                        readonly property int rightColW: 196
                        readonly property int leftAreaW: width - rightColW - 12
                        readonly property int topRowH: 82
                        readonly property int botRowH: height - topRowH - 10

                        // Top-Left: Temp + Mode
                        Rectangle {
                            x: 0; y: 0
                            width: 168; height: parent.topRowH
                            radius: DesignTokens.cardRadius
                            color: DesignTokens.surfaceCard

                            Row {
                                anchors.centerIn: parent
                                spacing: 10

                                MaterialIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon: Icons.temp
                                    iconSize: 30
                                    filled: true
                                    color: DesignTokens.primary
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1
                                    Text {
                                        text: (hub.sysStats.cpuTempC > 0 ? hub.sysStats.cpuTempC : "--") + "°C"
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 22
                                        font.weight: Font.Bold
                                        color: DesignTokens.textPrimary
                                    }
                                    Text {
                                        text: hub.powerMode.isLite ? "Lite Mode" : "Full Mode"
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: DesignTokens.textSecondary
                                    }
                                }
                            }
                        }

                        // Top-Center: Arch Linux / Hyprland / Uptime
                        Rectangle {
                            x: 178; y: 0
                            width: parent.leftAreaW - 178; height: parent.topRowH
                            radius: DesignTokens.cardRadius
                            color: DesignTokens.surfaceCard

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 16
                                spacing: 14

                                Rectangle {
                                    width: 48; height: 48; radius: 24
                                    color: DesignTokens.primarySoft
                                    border.width: 2
                                    border.color: DesignTokens.primary
                                    anchors.verticalCenter: parent.verticalCenter

                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        icon: Icons.desktop
                                        iconSize: 24
                                        filled: true
                                        color: DesignTokens.primary
                                    }
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 3

                                    Text {
                                        text: hub.sysStats.osName
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: DesignTokens.textPrimary
                                    }
                                    Text {
                                        text: hub.sysStats.wmName + " · WS " + hub.hyprland.activeWorkspaceId
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 11
                                        color: DesignTokens.textSecondary
                                    }
                                    Text {
                                        text: hub.sysStats.uptimeText
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 11
                                        color: DesignTokens.textSecondary
                                    }
                                }
                            }
                        }

                        // Bottom-Left: Vertical Clock
                        Rectangle {
                            x: 0; y: parent.topRowH + 10
                            width: 78; height: parent.botRowH
                            radius: DesignTokens.cardRadius
                            color: DesignTokens.surfaceCard

                            Column {
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: Qt.formatDateTime(hubClock.date, "HH")
                                    font.family: DesignTokens.fontMono
                                    font.pixelSize: 24
                                    font.bold: true
                                    color: DesignTokens.textPrimary
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "•••"
                                    font.pixelSize: 10
                                    color: DesignTokens.primary
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: Qt.formatDateTime(hubClock.date, "mm")
                                    font.family: DesignTokens.fontMono
                                    font.pixelSize: 24
                                    font.bold: true
                                    color: DesignTokens.primary
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: Qt.formatDateTime(hubClock.date, "ddd, d")
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: DesignTokens.textSecondary
                                }
                            }
                        }

                        // Bottom-Center: Month Calendar
                        Rectangle {
                            x: 88; y: parent.topRowH + 10
                            width: parent.leftAreaW - 88 - 86; height: parent.botRowH
                            radius: DesignTokens.cardRadius
                            color: DesignTokens.surfaceCard

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 16
                                    Repeater {
                                        model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                                        delegate: Text {
                                            required property string modelData
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: modelData
                                            font.family: DesignTokens.fontUi
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                            color: DesignTokens.textSecondary
                                        }
                                    }
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    columns: 7
                                    rowSpacing: 2
                                    columnSpacing: 2

                                    Repeater {
                                        model: hub.calendarCells
                                        delegate: Item {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true

                                            Rectangle {
                                                visible: modelData.isToday
                                                anchors.centerIn: parent
                                                width: 22; height: 22; radius: 11
                                                color: DesignTokens.primary
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: String(modelData.day)
                                                font.family: DesignTokens.fontUi
                                                font.pixelSize: 11
                                                font.weight: modelData.isToday ? Font.Bold : Font.Medium
                                                color: modelData.isToday
                                                     ? DesignTokens.textOnPrimary
                                                     : (modelData.inMonth ? DesignTokens.textPrimary : DesignTokens.textMuted)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Bottom Mini-Bars: CPU / RAM / Disk
                        Rectangle {
                            x: parent.leftAreaW - 76; y: parent.topRowH + 10
                            width: 76; height: parent.botRowH
                            radius: DesignTokens.cardRadius
                            color: DesignTokens.surfaceCard

                            Row {
                                anchors.centerIn: parent
                                spacing: 10

                                Repeater {
                                    model: [
                                        { pct: hub.sysStats.cpuPercent,  icon: Icons.cpu,  col: DesignTokens.primary },
                                        { pct: hub.sysStats.memPercent,  icon: Icons.ram,  col: DesignTokens.accent },
                                        { pct: hub.sysStats.diskPercent, icon: Icons.disk, col: DesignTokens.success }
                                    ]

                                    delegate: Column {
                                        required property var modelData
                                        spacing: 5

                                        Rectangle {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: 7; height: 126; radius: 4
                                            color: DesignTokens.surfaceRaised

                                            Rectangle {
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                height: Math.max(8, Math.round(parent.height * Math.min(100, modelData.pct) / 100.0))
                                                radius: 4
                                                color: modelData.col
                                            }
                                        }

                                        MaterialIcon {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            icon: modelData.icon
                                            iconSize: 14
                                            color: modelData.col
                                        }
                                    }
                                }
                            }
                        }

                        // Far-Right: Compact Media Player
                        Rectangle {
                            x: parent.leftAreaW + 12; y: 0
                            width: parent.rightColW; height: parent.height
                            radius: DesignTokens.cardRadius
                            color: DesignTokens.surfaceCard

                            Column {
                                anchors.centerIn: parent
                                width: parent.width - 20
                                spacing: 10

                                ClippingRectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 108; height: 108; radius: 54
                                    color: DesignTokens.surfaceRaised
                                    border.width: 2
                                    border.color: DesignTokens.primary

                                    Image {
                                        anchors.fill: parent
                                        visible: hub.media.trackArtUrl.length > 0
                                        source: hub.media.trackArtUrl
                                        fillMode: Image.PreserveAspectCrop
                                        smooth: true
                                    }
                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        visible: hub.media.trackArtUrl.length === 0
                                        icon: Icons.media
                                        iconSize: 40
                                        filled: true
                                        color: DesignTokens.primary
                                    }
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: hub.media.trackTitle
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: DesignTokens.textPrimary
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: hub.media.trackArtist
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: 11
                                    color: DesignTokens.textSecondary
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 16

                                    MaterialIcon {
                                        icon: Icons.prev
                                        iconSize: 22
                                        color: DesignTokens.textPrimary
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hub.media.previous() }
                                    }
                                    MaterialIcon {
                                        icon: hub.media.isPlaying ? Icons.pause : Icons.play
                                        iconSize: 26
                                        filled: true
                                        color: DesignTokens.primary
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hub.media.togglePlay() }
                                    }
                                    MaterialIcon {
                                        icon: Icons.next
                                        iconSize: 22
                                        color: DesignTokens.textPrimary
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hub.media.next() }
                                    }
                                }
                            }
                        }
                    }

                    // ── TAB 1: MEDIA ─────────────────────────────────────────
                    RowLayout {
                        x: contentArea.width; y: 0
                        width: contentArea.width; height: contentArea.height
                        spacing: 24

                        Item {
                            Layout.preferredWidth: 214
                            Layout.fillHeight: true

                            RadialVisualizer {
                                anchors.centerIn: parent
                                active: hub.open && hub.activeTab === 1
                                playing: hub.media.isPlaying
                                innerRadius: 68
                                barColor: DesignTokens.primary
                            }

                            ClippingRectangle {
                                anchors.centerIn: parent
                                width: 132; height: 132; radius: 66
                                color: DesignTokens.surfaceCard
                                border.width: 3
                                border.color: DesignTokens.primary

                                Image {
                                    anchors.fill: parent
                                    visible: hub.media.trackArtUrl.length > 0
                                    source: hub.media.trackArtUrl
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                }
                                MaterialIcon {
                                    anchors.centerIn: parent
                                    visible: hub.media.trackArtUrl.length === 0
                                    icon: Icons.media
                                    iconSize: 48
                                    filled: true
                                    color: DesignTokens.primary
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 10

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: hub.media.trackTitle
                                font.family: DesignTokens.fontUi
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                                color: DesignTokens.textPrimary
                            }
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: hub.media.trackAlbum.length > 0 ? (hub.media.trackArtist + " · " + hub.media.trackAlbum) : hub.media.trackArtist
                                font.family: DesignTokens.fontUi
                                font.pixelSize: DesignTokens.fontSizeSm
                                color: DesignTokens.textSecondary
                            }

                            Row {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 20

                                IconButton { iconName: Icons.prev; iconSize: 22; onClicked: hub.media.previous() }
                                Rectangle {
                                    width: 48; height: 48; radius: 24
                                    color: DesignTokens.primary
                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        icon: hub.media.isPlaying ? Icons.pause : Icons.play
                                        iconSize: 26
                                        filled: true
                                        color: DesignTokens.textOnPrimary
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hub.media.togglePlay() }
                                }
                                IconButton { iconName: Icons.next; iconSize: 22; onClicked: hub.media.next() }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.maximumWidth: 320
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 4

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 6; radius: 3
                                    color: DesignTokens.surfaceRaised
                                    Rectangle {
                                        height: parent.height
                                        width: Math.round(parent.width * Math.max(0, Math.min(1, hub.media.position / hub.media.length)))
                                        radius: 3
                                        color: DesignTokens.primary
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: hub.media.formatTime(hub.media.position); font.family: DesignTokens.fontMono; font.pixelSize: 10; color: DesignTokens.textSecondary }
                                    Item { Layout.fillWidth: true }
                                    Text { text: hub.media.formatTime(hub.media.length); font.family: DesignTokens.fontMono; font.pixelSize: 10; color: DesignTokens.textSecondary }
                                }
                            }

                            Row {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 8

                                Repeater {
                                    model: hub.media.playerCount
                                    delegate: Rectangle {
                                        required property int index
                                        readonly property bool isCur: hub.media.selectedIndex === index
                                        height: 26
                                        width: pLabel.implicitWidth + 20
                                        radius: 13
                                        color: isCur ? DesignTokens.primarySoft : DesignTokens.surfaceCard
                                        border.width: isCur ? 1 : 0
                                        border.color: DesignTokens.primary

                                        Text {
                                            id: pLabel
                                            anchors.centerIn: parent
                                            text: hub.media.players[index] ? (hub.media.players[index].identity || "Player") : "Player"
                                            font.family: DesignTokens.fontUi
                                            font.pixelSize: 10
                                            color: isCur ? DesignTokens.primary : DesignTokens.textSecondary
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hub.media.selectPlayer(index) }
                                    }
                                }
                            }
                        }
                    }

                    // ── TAB 2: PERFORMANCE ───────────────────────────────────
                    Item {
                        x: contentArea.width * 2; y: 0
                        width: contentArea.width; height: contentArea.height
                        Row {
                            anchors.centerIn: parent
                        spacing: 22

                        CircularGauge {
                            gaugeSize: 148
                            primaryRatio: Math.min(1.0, hub.sysStats.gpuTempC / 95.0)
                            secondaryRatio: hub.sysStats.gpuPercent / 100.0
                            mainValue: (hub.sysStats.gpuTempC > 0 ? hub.sysStats.gpuTempC : "--") + "°C"
                            mainLabel: "iGPU temp"
                            sideValue: hub.sysStats.gpuPercent + "%"
                            sideLabel: "Load"
                        }

                        CircularGauge {
                            gaugeSize: 164
                            primaryRatio: Math.min(1.0, hub.sysStats.cpuTempC / 95.0)
                            secondaryRatio: hub.sysStats.cpuPercent / 100.0
                            mainValue: (hub.sysStats.cpuTempC > 0 ? hub.sysStats.cpuTempC : "--") + "°C"
                            mainLabel: "CPU temp"
                            sideValue: hub.sysStats.cpuPercent + "%"
                            sideLabel: "Usage"
                        }

                        CircularGauge {
                            gaugeSize: 148
                            primaryRatio: hub.sysStats.memPercent / 100.0
                            secondaryRatio: hub.sysStats.diskPercent / 100.0
                            mainValue: hub.sysStats.memUsedGiB.toFixed(1) + "GiB"
                            mainLabel: "Memory"
                            sideValue: Math.round(hub.sysStats.diskUsedGiB) + "GiB"
                            sideLabel: "Storage"
                        }
                    }

                    }

                    // ── TAB 3: WORKSPACES ────────────────────────────────────
                    GridLayout {
                        x: contentArea.width * 3; y: 0
                        width: contentArea.width; height: contentArea.height
                        columns: 3
                        rowSpacing: 12
                        columnSpacing: 12

                        Repeater {
                            model: Math.max(6, hub.hyprland.workspaceCount)
                            delegate: Rectangle {
                                required property int index
                                readonly property int wsId: index + 1
                                readonly property bool isActive: hub.hyprland.activeWorkspaceId === wsId
                                readonly property bool isOccupied: (hub.hyprland.occupiedMask & (1 << wsId)) !== 0

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: DesignTokens.cardRadius
                                color: isActive ? DesignTokens.primarySoft : DesignTokens.surfaceCard
                                border.width: isActive ? 2 : 1
                                border.color: isActive ? DesignTokens.primary : DesignTokens.outlineSubtle

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "Workspace " + wsId
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: isActive ? DesignTokens.primary : DesignTokens.textPrimary
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: isActive ? "Đang hoạt động" : (isOccupied ? "Có ứng dụng" : "Trống")
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 10
                                        color: DesignTokens.textSecondary
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        hub.hyprland.activateWorkspace(wsId);
                                        hub.closeRequested();
                                    }
                                }
                            }
                        }
                    }
                    }
                }
            }

            InvertedCorner {
                x: DesignTokens.junctionRadius + hub.panelWidth - 1
                y: 0
                radius: DesignTokens.junctionRadius
                orientation: "top-left"
                color: DesignTokens.frame
            }
        }
    }
}
