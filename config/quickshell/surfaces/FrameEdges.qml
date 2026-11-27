import QtQuick
import Quickshell
import Quickshell.Wayland
import "../core"
import "../components"
import "../services"

// Module A: Multi-surface 8px Liquid Frame + intentional 220ms hover-dwell hotspots
// so accidental mouse brushes NEVER trigger drawers prematurely.
Scope {
    id: frameRoot

    required property ShellScreen targetScreen
    required property HyprlandAdapter hyprland
    required property PowerModeAdapter powerMode
    property bool reserveSpace: false

    signal topHubHoverTriggered()
    signal rightControlsHoverTriggered()
    signal notifHoverTriggered()

    readonly property bool hiddenForFullscreen:
        hyprland.hasAnyFullscreen && hyprland.isMonitorFullscreen(targetScreen ? targetScreen.name : "")

    // 220ms intentional hover dwell timers (prevents overly sensitive accidental triggers)
    Timer {
        id: topHubDwell
        interval: 320
        repeat: false
        onTriggered: frameRoot.topHubHoverTriggered()
    }
    Timer {
        id: notifDwell
        interval: 320
        repeat: false
        onTriggered: frameRoot.notifHoverTriggered()
    }
    Timer {
        id: rightDwell
        interval: 320
        repeat: false
        onTriggered: frameRoot.rightControlsHoverTriggered()
    }

    // ── 1. TOP EDGE (8px) + R20 CORNERS + DWELL HOTSPOTS ─────────────────────
    PanelWindow {
        id: topEdge
        screen: frameRoot.targetScreen
        visible: !frameRoot.hiddenForFullscreen

        anchors {
            top: true
            left: true
            right: true
        }
        margins.left: DesignTokens.leftBarWidth
        implicitHeight: DesignTokens.frameThickness + DesignTokens.viewportRadius
        color: "transparent"

        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "cybershell-frame-top"

        mask: Region {
            item: topStrip
        }

        Rectangle {
            id: topStrip
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: DesignTokens.frameThickness
            color: DesignTokens.frame

            // Top-center hotspot (220ms dwell -> TopHub)
            Item {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(400, parent.width * 0.32)

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) topHubDwell.restart();
                        else topHubDwell.stop();
                    }
                }
            }

            // Top-right hotspot (220ms dwell -> NotificationDrawer)
            Item {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: 120

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) notifDwell.restart();
                        else notifDwell.stop();
                    }
                }
            }
        }

        InvertedCorner {
            x: 0
            y: DesignTokens.frameThickness - 1
            radius: DesignTokens.viewportRadius
            orientation: "top-left"
            color: DesignTokens.frame
        }

        InvertedCorner {
            x: parent.width - DesignTokens.frameThickness - DesignTokens.viewportRadius
            y: DesignTokens.frameThickness - 1
            radius: DesignTokens.viewportRadius
            orientation: "top-right"
            color: DesignTokens.frame
        }
    }

    // ── 2. RIGHT EDGE (8px) + 220ms DWELL HOTSPOT FOR VOLUME/BRIGHTNESS ──────
    PanelWindow {
        id: rightEdge
        screen: frameRoot.targetScreen
        visible: !frameRoot.hiddenForFullscreen

        anchors {
            right: true
            top: true
            bottom: true
        }
        margins.top: DesignTokens.frameThickness
        margins.bottom: DesignTokens.frameThickness
        implicitWidth: DesignTokens.frameThickness
        color: DesignTokens.frame

        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "cybershell-frame-right"

        mask: Region {
            item: rightHotspot
        }

        Item {
            id: rightHotspot
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: DesignTokens.frameThickness
            height: 160

            HoverHandler {
                onHoveredChanged: {
                    if (hovered) rightDwell.restart();
                    else rightDwell.stop();
                }
            }
        }
    }

    // ── 3. BOTTOM EDGE (8px) + BOTTOM R20 CORNERS (100% click-through) ───────
    PanelWindow {
        id: bottomEdge
        screen: frameRoot.targetScreen
        visible: !frameRoot.hiddenForFullscreen

        anchors {
            bottom: true
            left: true
            right: true
        }
        margins.left: DesignTokens.leftBarWidth
        implicitHeight: DesignTokens.frameThickness + DesignTokens.viewportRadius
        color: "transparent"

        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "cybershell-frame-bottom"

        mask: Region {}

        InvertedCorner {
            x: 0
            y: 1
            radius: DesignTokens.viewportRadius
            orientation: "bottom-left"
            color: DesignTokens.frame
        }

        InvertedCorner {
            x: parent.width - DesignTokens.frameThickness - DesignTokens.viewportRadius
            y: 1
            radius: DesignTokens.viewportRadius
            orientation: "bottom-right"
            color: DesignTokens.frame
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: DesignTokens.frameThickness
            color: DesignTokens.frame
        }
    }
}
