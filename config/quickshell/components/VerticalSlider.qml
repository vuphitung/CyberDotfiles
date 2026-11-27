import QtQuick
import "../core"

// Smart interactive vertical pill slider:
//   - At rest: displays crisp MaterialIcon (speaker / muted speaker / brightness sun).
//   - While dragging or scrolling (+ 850ms settle): displays live numeric %.
//   - Single click on knob (or right-click anywhere): toggles mute (when enabled).
//   - Harmonious burgundy/violet knob color (DesignTokens.sliderKnob) instead of harsh black.
Item {
    id: root

    property int value: 50
    property int minValue: 0
    property int maxValue: 100
    property string iconName: ""
    property bool muted: false
    property bool supportsMute: false
    property color fillColor: DesignTokens.primary

    signal valueEdited(int newValue)
    signal knobClicked()

    implicitWidth: 30
    implicitHeight: 138
    width: implicitWidth
    height: implicitHeight

    property bool _adjusting: false
    property real _pressY: 0
    property bool _movedEnough: false

    readonly property real ratio: Math.max(0.0, Math.min(1.0, (value - minValue) / Math.max(1, maxValue - minValue)))
    readonly property int trackWidth: 24
    readonly property int knobSize: 24

    Timer {
        id: pctHideTimer
        interval: 850
        repeat: false
        onTriggered: root._adjusting = false
    }

    Rectangle {
        id: track
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.trackWidth
        radius: width / 2
        color: DesignTokens.primarySoft
        clip: true

        Rectangle {
            id: fillBar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.max(root.knobSize, Math.round(parent.height * root.ratio))
            radius: width / 2
            color: root.muted ? DesignTokens.textMuted : root.fillColor

            Behavior on height {
                enabled: MotionTokens.animationsEnabled && !dragArea.pressed
                NumberAnimation { duration: 100; easing.type: MotionTokens.easeOutCubic }
            }
        }
    }

    // Harmonious colored circular knob
    Rectangle {
        id: knob
        width: root.knobSize
        height: root.knobSize
        radius: width / 2
        anchors.horizontalCenter: track.horizontalCenter
        y: Math.max(0, Math.min(track.height - height, track.height - fillBar.height))
        color: root.muted ? DesignTokens.textSecondary : DesignTokens.sliderKnob

        // Live % shown while dragging/scrolling
        Text {
            visible: root._adjusting && !root.muted
            anchors.centerIn: parent
            text: String(root.value)
            font.family: DesignTokens.fontUi
            font.pixelSize: root.value >= 100 ? 9 : 10
            font.bold: true
            color: DesignTokens.sliderKnobIcon
        }

        // Crisp MaterialIcon shown at rest (or when muted)
        MaterialIcon {
            visible: !root._adjusting || root.muted
            anchors.centerIn: parent
            icon: root.muted ? Icons.volumeMute : root.iconName
            iconSize: 15
            filled: true
            iconWeight: 500
            color: DesignTokens.sliderKnobIcon
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        function updateFromY(mouseY) {
            var r = 1.0 - Math.max(0.0, Math.min(1.0, mouseY / Math.max(1, height)));
            var next = Math.round(root.minValue + r * (root.maxValue - root.minValue));
            root._adjusting = true;
            pctHideTimer.restart();
            root.valueEdited(next);
        }

        onPressed: function(mouse) {
            if (mouse.button === Qt.RightButton) {
                root.knobClicked();
                return;
            }
            root._pressY = mouse.y;
            root._movedEnough = false;
            // If clicking directly on knob when mute is supported, wait to see if user drags or clicks
            var onKnob = (mouse.y >= knob.y - 4 && mouse.y <= knob.y + knob.height + 4);
            if (!(root.supportsMute && onKnob)) {
                root._movedEnough = true;
                updateFromY(mouse.y);
            }
        }
        onPositionChanged: function(mouse) {
            if (pressed && (mouse.buttons & Qt.LeftButton)) {
                if (!root._movedEnough && Math.abs(mouse.y - root._pressY) > 4) {
                    root._movedEnough = true;
                }
                if (root._movedEnough) {
                    updateFromY(mouse.y);
                }
            }
        }
        onReleased: function(mouse) {
            if (mouse.button === Qt.LeftButton && root.supportsMute && !root._movedEnough) {
                root.knobClicked();
            }
        }
        onWheel: function(wheel) {
            var step = wheel.angleDelta.y > 0 ? 5 : -5;
            root._adjusting = true;
            pctHideTimer.restart();
            root.valueEdited(Math.max(root.minValue, Math.min(root.maxValue, root.value + step)));
        }
    }
}
