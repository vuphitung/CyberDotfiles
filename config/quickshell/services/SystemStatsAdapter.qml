import QtQuick
import Quickshell
import Quickshell.Io

// Demand-driven REAL Linux hardware telemetry (v8.1 — Zero-Fork /proc FileView + Cached hwmon).
// Reads /proc/stat, /proc/meminfo, /proc/uptime natively via FileView (0 fork/exec!) and caches
// Intel coretemp/i915 sysfs paths once at startup -> eliminates micro-stutter on i7-6600U!
QtObject {
    id: root

    property bool active: false

    property int cpuPercent: 0
    property int cpuTempC: 0
    property int gpuTempC: 0
    property int gpuPercent: 0          // iGPU frequency scaling % (gt_act / gt_max)
    property real memUsedGiB: 0.0
    property real memTotalGiB: 8.0
    property int memPercent: 0
    property real diskUsedGiB: 0.0
    property real diskTotalGiB: 48.0
    property int diskPercent: 0
    property string uptimeText: "up ..."
    property string osName: "Arch Linux"
    property string wmName: "Hyprland"
    property bool wifiEnabled: true
    property bool btEnabled: false

    property double _prevIdle: 0
    property double _prevTotal: 0

    // Cached sysfs paths discovered ONCE on startup (avoids scanning /sys every 2.2s)
    property string _cpuTempPath: ""
    property string _gpuTempPath: ""
    property string _gpuCurPath: ""
    property string _gpuMinPath: ""
    property string _gpuMaxPath: ""

    function _parseProcStat(txt) {
        if (!txt) return;
        var firstLine = String(txt).split("\n")[0] || "";
        var cols = firstLine.trim().split(/\s+/);
        if (cols.length < 8) return;
        var u = parseFloat(cols[1]) || 0;
        var n = parseFloat(cols[2]) || 0;
        var s = parseFloat(cols[3]) || 0;
        var id = parseFloat(cols[4]) || 0;
        var io = parseFloat(cols[5]) || 0;
        var irq = parseFloat(cols[6]) || 0;
        var sirq = parseFloat(cols[7]) || 0;
        var st = cols.length > 8 ? (parseFloat(cols[8]) || 0) : 0;
        var tot = u + n + s + id + io + irq + sirq + st;
        var idl = id + io;
        if (root._prevTotal > 0 && tot > root._prevTotal) {
            var dt = tot - root._prevTotal;
            var di = idl - root._prevIdle;
            root.cpuPercent = Math.max(0, Math.min(100, Math.round((1.0 - di / dt) * 100)));
        }
        root._prevTotal = tot;
        root._prevIdle = idl;
    }

    function _parseMeminfo(txt) {
        if (!txt) return;
        var tm = /MemTotal:\s+(\d+)/.exec(txt);
        var am = /MemAvailable:\s+(\d+)/.exec(txt);
        if (!tm || !am) return;
        var totKb = parseFloat(tm[1]) || 1;
        var availKb = parseFloat(am[1]) || 0;
        var usedKb = Math.max(0, totKb - availKb);
        root.memTotalGiB = Math.round((totKb / 1048576.0) * 100) / 100;
        root.memUsedGiB = Math.round((usedKb / 1048576.0) * 100) / 100;
        root.memPercent = Math.max(0, Math.min(100, Math.round((usedKb / totKb) * 100)));
    }

    function _parseUptime(txt) {
        if (!txt) return;
        var secs = parseFloat(String(txt).trim().split(/\s+/)[0]) || 0;
        var mins = Math.floor(secs / 60);
        var h = Math.floor(mins / 60);
        var rm = mins % 60;
        root.uptimeText = h > 0 ? ("up " + h + "h " + rm + "m") : ("up " + rm + "m");
    }

    function _pollNow() {
        statView.reload();
        memView.reload();
        uptimeView.reload();
        if (!sensorProc.running) sensorProc.running = true;
    }

    onActiveChanged: {
        if (active) _pollNow();
    }

    Component.onCompleted: {
        discoverProc.running = true;
        quickNetProc.running = true;
    }

    property FileView statView: FileView {
        path: "/proc/stat"
        onLoaded: root._parseProcStat(text())
    }

    property FileView memView: FileView {
        path: "/proc/meminfo"
        onLoaded: root._parseMeminfo(text())
    }

    property FileView uptimeView: FileView {
        path: "/proc/uptime"
        onLoaded: root._parseUptime(text())
    }

    property Timer pollTimer: Timer {
        interval: 2200
        running: root.active
        repeat: true
        onTriggered: root._pollNow()
    }

    // One-time hardware sensor path discovery at shell boot
    property Process discoverProc: Process {
        command: [
            "sh", "-c",
            "CT=''; for h in /sys/class/hwmon/hwmon*; do "
            + "nm=$(cat \"$h/name\" 2>/dev/null); "
            + "if [ \"$nm\" = \"coretemp\" ] || [ \"$nm\" = \"k10temp\" ] || [ \"$nm\" = \"zenpower\" ]; then "
            + "  [ -r \"$h/temp1_input\" ] && CT=\"$h/temp1_input\" && break; fi; done; "
            + "if [ -z \"$CT\" ]; then for z in /sys/class/thermal/thermal_zone*; do "
            + "  t=$(cat \"$z/type\" 2>/dev/null); case \"$t\" in *pkg*|*x86*|*core*|*TCPU*) CT=\"$z/temp\" && break;; esac; done; fi; "
            + "GT=''; for h in /sys/class/hwmon/hwmon*; do "
            + "nm=$(cat \"$h/name\" 2>/dev/null); case \"$nm\" in i915*|amdgpu*|pch_*|dell_smm*) "
            + "  for tf in \"$h\"/temp*_input; do [ -r \"$tf\" ] && GT=\"$tf\" && break 2; done;; esac; done; "
            + "GC=''; GMN=''; GMX=''; for c in /sys/class/drm/card*; do "
            + "  if [ -r \"$c/gt_max_freq_mhz\" ]; then GMX=\"$c/gt_max_freq_mhz\"; "
            + "  [ -r \"$c/gt_min_freq_mhz\" ] && GMN=\"$c/gt_min_freq_mhz\"; "
            + "  [ -r \"$c/gt_act_freq_mhz\" ] && GC=\"$c/gt_act_freq_mhz\" || GC=\"$c/gt_cur_freq_mhz\"; break; fi; done; "
            + "printf '%s|%s|%s|%s|%s\\n' \"$CT\" \"$GT\" \"$GC\" \"$GMN\" \"$GMX\""
        ]
        stdout: SplitParser {
            onRead: function(line) {
                var p = String(line).trim().split("|");
                if (p.length >= 5) {
                    root._cpuTempPath = p[0] || "";
                    root._gpuTempPath = p[1] || "";
                    root._gpuCurPath = p[2] || "";
                    root._gpuMinPath = p[3] || "";
                    root._gpuMaxPath = p[4] || "";
                }
            }
        }
    }

    // Ultra-lightweight cached read (reads exact discovered paths + df /)
    property Process sensorProc: Process {
        command: [
            "sh", "-c",
            "CT=0; [ -r \"$1\" ] && { read v < \"$1\" 2>/dev/null; [ -n \"$v\" ] && CT=$((v/1000)); }; "
            + "GT=0; [ -r \"$2\" ] && { read v < \"$2\" 2>/dev/null; [ -n \"$v\" ] && GT=$((v/1000)); }; "
            + "[ \"$GT\" -eq 0 ] && GT=$CT; "
            + "GL=0; if [ -r \"$3\" ] && [ -r \"$5\" ]; then "
            + "  read cur < \"$3\" 2>/dev/null; read mx < \"$5\" 2>/dev/null; "
            + "  mn=300; [ -r \"$4\" ] && read mn < \"$4\" 2>/dev/null; "
            + "  if [ -n \"$mx\" ] && [ \"$mx\" -gt \"$mn\" ]; then "
            + "    GL=$(( (cur - mn) * 100 / (mx - mn) )); "
            + "    [ \"$GL\" -lt 0 ] && GL=0; [ \"$GL\" -gt 100 ] && GL=100; "
            + "  fi; fi; "
            + "DSK=$(df -BG / | awk 'NR==2{gsub(\"G\",\"\",$2); gsub(\"G\",\"\",$3); gsub(\"%\",\"\",$5); printf \"%s|%s|%s\", $3, $2, $5}'); "
            + "printf '%s|%s|%s|%s\\n' \"$CT\" \"$GT\" \"$GL\" \"$DSK\"",
            "--",
            root._cpuTempPath, root._gpuTempPath, root._gpuCurPath, root._gpuMinPath, root._gpuMaxPath
        ]
        stdout: SplitParser {
            onRead: function(line) {
                var p = String(line).trim().split("|");
                if (p.length < 6) return;
                root.cpuTempC = parseInt(p[0], 10) || 0;
                root.gpuTempC = parseInt(p[1], 10) || root.cpuTempC;
                root.gpuPercent = parseInt(p[2], 10) || 0;
                root.diskUsedGiB = parseFloat(p[3]) || 0;
                root.diskTotalGiB = parseFloat(p[4]) || 48;
                root.diskPercent = parseInt(p[5], 10) || 0;
            }
        }
    }

    property Process quickNetProc: Process {
        command: [
            "sh", "-c",
            "WIFI=$(nmcli -t -f WIFI g 2>/dev/null | head -n1); "
            + "BT=$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2; exit}'); "
            + "printf '%s|%s\\n' \"${WIFI:-enabled}\" \"${BT:-no}\""
        ]
        stdout: SplitParser {
            onRead: function(line) {
                var p = String(line).trim().split("|");
                if (p.length >= 2) {
                    root.wifiEnabled = (p[0] === "enabled");
                    root.btEnabled = (p[1] === "yes");
                }
            }
        }
    }

    function refreshNetState() {
        if (!quickNetProc.running) quickNetProc.running = true;
    }

    function toggleWifi() {
        var next = wifiEnabled ? "off" : "on";
        wifiEnabled = !wifiEnabled;
        Quickshell.execDetached(["nmcli", "radio", "wifi", next]);
    }

    function openWifiManager() {
        Quickshell.execDetached(["sh", "-c", "command -v nm-connection-editor >/dev/null 2>&1 && exec nm-connection-editor || exec kitty -e nmtui"]);
    }

    function openBluetoothManager() {
        Quickshell.execDetached(["sh", "-c", "command -v blueman-manager >/dev/null 2>&1 && exec blueman-manager || exec kitty -e bluetoothctl"]);
    }
}
