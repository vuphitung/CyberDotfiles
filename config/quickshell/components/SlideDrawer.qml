import QtQuick
import "../core"

// CyberShell — Unified Liquid-Frame Extrusion Drawer (v8.3)
// Inspired by pocket-dots' single-variable `reveal` spring + clipped bar-seam extrusion:
//   - `clip: true` on the outer viewport clips cleanly at the exact bar/frame border, so the
//     solid drawer visibly grows OUT of the frame seam and retracts ALL THE WAY back into it.
//   - Waits 48ms on cold Wayland surface map so Hyprland ALWAYS renders Frame 1 at reveal = 0.0
//     (never popping/teleporting halfway out!).
//   - Unloads ONLY after `reveal` physically settles back to < 0.015 (never cutting off closing!).
Item {
    id: root

    property string edge: "bottom"
    property bool open: false
    property real travelDistance: 320

    default property alias contentData: innerStage.data

    signal closedFinished()

    property bool _shown: false
    property bool _closingPending: false

    clip: true

    // Single continuous physical state: 0.0 = tucked inside frame seam, 1.0 = fully extruded
    property real reveal: _shown ? 1.0 : 0.0

    Behavior on reveal {
        enabled: MotionTokens.animationsEnabled
        SpringAnimation {
            spring: MotionTokens.sprPanel
            damping: MotionTokens.dmpPanel
            epsilon: MotionTokens.eppScale
        }
    }

    onRevealChanged: {
        if (!root.open && root._closingPending && reveal <= 0.015) {
            root._closingPending = false;
            closeFailsafe.stop();
            root.closedFinished();
        }
    }

    Component.onCompleted: {
        if (open) openKick.start();
    }

    onOpenChanged: {
        if (open) {
            _closingPending = false;
            closeFailsafe.stop();
            if (!openKick.running) _shown = true;
        } else {
            openKick.stop();
            _shown = false;
            if (!MotionTokens.animationsEnabled || reveal <= 0.015) {
                _closingPending = false;
                root.closedFinished();
            } else {
                _closingPending = true;
                closeFailsafe.restart();
            }
        }
    }

    // 48ms (~3 frames at 60Hz) ensures Wayland maps the hidden reveal=0 state BEFORE spring launch
    Timer {
        id: openKick
        interval: MotionTokens.animationsEnabled ? 48 : 0
        repeat: false
        onTriggered: if (root.open) root._shown = true
    }

    // Safety net if compositor stalls during close
    Timer {
        id: closeFailsafe
        interval: 680
        repeat: false
        onTriggered: {
            if (!root.open && root._closingPending) {
                root._closingPending = false;
                root.closedFinished();
            }
        }
    }

    readonly property real _inv: 1.0 - reveal
    readonly property real _tx: (edge === "left")  ? -(travelDistance + 12) * _inv
                              : (edge === "right") ?  (travelDistance + 12) * _inv : 0.0
    readonly property real _ty: (edge === "top")    ? -(travelDistance + 12) * _inv
                              : (edge === "bottom") ?  (travelDistance + 12) * _inv : 0.0

    Item {
        id: innerStage
        anchors.fill: parent
        // Subtle liquid stretch anchored on the exact bar seam (pocket-dots squash & stretch feel)
        transform: [
            Scale {
                origin.x: root.edge === "right" ? innerStage.width : (root.edge === "left" ? 0 : innerStage.width / 2)
                origin.y: root.edge === "bottom" ? innerStage.height : (root.edge === "top" ? 0 : innerStage.height / 2)
                xScale: (root.edge === "left" || root.edge === "right") ? (0.86 + 0.14 * root.reveal) : 1.0
                yScale: (root.edge === "top"  || root.edge === "bottom") ? (0.86 + 0.14 * root.reveal) : 1.0
            },
            Translate {
                x: root._tx
                y: root._ty
            }
        ]
    }
}
