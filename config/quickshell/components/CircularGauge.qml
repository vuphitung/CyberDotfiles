import QtQuick
import "../core"

// Lightweight circular gauge for TopHub Performance tab (matches reference Image 4).
// Uses Canvas ONLY while Performance tab is actually visible & value changes (max 0.5 Hz).
Item {
    id: root

    property real primaryRatio: 0.0    // 0.0 .. 1.0 (bottom/main arc)
    property real secondaryRatio: 0.0  // 0.0 .. 1.0 (top/usage arc)
    property string mainValue: "0°C"
    property string mainLabel: "CPU temp"
    property string sideValue: "0%"
    property string sideLabel: "Usage"
    property real gaugeSize: 152

    implicitWidth: gaugeSize + 36
    implicitHeight: gaugeSize
    width: implicitWidth
    height: implicitHeight

    onPrimaryRatioChanged: ringCanvas.requestPaint()
    onSecondaryRatioChanged: ringCanvas.requestPaint()
    onVisibleChanged: if (visible) ringCanvas.requestPaint()

    Canvas {
        id: ringCanvas
        width: root.gaugeSize
        height: root.gaugeSize
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        antialiasing: true
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate

        onPaint: {
            var ctx = getContext("2d");
            var w = width;
            var h = height;
            var cx = w / 2;
            var cy = h / 2;
            var stroke = 8;
            var r = Math.min(w, h) / 2 - stroke;
            ctx.reset();
            ctx.clearRect(0, 0, w, h);
            ctx.lineCap = "round";
            ctx.lineWidth = stroke;

            // Track ring (subtle gap on right for side readout)
            ctx.strokeStyle = DesignTokens.primarySoft;
            ctx.beginPath();
            ctx.arc(cx, cy, r, 0.22 * Math.PI, 1.92 * Math.PI, false);
            ctx.stroke();

            // Primary bottom arc
            var p = Math.max(0.03, Math.min(1.0, root.primaryRatio));
            ctx.strokeStyle = DesignTokens.primary;
            ctx.beginPath();
            ctx.arc(cx, cy, r, 0.85 * Math.PI - p * 0.65 * Math.PI, 0.85 * Math.PI, false);
            ctx.stroke();

            // Secondary top arc
            var s = Math.max(0.03, Math.min(1.0, root.secondaryRatio));
            ctx.strokeStyle = DesignTokens.accent;
            ctx.beginPath();
            ctx.arc(cx, cy, r, 1.15 * Math.PI, 1.15 * Math.PI + s * 0.65 * Math.PI, false);
            ctx.stroke();
        }
    }

    Column {
        anchors.centerIn: ringCanvas
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.mainValue
            font.family: DesignTokens.fontUi
            font.pixelSize: 26
            font.weight: Font.Medium
            color: DesignTokens.textPrimary
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.mainLabel
            font.family: DesignTokens.fontUi
            font.pixelSize: DesignTokens.fontSizeSm
            color: DesignTokens.textSecondary
        }
    }

    Column {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 24
        spacing: 0

        Text {
            text: root.sideValue
            font.family: DesignTokens.fontUi
            font.pixelSize: DesignTokens.fontSizeMd
            font.weight: Font.DemiBold
            color: DesignTokens.textPrimary
        }
        Text {
            text: root.sideLabel
            font.family: DesignTokens.fontUi
            font.pixelSize: DesignTokens.fontSizeXs
            color: DesignTokens.textSecondary
        }
    }
}
