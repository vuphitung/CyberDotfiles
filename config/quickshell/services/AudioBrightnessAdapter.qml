import QtQuick
import Quickshell
import Quickshell.Io

// Lightweight Volume (PipeWire wpctl) & Brightness (brightnessctl / sysfs) controller.
// Polls ONLY when RightControls is open or after an explicit user adjustment (0% idle CPU).
QtObject {
    id: root

    property int volume: 30
    property bool muted: false
    property int brightness: 70
    property bool hasBacklight: true

    Component.onCompleted: refresh()

    function refresh() {
        if (!readProc.running) readProc.running = true;
    }

    function setVolume(pct) {
        var clamped = Math.max(0, Math.min(100, Math.round(pct)));
        if (clamped === root.volume && !root.muted) return;
        root.volume = clamped;
        root.muted = false;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"]);
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (clamped / 100.0).toFixed(2)]);
    }

    function stepVolume(delta) {
        setVolume(root.volume + delta);
    }

    function toggleMute() {
        root.muted = !root.muted;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
    }

    function setBrightness(pct) {
        var clamped = Math.max(5, Math.min(100, Math.round(pct)));
        if (clamped === root.brightness) return;
        root.brightness = clamped;
        Quickshell.execDetached([
            "sh", "-c",
            "if command -v brightnessctl >/dev/null 2>&1; then brightnessctl -q set " + clamped + "%; fi"
        ]);
    }

    function stepBrightness(delta) {
        setBrightness(root.brightness + delta);
    }

    property Process readProc: Process {
        command: [
            "sh", "-c",
            "VLINE=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo 'Volume: 0.30'); "
            + "VPCT=$(printf '%s' \"$VLINE\" | awk '{printf \"%d\", $2*100}'); "
            + "VMUT=0; printf '%s' \"$VLINE\" | grep -q MUTED && VMUT=1; "
            + "BPCT=-1; "
            + "for d in /sys/class/backlight/*; do "
            + "  if [ -r \"$d/brightness\" ] && [ -r \"$d/max_brightness\" ]; then "
            + "    cur=$(cat \"$d/brightness\"); mx=$(cat \"$d/max_brightness\"); "
            + "    [ \"$mx\" -gt 0 ] && BPCT=$((cur*100/mx)); break; "
            + "  fi; "
            + "done; "
            + "printf '%s|%s|%s\\n' \"${VPCT:-30}\" \"$VMUT\" \"$BPCT\""
        ]
        stdout: SplitParser {
            onRead: function(line) {
                var p = String(line).trim().split("|");
                if (p.length < 3) return;
                root.volume = Math.max(0, Math.min(100, parseInt(p[0], 10) || 0));
                root.muted = (p[1] === "1");
                var bp = parseInt(p[2], 10);
                if (!isNaN(bp) && bp >= 0) {
                    root.hasBacklight = true;
                    root.brightness = Math.max(5, Math.min(100, bp));
                } else {
                    root.hasBacklight = false;
                }
            }
        }
    }
}
