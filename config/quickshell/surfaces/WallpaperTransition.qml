import QtQuick
import Quickshell
import Quickshell.Wayland

// CyberShell — Unified Cinematic GPU Wallpaper Transition Stage (v9)
// - Static Image <-> Static Image: Silky 1.85s 4-mode Cinematic GPU Shader
// - Target is Live Video (simpleCrossfade == true -> targetIsVideo):
//   1. Fires mpvpaper IPC hot-swap / VA-API boot IMMEDIATELY at t=0ms underneath on WlrLayer.Background
//   2. Plays the SAME gorgeous 1.50s Cinematic GPU Shader on top while video spins up live underneath
//   3. Smoothly dissolves the final 320ms straight into ALREADY-MOVING live video (ZERO 1s frozen pause!)
PanelWindow {
    id: stage

    required property ShellScreen targetScreen
    required property string oldPath
    required property string newPath
    required property int transitionMode
    required property real transitionSeed
    required property int transitionRunId
    // Reused binding from shell.qml: true when target wallpaper is a live video
    property bool simpleCrossfade: false

    signal commitBackendRequested(string newPath)
    signal fallbackBackendRequested(string newPath)
    signal finished()

    property bool _started: false
    property bool _committed: false
    property real _handoverOpacity: 1.0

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
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "cybershell-wallfx"
    mask: Region { item: emptyMask }

    Item { id: emptyMask; width: 0; height: 0 }

    function toFileUrl(p) {
        if (!p || p.length === 0) return "";
        if (p.indexOf("file://") === 0) return p;
        return "file://" + encodeURI(p).replace(/#/g, "%23").replace(/\?/g, "%3F");
    }

    onTransitionRunIdChanged: {
        shaderAnim.stop();
        handoverAnim.stop();
        videoDissolveTimer.stop();
        preCommitTimer.stop();
        unloadAfterCommit.stop();
        safetyTimer.restart();
        _started = false;
        _committed = false;
        _handoverOpacity = 1.0;
        shaderFx.progress = 0.0;
        tryStart();
    }

    function tryStart() {
        if (_started) return;
        if (shaderFx.status === ShaderEffect.Error) {
            _started = true;
            stage.fallbackBackendRequested(newPath);
            stage.finished();
            return;
        }
        var oldOk = (oldPath.length === 0) || oldImg.status === Image.Ready || oldImg.status === Image.Error;
        var newOk = newImg.status === Image.Ready || newImg.status === Image.Error;
        if (!oldOk || !newOk) return;
        if (newImg.status === Image.Error) {
            _started = true;
            stage.fallbackBackendRequested(newPath);
            stage.finished();
            return;
        }
        _started = true;

        if (stage.simpleCrossfade) {
            // Target is a LIVE VIDEO:
            // Launch/hot-swap mpvpaper IMMEDIATELY at t=0ms underneath so it's ALREADY moving
            // well before the cinematic shader reaches its 1180ms seamless dissolve!
            stage._committed = true;
            stage.commitBackendRequested(stage.newPath);
            shaderAnim.duration = 1500;
            shaderAnim.restart();
            videoDissolveTimer.restart();
        } else {
            // Target is a STATIC IMAGE:
            // Commit awww/swww silently underneath halfway through the cinematic shader
            preCommitTimer.interval = 880;
            preCommitTimer.restart();
            shaderAnim.duration = 1850;
            shaderAnim.restart();
        }
    }

    Timer {
        id: preCommitTimer
        interval: 880
        repeat: false
        onTriggered: {
            if (!stage._committed) {
                stage._committed = true;
                stage.commitBackendRequested(stage.newPath);
            }
        }
    }

    // Begin smooth 320ms dissolve into ALREADY-MOVING mpvpaper video at t=1180ms
    Timer {
        id: videoDissolveTimer
        interval: 1180
        repeat: false
        onTriggered: handoverAnim.restart()
    }

    Timer {
        id: safetyTimer
        interval: 4200
        running: true
        repeat: false
        onTriggered: {
            if (!stage._committed) {
                stage._committed = true;
                stage.fallbackBackendRequested(stage.newPath);
            }
            stage.finished();
        }
    }

    Timer {
        id: unloadAfterCommit
        interval: 140
        repeat: false
        onTriggered: stage.finished()
    }

    // Visual sources (1280x720 for ultra-cool Intel HD 520 60fps performance)
    Image {
        id: oldImg
        anchors.fill: parent
        source: stage.toFileUrl(stage.oldPath.length > 0 ? stage.oldPath : stage.newPath)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        sourceSize.width: 1280
        sourceSize.height: 720
        visible: false
        layer.enabled: true
        onStatusChanged: stage.tryStart()
    }

    Image {
        id: newImg
        anchors.fill: parent
        source: stage.toFileUrl(stage.newPath)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        sourceSize.width: 1280
        sourceSize.height: 720
        visible: false
        layer.enabled: true
        onStatusChanged: stage.tryStart()
    }

    NumberAnimation {
        id: handoverAnim
        target: stage
        property: "_handoverOpacity"
        from: 1.0
        to: 0.0
        duration: 320
        easing.type: Easing.OutCubic
        onFinished: stage.finished()
    }

    // Unified 4-Mode Cinematic GPU Shader (active for BOTH Static Images AND Live Videos!)
    ShaderEffect {
        id: shaderFx
        anchors.fill: parent
        // Opaque fast path during main transition; alpha-blend only during final 320ms live-video dissolve
        blending: stage._handoverOpacity < 0.999
        opacity: stage._handoverOpacity
        visible: stage._started

        property variant oldTex: oldImg
        property variant newTex: newImg
        property real progress: 0.0
        property real mode: stage.transitionMode
        property real seed: stage.transitionSeed
        property vector2d aspect: Qt.vector2d(
            stage.height > 0 ? (stage.width / stage.height) : 1.777,
            1.0
        )

        fragmentShader: Qt.resolvedUrl("../shaders/wall_transition.frag.qsb")

        onStatusChanged: {
            if (status === ShaderEffect.Error) {
                stage.tryStart();
            }
        }

        NumberAnimation {
            id: shaderAnim
            target: shaderFx
            property: "progress"
            from: 0.0
            to: 1.0
            duration: 1850
            // Linear here so the shader's single cinematic ease curve starts moving IMMEDIATELY on Frame 1
            easing.type: Easing.Linear
            onFinished: {
                if (!stage._committed) {
                    stage._committed = true;
                    stage.commitBackendRequested(stage.newPath);
                }
                if (!stage.simpleCrossfade) {
                    unloadAfterCommit.restart();
                } else if (!handoverAnim.running && stage._handoverOpacity > 0.01) {
                    handoverAnim.restart();
                }
            }
        }
    }
}
