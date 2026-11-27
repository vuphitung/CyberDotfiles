import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../core"
import "../components"

// Module D: Bottom App Launcher sliding smoothly UP from bottom 8px frame.
// FIX: `mask: Region { item: maskTarget }` binds to a STATIC non-transformed Item
// so clicking apps, categories, chips, and mouse-wheel scrolling ALWAYS work 100%!
PanelWindow {
    id: launcher

    required property ShellScreen targetScreen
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
        if (!launcher.open && launcher._closingPending && _reveal <= 0.015) {
            launcher._closingPending = false;
            unloadTimer.stop();
            launcher.closedFinished();
        }
    }

    screen: targetScreen
    visible: true

    anchors {
        bottom: true
    }
    margins.bottom: DesignTokens.frameThickness

    readonly property int panelWidth: 620
    readonly property int panelHeight: 488

    implicitWidth: panelWidth + DesignTokens.junctionRadius * 2 + 8
    implicitHeight: panelHeight + 10
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "cybershell-launcher"

    // STATIC non-transformed mask -> 100% reliable clicks & scroll wheel on Wayland!
    mask: Region {
        item: maskTarget
    }

    property string searchQuery: ""
    property string selectedCategory: "all"
    property int currentIndex: 0
    property int _moveDir: 1

    onCurrentIndexChanged: {
        appList.currentIndex = currentIndex;
    }

    Component.onCompleted: {
        searchInput.forceActiveFocus();
        openKick.start();
    }

    onOpenChanged: {
        if (open) {
            _closingPending = false;
            unloadTimer.stop();
            if (!openKick.running) _shown = true;
            searchInput.forceActiveFocus();
        } else {
            openKick.stop();
            _shown = false;
            if (!MotionTokens.animationsEnabled || _reveal <= 0.015) {
                _closingPending = false;
                launcher.closedFinished();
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
        onTriggered: if (launcher.open) launcher._shown = true
    }

    Timer {
        id: unloadTimer
        interval: 680
        repeat: false
        onTriggered: {
            if (!launcher.open && launcher._closingPending) {
                launcher._closingPending = false;
                launcher.closedFinished();
            }
        }
    }

    function selectIndex(nextIdx) {
        if (filteredApps.length === 0) return;
        var clamped = Math.max(0, Math.min(filteredApps.length - 1, nextIdx));
        if (clamped !== currentIndex) {
            _moveDir = clamped > currentIndex ? 1 : -1;
            currentIndex = clamped;
            appList.positionViewAtIndex(currentIndex, ListView.Contain);
        }
    }

    function matchesCategory(entry, cat) {
        if (cat === "all") return true;
        var cats = entry.categories ? entry.categories.join(";").toLowerCase() : "";
        if (cat === "system") return cats.indexOf("system") !== -1 || cats.indexOf("settings") !== -1 || cats.indexOf("utility") !== -1;
        if (cat === "dev")    return cats.indexOf("development") !== -1 || cats.indexOf("ide") !== -1 || cats.indexOf("terminal") !== -1;
        if (cat === "media")  return cats.indexOf("audiovideo") !== -1 || cats.indexOf("audio") !== -1 || cats.indexOf("video") !== -1 || cats.indexOf("graphics") !== -1;
        if (cat === "net")    return cats.indexOf("network") !== -1 || cats.indexOf("webbrowser") !== -1 || cats.indexOf("chat") !== -1;
        return true;
    }

    function shortTag(entry) {
        var cats = entry.categories ? entry.categories : [];
        for (var i = 0; i < cats.length; i++) {
            var c = String(cats[i]);
            if (c === "WebBrowser") return "Wayland";
            if (c === "TerminalEmulator") return "GPU Term";
            if (c === "Development") return "IDE";
            if (c === "AudioVideo" || c === "Player") return "Media";
            if (c === "Network") return "Network";
            if (c === "System") return "System";
            if (c === "FileManager") return "Files";
        }
        return cats.length > 0 ? String(cats[0]) : "App";
    }

    readonly property var allApps: {
        var raw = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        var list = [];
        for (var i = 0; i < raw.length; i++) {
            var e = raw[i];
            if (!e || e.noDisplay || !e.name) continue;
            list.push(e);
        }
        list.sort(function(a, b) {
            return a.name.toLowerCase().localeCompare(b.name.toLowerCase());
        });
        return list;
    }

    readonly property var pinnedApps: {
        var want = ["kitty", "zen", "firefox", "chromium", "chrome", "neovim", "nvim", "code", "yazi", "nautilus", "thunar"];
        var found = [];
        var seen = {};
        for (var w = 0; w < want.length && found.length < 5; w++) {
            for (var i = 0; i < allApps.length; i++) {
                var e = allApps[i];
                var idLow = (e.id || "").toLowerCase();
                var nameLow = (e.name || "").toLowerCase();
                if (!seen[e.id] && (idLow.indexOf(want[w]) !== -1 || nameLow.indexOf(want[w]) !== -1)) {
                    seen[e.id] = true;
                    found.push(e);
                    break;
                }
            }
        }
        return found;
    }

    readonly property var filteredApps: {
        var q = searchQuery.trim().toLowerCase();
        var cat = selectedCategory;
        var out = [];
        for (var i = 0; i < allApps.length; i++) {
            var e = allApps[i];
            if (!matchesCategory(e, cat)) continue;
            if (q.length > 0) {
                var hay = ((e.name || "") + " " + (e.comment || "") + " " + (e.genericName || "") + " " + (e.id || "")).toLowerCase();
                if (hay.indexOf(q) === -1) continue;
            }
            out.push(e);
        }
        return out;
    }

    onFilteredAppsChanged: {
        currentIndex = 0;
        if (appList) {
            appList.currentIndex = 0;
            appList.positionViewAtBeginning();
        }
    }

    function launchEntry(entry) {
        if (!entry) return;
        entry.execute();
        launcher.closeRequested();
    }

    // Static hit-box anchored at open position (never transformed)
    Item {
        id: maskTarget
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: launcher.panelWidth + DesignTokens.junctionRadius * 2
        height: launcher.panelHeight
        clip: true

        // Animated visual sheet inside static maskTarget
        Item {
            id: sheetContainer
            anchors.fill: parent
            transform: [
                Scale {
                    origin.x: sheetContainer.width / 2
                    origin.y: sheetContainer.height
                    xScale: 1.0
                    yScale: 0.86 + 0.14 * launcher._reveal
                },
                Translate {
                    y: (launcher.panelHeight + 12) * (1.0 - launcher._reveal)
                }
            ]

            InvertedCorner {
                x: 1
                anchors.bottom: parent.bottom
                radius: DesignTokens.junctionRadius
                orientation: "bottom-right"
                color: DesignTokens.frame
            }

            Rectangle {
                id: sheetBody
                x: DesignTokens.junctionRadius
                y: 0
                width: launcher.panelWidth
                height: launcher.panelHeight
                color: DesignTokens.frame
                topLeftRadius: DesignTokens.panelRadius
                topRightRadius: DesignTokens.panelRadius
                bottomLeftRadius: 0
                bottomRightRadius: 0

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 18
                    anchors.topMargin: 16
                    anchors.bottomMargin: 14
                    spacing: 10

                    // ── HEADER: Slanted ỨNG DỤNG Badge + Search Box + Close ──
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Item {
                            implicitWidth: badgeText.implicitWidth + 32
                            implicitHeight: 36

                            Canvas {
                                anchors.fill: parent
                                antialiasing: true
                                renderTarget: Canvas.Image
                                renderStrategy: Canvas.Immediate
                                property color fillCol: DesignTokens.accent
                                onFillColChanged: requestPaint()
                                onPaint: {
                                    var ctx = getContext("2d");
                                    var w = width;
                                    var h = height;
                                    var slant = 9;
                                    var r = 6;
                                    ctx.reset();
                                    ctx.clearRect(0, 0, w, h);
                                    ctx.fillStyle = fillCol;
                                    ctx.beginPath();
                                    ctx.moveTo(r, 0);
                                    ctx.lineTo(w, 0);
                                    ctx.lineTo(w - slant, h);
                                    ctx.lineTo(r, h);
                                    ctx.quadraticCurveTo(0, h, 0, h - r);
                                    ctx.lineTo(0, r);
                                    ctx.quadraticCurveTo(0, 0, r, 0);
                                    ctx.closePath();
                                    ctx.fill();
                                }
                            }

                            Text {
                                id: badgeText
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: -3
                                text: "ỨNG DỤNG"
                                font.family: DesignTokens.fontUi
                                font.pixelSize: 12
                                font.bold: true
                                color: "#ffffff"
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 36
                            radius: 8
                            color: DesignTokens.surfaceCard
                            border.width: 1
                            border.color: searchInput.activeFocus ? DesignTokens.accent : DesignTokens.outlineSubtle

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                MaterialIcon {
                                    icon: Icons.search
                                    iconSize: 18
                                    color: DesignTokens.textSecondary
                                }

                                TextInput {
                                    id: searchInput
                                    Layout.fillWidth: true
                                    color: DesignTokens.textPrimary
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: DesignTokens.fontSizeMd
                                    selectionColor: DesignTokens.accentSoft
                                    clip: true
                                    onTextChanged: launcher.searchQuery = text

                                    Text {
                                        visible: searchInput.text.length === 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Tìm kiếm ứng dụng..."
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: DesignTokens.fontSizeMd
                                        color: DesignTokens.textMuted
                                    }

                                    Keys.onEscapePressed: launcher.closeRequested()
                                    Keys.onDownPressed: launcher.selectIndex(launcher.currentIndex + 1)
                                    Keys.onUpPressed: launcher.selectIndex(launcher.currentIndex - 1)
                                    Keys.onReturnPressed: {
                                        if (launcher.filteredApps.length > 0) {
                                            launcher.launchEntry(launcher.filteredApps[launcher.currentIndex]);
                                        }
                                    }
                                    Keys.onEnterPressed: {
                                        if (launcher.filteredApps.length > 0) {
                                            launcher.launchEntry(launcher.filteredApps[launcher.currentIndex]);
                                        }
                                    }
                                }

                                Rectangle {
                                    implicitWidth: hintKey.implicitWidth + 12
                                    implicitHeight: 22
                                    radius: 5
                                    color: DesignTokens.surfaceRaised

                                    Text {
                                        id: hintKey
                                        anchors.centerIn: parent
                                        text: "Super+Space"
                                        font.family: DesignTokens.fontMono
                                        font.pixelSize: 10
                                        color: DesignTokens.textSecondary
                                    }
                                }
                            }
                        }

                    }

                    // ── CATEGORY TABS ────────────────────────────────────────
                    Row {
                        Layout.fillWidth: true
                        spacing: 7

                        Repeater {
                            model: [
                                { id: "all",    label: "Tất cả" },
                                { id: "system", label: "Hệ thống" },
                                { id: "dev",    label: "Phát triển" },
                                { id: "media",  label: "Phương tiện truyền thông" },
                                { id: "net",    label: "Mạng" }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool active: launcher.selectedCategory === modelData.id
                                height: 28
                                width: catTxt.implicitWidth + 18
                                radius: 7
                                color: active ? DesignTokens.accentSoft : DesignTokens.surfaceCard
                                border.width: 1
                                border.color: active ? DesignTokens.accent : DesignTokens.outlineSubtle

                                Text {
                                    id: catTxt
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: 11
                                    font.weight: active ? Font.DemiBold : Font.Medium
                                    color: active ? DesignTokens.accent : DesignTokens.textPrimary
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: launcher.selectedCategory = modelData.id
                                }
                            }
                        }
                    }

                    Text {
                        text: "↑↓ Chọn · Nhấn Enter để khởi chạy · Esc để đóng"
                        font.family: DesignTokens.fontUi
                        font.pixelSize: 10
                        color: DesignTokens.textSecondary
                    }

                    // ── SECTION HEADER ───────────────────────────────────────
                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "TẤT CẢ CÁC ỨNG DỤNG"
                            font.family: DesignTokens.fontUi
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            font.letterSpacing: 0.6
                            color: DesignTokens.textSecondary
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: launcher.filteredApps.length + " applications"
                            font.family: DesignTokens.fontMono
                            font.pixelSize: 10
                            color: DesignTokens.textSecondary
                        }
                    }

                    // ── APPLICATION LISTVIEW WITH GLIDING SLANTED HIGHLIGHT ──
                    ListView {
                        id: appList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: launcher.filteredApps
                        currentIndex: launcher.currentIndex
                        boundsBehavior: Flickable.StopAtBounds
                        interactive: true

                        highlightFollowsCurrentItem: false
                        highlight: Item {
                            width: appList.width
                            height: appList.currentItem ? appList.currentItem.height : 54
                            y: appList.currentItem ? appList.currentItem.y : 0
                            visible: appList.count > 0
                            z: 0

                            Behavior on y {
                                enabled: MotionTokens.animationsEnabled
                                NumberAnimation {
                                    duration: MotionTokens.highlightMove
                                    easing.type: MotionTokens.easeOutCubic
                                }
                            }

                            Canvas {
                                id: hlCanvas
                                anchors.fill: parent
                                antialiasing: true
                                renderTarget: Canvas.Image
                                renderStrategy: Canvas.Immediate

                                property color fillCol: DesignTokens.accentFill
                                property int slantDir: launcher._moveDir
                                onFillColChanged: requestPaint()
                                onSlantDirChanged: requestPaint()
                                onWidthChanged: requestPaint()

                                onPaint: {
                                    var ctx = getContext("2d");
                                    var w = width;
                                    var h = height;
                                    var r = 10;
                                    var slant = 12;
                                    ctx.reset();
                                    ctx.clearRect(0, 0, w, h);
                                    ctx.fillStyle = fillCol;
                                    ctx.beginPath();
                                    if (slantDir >= 0) {
                                        ctx.moveTo(r, 0);
                                        ctx.lineTo(w, 0);
                                        ctx.lineTo(w - slant, h);
                                        ctx.lineTo(r, h);
                                    } else {
                                        ctx.moveTo(r, 0);
                                        ctx.lineTo(w - slant, 0);
                                        ctx.lineTo(w, h);
                                        ctx.lineTo(r, h);
                                    }
                                    ctx.quadraticCurveTo(0, h, 0, h - r);
                                    ctx.lineTo(0, r);
                                    ctx.quadraticCurveTo(0, 0, r, 0);
                                    ctx.closePath();
                                    ctx.fill();
                                }
                            }
                        }

                        delegate: Item {
                            required property var modelData
                            required property int index
                            readonly property bool isSelected: index === launcher.currentIndex

                            width: appList.width
                            height: 54
                            z: 1

                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                visible: !isSelected && rowMouse.containsMouse
                                color: DesignTokens.surfaceCard
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 20
                                spacing: 12

                                Rectangle {
                                    width: 36; height: 36; radius: 8
                                    color: isSelected ? DesignTokens.frame : DesignTokens.surfaceCard

                                    Image {
                                        id: appIconImg
                                        anchors.centerIn: parent
                                        width: 22; height: 22
                                        source: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                                        sourceSize.width: 22; sourceSize.height: 22
                                        smooth: true
                                        visible: status === Image.Ready
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        visible: appIconImg.status !== Image.Ready
                                        text: (modelData.name || "A").slice(0, 1).toUpperCase()
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 14
                                        font.bold: true
                                        color: DesignTokens.accent
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: modelData.name
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: DesignTokens.fontSizeMd
                                        font.weight: Font.DemiBold
                                        color: isSelected ? DesignTokens.textOnAccent : DesignTokens.textPrimary
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: modelData.comment || modelData.genericName || modelData.id
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: 11
                                        color: isSelected ? DesignTokens.textOnAccent : DesignTokens.textSecondary
                                        opacity: isSelected ? 0.85 : 1.0
                                    }
                                }

                                Rectangle {
                                    implicitWidth: tagTxt.implicitWidth + 16
                                    implicitHeight: 22
                                    radius: 6
                                    color: isSelected ? "#24000000" : DesignTokens.surfaceCard

                                    Text {
                                        id: tagTxt
                                        anchors.centerIn: parent
                                        text: launcher.shortTag(modelData)
                                        font.family: DesignTokens.fontMono
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                        color: isSelected ? DesignTokens.textOnAccent : DesignTokens.textSecondary
                                    }
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: launcher.selectIndex(index)
                                onClicked: launcher.launchEntry(modelData)
                            }
                        }
                    }
                }
            }

            InvertedCorner {
                x: DesignTokens.junctionRadius + launcher.panelWidth - 1
                anchors.bottom: parent.bottom
                radius: DesignTokens.junctionRadius
                orientation: "bottom-left"
                color: DesignTokens.frame
            }
        }
    }
}
