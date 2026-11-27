import QtQuick
import Quickshell
import Quickshell.Hyprland

// High-performance event-driven adapter over Quickshell.Hyprland (Hyprland 0.57.2).
// Key optimizations for low-spec hardware (i7-6600U / Intel HD 520):
//   1. Zero-allocation bitmask state (activeWorkspaceId, occupiedMask, urgentMask)
//      so LeftBar's Repeater NEVER destroys/recreates delegates on workspace switches.
//   2. Event coalescing via Qt.callLater: bursts of Hyprland socket events
//      (workspace + workspacev2 + activewindow + activewindowv2) trigger at most
//      ONE topology/title read per frame instead of 3-4 redundant rebuilds.
//   3. Zero-overhead fullscreen fast-path: `hasAnyFullscreen` short-circuits all
//      FrameEdges/LeftBar visibility checks without running JS on normal switches.
QtObject {
    id: root

    property int activeWorkspaceId: 1
    property int occupiedMask: 0
    property int urgentMask: 0
    property int workspaceCount: 6
    property var workspaceApps: ({})
    property var _iconCache: ({})
    property string _appsSig: ""
    property string activeAppTitle: "Desktop"
    property string focusedMonitorName: ""

    // Fast-path fullscreen state: when false (99% of the time), surfaces skip lookup
    property bool hasAnyFullscreen: false
    property string fullscreenMonitors: ""

    property bool _topologyPending: false
    property bool _appPending: false
    property bool _fsPending: false

    Component.onCompleted: {
        _syncActiveWorkspace();
        _syncTopologyNow();
        _syncAppNow();
        _syncFullscreenNow();
    }

    function isMonitorFullscreen(monitorName) {
        if (!hasAnyFullscreen || !monitorName || monitorName.length === 0) return false;
        return fullscreenMonitors.indexOf("," + monitorName + ",") !== -1;
    }

    function _syncActiveWorkspace() {
        var fm = Hyprland.focusedMonitor;
        if (fm && fm.name && fm.name !== root.focusedMonitorName) {
            root.focusedMonitorName = fm.name;
        }
        var fw = Hyprland.focusedWorkspace;
        var nextId = (fw && fw.id > 0) ? fw.id : 1;
        if (nextId !== root.activeWorkspaceId) {
            root.activeWorkspaceId = nextId;
        }
        if (nextId > root.workspaceCount && nextId <= 20) {
            root.workspaceCount = nextId;
        }
    }

    function _scheduleTopology() {
        if (_topologyPending) return;
        _topologyPending = true;
        Qt.callLater(_syncTopologyNow);
    }

    function _fallbackMaterialIcon(appId, title) {
        var a = String(appId || "").toLowerCase();
        var t = String(title || "").toLowerCase();
        if (a.indexOf("chrome") !== -1 || a.indexOf("chromium") !== -1 || a.indexOf("firefox") !== -1 || a.indexOf("brave") !== -1) return "public";
        if (a.indexOf("kitty") !== -1 || a.indexOf("alacritty") !== -1 || a.indexOf("foot") !== -1 || a.indexOf("wezterm") !== -1 || a.indexOf("ghostty") !== -1) return "terminal";
        if (a.indexOf("code") !== -1 || a.indexOf("cursor") !== -1 || a.indexOf("antigravity") !== -1 || a.indexOf("nvim") !== -1) return "code";
        if (a.indexOf("nautilus") !== -1 || a.indexOf("thunar") !== -1 || a.indexOf("dolphin") !== -1 || a.indexOf("nemo") !== -1) return "folder";
        if (a.indexOf("discord") !== -1 || a.indexOf("telegram") !== -1 || a.indexOf("zalo") !== -1 || a.indexOf("vesktop") !== -1) return "forum";
        if (a.indexOf("spotify") !== -1 || a.indexOf("music") !== -1) return "music_note";
        if (a.indexOf("obs") !== -1 || a.indexOf("recorder") !== -1 || a.indexOf("mpv") !== -1) return "videocam";
        if (a.indexOf("cyberclean") !== -1 || t.indexOf("cyberclean") !== -1) return "cleaning_services";
        return "web_asset";
    }

    function _resolveAppIcon(appId, title) {
        var rawId = String(appId || "").trim();
        var key = rawId.toLowerCase();
        if (key.length > 0 && root._iconCache[key] !== undefined) {
            return root._iconCache[key];
        }

        var imgPath = "";
        // 1. Try DesktopEntries lookup for real theme icon (Papirus-Dark)
        var entries = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        if (key.length > 0) {
            var shortKey = key.indexOf(".") !== -1 ? key.split(".").pop() : key;
            for (var i = 0; i < entries.length; i++) {
                var e = entries[i];
                if (!e || !e.icon) continue;
                var eid = String(e.id || "").toLowerCase().replace(/\.desktop$/, "");
                var enm = String(e.name || "").toLowerCase();
                if (eid === key || eid === shortKey || eid.indexOf(key) !== -1 || enm === key || enm === shortKey) {
                    var p = Quickshell.iconPath(e.icon, true);
                    if (p && p.length > 0) {
                        imgPath = p;
                        break;
                    }
                }
            }
            // 2. Direct Quickshell.iconPath fallback by appId / shortKey
            if (imgPath.length === 0) {
                var p1 = Quickshell.iconPath(key, true);
                if (p1 && p1.length > 0) imgPath = p1;
                else if (shortKey !== key) {
                    var p2 = Quickshell.iconPath(shortKey, true);
                    if (p2 && p2.length > 0) imgPath = p2;
                }
            }
        }

        var result = {
            img: imgPath,
            glyph: _fallbackMaterialIcon(appId, title)
        };
        if (key.length > 0) root._iconCache[key] = result;
        return result;
    }

    function _syncTopologyNow() {
        _topologyPending = false;
        var wsList = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        var occ = 0;
        var urg = 0;
        var maxId = 6;
        var focusedId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : root.activeWorkspaceId;

        if (focusedId > maxId && focusedId <= 20) maxId = focusedId;

        var appsMap = {};
        for (var i = 0; i < wsList.length; i++) {
            var ws = wsList[i];
            if (!ws || ws.id <= 0 || ws.id > 20) continue;
            var bit = (1 << ws.id);
            var toplevels = (ws.toplevels && ws.toplevels.values) ? ws.toplevels.values : [];
            var count = toplevels.length;
            if (count > 0) {
                occ |= bit;
                var iconList = [];
                for (var j = 0; j < count && iconList.length < 4; j++) {
                    var w = toplevels[j];
                    var wAppId = (w && w.wayland && w.wayland.appId) ? w.wayland.appId : "";
                    var wTitle = (w && w.title) ? w.title : "";
                    iconList.push(_resolveAppIcon(wAppId, wTitle));
                }
                appsMap[ws.id] = {
                    icons: iconList,
                    count: count
                };
            }
            if (ws.urgent === true) urg |= bit;
            if (ws.id > maxId) maxId = ws.id;
        }

        if (focusedId > 0 && focusedId !== root.activeWorkspaceId) {
            root.activeWorkspaceId = focusedId;
        }
        if (occ !== root.occupiedMask) root.occupiedMask = occ;
        if (urg !== root.urgentMask) root.urgentMask = urg;
        if (maxId !== root.workspaceCount) root.workspaceCount = maxId;
        var sig = JSON.stringify(appsMap);
        if (sig !== root._appsSig) {
            root._appsSig = sig;
            root.workspaceApps = appsMap;
        }
    }

    function _scheduleApp() {
        if (_appPending) return;
        _appPending = true;
        Qt.callLater(_syncAppNow);
    }

    function _syncAppNow() {
        _appPending = false;
        var top = Hyprland.activeToplevel;
        var nextTitle = "Desktop";
        if (top) {
            if (top.title && top.title.length > 0) {
                nextTitle = top.title;
            } else if (top.wayland && top.wayland.appId && top.wayland.appId.length > 0) {
                nextTitle = top.wayland.appId;
            }
        }
        if (nextTitle.length > 26) {
            nextTitle = nextTitle.slice(0, 25) + "…";
        }
        if (nextTitle !== root.activeAppTitle) {
            root.activeAppTitle = nextTitle;
        }
    }

    function _scheduleFullscreen() {
        if (_fsPending) return;
        _fsPending = true;
        Qt.callLater(_syncFullscreenNow);
    }

    function _syncFullscreenNow() {
        _fsPending = false;
        var mons = "";
        var wsList = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        for (var i = 0; i < wsList.length; i++) {
            var ws = wsList[i];
            if (ws && ws.hasFullscreen && (ws.focused || ws.active) && ws.monitor && ws.monitor.name) {
                if (mons.indexOf("," + ws.monitor.name + ",") === -1) {
                    mons += "," + ws.monitor.name + ",";
                }
            }
        }
        var anyFs = mons.length > 0;
        if (mons !== root.fullscreenMonitors) root.fullscreenMonitors = mons;
        if (anyFs !== root.hasAnyFullscreen) root.hasAnyFullscreen = anyFs;
    }

    function activateWorkspace(id) {
        if (!id || id <= 0 || id === root.activeWorkspaceId) return;
        root.activeWorkspaceId = id;
        Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(id)]);
    }

    function cycleWorkspace(delta) {
        var next = root.activeWorkspaceId + delta;
        if (next < 1) next = 1;
        if (next > 10) next = 10;
        activateWorkspace(next);
    }

    property Connections hyprEvents: Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            root._syncActiveWorkspace();
            root._scheduleTopology();
            root._scheduleFullscreen();
        }
        function onActiveToplevelChanged() {
            root._scheduleApp();
        }
        function onRawEvent(event) {
            if (!event) return;
            var n = event.name;
            if (n === "workspacev2") {
                // Fast-path parse "id,name" directly for instant zero-lag indicator response
                var raw = event.data ? String(event.data) : "";
                var comma = raw.indexOf(",");
                var parsed = parseInt(comma > 0 ? raw.slice(0, comma) : raw, 10);
                if (!isNaN(parsed) && parsed > 0 && parsed !== root.activeWorkspaceId) {
                    root.activeWorkspaceId = parsed;
                    if (parsed > root.workspaceCount && parsed <= 20) {
                        root.workspaceCount = parsed;
                    }
                }
                root._scheduleTopology();
                root._scheduleFullscreen();
            } else if (n === "fullscreen") {
                Hyprland.refreshWorkspaces();
                root._scheduleFullscreen();
            } else if (n === "createworkspace" || n === "destroyworkspace"
                    || n === "movewindow" || n === "openwindow" || n === "closewindow"
                    || n === "urgent") {
                root._scheduleTopology();
            } else if (n === "activewindowv2") {
                root._scheduleApp();
            }
            // Note: intentionally ignore duplicate legacy "workspace" & "activewindow" events
            // because Hyprland 0.57.2 always emits workspacev2 / activewindowv2 alongside them.
        }
    }

    property Connections wsModelEvents: Connections {
        target: Hyprland.workspaces
        function onValuesChanged() {
            root._scheduleTopology();
        }
    }
}
