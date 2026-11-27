import QtQuick
import QtQuick.Layouts
import "../core"

// Reusable staggered Physics-Spring face layout (inspired by pocket-dots NotchLayer).
// Extends ColumnLayout directly so multi-mode flyouts drop 40+ lines of duplicated Behaviors per face!
ColumnLayout {
    id: face

    property bool active: false

    visible: opacity > 0.01
    opacity: active ? 1.0 : 0.0
    scale: active ? 1.0 : MotionTokens.contentScaleFrom

    property real _slideY: active ? 0 : MotionTokens.contentTravel
    transform: Translate { y: face._slideY }

    Behavior on opacity {
        enabled: MotionTokens.animationsEnabled
        SequentialAnimation {
            PauseAnimation { duration: face.active ? MotionTokens.contentStagger : 0 }
            NumberAnimation {
                duration: face.active ? MotionTokens.contentIn : MotionTokens.contentOut
                easing.type: face.active ? Easing.OutCubic : Easing.InQuad
            }
        }
    }

    Behavior on scale {
        enabled: MotionTokens.animationsEnabled
        SequentialAnimation {
            PauseAnimation { duration: face.active ? MotionTokens.contentStagger : 0 }
            SpringAnimation {
                spring: MotionTokens.sprPanel
                damping: MotionTokens.dmpPanel
                epsilon: MotionTokens.eppScale
            }
        }
    }

    Behavior on _slideY {
        enabled: MotionTokens.animationsEnabled
        SequentialAnimation {
            PauseAnimation { duration: face.active ? MotionTokens.contentStagger : 0 }
            SpringAnimation {
                spring: MotionTokens.sprPanel
                damping: MotionTokens.dmpPanel
                epsilon: MotionTokens.eppPx
            }
        }
    }
}
