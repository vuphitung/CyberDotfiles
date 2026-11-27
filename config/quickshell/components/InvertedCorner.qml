import QtQuick

// CyberShell — Liquid Frame: Seamless Concave 1/4-Circle Junction (Zero-Seam @ 1.25x)
// Paints ONCE on creation/color change with 1px bleed on solid edges to completely
// eliminate sub-pixel hairline seams at 1.25x fractional HiDPI scaling.
Canvas {
    id: root

    property real radius: 20
    property string orientation: "top-left"
    property color color: "#15151c"

    width: radius
    height: radius
    implicitWidth: radius
    implicitHeight: radius
    antialiasing: true
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Immediate

    onRadiusChanged: requestPaint()
    onOrientationChanged: requestPaint()
    onColorChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d");
        var r = Math.max(1, root.radius);
        ctx.reset();
        ctx.clearRect(0, 0, width, height);
        ctx.fillStyle = root.color;
        ctx.beginPath();

        // 1px bleed on the two outer solid edges prevents 1.25x fractional seams
        if (root.orientation === "top-left") {
            ctx.moveTo(-1, -1);
            ctx.lineTo(r + 1, -1);
            ctx.lineTo(r + 1, 0);
            ctx.arc(r, r, r, 1.5 * Math.PI, Math.PI, true);
            ctx.lineTo(-1, r + 1);
        } else if (root.orientation === "top-right") {
            ctx.moveTo(r + 1, -1);
            ctx.lineTo(r + 1, r + 1);
            ctx.lineTo(r, r + 1);
            ctx.arc(0, r, r, 0, 1.5 * Math.PI, true);
            ctx.lineTo(-1, -1);
        } else if (root.orientation === "bottom-right") {
            ctx.moveTo(r + 1, r + 1);
            ctx.lineTo(-1, r + 1);
            ctx.lineTo(-1, r);
            ctx.arc(0, 0, r, 0.5 * Math.PI, 0, true);
            ctx.lineTo(r + 1, -1);
        } else {
            // "bottom-left"
            ctx.moveTo(-1, r + 1);
            ctx.lineTo(-1, -1);
            ctx.lineTo(0, -1);
            ctx.arc(r, 0, r, Math.PI, 0.5 * Math.PI, true);
            ctx.lineTo(r + 1, r + 1);
        }

        ctx.closePath();
        ctx.fill();
    }
}
