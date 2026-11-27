-- CyberDotfiles — Hyprland 0.57.x Layer Rules (CyberShell Liquid Frame)
-- Disables Hyprland blur & animations on all CyberShell surfaces so QML handles
-- silky 60fps GPU transitions without compositor overhead.

hl.layer_rule({
    name    = "cybershell-surfaces",
    match   = { namespace = "^cybershell-.*" },
    no_anim = true,
    blur    = false,
})
