-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║   CYBERDOTFILES v9.0 — ANIMATIONS (modules/animations.lua)           ║
-- ╚══════════════════════════════════════════════════════════════════════╝
-- Toàn bộ đường cong và tốc độ hoạt ảnh Hyprland hiện được quản lý tập trung
-- tại `config/hypr/cybershell-perf.lua` để tránh định nghĩa trùng lặp.
local raw_require = _G.__require or require
local ok, opts = pcall(raw_require, "modules.options")
opts = (ok and type(opts) == "table") and opts or _G.CyberOptions
local lite = opts and opts.mode and opts.mode() == "lite"

hl.config({ animations = { enabled = not lite } })
