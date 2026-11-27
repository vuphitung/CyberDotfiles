-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║   CYBERDOTFILES v9.5 — WORKSPACE RULES (modules/workspaces.lua)      ║
-- ╚══════════════════════════════════════════════════════════════════════╝
local raw_require = _G.__require or require
local ok, opts = pcall(raw_require, "modules.options")
opts = (ok and type(opts) == "table") and opts or _G.CyberOptions

local primary_out = (opts and opts.monitor and opts.monitor.primary and opts.monitor.primary.output) or ""

-- Chỉ gắn cứng monitor nếu người dùng đã chỉ định output cụ thể; mặc định tự nhận mọi màn hình
for i = 1, 6 do
    local rule = {
        workspace = tostring(i),
        default   = (i == 1),
    }
    if primary_out ~= "" then
        rule.monitor = primary_out
    end
    hl.workspace_rule(rule)
end
