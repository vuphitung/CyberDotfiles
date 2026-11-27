import QtQuick
import Quickshell
import Quickshell.Wayland
import "../core"
import "../components"
import "../services"

// Module C: Right-edge Volume & Brightness rail using shared SlideDrawer.
PanelWindow {
    id: rightPanel

    required property ShellScreen targetScreen
    required property AudioBrightnessAdapter audioBrightness
    property bool open: false

    signal closeRequested()
    signal closedFinished()

    screen: targetScreen
    visible: true

    anchors {
        right: true
        top: true
        bottom: true
    }
    margins.right: DesignTokens.frameThickness
    margins.top: DesignTokens.frameThickness + DesignTokens.viewportRadius
    margins.bottom: DesignTokens.frameThickness + DesignTokens.viewportRadius

    readonly property int drawerWidth: 46
    readonly property int drawerHeight: 316

    implicitWidth: drawerWidth + 2
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "cybershell-right-controls"

    mask: Region {
        item: maskTarget
    }

    Component.onCompleted: {
        audioBrightness.refresh();
        initialIdleClose.start();
    }

    onOpenChanged: {
        if (open) {
            audioBrightness.refresh();
            initialIdleClose.restart();
        } else {
            initialIdleClose.stop();
            leaveCloseTimer.stop();
        }
    }

    Timer {
        id: initialIdleClose
        interval: 1800
        repeat: false
        onTriggered: {
            if (rightPanel.open && !hoverTracker.hovered) rightPanel.closeRequested();
        }
    }

    Timer {
        id: leaveCloseTimer
        interval: 300
        repeat: false
        onTriggered: {
            if (rightPanel.open && !hoverTracker.hovered) rightPanel.closeRequested();
        }
    }

    Item {
        id: maskTarget
        width: rightPanel.drawerWidth
        height: rightPanel.drawerHeight + DesignTokens.junctionRadius * 2
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        HoverHandler {
            id: hoverTracker
            onHoveredChanged: {
                if (hovered) {
                    initialIdleClose.stop();
                    leaveCloseTimer.stop();
                } else {
                    leaveCloseTimer.restart();
                }
            }
        }

        SlideDrawer {
            anchors.fill: parent
            edge: "right"
            open: rightPanel.open
            travelDistance: rightPanel.drawerWidth
            onClosedFinished: rightPanel.closedFinished()

            InvertedCorner {
                anchors.right: parent.right
                y: 1
                radius: DesignTokens.junctionRadius
                orientation: "bottom-right"
                color: DesignTokens.frame
            }

            Rectangle {
                id: body
                anchors.right: parent.right
                y: DesignTokens.junctionRadius
                width: rightPanel.drawerWidth
                height: rightPanel.drawerHeight
                color: DesignTokens.frame
                topLeftRadius: 18
                bottomLeftRadius: 18
                topRightRadius: 0
                bottomRightRadius: 0

                Column {
                    anchors.centerIn: parent
                    spacing: 16

                    // Volume: shows speaker / muted icon at rest, % while dragging; click knob to mute
                    VerticalSlider {
                        anchors.horizontalCenter: parent.horizontalCenter
                        value: rightPanel.audioBrightness.volume
                        muted: rightPanel.audioBrightness.muted
                        supportsMute: true
                        iconName: Icons.volumeIcon(rightPanel.audioBrightness.volume, rightPanel.audioBrightness.muted)
                        fillColor: DesignTokens.primary
                        onValueEdited: function(v) { rightPanel.audioBrightness.setVolume(v); }
                        onKnobClicked: rightPanel.audioBrightness.toggleMute()
                    }

                    // Brightness: shows sun icon at rest, % while dragging
                    VerticalSlider {
                        anchors.horizontalCenter: parent.horizontalCenter
                        value: rightPanel.audioBrightness.brightness
                        minValue: 5
                        maxValue: 100
                        supportsMute: false
                        iconName: Icons.brightnessIcon(rightPanel.audioBrightness.brightness)
                        fillColor: DesignTokens.primary
                        onValueEdited: function(v) { rightPanel.audioBrightness.setBrightness(v); }
                    }
                }
            }

            InvertedCorner {
                anchors.right: parent.right
                y: DesignTokens.junctionRadius + rightPanel.drawerHeight - 1
                radius: DesignTokens.junctionRadius
                orientation: "top-right"
                color: DesignTokens.frame
            }
        }
    }
}
