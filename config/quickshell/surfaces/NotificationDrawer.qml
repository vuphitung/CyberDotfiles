import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../core"
import "../components"
import "../services"

// Module E: Top-Right Notification Drawer & Live Toast Popups (v8.5).
// Fixes:
//   1. Cold-mount `_ready` gate guarantees the VERY FIRST notification from ANY app
//      ALWAYS extrudes smoothly from the right frame edge (never popping in suddenly).
//   2. Smooth header reveal + model-swap transition guard eliminates card overlap when
//      hovering top-right while a live toast popup is already visible.
//   3. Reuses SlideDrawer & MotionTokens (zero extra files or helpers).
PanelWindow {
    id: notifPanel

    required property ShellScreen targetScreen
    required property NotificationAdapter notifications
    property bool drawerOpen: false

    signal closeDrawerRequested()
    signal closedFinished()

    readonly property bool showingPopups: !drawerOpen && notifications.popupCount > 0
    readonly property bool activeVisible: drawerOpen || showingPopups

    property bool _ready: false
    property bool _clearingAll: false
    property bool _swappingModel: false

    readonly property int cardWidth: 348
    readonly property int computedHeight: {
        if (drawerOpen) {
            return Math.min(460, Math.max(124, 58 + notifications.historyModel.count * 74));
        }
        return Math.min(310, Math.max(82, 16 + notifications.popupCount * 74));
    }

    // Freeze height while closing so the drawer retracts cleanly without shrinking mid-exit
    property int _lockedHeight: computedHeight
    onComputedHeightChanged: if (activeVisible) _lockedHeight = computedHeight

    onDrawerOpenChanged: {
        // Suppress ListView add/remove overlap during popupModel <-> historyModel swap
        _swappingModel = true;
        swapGuardTimer.restart();
        if (drawerOpen) {
            initialIdleClose.restart();
        } else {
            initialIdleClose.stop();
            leaveCloseTimer.stop();
        }
    }

    onActiveVisibleChanged: {
        if (activeVisible) {
            _lockedHeight = computedHeight;
            if (drawerOpen) initialIdleClose.restart();
        } else {
            initialIdleClose.stop();
            leaveCloseTimer.stop();
            clearAnimTimer.stop();
            _clearingAll = false;
        }
    }

    screen: targetScreen
    visible: true

    anchors {
        top: true
        right: true
    }
    margins.top: DesignTokens.frameThickness
    margins.right: DesignTokens.frameThickness

    // Fixed max height prevents Wayland surface reallocation flicker when toasts stack
    implicitWidth: cardWidth + DesignTokens.junctionRadius + 4
    implicitHeight: 460 + DesignTokens.junctionRadius + 4
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "cybershell-notifications"

    mask: Region {
        item: maskTarget
    }

    Component.onCompleted: {
        mountReadyTimer.start();
        if (drawerOpen) initialIdleClose.start();
    }

    // Guarantees Wayland maps the hidden reveal=0 frame BEFORE SlideDrawer opens on toast #1!
    Timer {
        id: mountReadyTimer
        interval: MotionTokens.animationsEnabled ? 36 : 0
        repeat: false
        onTriggered: notifPanel._ready = true
    }

    Timer {
        id: swapGuardTimer
        interval: 40
        repeat: false
        onTriggered: notifPanel._swappingModel = false
    }

    Timer {
        id: initialIdleClose
        interval: 2200
        repeat: false
        onTriggered: {
            if (notifPanel.drawerOpen && !drawerHover.hovered) notifPanel.closeDrawerRequested();
        }
    }

    Timer {
        id: leaveCloseTimer
        interval: 320
        repeat: false
        onTriggered: {
            if (notifPanel.drawerOpen && !drawerHover.hovered) notifPanel.closeDrawerRequested();
        }
    }

    Timer {
        id: clearAnimTimer
        interval: MotionTokens.animationsEnabled ? 210 : 0
        repeat: false
        onTriggered: {
            notifPanel.notifications.clearAll();
            notifPanel._clearingAll = false;
        }
    }

    Item {
        id: maskTarget
        anchors.top: parent.top
        anchors.right: parent.right
        width: notifPanel.cardWidth + DesignTokens.junctionRadius
        height: body.height + DesignTokens.junctionRadius

        HoverHandler {
            id: drawerHover
            onHoveredChanged: {
                if (hovered) {
                    initialIdleClose.stop();
                    leaveCloseTimer.stop();
                } else if (notifPanel.drawerOpen) {
                    leaveCloseTimer.restart();
                }
            }
        }

        // Shared SlideDrawer: identical liquid extrusion out from right frame edge
        SlideDrawer {
            anchors.fill: parent
            edge: "right"
            open: notifPanel._ready && notifPanel.activeVisible
            travelDistance: notifPanel.cardWidth + DesignTokens.junctionRadius
            onClosedFinished: notifPanel.closedFinished()

            InvertedCorner {
                x: 1
                y: 0
                radius: DesignTokens.junctionRadius
                orientation: "top-right"
                color: DesignTokens.frame
            }

            Rectangle {
                id: body
                anchors.top: parent.top
                anchors.right: parent.right
                width: notifPanel.cardWidth
                height: notifPanel._lockedHeight
                clip: true
                color: DesignTokens.frame
                topLeftRadius: 0
                topRightRadius: 0
                bottomRightRadius: 0
                bottomLeftRadius: 18

                Behavior on height {
                    enabled: MotionTokens.animationsEnabled && notifPanel._ready
                    SpringAnimation {
                        spring: MotionTokens.sprLoose
                        damping: MotionTokens.dmpLoose
                        epsilon: MotionTokens.eppPx
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: notifPanel.drawerOpen ? 8 : 0

                    // Smoothly expands header when transitioning from live toast -> full drawer (zero overlap!)
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: notifPanel.drawerOpen ? 28 : 0
                        clip: true
                        opacity: notifPanel.drawerOpen ? 1.0 : 0.0
                        visible: Layout.preferredHeight > 0.5

                        Behavior on Layout.preferredHeight {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                        Behavior on opacity {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                        }

                        RowLayout {
                            anchors.fill: parent

                            Text {
                                text: "Thông báo (" + notifPanel.notifications.unreadCount + ")"
                                font.family: DesignTokens.fontUi
                                font.pixelSize: DesignTokens.fontSizeSm
                                font.weight: Font.DemiBold
                                color: DesignTokens.textPrimary
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                implicitWidth: dndRow.implicitWidth + 14
                                implicitHeight: 24
                                radius: 7
                                color: notifPanel.notifications.dnd ? DesignTokens.primarySoft : DesignTokens.surfaceCard

                                Row {
                                    id: dndRow
                                    anchors.centerIn: parent
                                    spacing: 4
                                    MaterialIcon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        icon: notifPanel.notifications.dnd ? Icons.notifOff : Icons.notifOn
                                        iconSize: 14
                                        filled: notifPanel.notifications.dnd
                                        color: notifPanel.notifications.dnd ? DesignTokens.primary : DesignTokens.textPrimary
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: notifPanel.notifications.dnd ? "DND" : "Bật"
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: notifPanel.notifications.dnd ? DesignTokens.primary : DesignTokens.textPrimary
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: notifPanel.notifications.dnd = !notifPanel.notifications.dnd
                                }
                            }

                            Rectangle {
                                implicitWidth: clrRow.implicitWidth + 14
                                implicitHeight: 24
                                radius: 7
                                color: clrMa.containsMouse ? DesignTokens.surfaceHover : DesignTokens.surfaceCard
                                Behavior on color { ColorAnimation { duration: MotionTokens.hoverDuration } }

                                Row {
                                    id: clrRow
                                    anchors.centerIn: parent
                                    spacing: 4
                                    MaterialIcon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        icon: Icons.deleteAll
                                        iconSize: 14
                                        color: DesignTokens.textPrimary
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Xóa hết"
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: DesignTokens.textPrimary
                                    }
                                }
                                MouseArea {
                                    id: clrMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (notifPanel._clearingAll || notifPanel.notifications.historyModel.count === 0) return;
                                        notifPanel._clearingAll = true;
                                        clearAnimTimer.restart();
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        visible: notifPanel.drawerOpen && notifPanel.notifications.historyModel.count === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 12
                        horizontalAlignment: Text.AlignHCenter
                        text: "Không có thông báo mới"
                        font.family: DesignTokens.fontUi
                        font.pixelSize: DesignTokens.fontSizeSm
                        color: DesignTokens.textSecondary
                    }

                    ListView {
                        id: notifList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 8
                        model: notifPanel.drawerOpen
                             ? notifPanel.notifications.historyModel
                             : notifPanel.notifications.popupModel

                        // Smooth sweep-out right when user clicks "Xóa hết"
                        opacity: notifPanel._clearingAll ? 0.0 : 1.0
                        Behavior on opacity {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: 190; easing.type: Easing.InCubic }
                        }
                        transform: Translate {
                            x: notifPanel._clearingAll ? 120 : 0
                            Behavior on x {
                                enabled: MotionTokens.animationsEnabled
                                NumberAnimation { duration: 200; easing.type: Easing.InCubic }
                            }
                        }

                        // Native Qt transitions (paused cleanly during popup->drawer model swap to avoid overlap)
                        add: Transition {
                            enabled: MotionTokens.animationsEnabled && !notifPanel._swappingModel
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
                                NumberAnimation { property: "x"; from: 88; to: 0; duration: 260; easing.type: Easing.OutCubic }
                            }
                        }

                        displaced: Transition {
                            enabled: MotionTokens.animationsEnabled && !notifPanel._swappingModel
                            SpringAnimation {
                                properties: "x,y"
                                spring: MotionTokens.sprPanel
                                damping: MotionTokens.dmpPanel
                                epsilon: MotionTokens.eppPx
                            }
                        }

                        remove: Transition {
                            enabled: MotionTokens.animationsEnabled && !notifPanel._swappingModel
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; to: 0.0; duration: 160; easing.type: Easing.InQuad }
                                NumberAnimation { property: "x"; to: 110; duration: 190; easing.type: Easing.InCubic }
                            }
                        }

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: cardRow.implicitHeight + 20
                            radius: 14
                            color: DesignTokens.surfaceCard
                            border.width: 1
                            border.color: DesignTokens.outlineSubtle

                            RowLayout {
                                id: cardRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 12

                                MaterialIcon {
                                    icon: Icons.info
                                    iconSize: 28
                                    filled: true
                                    color: DesignTokens.primary
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text {
                                            Layout.maximumWidth: 180
                                            elide: Text.ElideRight
                                            text: model.summary
                                            font.family: DesignTokens.fontUi
                                            font.pixelSize: DesignTokens.fontSizeMd
                                            font.weight: Font.DemiBold
                                            color: DesignTokens.textPrimary
                                        }
                                        Text {
                                            text: "• " + model.timeLabel
                                            font.family: DesignTokens.fontUi
                                            font.pixelSize: 11
                                            color: DesignTokens.textSecondary
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: model.body
                                        wrapMode: model.expanded ? Text.Wrap : Text.NoWrap
                                        maximumLineCount: model.expanded ? 6 : 1
                                        elide: Text.ElideRight
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: DesignTokens.fontSizeSm
                                        color: DesignTokens.textSecondary
                                    }
                                }

                                MaterialIcon {
                                    icon: model.expanded ? Icons.expandLess : Icons.expandMore
                                    iconSize: 20
                                    color: DesignTokens.textSecondary
                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (notifPanel.drawerOpen) notifPanel.notifications.toggleExpandHistory(index);
                                            else notifPanel.notifications.toggleExpandPopup(index);
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.RightButton
                                onClicked: {
                                    if (notifPanel.drawerOpen) notifPanel.notifications.dismissHistory(index);
                                    else notifPanel.notifications.dismissPopup(index);
                                }
                            }
                        }
                    }
                }
            }

            InvertedCorner {
                anchors.right: parent.right
                anchors.top: body.bottom
                anchors.topMargin: -1
                radius: DesignTokens.junctionRadius
                orientation: "top-right"
                color: DesignTokens.frame
            }
        }
    }
}
