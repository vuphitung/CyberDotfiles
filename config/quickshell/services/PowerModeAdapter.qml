import QtQuick
import Quickshell
import Quickshell.Io

// Real 3-mode Power Profile & Battery adapter ("eco" | "balanced" | "full").
// Watches both $XDG_RUNTIME_DIR/cyber-power-profile and $XDG_RUNTIME_DIR/cyber-mode
// so both UI clicks and Super+Shift+B stay 100% synchronized.
QtObject {
    id: root

    readonly property string envOverride: {
        var v = Quickshell.env("CYBERSHELL_MODE");
        return v ? String(v).trim().toLowerCase() : "";
    }

    readonly property string rtDir: {
        var rt = Quickshell.env("XDG_RUNTIME_DIR");
        return (rt && rt.length > 0) ? rt : "/tmp";
    }

    readonly property string profileFilePath: rtDir + "/cyber-power-profile"
    readonly property string modeFilePath:    rtDir + "/cyber-mode"
    readonly property string powerScriptPath: {
        var home = Quickshell.env("HOME") || "";
        return home + "/CyberDotfiles/scripts/cybershell-power.sh";
    }

    // "eco" | "balanced" | "full"
    property string profile: envOverride === "full" ? "full" : "balanced"
    property string mode: (profile === "full") ? "full" : "lite"
    property bool fileFound: false
    readonly property bool isLite: profile !== "full"
    readonly property bool isEco:  profile === "eco"

    property bool hasBattery: false
    property int batteryPercent: 0
    property string batteryStatus: "Unknown"

    readonly property string profileDisplayName: {
        if (profile === "full")     return "Hiệu năng (Full)";
        if (profile === "balanced") return "Cân bằng (Balanced)";
        return "Tiết kiệm (Eco)";
    }

    function _applyProfileLocal(raw) {
        var v = String(raw || "").trim().toLowerCase();
        if (v === "full" || v === "performance") {
            root.profile = "full";
        } else if (v === "balanced") {
            root.profile = "balanced";
        } else if (v === "eco" || v === "lite" || v === "power-saver") {
            root.profile = "eco";
        }
        root.mode = (root.profile === "full") ? "full" : "lite";
    }

    function setProfile(nextProfile) {
        var p = String(nextProfile).toLowerCase();
        if (p !== "eco" && p !== "balanced" && p !== "full") p = "balanced";
        root.profile = p;
        root.mode = (p === "full") ? "full" : "lite";
        Quickshell.execDetached(["bash", root.powerScriptPath, p]);
    }

    function refreshBattery() {
        if (!batProc.running) batProc.running = true;
    }

    property Process batProc: Process {
        command: [
            "sh", "-c",
            "for b in /sys/class/power_supply/BAT*; do "
            + "  if [ -r \"$b/capacity\" ]; then "
            + "    cap=$(cat \"$b/capacity\" 2>/dev/null || echo 0); "
            + "    st=$(cat \"$b/status\" 2>/dev/null || echo Unknown); "
            + "    printf '1|%s|%s\\n' \"$cap\" \"$st\"; exit 0; "
            + "  fi; "
            + "done; printf '0|0|None\\n'"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                var p = String(line).trim().split("|");
                if (p.length < 3) return;
                root.hasBattery = (p[0] === "1");
                root.batteryPercent = parseInt(p[1], 10) || 0;
                root.batteryStatus = p[2] || "Unknown";
            }
        }
    }

    property FileView profileWatcher: FileView {
        path: root.profileFilePath
        watchChanges: true
        printErrors: false
        onLoaded: {
            root.fileFound = true;
            root._applyProfileLocal(text());
        }
        onFileChanged: reload()
    }

    property FileView modeWatcher: FileView {
        path: root.modeFilePath
        watchChanges: true
        printErrors: false
        onLoaded: {
            root.fileFound = true;
            root._applyProfileLocal(text());
        }
        onFileChanged: reload()
    }
}
