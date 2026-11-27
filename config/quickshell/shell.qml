//@ pragma IconTheme Papirus-Dark

import QtQuick
import Quickshell
import Quickshell.Io
import "core"
import "services"
import "surfaces"

// CyberShell — Liquid Frame: Phase 2 Polished (Low-Spec Optimized)
// Uses separate `mounted` + `open` states on every Loader so drawers play full smooth
// 280ms glide-in AND 210ms glide-out animations before unloading to 0 idle surfaces.
ShellRoot {
    id: root

    property bool topHubOpen: false
    property bool topHubMounted: false
    property int topHubTab: 0

    property bool launcherOpen: false
    property bool launcherMounted: false

    property bool rightControlsOpen: false
    property bool rightControlsMounted: false

    property bool notifDrawerOpen: false
    property bool notifMounted: false

    property bool leftFlyoutOpen: false
    property bool leftFlyoutMounted: false
    property string leftFlyoutMode: "wifi"
    property string leftFlyoutPendingMode: ""
    property var activeTrayItem: null

    property bool powerMenuOpen: false
    property bool powerMenuMounted: false

    property bool wallpaperOpen: false
    property bool wallpaperMounted: false

    property bool utilityOpen: false
    property bool utilityMounted: false
    property string utilityMode: "clipboard"

    property bool screenshotOpen: false
    property bool screenshotMounted: false

    readonly property bool reserveSpace: Quickshell.env("CYBERSHELL_EXCLUSIVE") !== "0"

    Component.onCompleted: {
        var initSkin = Quickshell.env("CYBERSHELL_SKIN");
        if (initSkin === "warm-ivory" || initSkin === "midnight-sakura") {
            DesignTokens.skin = initSkin;
        }
        MotionTokens.liteMode = powerAdapter.isLite;
        MotionTokens.reducedMotion = Quickshell.env("CYBERSHELL_REDUCED_MOTION") === "1";
    }

    function openTopHub(tabIdx) {
        if (typeof tabIdx === "number") root.topHubTab = tabIdx;
        root.launcherOpen = false;
        root.notifDrawerOpen = false;
        root.topHubMounted = true;
        root.topHubOpen = true;
    }

    function toggleTopHub(tabIdx) {
        if (root.topHubOpen && (typeof tabIdx !== "number" || root.topHubTab === tabIdx)) {
            root.topHubOpen = false;
        } else {
            openTopHub(typeof tabIdx === "number" ? tabIdx : root.topHubTab);
        }
    }

    function toggleLauncher() {
        if (root.launcherOpen) {
            root.launcherOpen = false;
        } else {
            root.topHubOpen = false;
            root.rightControlsOpen = false;
            root.notifDrawerOpen = false;
            root.launcherMounted = true;
            root.launcherOpen = true;
        }
    }

    function openRightControls() {
        audioBrightnessAdapter.refresh();
        root.rightControlsMounted = true;
        root.rightControlsOpen = true;
    }

    Timer {
        id: flyoutSwitchTimer
        interval: MotionTokens.animationsEnabled ? (MotionTokens.drawerExit + 10) : 0
        repeat: false
        onTriggered: {
            if (root.leftFlyoutPendingMode.length > 0) {
                root.leftFlyoutMode = root.leftFlyoutPendingMode;
                root.leftFlyoutPendingMode = "";
                root.leftFlyoutMounted = true;
                root.leftFlyoutOpen = true;
            }
        }
    }

    function toggleLeftFlyout(mode) {
        flyoutSwitchTimer.stop();
        if (root.leftFlyoutOpen && root.leftFlyoutMode === mode) {
            root.leftFlyoutPendingMode = "";
            root.leftFlyoutOpen = false;
        } else if (root.leftFlyoutOpen && root.leftFlyoutMode !== mode) {
            // Fluid in-place spring morph (pocket-dots style): never slam closed & reopen!
            root.leftFlyoutPendingMode = "";
            root.leftFlyoutMode = mode;
        } else {
            root.launcherOpen = false;
            root.topHubOpen = false;
            root.leftFlyoutPendingMode = "";
            root.leftFlyoutMode = mode;
            root.leftFlyoutMounted = true;
            root.leftFlyoutOpen = true;
        }
    }

    function openTrayMenu(trayItem) {
        if (!trayItem) return;
        flyoutSwitchTimer.stop();
        if (root.leftFlyoutOpen && root.leftFlyoutMode === "tray" && root.activeTrayItem === trayItem) {
            root.leftFlyoutPendingMode = "";
            root.leftFlyoutOpen = false;
            return;
        }
        root.activeTrayItem = trayItem;
        if (root.leftFlyoutOpen && root.leftFlyoutMode !== "tray") {
            root.leftFlyoutPendingMode = "";
            root.leftFlyoutMode = "tray";
        } else {
            root.launcherOpen = false;
            root.topHubOpen = false;
            root.leftFlyoutPendingMode = "";
            root.leftFlyoutMode = "tray";
            root.leftFlyoutMounted = true;
            root.leftFlyoutOpen = true;
        }
    }

    function togglePowerMenu() {
        if (root.powerMenuOpen) {
            root.powerMenuOpen = false;
        } else {
            root.topHubOpen = false;
            root.launcherOpen = false;
            root.rightControlsOpen = false;
            root.leftFlyoutOpen = false;
            root.notifDrawerOpen = false;
            root.wallpaperOpen = false;
            root.powerMenuMounted = true;
            root.powerMenuOpen = true;
        }
    }

    function toggleWallpaper() {
        if (root.wallpaperOpen) {
            root.wallpaperOpen = false;
        } else {
            root.topHubOpen = false;
            root.launcherOpen = false;
            root.rightControlsOpen = false;
            root.leftFlyoutOpen = false;
            root.notifDrawerOpen = false;
            root.powerMenuOpen = false;
            root.utilityOpen = false;
            root.wallpaperMounted = true;
            root.wallpaperOpen = true;
        }
    }

    function openScreenshot() {
        root.topHubOpen = false;
        root.launcherOpen = false;
        root.rightControlsOpen = false;
        root.leftFlyoutOpen = false;
        root.notifDrawerOpen = false;
        root.powerMenuOpen = false;
        root.wallpaperOpen = false;
        root.utilityOpen = false;
        root.screenshotMounted = true;
        root.screenshotOpen = true;
    }

    function toggleUtility(mode) {
        if (root.utilityOpen && root.utilityMode === mode) {
            root.utilityOpen = false;
        } else {
            root.topHubOpen = false;
            root.launcherOpen = false;
            root.rightControlsOpen = false;
            root.leftFlyoutOpen = false;
            root.notifDrawerOpen = false;
            root.powerMenuOpen = false;
            root.wallpaperOpen = false;
            root.utilityMode = mode;
            root.utilityMounted = true;
            root.utilityOpen = true;
        }
    }

    function openNotifDrawer() {
        root.topHubOpen = false;
        root.notifMounted = true;
        root.notifDrawerOpen = true;
    }

    function lockSession() {
        root.topHubOpen = false;
        root.launcherOpen = false;
        root.rightControlsOpen = false;
        root.leftFlyoutOpen = false;
        root.notifDrawerOpen = false;
        root.powerMenuOpen = false;
        root.wallpaperOpen = false;
        root.utilityOpen = false;
        lockScreen.lockNow();
    }

    PowerModeAdapter {
        id: powerAdapter
        onIsLiteChanged: MotionTokens.liteMode = isLite
        onIsEcoChanged: MotionTokens.reducedMotion = isEco || (Quickshell.env("CYBERSHELL_REDUCED_MOTION") === "1")
    }

    HyprlandAdapter {
        id: hyprAdapter
    }

    SystemStatsAdapter {
        id: sysStatsAdapter
        active: root.topHubOpen
    }

    AudioBrightnessAdapter {
        id: audioBrightnessAdapter
    }

    MediaAdapter {
        id: mediaAdapter
    }

    ConnectivityAdapter {
        id: connectivityAdapter
    }

    WallpaperAdapter {
        id: wallpaperAdapter
        desktopEmpty: ((hyprAdapter.occupiedMask & (1 << hyprAdapter.activeWorkspaceId)) === 0) && !hyprAdapter.hasAnyFullscreen
        ecoMode: powerAdapter.isEco
    }

    NotificationAdapter {
        id: notifAdapter
        onPopupCountChanged: {
            if (popupCount > 0) root.notifMounted = true;
        }
    }

    LockScreen {
        id: lockScreen
        wallpaperService: wallpaperAdapter
        mediaService: mediaAdapter
        powerService: powerAdapter
        connectivityService: connectivityAdapter
    }

    IpcHandler {
        target: "cybershell"

        function toggleLauncher(): string {
            root.toggleLauncher();
            return root.launcherOpen ? "launcher:open" : "launcher:closed";
        }

        function toggleTopHub(): string {
            root.toggleTopHub(0);
            return root.topHubOpen ? "tophub:open" : "tophub:closed";
        }

        function toggleRight(): string {
            if (root.rightControlsOpen) root.rightControlsOpen = false;
            else root.openRightControls();
            return root.rightControlsOpen ? "right:open" : "right:closed";
        }

        function toggleNotifications(): string {
            if (root.notifDrawerOpen) root.notifDrawerOpen = false;
            else root.openNotifDrawer();
            return root.notifDrawerOpen ? "notifications:open" : "notifications:closed";
        }

        function togglePowerMenu(): string {
            root.togglePowerMenu();
            return root.powerMenuOpen ? "powermenu:open" : "powermenu:closed";
        }

        function toggleWallpaper(): string {
            root.toggleWallpaper();
            return root.wallpaperOpen ? "wallpaper:open" : "wallpaper:closed";
        }

        function toggleSkin(): string {
            DesignTokens.toggleSkin();
            return "skin:" + DesignTokens.skin;
        }

        function lock(): string {
            root.lockSession();
            return "locked";
        }

        function toggleClipboard(): string {
            root.toggleUtility("clipboard");
            return root.utilityOpen ? "clipboard:open" : "clipboard:closed";
        }

        function toggleKeyhints(): string {
            root.toggleUtility("keyhints");
            return root.utilityOpen ? "keyhints:open" : "keyhints:closed";
        }

        function screenshotArea(): string {
            root.openScreenshot();
            return "screenshot:open";
        }

        function status(): string {
            return JSON.stringify({
                phase: 2,
                polish: 13,
                optimized: true,
                skin: DesignTokens.skin,
                powerMode: powerAdapter.mode,
                reducedMotion: MotionTokens.reducedMotion,
                reserveSpace: root.reserveSpace,
                topHubOpen: root.topHubOpen,
                launcherOpen: root.launcherOpen,
                rightControlsOpen: root.rightControlsOpen,
                notifDrawerOpen: root.notifDrawerOpen,
                unreadNotifications: notifAdapter.unreadCount,
                activeWorkspace: hyprAdapter.activeWorkspaceId,
                activeApp: hyprAdapter.activeAppTitle
            });
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property bool hiddenForFullscreen:
                hyprAdapter.hasAnyFullscreen && hyprAdapter.isMonitorFullscreen(modelData ? modelData.name : "")
            readonly property bool isFocusedScreen:
                hyprAdapter.focusedMonitorName.length === 0 || (modelData && modelData.name === hyprAdapter.focusedMonitorName)

            LeftBar {
                targetScreen: screenScope.modelData
                hyprland: hyprAdapter
                powerMode: powerAdapter
                sysStats: sysStatsAdapter
                reserveSpace: root.reserveSpace
                launcherOpen: root.launcherOpen
                topHubOpen: root.topHubOpen
                onToggleLauncherRequested: root.toggleLauncher()
                onOpenTopHubRequested: function(tabIdx) { root.toggleTopHub(tabIdx); }
                onOpenLeftFlyoutRequested: function(mode) { root.toggleLeftFlyout(mode); }
                onOpenTrayMenuRequested: function(item) { root.openTrayMenu(item); }
                onTogglePowerMenuRequested: root.togglePowerMenu()
            }

            FrameEdges {
                targetScreen: screenScope.modelData
                hyprland: hyprAdapter
                powerMode: powerAdapter
                reserveSpace: root.reserveSpace
                onTopHubHoverTriggered: root.openTopHub(root.topHubTab)
                onRightControlsHoverTriggered: root.openRightControls()
                onNotifHoverTriggered: root.openNotifDrawer()
            }

            // Lazy TopHub with full smooth enter/exit animation
            Loader {
                active: root.topHubMounted && screenScope.isFocusedScreen && !screenScope.hiddenForFullscreen
                sourceComponent: Component {
                    TopHub {
                        targetScreen: screenScope.modelData
                        hyprland: hyprAdapter
                        powerMode: powerAdapter
                        sysStats: sysStatsAdapter
                        media: mediaAdapter
                        activeTab: root.topHubTab
                        open: root.topHubOpen
                        onActiveTabChanged: root.topHubTab = activeTab
                        onCloseRequested: root.topHubOpen = false
                        onClosedFinished: root.topHubMounted = false
                    }
                }
            }

            // Lazy Bottom App Launcher with full smooth enter/exit animation
            Loader {
                active: root.launcherMounted && screenScope.isFocusedScreen && !screenScope.hiddenForFullscreen
                sourceComponent: Component {
                    AppLauncher {
                        targetScreen: screenScope.modelData
                        open: root.launcherOpen
                        onCloseRequested: root.launcherOpen = false
                        onClosedFinished: root.launcherMounted = false
                    }
                }
            }

            // Lazy Right Volume & Brightness Controls with full smooth enter/exit animation
            Loader {
                active: root.rightControlsMounted && screenScope.isFocusedScreen && !screenScope.hiddenForFullscreen
                sourceComponent: Component {
                    RightControls {
                        targetScreen: screenScope.modelData
                        audioBrightness: audioBrightnessAdapter
                        open: root.rightControlsOpen
                        onCloseRequested: root.rightControlsOpen = false
                        onClosedFinished: root.rightControlsMounted = false
                    }
                }
            }

            // Lazy Left-Bottom Connectivity & Power Flyout (Wi-Fi / Bluetooth / 3 Power Profiles)
            Loader {
                active: root.leftFlyoutMounted && screenScope.isFocusedScreen && !screenScope.hiddenForFullscreen
                sourceComponent: Component {
                    LeftFlyout {
                        targetScreen: screenScope.modelData
                        connectivity: connectivityAdapter
                        powerMode: powerAdapter
                        mode: root.leftFlyoutMode
                        trayItem: root.activeTrayItem
                        open: root.leftFlyoutOpen
                        onCloseRequested: root.leftFlyoutOpen = false
                        onClosedFinished: if (root.leftFlyoutPendingMode.length === 0) root.leftFlyoutMounted = false
                    }
                }
            }

            // Lazy Persona 3 Kinetic Power Menu (0 RAM / 0 surfaces when closed)
            Loader {
                active: root.powerMenuMounted && screenScope.isFocusedScreen
                sourceComponent: Component {
                    PowerMenu {
                        targetScreen: screenScope.modelData
                        open: root.powerMenuOpen
                        onCloseRequested: root.powerMenuOpen = false
                        onClosedFinished: root.powerMenuMounted = false
                        onLockRequested: root.lockSession()
                    }
                }
            }

            // Lazy GPU Shader Wallpaper Transition (WlrLayer.Background, 0 MB RAM when idle)
            Loader {
                active: wallpaperAdapter.transitionActive
                sourceComponent: Component {
                    WallpaperTransition {
                        targetScreen: screenScope.modelData
                        oldPath: wallpaperAdapter.transitionOldPath
                        newPath: wallpaperAdapter.transitionNewPath
                        transitionMode: wallpaperAdapter.transitionMode
                        transitionSeed: wallpaperAdapter.transitionSeed
                        transitionRunId: wallpaperAdapter.transitionRunId
                        simpleCrossfade: wallpaperAdapter.transitionSimple
                        onCommitBackendRequested: function(p) { wallpaperAdapter.commitBackendInstant(p); }
                        onFallbackBackendRequested: function(p) { wallpaperAdapter.applyBackendFallback(p); }
                        onFinished: wallpaperAdapter.finishTransition()
                    }
                }
            }

            // Lazy Elastic-Tether Screenshot Overlay (Super+Shift+S, 0 MB RAM when idle)
            Loader {
                active: root.screenshotMounted && screenScope.isFocusedScreen
                sourceComponent: Component {
                    ScreenshotOverlay {
                        targetScreen: screenScope.modelData
                        open: root.screenshotOpen
                        onCloseRequested: root.screenshotOpen = false
                        onClosedFinished: root.screenshotMounted = false
                    }
                }
            }

            // Lazy Native Utility Drawer: Clipboard History (Super+Shift+V) & Keyhints (Super+F1)
            Loader {
                active: root.utilityMounted && screenScope.isFocusedScreen
                sourceComponent: Component {
                    UtilityDrawer {
                        targetScreen: screenScope.modelData
                        mode: root.utilityMode
                        open: root.utilityOpen
                        onCloseRequested: root.utilityOpen = false
                        onClosedFinished: root.utilityMounted = false
                    }
                }
            }

            // Lazy PRISM Gallery Wallpaper Picker (0 RAM / 0 textures when closed)
            Loader {
                active: root.wallpaperMounted && screenScope.isFocusedScreen
                sourceComponent: Component {
                    WallpaperPicker {
                        targetScreen: screenScope.modelData
                        wallpaperService: wallpaperAdapter
                        open: root.wallpaperOpen
                        onCloseRequested: root.wallpaperOpen = false
                        onClosedFinished: root.wallpaperMounted = false
                    }
                }
            }

            // Lazy Top-Right Notification Drawer & Live Popups with full smooth enter/exit
            Loader {
                active: (root.notifMounted || notifAdapter.popupCount > 0) && !screenScope.hiddenForFullscreen
                sourceComponent: Component {
                    NotificationDrawer {
                        targetScreen: screenScope.modelData
                        notifications: notifAdapter
                        drawerOpen: root.notifDrawerOpen
                        onCloseDrawerRequested: root.notifDrawerOpen = false
                        onClosedFinished: if (!root.notifDrawerOpen && notifAdapter.popupCount === 0) root.notifMounted = false
                    }
                }
            }
        }
    }
}
