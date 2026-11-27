import QtQuick
import "../core"

// Shared Material Symbols Rounded icon component (Caelestia-inspired, zero external deps).
// Supports variable font axes (FILL, wght, GRAD, opsz) with crisp pixel alignment.
Text {
    id: root

    property string icon: ""
    property real iconSize: 18
    property bool filled: false
    property int iconWeight: 500
    property int grade: 0

    text: icon
    font.family: Icons.fontFamily
    font.pixelSize: Math.round(iconSize)
    font.variableAxes: ({
        "FILL": filled ? 1 : 0,
        "wght": iconWeight,
        "GRAD": grade,
        "opsz": Math.max(20, Math.min(48, Math.round(iconSize)))
    })
    color: DesignTokens.textPrimary
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
