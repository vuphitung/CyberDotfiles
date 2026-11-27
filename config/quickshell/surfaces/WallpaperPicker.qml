import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../core"
import "../components"

// CyberShell — KINETIC ACCORDION SHUTTER DECK (v5 — Pure Minimal, Zero Top/Bottom Bars!)
// - ZERO top bar, ZERO bottom bar, ZERO FX clutter!
// - Apple Smart-Pause + Zero-RAM Sleep always active automatically.
// - Videos automatically show crisp extracted poster thumbnails with subtle LIVE badge.
// - Extreme E7470 optimization: 480x270 cache:false, cacheBuffer:180, 55ms wheel throttle,
//   instant 0x0 click-through Region mask on close.
PanelWindow {
    id: picker

    required property ShellScreen targetScreen
    required property var wallpaperService
    property bool open: false

    signal closeRequested()
    signal closedFinished()

    property bool _visibleAnim: false
    property string searchQuery: ""
    property bool _searchOpen: false
    property var filteredItems: []
    property bool _pulseApplied: false
    property double _lastWheelMs: 0

    readonly property int currentIdx: (filteredItems.length > 0 && accordionList.currentIndex >= 0 && accordionList.currentIndex < filteredItems.length)
        ? accordionList.currentIndex
        : 0

    readonly property var selectedItem: (filteredItems.length > 0 && currentIdx < filteredItems.length)
        ? filteredItems[currentIdx]
        : null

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
    WlrLayershell.namespace: "cybershell-wallpaper"
    mask: Region { item: picker.open ? keyRoot : emptyMask }

    Item { id: emptyMask; width: 0; height: 0 }

    function toFileUrl(p) {
        if (!p || p.length === 0) return "";
        if (p.indexOf("file://") === 0) return p;
        return "file://" + encodeURI(p).replace(/#/g, "%23").replace(/\?/g, "%3F");
    }

    function rebuildFilter(preserveCurrent) {
        var all = wallpaperService ? wallpaperService.wallpapers : [];
        var q = String(searchQuery || "").trim().toLowerCase();
        var out = [];
        for (var i = 0; i < all.length; i++) {
            var it = all[i];
            if (q.length === 0 || it.name.toLowerCase().indexOf(q) !== -1 || it.displayName.toLowerCase().indexOf(q) !== -1) {
                out.push(it);
            }
        }
        filteredItems = out;
        if (out.length === 0) return;

        var target = 0;
        if (preserveCurrent && wallpaperService && wallpaperService.currentWallpaper.length > 0) {
            for (var j = 0; j < out.length; j++) {
                if (out[j].path === wallpaperService.currentWallpaper) {
                    target = j;
                    break;
                }
            }
        }
        accordionList.currentIndex = target;
        accordionList.positionViewAtIndex(target, ListView.Center);
    }

    function stepBy(delta) {
        if (filteredItems.length <= 1) return;
        var next = Math.max(0, Math.min(filteredItems.length - 1, accordionList.currentIndex + delta));
        if (next !== accordionList.currentIndex) {
            accordionList.currentIndex = next;
        }
    }

    function wheelStep(delta) {
        var now = Date.now();
        if (now - _lastWheelMs < 55) return;
        _lastWheelMs = now;
        stepBy(delta);
    }

    function pickRandom() {
        if (filteredItems.length <= 1) return;
        var next = accordionList.currentIndex;
        while (next === accordionList.currentIndex) {
            next = Math.floor(Math.random() * filteredItems.length);
        }
        accordionList.currentIndex = next;
        accordionList.positionViewAtIndex(next, ListView.Center);
    }

    function applyCurrent(closeAfter) {
        var item = selectedItem;
        if (!item || !wallpaperService) return;
        wallpaperService.applyWallpaper(item.path);
        _pulseApplied = true;
        pulseResetTimer.restart();
        if (closeAfter) {
            closeAfterApplyTimer.restart();
        }
    }

    Connections {
        target: wallpaperService
        function onWallpapersChanged() {
            picker.rebuildFilter(true);
        }
    }

    Component.onCompleted: {
        keyRoot.forceActiveFocus();
        if (wallpaperService && wallpaperService.wallpapers.length === 0) {
            wallpaperService.refresh();
        }
        rebuildFilter(true);
        enterTimer.restart();
    }

    onOpenChanged: {
        if (open) {
            unloadTimer.stop();
            closeAfterApplyTimer.stop();
            searchQuery = "";
            _searchOpen = false;
            if (wallpaperService && wallpaperService.wallpapers.length === 0) {
                wallpaperService.refresh();
            }
            rebuildFilter(true);
            keyRoot.forceActiveFocus();
            enterTimer.restart();
        } else {
            enterTimer.stop();
            _visibleAnim = false;
            unloadTimer.restart();
        }
    }

    Timer {
        id: enterTimer
        interval: 16
        repeat: false
        onTriggered: if (picker.open) picker._visibleAnim = true
    }

    Timer {
        id: pulseResetTimer
        interval: 300
        repeat: false
        onTriggered: picker._pulseApplied = false
    }

    Timer {
        id: closeAfterApplyTimer
        interval: MotionTokens.animationsEnabled ? 80 : 10
        repeat: false
        onTriggered: picker.closeRequested()
    }

    Timer {
        id: unloadTimer
        interval: MotionTokens.animationsEnabled ? 230 : 30
        repeat: false
        onTriggered: if (!picker.open) picker.closedFinished()
    }

    Item {
        id: keyRoot
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: {
            if (picker._searchOpen) {
                searchInput.text = "";
                picker.searchQuery = "";
                picker._searchOpen = false;
                picker.rebuildFilter(false);
                keyRoot.forceActiveFocus();
            } else {
                picker.closeRequested();
            }
        }
        Keys.onLeftPressed: picker.stepBy(-1)
        Keys.onRightPressed: picker.stepBy(1)
        Keys.onReturnPressed: picker.applyCurrent(true)
        Keys.onEnterPressed: picker.applyCurrent(true)
        Keys.onPressed: function(ev) {
            if (ev.key === Qt.Key_Slash || ((ev.modifiers & Qt.ControlModifier) && ev.key === Qt.Key_F)) {
                picker._searchOpen = true;
                searchInput.forceActiveFocus();
                ev.accepted = true;
            } else if (!searchInput.activeFocus && ev.key === Qt.Key_Space) {
                picker.applyCurrent(false);
                ev.accepted = true;
            } else if (ev.key === Qt.Key_F5) {
                if (wallpaperService) wallpaperService.refresh();
                ev.accepted = true;
            } else if (!searchInput.activeFocus && ev.key === Qt.Key_R) {
                picker.pickRandom();
                ev.accepted = true;
            } else if (!searchInput.activeFocus && (ev.key === Qt.Key_H || ev.key === Qt.Key_A)) {
                picker.stepBy(-1);
                ev.accepted = true;
            } else if (!searchInput.activeFocus && (ev.key === Qt.Key_L || ev.key === Qt.Key_D)) {
                picker.stepBy(1);
                ev.accepted = true;
            }
        }

        // Ultra-subtle atmospheric dim
        Rectangle {
            anchors.fill: parent
            color: DesignTokens.isLight ? "#36141016" : "#5905060c"
            opacity: picker._visibleAnim ? 1.0 : 0.0
            Behavior on opacity {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: picker._visibleAnim ? 240 : 180; easing.type: Easing.OutCubic }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: picker.closeRequested()
                onWheel: function(wheel) {
                    if (wheel.angleDelta.y > 0) picker.wheelStep(-1);
                    else if (wheel.angleDelta.y < 0) picker.wheelStep(1);
                    wheel.accepted = true;
                }
            }
        }

        // Hidden Ghost Search Pill (appears ONLY if user presses `/`)
        Rectangle {
            visible: picker._searchOpen
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: accordionStage.top
            anchors.bottomMargin: 16
            width: 260
            height: 36
            radius: 18
            color: DesignTokens.surface
            border.width: 1.5
            border.color: DesignTokens.primary

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8
                MaterialIcon { icon: Icons.search; iconSize: 15; color: DesignTokens.primary }
                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    font.family: DesignTokens.fontUi
                    font.pixelSize: 12
                    color: DesignTokens.textPrimary
                    clip: true
                    onTextEdited: {
                        picker.searchQuery = text;
                        picker.rebuildFilter(false);
                    }
                    Keys.onEscapePressed: {
                        text = "";
                        picker.searchQuery = "";
                        picker._searchOpen = false;
                        picker.rebuildFilter(false);
                        keyRoot.forceActiveFocus();
                    }
                    Keys.onReturnPressed: {
                        keyRoot.forceActiveFocus();
                        picker.applyCurrent(true);
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Tìm hình nền..."
                        font.family: DesignTokens.fontUi
                        font.pixelSize: 12
                        color: DesignTokens.textMuted
                        visible: searchInput.text.length === 0
                    }
                }
            }
        }

        // ── PURE KINETIC ACCORDION SLICE DECK (ZERO TOP BAR, ZERO BOTTOM BAR!) ──
        Item {
            id: accordionStage
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 450

            opacity: picker._visibleAnim ? 1.0 : 0.0
            scale: picker._visibleAnim ? 1.0 : 0.88

            Behavior on opacity {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: picker._visibleAnim ? 240 : 180; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                enabled: MotionTokens.animationsEnabled
                NumberAnimation { duration: picker._visibleAnim ? 340 : 200; easing.type: Easing.OutExpo }
            }

            Rectangle {
                visible: picker.filteredItems.length === 0
                anchors.centerIn: parent
                width: emptyTxt.implicitWidth + 40
                height: 44
                radius: 22
                color: DesignTokens.surface
                border.width: 1
                border.color: DesignTokens.outlineSubtle
                Text {
                    id: emptyTxt
                    anchors.centerIn: parent
                    text: wallpaperService && wallpaperService.loading
                        ? "Đang quét kho hình nền..."
                        : "Không có hình nền phù hợp"
                    font.family: DesignTokens.fontUi
                    font.pixelSize: 12
                    color: DesignTokens.textPrimary
                }
            }

            ListView {
                id: accordionList
                anchors.fill: parent
                orientation: ListView.Horizontal
                spacing: 14
                clip: false
                cacheBuffer: 180
                boundsBehavior: Flickable.StopAtBounds
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: Math.round(width / 2 - 335)
                preferredHighlightEnd: Math.round(width / 2 + 335)
                highlightMoveDuration: MotionTokens.animationsEnabled ? 320 : 0
                highlightMoveVelocity: -1

                model: picker.filteredItems

                delegate: Item {
                    id: sliceSlot
                    required property var modelData
                    required property int index

                    readonly property int dist: Math.abs(index - accordionList.currentIndex)
                    readonly property bool isCurrent: dist === 0
                    readonly property bool isVideo: modelData.kind === "video"
                    readonly property bool isApplied: wallpaperService !== null && modelData.path === wallpaperService.currentWallpaper

                    width: isCurrent ? 670 : (dist === 1 ? 106 : 74)
                    height: 450
                    z: isCurrent ? 20 : Math.max(1, 10 - dist)

                    Behavior on width {
                        enabled: MotionTokens.animationsEnabled
                        NumberAnimation { duration: 330; easing.type: Easing.OutExpo }
                    }

                    Item {
                        id: sliceBody
                        visible: sliceSlot.dist <= 2
                        width: parent.width
                        height: sliceSlot.isCurrent ? 392 : (sliceSlot.dist === 1 ? 356 : 312)
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: sliceSlot.isCurrent ? 0 : (sliceSlot.dist === 1 ? 10 : 20)
                        opacity: sliceSlot.dist === 0 ? 1.0 : (sliceSlot.dist === 1 ? 0.88 : (sliceSlot.dist === 2 ? 0.62 : 0.0))

                        Behavior on height {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: 330; easing.type: Easing.OutExpo }
                        }
                        Behavior on anchors.verticalCenterOffset {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: 330; easing.type: Easing.OutExpo }
                        }
                        Behavior on opacity {
                            enabled: MotionTokens.animationsEnabled
                            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                        }

                        Item {
                            id: slantedWindow
                            anchors.fill: parent
                            transform: Matrix4x4 {
                                matrix: Qt.matrix4x4(
                                    1, -0.14, 0, 27,
                                    0,  1,    0,  0,
                                    0,  0,    1,  0,
                                    0,  0,    0,  1
                                )
                            }

                            Rectangle {
                                visible: sliceSlot.isCurrent && picker._pulseApplied
                                anchors.fill: parent
                                anchors.margins: -6
                                color: "transparent"
                                border.width: 4
                                border.color: DesignTokens.primary
                                opacity: 0.9
                            }

                            Rectangle {
                                id: sliceClip
                                anchors.fill: parent
                                color: DesignTokens.surfaceCard
                                clip: true

                                Image {
                                    width: 730
                                    height: 410
                                    anchors.centerIn: parent
                                    source: picker.toFileUrl(
                                        (sliceSlot.modelData.thumbPath && sliceSlot.modelData.thumbPath.length > 0)
                                            ? sliceSlot.modelData.thumbPath
                                            : (sliceSlot.isVideo ? "" : sliceSlot.modelData.path)
                                    )
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: false
                                    smooth: true
                                    sourceSize.width: 480
                                    sourceSize.height: 270

                                    transform: Matrix4x4 {
                                        matrix: Qt.matrix4x4(
                                            1, 0.14, 0, -27,
                                            0, 1,    0,   0,
                                            0, 0,    1,   0,
                                            0, 0,    0,   1
                                        )
                                    }
                                }

                                MaterialIcon {
                                    visible: sliceSlot.isVideo && (!sliceSlot.modelData.thumbPath || sliceSlot.modelData.thumbPath.length === 0)
                                    anchors.centerIn: parent
                                    icon: "movie"
                                    iconSize: 44
                                    color: DesignTokens.primary
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    color: "#090a12"
                                    opacity: sliceSlot.isCurrent ? 0.0 : (sliceMa.containsMouse ? 0.10 : 0.34)
                                    Behavior on opacity { enabled: MotionTokens.animationsEnabled; NumberAnimation { duration: 160 } }
                                }

                                Rectangle {
                                    visible: sliceSlot.isCurrent
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: 4
                                    color: DesignTokens.primary
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    color: "transparent"
                                    border.width: sliceSlot.isCurrent ? 2 : 1
                                    border.color: sliceSlot.isCurrent ? DesignTokens.primary : "#38ffffff"
                                }
                            }

                            MouseArea {
                                id: sliceMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (sliceSlot.isCurrent) {
                                        picker.applyCurrent(true);
                                    } else {
                                        accordionList.currentIndex = sliceSlot.index;
                                    }
                                }
                                onWheel: function(wheel) {
                                    if (wheel.angleDelta.y > 0) picker.wheelStep(-1);
                                    else if (wheel.angleDelta.y < 0) picker.wheelStep(1);
                                    wheel.accepted = true;
                                }
                            }
                        }

                        // Minimal title + index + LIVE badge tucked cleanly inside active portal
                        Item {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 60
                            opacity: sliceSlot.isCurrent ? 1.0 : 0.0
                            visible: opacity > 0.01
                            Behavior on opacity { enabled: MotionTokens.animationsEnabled; NumberAnimation { duration: 200 } }

                            RowLayout {
                                anchors.left: parent.left
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 42
                                anchors.bottomMargin: 14
                                spacing: 8

                                Rectangle {
                                    height: 22
                                    width: numTxt.implicitWidth + 14
                                    radius: 11
                                    color: "#cc0c0d16"
                                    border.width: 1
                                    border.color: DesignTokens.primary
                                    Text {
                                        id: numTxt
                                        anchors.centerIn: parent
                                        text: (sliceSlot.index + 1) + "/" + picker.filteredItems.length
                                        font.family: DesignTokens.fontMono
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: DesignTokens.primary
                                    }
                                }

                                Rectangle {
                                    visible: sliceSlot.isVideo
                                    height: 22
                                    width: liveRow.implicitWidth + 14
                                    radius: 11
                                    color: DesignTokens.primary
                                    RowLayout {
                                        id: liveRow
                                        anchors.centerIn: parent
                                        spacing: 3
                                        MaterialIcon { icon: "play_arrow"; iconSize: 13; color: DesignTokens.textOnPrimary }
                                        Text {
                                            text: "LIVE"
                                            font.family: DesignTokens.fontMono
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: DesignTokens.textOnPrimary
                                        }
                                    }
                                }

                                Rectangle {
                                    height: 22
                                    width: Math.min(340, titleTxt.implicitWidth + 18)
                                    radius: 11
                                    color: "#cc0c0d16"
                                    Text {
                                        id: titleTxt
                                        anchors.centerIn: parent
                                        width: parent.width - 14
                                        text: sliceSlot.modelData.displayName
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        color: "#f8fafc"
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    visible: sliceSlot.isApplied
                                    width: 22; height: 22; radius: 11
                                    color: DesignTokens.primary
                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        icon: "check"
                                        iconSize: 13
                                        color: DesignTokens.textOnPrimary
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
