-- ╔══════════════════════════════════════════════════════════════════════════╗
-- ║  CYBERSHELL v9.0 — HYPRLAND 0.57+ LUA PERFORMANCE, ANIMATIONS & BINDS    ║
-- ║  Single source of truth for window motion (Super+Q), tiling & hotkeys    ║
-- ╚══════════════════════════════════════════════════════════════════════════╝

local HOME = os.getenv("HOME") or ""
local QS_SHELL = HOME .. "/.config/quickshell/shell.qml"
local QS_IPC = "qs -p " .. QS_SHELL .. " ipc call cybershell "

-- 1. Low-overhead window decoration (disables expensive compositor blur/glow)
hl.config({
    general = {
        gaps_in = 8,
        gaps_out = { top = 26, right = 26, bottom = 26, left = 18 },
    },
    decoration = {
        rounding = 14,
        dim_inactive = false,
        blur = { enabled = false },
        shadow = { enabled = false },
        glow = { enabled = false },
        motion_blur = { enabled = false },
    },
})

-- 2. Expressive Fluid Curves (matches CyberShell Quickshell SpringAnimation rhythm!)
-- cyber_spring: refined elastic pop-in with gentle 3.5% overshoot for Super+Q & new windows
hl.curve("cyber_spring", {
    type = "bezier",
    points = { { 0.08, 0.96 }, { 0.16, 1.035 } },
})
-- cyber_glide: silky deceleration for multi-window tiling reflow (windowsMove) & workspaces
hl.curve("cyber_glide", {
    type = "bezier",
    points = { { 0.16, 1.0 }, { 0.30, 1.0 } },
})
-- cyber_out: clean quick exit without sluggish tail
hl.curve("cyber_out", {
    type = "bezier",
    points = { { 0.30, 0.0 }, { 0.65, 1.0 } },
})

-- 3. Silky Elastic Window & Multi-Window Tiling Animations (optimized for 60Hz Intel HD 520)
hl.animation({ leaf = "windows",          enabled = true,  speed = 3.8, bezier = "cyber_spring", style = "slide" })
hl.animation({ leaf = "windowsIn",        enabled = true,  speed = 3.8, bezier = "cyber_spring", style = "slide" })
hl.animation({ leaf = "windowsOut",       enabled = true,  speed = 2.6, bezier = "cyber_out",    style = "popin 82%" })
hl.animation({ leaf = "windowsMove",      enabled = true,  speed = 3.8, bezier = "cyber_glide" })
hl.animation({ leaf = "fadeIn",           enabled = true,  speed = 2.6, bezier = "cyber_glide" })
hl.animation({ leaf = "fadeOut",          enabled = true,  speed = 2.0, bezier = "cyber_out" })
hl.animation({ leaf = "workspaces",       enabled = true,  speed = 2.8, bezier = "cyber_glide",  style = "slidefade 16%" })
hl.animation({ leaf = "specialWorkspace", enabled = true,  speed = 2.6, bezier = "cyber_glide",  style = "slidefadevert 12%" })

hl.animation({ leaf = "fadeShadow",       enabled = false })
hl.animation({ leaf = "fadeGlow",         enabled = false })
hl.animation({ leaf = "fadeDim",          enabled = false })
hl.animation({ leaf = "border",           enabled = false })
hl.animation({ leaf = "borderangle",      enabled = false })
hl.animation({ leaf = "shadowangle",      enabled = false })
hl.animation({ leaf = "glowangle",        enabled = false })
hl.animation({ leaf = "layers",           enabled = false })

-- 4. Let Quickshell animate all CyberShell layers natively
hl.layer_rule({
    name = "cybershell-frame-perf",
    match = { namespace = "^cybershell-.*" },
    no_anim = true,
    blur = false,
})

-- 5. CyberShell Native Keybinds (Zero rofi / wlogout / external menu dependencies)
hl.unbind("SUPER + space")
hl.bind("SUPER + space",     hl.dsp.exec_cmd(QS_IPC .. "toggleLauncher"),      { description = "Mở App Launcher (CyberShell)" })
hl.bind("ALT + A",           hl.dsp.exec_cmd(QS_IPC .. "toggleLauncher"),      { description = "Mở App Launcher (Alt+A)" })

hl.unbind("SUPER + W")
hl.bind("SUPER + W",         hl.dsp.exec_cmd(QS_IPC .. "toggleWallpaper"),     { description = "Chọn hình nền & Video động" })
hl.bind("ALT + W",           hl.dsp.exec_cmd(QS_IPC .. "toggleWallpaper"),     { description = "Chọn hình nền (Alt+W)" })

hl.unbind("SUPER + L")
hl.bind("SUPER + L",         hl.dsp.exec_cmd(QS_IPC .. "togglePowerMenu"),     { description = "Menu nguồn Eclipse" })

hl.unbind("SUPER + I")
hl.bind("SUPER + I",         hl.dsp.exec_cmd(QS_IPC .. "toggleNotifications"), { description = "Trung tâm thông báo" })
hl.bind("SUPER + N",         hl.dsp.exec_cmd(QS_IPC .. "toggleNotifications"), { description = "Trung tâm thông báo (Super+N)" })

hl.bind("SUPER + D",         hl.dsp.exec_cmd(QS_IPC .. "toggleTopHub"),        { description = "Mở TopHub Dashboard" })
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(QS_IPC .. "toggleSkin"),          { description = "Đổi giao diện Sáng / Tối" })

-- 6. Native Clipboard History (replaces broken rofi cliphist bind) & Keyhints Cheatsheet
hl.unbind("SUPER + SHIFT + V")
hl.bind("SUPER + SHIFT + V", hl.dsp.exec_cmd(QS_IPC .. "toggleClipboard"),     { description = "Lịch sử Clipboard (Native)" })

hl.unbind("SUPER + F1")
hl.bind("SUPER + F1",        hl.dsp.exec_cmd(QS_IPC .. "toggleKeyhints"),      { description = "Bảng tra cứu phím tắt" })
hl.bind("SUPER + slash",     hl.dsp.exec_cmd(QS_IPC .. "toggleKeyhints"),      { description = "Bảng tra cứu phím tắt (Super+/)" })

-- 7. Integrated Color Picker (hyprpicker -> clipboard + CyberShell notification)
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("bash -c 'command -v hyprpicker >/dev/null 2>&1 && { C=$(hyprpicker -a); [ -n \"$C\" ] && notify-send -t 2500 \"Color Picker\" \"Đã copy mã màu: $C\"; } || notify-send -u normal \"Color Picker\" \"Chưa cài hyprpicker (chạy: sudo pacman -S hyprpicker)\"'"), { description = "Chọn mã màu màn hình (Color Picker)" })

-- 8. 3-Mode Power Profile Cycle (Eco -> Balanced -> Performance)
hl.unbind("SUPER + SHIFT + B")
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd("bash " .. HOME .. "/CyberDotfiles/scripts/cybershell-power.sh cycle"), { description = "Chuyển chế độ nguồn (Eco/Balanced/Full)" })

-- 9. Elastic-Tether Screenshot Overlay (replaces plain slurp on Super+Shift+S)
hl.unbind("SUPER + SHIFT + S")
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd(QS_IPC .. "screenshotArea"), { description = "Chụp vùng màn hình (Elastic Web)" })
