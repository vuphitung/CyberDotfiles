import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../core"
import "../components"

// CyberShell — Unified Native Utility Drawer (v9.0)
// Single lazy-loaded SlideDrawer (0 MB RAM when closed) powering BOTH:
//   - mode === "clipboard" (Super+Shift+V): Live cliphist search, instant copy, per-item delete & wipe
//   - mode === "keyhints"  (Super+F1 / Super+/): Live Hyprland binds reader from `hyprctl binds -j`
PanelWindow {
    id: utilWin

    required property ShellScreen targetScreen
    property string mode: "clipboard" // "clipboard" | "keyhints"
    property bool open: false

    signal closeRequested()
    signal closedFinished()

    property string query: ""
    property int currentIndex: 0
    property var rawItems: []
    property bool loading: false

    readonly property int panelWidth: 640
    readonly property int panelHeight: 468

    screen: targetScreen
    visible: true

    anchors {
        bottom: true
    }
    margins.bottom: DesignTokens.frameThickness

    implicitWidth: panelWidth + DesignTokens.junctionRadius * 2 + 8
    implicitHeight: panelHeight + 10
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "cybershell-utility"

    mask: Region {
        item: maskTarget
    }

    readonly property var filteredItems: {
        var q = query.trim().toLowerCase();
        if (q.length === 0) return rawItems;
        var out = [];
        for (var i = 0; i < rawItems.length; i++) {
            var it = rawItems[i];
            var hay = (String(it.title || "") + " " + String(it.subtitle || "")).toLowerCase();
            if (hay.indexOf(q) !== -1) out.push(it);
        }
        return out;
    }

    onFilteredItemsChanged: {
        if (currentIndex >= filteredItems.length) currentIndex = Math.max(0, filteredItems.length - 1);
    }

    function formatModmask(mask) {
        var parts = [];
        if (mask & 64) parts.push("SUPER");
        if (mask & 4)  parts.push("CTRL");
        if (mask & 8)  parts.push("ALT");
        if (mask & 1)  parts.push("SHIFT");
        return parts.join(" + ");
    }

    function reloadData() {
        loading = true;
        rawItems = [];
        currentIndex = 0;
        if (loaderProc.running) loaderProc.running = false;
        if (mode === "clipboard") {
            loaderProc.command = ["sh", "-c", "command -v cliphist >/dev/null 2>&1 && cliphist list | head -n 60 || true"];
        } else {
            loaderProc.command = ["sh", "-c", "hyprctl binds -j 2>/dev/null || echo '[]'"];
        }
        _stdoutBuf = "";
        loaderProc.running = true;
    }

    function activateCurrent() {
        if (mode !== "clipboard") return;
        var it = filteredItems[currentIndex];
        if (!it || !it.rawLine) return;
        Quickshell.execDetached([
            "sh", "-c",
            "printf '%s\\n' \"$1\" | cliphist decode | wl-copy && notify-send -t 1800 'Clipboard' 'Đã sao chép vào bộ nhớ tạm'",
            "_", it.rawLine
        ]);
        utilWin.closeRequested();
    }

    function deleteItem(idx) {
        if (mode !== "clipboard") return;
        var it = filteredItems[idx];
        if (!it || !it.rawLine) return;
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | cliphist delete", "_", it.rawLine]);
        refreshDelay.restart();
    }

    function wipeClipboard() {
        Quickshell.execDetached(["sh", "-c", "cliphist wipe && notify-send -t 1800 'Clipboard' 'Đã xóa toàn bộ lịch sử'"]);
        rawItems = [];
    }

    property string _stdoutBuf: ""

    Process {
        id: loaderProc
        stdout: SplitParser {
            splitMarker: ""
            onRead: function(chunk) { utilWin._stdoutBuf += chunk; }
        }
        onExited: {
            var list = [];
            if (utilWin.mode === "clipboard") {
                var lines = utilWin._stdoutBuf.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var ln = lines[i];
                    if (!ln || ln.trim().length === 0) continue;
                    var tab = ln.indexOf("\t");
                    var cid = tab > 0 ? ln.slice(0, tab) : String(i + 1);
                    var preview = tab > 0 ? ln.slice(tab + 1).trim() : ln.trim();
                    list.push({
                        id: cid,
                        rawLine: ln,
                        title: preview.length > 0 ? preview : "(Dữ liệu hình ảnh / nhị phân)",
                        subtitle: "#" + cid
                    });
                }
            } else {
                try {
                    var arr = JSON.parse(utilWin._stdoutBuf || "[]");
                    var seen = {};
                    for (var j = 0; j < arr.length; j++) {
                        var b = arr[j];
                        if (!b || !b.key) continue;
                        var modTxt = utilWin.formatModmask(b.modmask || 0);
                        var combo = modTxt.length > 0 ? (modTxt + " + " + String(b.key).toUpperCase()) : String(b.key).toUpperCase();
                        var desc = (b.description && b.description.length > 0)
                            ? b.description
                            : (String(b.dispatcher || "") + (b.arg ? (" · " + String(b.arg)) : ""));
                        var sig = combo + "|" + desc;
                        if (seen[sig]) continue;
                        seen[sig] = true;
                        list.push({ id: String(j), title: desc, subtitle: combo });
                    }
                } catch (e) {}
            }
            utilWin.rawItems = list;
            utilWin.loading = false;
        }
    }

    Timer {
        id: refreshDelay
        interval: 120
        repeat: false
        onTriggered: if (utilWin.open) utilWin.reloadData()
    }

    Component.onCompleted: {
        searchField.forceActiveFocus();
        reloadData();
    }

    onModeChanged: {
        query = "";
        if (open) {
            searchField.forceActiveFocus();
            reloadData();
        }
    }

    onOpenChanged: {
        if (open) {
            query = "";
            searchField.forceActiveFocus();
            reloadData();
        }
    }

    Item {
        id: maskTarget
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: utilWin.panelWidth + DesignTokens.junctionRadius * 2
        height: utilWin.panelHeight

        SlideDrawer {
            anchors.fill: parent
            edge: "bottom"
            open: utilWin.open
            travelDistance: utilWin.panelHeight
            onClosedFinished: utilWin.closedFinished()

            InvertedCorner {
                x: 1
                anchors.bottom: parent.bottom
                radius: DesignTokens.junctionRadius
                orientation: "bottom-right"
                color: DesignTokens.frame
            }

            Rectangle {
                id: body
                x: DesignTokens.junctionRadius
                y: 0
                width: utilWin.panelWidth
                height: utilWin.panelHeight
                color: DesignTokens.frame
                topLeftRadius: DesignTokens.panelRadius
                topRightRadius: DesignTokens.panelRadius
                bottomLeftRadius: 0
                bottomRightRadius: 0

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    // ── HEADER + SEARCH ──────────────────────────────────────
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            implicitWidth: modeRow.implicitWidth + 20
                            implicitHeight: 34
                            radius: 10
                            color: DesignTokens.primarySoft
                            RowLayout {
                                id: modeRow
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialIcon {
                                    icon: utilWin.mode === "clipboard" ? "content_paste" : "keyboard"
                                    iconSize: 17
                                    color: DesignTokens.primary
                                }
                                Text {
                                    text: utilWin.mode === "clipboard" ? "CLIPBOARD" : "PHÍM TẮT"
                                    font.family: DesignTokens.fontMono
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    color: DesignTokens.primary
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: 10
                            color: DesignTokens.surfaceCard
                            border.width: 1
                            border.color: searchField.activeFocus ? DesignTokens.primary : DesignTokens.outlineSubtle

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 6

                                MaterialIcon { icon: Icons.search; iconSize: 16; color: DesignTokens.textMuted }

                                TextInput {
                                    id: searchField
                                    Layout.fillWidth: true
                                    color: DesignTokens.textPrimary
                                    font.family: DesignTokens.fontUi
                                    font.pixelSize: DesignTokens.fontSizeMd
                                    clip: true
                                    text: utilWin.query
                                    onTextChanged: utilWin.query = text

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: searchField.text.length === 0
                                        text: utilWin.mode === "clipboard" ? "Tìm trong lịch sử sao chép..." : "Tìm phím tắt hoặc chức năng..."
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: DesignTokens.fontSizeSm
                                        color: DesignTokens.textMuted
                                    }

                                    Keys.onEscapePressed: utilWin.closeRequested()
                                    Keys.onUpPressed: if (utilWin.currentIndex > 0) { utilWin.currentIndex--; listView.positionViewAtIndex(utilWin.currentIndex, ListView.Contain); }
                                    Keys.onDownPressed: if (utilWin.currentIndex < utilWin.filteredItems.length - 1) { utilWin.currentIndex++; listView.positionViewAtIndex(utilWin.currentIndex, ListView.Contain); }
                                    Keys.onReturnPressed: utilWin.activateCurrent()
                                    Keys.onEnterPressed: utilWin.activateCurrent()
                                }
                            }
                        }

                        Rectangle {
                            visible: utilWin.mode === "clipboard" && utilWin.rawItems.length > 0
                            implicitWidth: wipeTxt.implicitWidth + 18
                            implicitHeight: 34
                            radius: 10
                            color: wipeMa.containsMouse ? DesignTokens.surfaceHover : DesignTokens.surfaceCard
                            Text {
                                id: wipeTxt
                                anchors.centerIn: parent
                                text: "Xóa hết"
                                font.family: DesignTokens.fontUi
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: "#fb7185"
                            }
                            MouseArea {
                                id: wipeMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: utilWin.wipeClipboard()
                            }
                        }

                        IconButton {
                            implicitWidth: 34; implicitHeight: 34
                            iconName: Icons.close
                            iconSize: 18
                            iconColor: DesignTokens.textSecondary
                            onClicked: utilWin.closeRequested()
                        }
                    }

                    // ── LIST VIEW ────────────────────────────────────────────
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Text {
                            anchors.centerIn: parent
                            visible: !utilWin.loading && utilWin.filteredItems.length === 0
                            text: utilWin.mode === "clipboard" ? "Chưa có lịch sử clipboard nào" : "Không tìm thấy phím tắt phù hợp"
                            font.family: DesignTokens.fontUi
                            font.pixelSize: DesignTokens.fontSizeMd
                            color: DesignTokens.textSecondary
                        }

                        ListView {
                            id: listView
                            anchors.fill: parent
                            clip: true
                            spacing: 6
                            model: utilWin.filteredItems
                            currentIndex: utilWin.currentIndex

                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool selected: index === utilWin.currentIndex

                                width: ListView.view.width
                                height: 46
                                radius: 12
                                color: selected ? DesignTokens.primarySoft : (rowMa.containsMouse ? DesignTokens.surfaceHover : DesignTokens.surfaceCard)
                                border.width: 1
                                border.color: selected ? DesignTokens.primary : DesignTokens.outlineSubtle

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 10
                                    spacing: 10

                                    // Keycap badge (for keyhints) or index pill (for clipboard)
                                    Rectangle {
                                        implicitWidth: Math.min(200, badgeLbl.implicitWidth + 16)
                                        implicitHeight: 26
                                        radius: 7
                                        color: utilWin.mode === "keyhints" ? DesignTokens.surfaceRaised : DesignTokens.surface
                                        border.width: 1
                                        border.color: DesignTokens.outlineSubtle
                                        Text {
                                            id: badgeLbl
                                            anchors.centerIn: parent
                                            width: Math.min(implicitWidth, 184)
                                            elide: Text.ElideRight
                                            text: modelData.subtitle
                                            font.family: DesignTokens.fontMono
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                            color: utilWin.mode === "keyhints" ? DesignTokens.primary : DesignTokens.textMuted
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: modelData.title
                                        font.family: DesignTokens.fontUi
                                        font.pixelSize: DesignTokens.fontSizeSm
                                        font.weight: selected ? Font.DemiBold : Font.Normal
                                        color: DesignTokens.textPrimary
                                    }

                                    IconButton {
                                        visible: utilWin.mode === "clipboard"
                                        implicitWidth: 28; implicitHeight: 28
                                        iconName: Icons.close
                                        iconSize: 15
                                        iconColor: DesignTokens.textMuted
                                        onClicked: utilWin.deleteItem(index)
                                    }
                                }

                                MouseArea {
                                    id: rowMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: utilWin.mode === "clipboard" ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onEntered: utilWin.currentIndex = index
                                    onClicked: {
                                        utilWin.currentIndex = index;
                                        utilWin.activateCurrent();
                                    }
                                }
                            }
                        }
                    }

                    // ── FOOTER HINT ──────────────────────────────────────────
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignRight
                        text: utilWin.mode === "clipboard"
                              ? "Enter / Click để sao chép · Esc để đóng"
                              : "Đọc trực tiếp từ hyprctl binds · Esc để đóng"
                        font.family: DesignTokens.fontMono
                        font.pixelSize: 10
                        color: DesignTokens.textMuted
                    }
                }
            }

            InvertedCorner {
                x: DesignTokens.junctionRadius + utilWin.panelWidth - 1
                anchors.bottom: parent.bottom
                radius: DesignTokens.junctionRadius
                orientation: "bottom-left"
                color: DesignTokens.frame
            }
        }
    }
}
