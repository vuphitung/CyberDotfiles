import QtQuick
import Quickshell
import Quickshell.Io

// CyberShell — Seamless Static + Live Video Adapter (v7)
// Unified Cinematic GPU Shader Transition across ALL 4 combinations:
//   Image -> Image | Image -> Video | Video -> Video | Video -> Image!
// Zero frozen-poster pause: when target is a live video, mpvpaper hot-swaps/boots at t=0ms
// underneath while the cinematic GPU shader plays on top and dissolves straight into live motion!
QtObject {
    id: root

    readonly property string scriptPath: {
        var home = Quickshell.env("HOME") || "";
        return home + "/CyberDotfiles/scripts/cybershell-wallpaper.sh";
    }

    property bool desktopEmpty: true
    property bool ecoMode: false

    property var wallpapers: []
    property string wallpaperDir: ""
    property string currentWallpaper: ""
    property bool loading: false
    property bool applying: false
    property string lastApplied: ""

    property bool isVideoActive: false
    readonly property bool shouldAnimateVideo: desktopEmpty && !ecoMode

    // GPU Shader transition state (works for BOTH images AND videos!)
    property bool transitionActive: false
    property string transitionOldPath: ""
    property string transitionNewPath: ""
    property string transitionCommitTarget: ""
    property int transitionMode: 0
    property real transitionSeed: 0.37
    property int transitionRunId: 0
    // Bound to WallpaperTransition.simpleCrossfade -> signals target is live video (zero-pause handover)
    property bool transitionSimple: false

    property int _nextMode: 0
    property var _buffer: []
    property bool _videoPaused: false
    property bool _videoAsleep: false

    function _formatDisplayName(filename) {
        var base = String(filename || "").replace(/\.[^.]+$/, "");
        return base.replace(/[_-]+/g, " ").replace(/\s+/g, " ").trim();
    }

    function _isVideoPath(p) {
        var low = String(p || "").toLowerCase();
        return low.endsWith(".mp4") || low.endsWith(".webm") || low.endsWith(".mkv");
    }

    // Resolve the static visual image (original for images, extracted poster/thumb for videos)
    function _visualFor(path) {
        if (!path || path.length === 0) return "";
        if (!_isVideoPath(path)) return path;
        for (var i = 0; i < root.wallpapers.length; i++) {
            if (root.wallpapers[i].path === path) {
                if (root.wallpapers[i].posterPath && root.wallpapers[i].posterPath.length > 0)
                    return root.wallpapers[i].posterPath;
                if (root.wallpapers[i].thumbPath && root.wallpapers[i].thumbPath.length > 0)
                    return root.wallpapers[i].thumbPath;
            }
        }
        return "";
    }

    function _syncVideoPlayback() {
        if (!root.isVideoActive) return;
        if (root.shouldAnimateVideo) {
            videoSleepTimer.stop();
            if (root._videoPaused || root._videoAsleep) {
                root._videoPaused = false;
                root._videoAsleep = false;
                Quickshell.execDetached(["bash", root.scriptPath, "video-wake", root.currentWallpaper]);
            }
        } else {
            if (!root._videoPaused && !root._videoAsleep) {
                root._videoPaused = true;
                Quickshell.execDetached(["bash", root.scriptPath, "video-pause"]);
                videoSleepTimer.restart();
            }
        }
    }

    onShouldAnimateVideoChanged: _syncVideoPlayback()

    Component.onCompleted: refresh()

    function refresh() {
        if (listProc.running) return;
        root._buffer = [];
        root.loading = true;
        listProc.running = true;
    }

    function applyWallpaper(path) {
        if (!path || path.length === 0) return;
        var prev = root.currentWallpaper;
        var isVid = _isVideoPath(path);
        root.currentWallpaper = path;
        root.lastApplied = path;
        root.isVideoActive = isVid;
        root._videoPaused = false;
        root._videoAsleep = false;
        videoSleepTimer.stop();
        root.applying = true;
        applyResetTimer.restart();

        var oldVis = _visualFor(prev);
        var newVis = _visualFor(path);

        if (newVis.length === 0) {
            // Video has no poster yet -> apply directly
            root.transitionActive = false;
            Quickshell.execDetached(["bash", root.scriptPath, "apply-instant", path]);
            if (isVid) videoInitialSyncTimer.restart();
            return;
        }

        // Play our 60fps Cinematic GPU Shader across Image<->Image, Image<->Video, Video<->Video!
        root.transitionOldPath = (oldVis.length > 0 && oldVis !== newVis) ? oldVis : newVis;
        root.transitionNewPath = newVis;
        root.transitionCommitTarget = path;
        // True ONLY when target is live video -> triggers immediate t=0ms mpvpaper start + seamless live dissolve
        root.transitionSimple = isVid;
        root.transitionMode = root._nextMode;
        root._nextMode = (root._nextMode + 1) % 6;
        root.transitionSeed = Math.random();
        root.transitionRunId = root.transitionRunId + 1;
        root.transitionActive = true;
    }

    function commitBackendInstant(visualOrRealPath) {
        var target = (root.transitionCommitTarget && root.transitionCommitTarget.length > 0)
            ? root.transitionCommitTarget
            : visualOrRealPath;
        if (!target || target.length === 0) return;
        Quickshell.execDetached(["bash", root.scriptPath, "apply-instant", target]);
        if (_isVideoPath(target)) videoInitialSyncTimer.restart();
    }

    function applyBackendFallback(visualOrRealPath) {
        commitBackendInstant(visualOrRealPath);
    }

    function finishTransition() {
        root.transitionActive = false;
    }

    property Timer videoSleepTimer: Timer {
        interval: 12000
        repeat: false
        onTriggered: {
            if (root.isVideoActive && !root.shouldAnimateVideo) {
                root._videoAsleep = true;
                Quickshell.execDetached(["bash", root.scriptPath, "video-sleep"]);
            }
        }
    }

    property Timer videoInitialSyncTimer: Timer {
        interval: 1200
        repeat: false
        onTriggered: root._syncVideoPlayback()
    }

    property Timer applyResetTimer: Timer {
        interval: 650
        repeat: false
        onTriggered: root.applying = false
    }

    property Process listProc: Process {
        command: ["bash", root.scriptPath, "list"]
        stdout: SplitParser {
            onRead: function(line) {
                var parts = String(line).split("\t");
                if (parts.length < 2) return;
                if (parts[0] === "META") {
                    root.wallpaperDir = parts[1] || "";
                    if (parts.length >= 3 && parts[2].length > 0) {
                        root.currentWallpaper = parts[2];
                        root.isVideoActive = root._isVideoPath(parts[2]);
                    }
                } else if (parts[0] === "ITEM" && parts.length >= 6) {
                    var kind = (parts.length >= 7 && parts[6].length > 0) ? parts[6] : "image";
                    var poster = (parts.length >= 8 && parts[7].length > 0) ? parts[7] : parts[2];
                    root._buffer.push({
                        name: parts[1],
                        displayName: root._formatDisplayName(parts[1]),
                        path: parts[2],
                        thumbPath: parts[3],
                        sizeText: parts[4],
                        ext: parts[5],
                        kind: kind,
                        posterPath: poster
                    });
                }
            }
        }
        onExited: function() {
            root.wallpapers = root._buffer.slice();
            root._buffer = [];
            root.loading = false;
        }
    }
}
