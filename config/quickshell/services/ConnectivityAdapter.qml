import QtQuick
import Quickshell
import Quickshell.Io

// Fast, real Arch Linux Wi-Fi (nmcli) & Bluetooth (bluetoothctl) controller.
// 2-stage Wi-Fi scan:
//   - Instant (< 40ms) on open using `--rescan no` (cached AP list -> zero wait!)
//   - Active radio rescan (`--rescan yes`) ONLY when user clicks Refresh.
QtObject {
    id: root

    // ── Wi-Fi State ──────────────────────────────────────────────────────────
    property bool wifiEnabled: true
    property string wifiInterface: "wlan0"
    property string connectedSsid: ""
    property string connectedMeta: ""
    property int connectedSignal: 0
    property bool wifiScanning: false
    property string wifiStatusMsg: ""
    property ListModel wifiModel: ListModel {}

    // ── Bluetooth State ──────────────────────────────────────────────────────
    property bool btPowered: false
    property bool btScanning: false
    property string btStatusMsg: ""
    property ListModel btModel: ListModel {}

    property var _wifiBuf: []
    property bool _didAutoRescan: false
    property var _btBuf: []

    function _runWifiQuery(activeRescan) {
        root.wifiScanning = true;
        if (activeRescan) root.wifiStatusMsg = "Đang quét lại sóng Wi-Fi...";
        else root.wifiStatusMsg = "";
        root._wifiBuf = [];
        if (wifiScanProc.running) wifiScanProc.running = false;
        var rescanFlag = activeRescan ? "yes" : "no";
        wifiScanProc.command = [
            "sh", "-c",
            "ST=$(nmcli -t -f WIFI g 2>/dev/null | head -n1); "
            + "IFACE=$(nmcli -t -f DEVICE,TYPE dev 2>/dev/null | awk -F: '$2==\"wifi\"{print $1; exit}'); "
            + "printf 'META|%s|%s\\n' \"${ST:-enabled}\" \"${IFACE:-wlan0}\"; "
            + "[ \"$ST\" = \"enabled\" ] || exit 0; "
            + "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY,FREQ dev wifi list --rescan " + rescanFlag + " 2>/dev/null | head -n 40"
        ];
        wifiScanProc.running = true;
    }

    // Instant cached load (< 40ms) when opening flyout
    function refreshWifiFast() {
        root._didAutoRescan = false;
        _runWifiQuery(false);
    }

    // Explicit hardware rescan when clicking Refresh icon
    function rescanWifi() {
        root._didAutoRescan = true;
        _runWifiQuery(true);
    }

    function toggleWifi() {
        var next = root.wifiEnabled ? "off" : "on";
        root.wifiEnabled = !root.wifiEnabled;
        root.wifiStatusMsg = root.wifiEnabled ? "Đang bật Wi-Fi..." : "Đã tắt Wi-Fi";
        Quickshell.execDetached(["nmcli", "radio", "wifi", next]);
        if (root.wifiEnabled) wifiRefreshDelay.restart();
        else {
            root.connectedSsid = "";
            root.connectedMeta = "";
            root.connectedSignal = 0;
            root.wifiModel.clear();
        }
    }

    function connectWifi(ssid, password) {
        if (!ssid || ssid.length === 0) return;
        root.wifiStatusMsg = "Đang kết nối " + ssid + "...";
        if (wifiActionProc.running) wifiActionProc.running = false;
        if (password && password.length > 0) {
            wifiActionProc.command = ["nmcli", "dev", "wifi", "connect", ssid, "password", password];
        } else {
            wifiActionProc.command = ["nmcli", "dev", "wifi", "connect", ssid];
        }
        wifiActionProc.running = true;
    }

    function disconnectWifi(ssid) {
        if (!ssid || ssid.length === 0) return;
        root.wifiStatusMsg = "Đang ngắt " + ssid + "...";
        if (wifiActionProc.running) wifiActionProc.running = false;
        wifiActionProc.command = ["nmcli", "con", "down", "id", ssid];
        wifiActionProc.running = true;
    }

    property Timer autoRescanDelay: Timer {
        interval: 120
        repeat: false
        onTriggered: root._runWifiQuery(true)
    }

    property Timer wifiRefreshDelay: Timer {
        interval: 1200
        repeat: false
        onTriggered: root.refreshWifiFast()
    }

    property Process wifiActionProc: Process {
        command: ["true"]
        stdout: SplitParser {
            onRead: function(line) {
                var s = String(line).trim();
                if (s.length > 0) root.wifiStatusMsg = s;
            }
        }
        stderr: SplitParser {
            onRead: function(line) {
                var s = String(line).trim();
                if (s.length > 0) root.wifiStatusMsg = s;
            }
        }
        onExited: wifiRefreshDelay.restart()
    }

    property Process wifiScanProc: Process {
        command: ["true"]
        stdout: SplitParser {
            onRead: function(line) {
                var s = String(line).trim();
                if (s.indexOf("META|") === 0) {
                    var mp = s.split("|");
                    root.wifiEnabled = (mp[1] === "enabled");
                    root.wifiInterface = mp[2] || "wlan0";
                    return;
                }
                var parts = s.split(":");
                if (parts.length < 5) return;
                var inUse = (parts[0] === "*");
                var freq = parts[parts.length - 1];
                var sec = parts[parts.length - 2];
                var sig = parseInt(parts[parts.length - 3], 10) || 0;
                var ssid = parts.slice(1, parts.length - 3).join(":").replace(/\\:/g, ":");
                if (!ssid || ssid.length === 0) return;

                var band = (parseInt(freq, 10) >= 5000) ? "5 GHz" : "2.4 GHz";
                root._wifiBuf.push({
                    ssid: ssid,
                    inUse: inUse,
                    signal: sig,
                    secured: (sec && sec !== "--" && sec.length > 0),
                    band: band,
                    subtitle: band + " · " + sig + "%"
                });
            }
        }
        onExited: {
            root.wifiScanning = false;
            if (root.wifiStatusMsg === "Đang quét lại sóng Wi-Fi...") root.wifiStatusMsg = "";
            var bySsid = {};
            var activeItem = null;
            for (var i = 0; i < root._wifiBuf.length; i++) {
                var it = root._wifiBuf[i];
                if (it.inUse) activeItem = it;
                if (!bySsid[it.ssid] || it.inUse || it.signal > bySsid[it.ssid].signal) {
                    bySsid[it.ssid] = it;
                }
            }
            var arr = [];
            for (var k in bySsid) {
                if (!bySsid[k].inUse) arr.push(bySsid[k]);
            }
            arr.sort(function(a, b) { return b.signal - a.signal; });

            if (activeItem) {
                root.connectedSsid = activeItem.ssid;
                root.connectedMeta = activeItem.subtitle;
                root.connectedSignal = activeItem.signal;
            } else {
                root.connectedSsid = "";
                root.connectedMeta = "";
                root.connectedSignal = 0;
            }

            root.wifiModel.clear();
            for (var j = 0; j < Math.min(arr.length, 14); j++) {
                root.wifiModel.append(arr[j]);
            }
            // If cached list expired (0 other APs), automatically trigger a background radio rescan!
            if (root.wifiEnabled && root.wifiModel.count === 0 && !root._didAutoRescan) {
                root._didAutoRescan = true;
                root.wifiStatusMsg = "Đang dò các mạng xung quanh...";
                autoRescanDelay.restart();
            }
        }
    }

    // ── Bluetooth Actions ────────────────────────────────────────────────────
    function refreshBluetooth() {
        root.btScanning = true;
        root.btStatusMsg = "";
        root._btBuf = [];
        if (btListProc.running) btListProc.running = false;
        btListProc.running = true;
    }

    function toggleBluetooth() {
        var next = root.btPowered ? "off" : "on";
        root.btPowered = !root.btPowered;
        root.btStatusMsg = root.btPowered ? "Đang bật Bluetooth..." : "Đã tắt Bluetooth";
        Quickshell.execDetached(["bluetoothctl", "power", next]);
        btRefreshDelay.restart();
    }

    function scanBluetooth() {
        if (!root.btPowered) return;
        root.btScanning = true;
        root.btStatusMsg = "Đang quét thiết bị (5s)...";
        Quickshell.execDetached(["sh", "-c", "bluetoothctl --timeout 5 scan on >/dev/null 2>&1"]);
        btScanDoneTimer.restart();
    }

    function toggleBtDevice(mac, connected, name) {
        if (!mac || mac.length === 0) return;
        var verb = connected ? "disconnect" : "connect";
        root.btStatusMsg = (connected ? "Đang ngắt " : "Đang kết nối ") + name + "...";
        if (btActionProc.running) btActionProc.running = false;
        btActionProc.command = ["bluetoothctl", verb, mac];
        btActionProc.running = true;
    }

    property Timer btRefreshDelay: Timer {
        interval: 1200
        repeat: false
        onTriggered: root.refreshBluetooth()
    }

    property Timer btScanDoneTimer: Timer {
        interval: 5200
        repeat: false
        onTriggered: root.refreshBluetooth()
    }

    property Process btActionProc: Process {
        command: ["true"]
        stdout: SplitParser {
            onRead: function(line) {
                var s = String(line).trim();
                if (s.indexOf("successful") !== -1 || s.indexOf("Failed") !== -1) {
                    root.btStatusMsg = s;
                }
            }
        }
        onExited: btRefreshDelay.restart()
    }

    property Process btListProc: Process {
        command: [
            "sh", "-c",
            "PW=$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2; exit}'); "
            + "printf 'META|%s\\n' \"${PW:-no}\"; "
            + "[ \"$PW\" = \"yes\" ] || exit 0; "
            + "bluetoothctl devices 2>/dev/null | while read -r _ mac name; do "
            + "  [ -n \"$mac\" ] || continue; "
            + "  INFO=$(bluetoothctl info \"$mac\" 2>/dev/null); "
            + "  CONN=$(printf '%s' \"$INFO\" | awk '/Connected:/{print $2; exit}'); "
            + "  PAIR=$(printf '%s' \"$INFO\" | awk '/Paired:/{print $2; exit}'); "
            + "  BAT=$(printf '%s' \"$INFO\" | sed -n 's/.*Battery Percentage:.*(\\([0-9]*\\)).*/\\1/p' | head -n1); "
            + "  printf 'DEV|%s|%s|%s|%s|%s\\n' \"$mac\" \"${name:-$mac}\" \"${CONN:-no}\" \"${PAIR:-no}\" \"${BAT:-}\"; "
            + "done"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                var s = String(line).trim();
                if (s.indexOf("META|") === 0) {
                    root.btPowered = (s.split("|")[1] === "yes");
                    return;
                }
                if (s.indexOf("DEV|") === 0) {
                    var p = s.split("|");
                    if (p.length < 5) return;
                    var isConn = (p[3] === "yes");
                    var isPair = (p[4] === "yes");
                    var bat = p.length >= 6 ? p[5] : "";
                    var sub = isConn ? ("Connected" + (bat ? " · " + bat + "%" : "")) : (isPair ? "Paired" : "Available");
                    root._btBuf.push({
                        mac: p[1],
                        name: p[2],
                        connected: isConn,
                        paired: isPair,
                        subtitle: sub
                    });
                }
            }
        }
        onExited: {
            root.btScanning = false;
            root._btBuf.sort(function(a, b) {
                if (a.connected !== b.connected) return a.connected ? -1 : 1;
                if (a.paired !== b.paired) return a.paired ? -1 : 1;
                return a.name.localeCompare(b.name);
            });
            root.btModel.clear();
            for (var i = 0; i < Math.min(root._btBuf.length, 14); i++) {
                root.btModel.append(root._btBuf[i]);
            }
        }
    }
}
