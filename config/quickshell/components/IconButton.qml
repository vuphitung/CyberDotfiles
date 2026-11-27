import QtQuick
import "../core"

// Lightweight accessible button using MaterialIcon (40x40 hitbox).
Item {
    id: root

    default property alias customContent: contentSlot.data

    property string iconName: ""
    property color iconColor: DesignTokens.textPrimary
    property color accentColor: DesignTokens.primary
    property bool active: false
    property bool danger: false
    property real iconSize: 20

    signal clicked()
    signal rightClicked()

    implicitWidth: DesignTokens.buttonSize
    implicitHeight: DesignTokens.buttonSize
    width: implicitWidth
    height: implicitHeight

    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool pressed: mouseArea.pressed

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: DesignTokens.pillRadius
        color: {
            if (root.pressed) return root.danger ? "#38ff453a" : DesignTokens.primarySoft;
            if (root.active)  return DesignTokens.primarySoft;
            if (root.hovered) return DesignTokens.surfaceRaised;
            return "transparent";
        }
        border.width: root.activeFocus ? 1 : 0
        border.color: DesignTokens.primary
    }

    Item {
        id: contentSlot
        anchors.centerIn: parent
        width: parent.width - 4
        height: parent.height - 4

        MaterialIcon {
            visible: root.iconName.length > 0
            anchors.centerIn: parent
            icon: root.iconName
            iconSize: root.iconSize
            filled: root.active || root.hovered
            iconWeight: root.active ? 600 : 500
            color: root.danger ? DesignTokens.danger
                 : (root.active ? root.accentColor : root.iconColor)
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
                root.rightClicked();
            } else {
                root.clicked();
            }
        }
    }
}
