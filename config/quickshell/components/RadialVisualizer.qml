import QtQuick
import "../core"

// Lightweight radial audio visualizer ring around circular album art (matches video 00:03-00:09).
// Low-spec engineered: runs ONLY at 15fps when `active && playing` (0% CPU when paused/closed).
Canvas {
    id: root

    property bool active: false
    property bool playing: false
    property real innerRadius: 68
    property color barColor: DesignTokens.primary

    width: (innerRadius + 30) * 2
    height: (innerRadius + 30) * 2
    antialiasing: true
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Immediate

    property real phase: 0.0

    onBarColorChanged: requestPaint()
    onPlayingChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()

    Timer {
        interval: 66  // ~15fps: silky organic pulse, negligible CPU on i7-6600U
        running: root.active && root.playing && root.visible && MotionTokens.animationsEnabled
        repeat: true
        onTriggered: {
            root.phase += 0.24;
            root.requestPaint();
        }
    }

    onPaint: {
        var ctx = getContext("2d");
        var cx = width / 2;
        var cy = height / 2;
        var bars = 36;
        var baseR = root.innerRadius + 5;
        ctx.reset();
        ctx.clearRect(0, 0, width, height);
        ctx.strokeStyle = root.barColor;
        ctx.lineWidth = 3.2;
        ctx.lineCap = "round";

        for (var i = 0; i < bars; i++) {
            var angle = (i / bars) * Math.PI * 2;
            var amp = 4;
            if (root.playing) {
                var w1 = Math.sin(angle * 3 + root.phase);
                var w2 = Math.cos(angle * 5 - root.phase * 1.4);
                var w3 = Math.sin(angle * 2 + root.phase * 0.7);
                var norm = 0.5 + 0.5 * ((w1 * 0.5 + w2 * 0.3 + w3 * 0.2));
                amp = 5 + norm * 21;
            } else {
                amp = 4 + (i % 3 === 0 ? 3 : 0);
            }
            var x1 = cx + Math.cos(angle) * baseR;
            var y1 = cy + Math.sin(angle) * baseR;
            var x2 = cx + Math.cos(angle) * (baseR + amp);
            var y2 = cy + Math.sin(angle) * (baseR + amp);
            ctx.beginPath();
            ctx.moveTo(x1, y1);
            ctx.lineTo(x2, y2);
            ctx.stroke();
        }
    }
}
