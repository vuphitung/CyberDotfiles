#!/usr/bin/env python3
"""CyberDotfiles — System Health Check (Hyprland + CyberShell Liquid Frame)."""

import os
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOME = Path.home()

GREEN = "\033[0;32m"
YELLOW = "\033[1;33m"
RED = "\033[0;31m"
CYAN = "\033[0;36m"
RESET = "\033[0m"


def check_file(label: str, path: Path) -> bool:
    if path.exists():
        print(f"  {GREEN}✅{RESET} {label}: {path}")
        return True
    print(f"  {RED}❌{RESET} {label} thiếu: {path}")
    return False


def check_bin(name: str, optional: bool = False) -> bool:
    if shutil.which(name):
        print(f"  {GREEN}✅{RESET} {name}")
        return True
    icon = f"{YELLOW}⚠️ {RESET}" if optional else f"{RED}❌{RESET}"
    note = " (tùy chọn)" if optional else " (cần cài)"
    print(f"  {icon} {name}{note}")
    return optional


def main() -> None:
    print(f"\n{CYAN}═══ CYBERDOTFILES HEALTH CHECK ═══{RESET}")

    print(f"\n{CYAN}[1] Cấu hình & Tệp cốt lõi{RESET}")
    files = [
        ("Hyprland Lua", HOME / ".config/hypr/hyprland.lua"),
        ("CyberShell Entry", ROOT / "config/quickshell/shell.qml"),
        ("Wallpaper Shader (.frag)", ROOT / "config/quickshell/shaders/wall_transition.frag"),
        ("Wallpaper Shader (.qsb)", ROOT / "config/quickshell/shaders/wall_transition.frag.qsb"),
        ("Kitty Config", HOME / ".config/kitty/kitty.conf"),
        ("Starship Prompt", HOME / ".config/starship.toml"),
    ]
    for label, path in files:
        check_file(label, path)

    print(f"\n{CYAN}[2] Gói bắt buộc{RESET}")
    for b in ["hyprland", "qs", "kitty", "hyprlock", "hypridle", "wpctl", "brightnessctl", "nmcli", "ffmpeg", "python3", "grim", "slurp", "jq"]:
        check_bin(b, optional=False)

    print(f"\n{CYAN}[3] Nền ảnh / Video & Tiện ích tùy chọn{RESET}")
    has_wall = shutil.which("awww") or shutil.which("swww") or shutil.which("hyprpaper")
    if has_wall:
        print(f"  {GREEN}✅{RESET} Wallpaper daemon: {Path(has_wall).name}")
    else:
        print(f"  {RED}❌{RESET} Chưa có awww / swww / hyprpaper")

    for b in ["mpvpaper", "playerctl", "fcitx5", "wl-paste", "cliphist", "tlp"]:
        check_bin(b, optional=True)

    qsb_found = shutil.which("qsb") or (Path("/usr/lib/qt6/bin/qsb").exists() and "/usr/lib/qt6/bin/qsb")
    if qsb_found:
        print(f"  {GREEN}✅{RESET} Qt6 Shader Baker (qsb)")
    else:
        print(f"  {YELLOW}⚠️ {RESET} qsb chưa cài (cài `qt6-shadertools` nếu muốn tự biên dịch lại shader)")

    print(f"\n{CYAN}[4] Tiến trình đang chạy{RESET}")
    for label, pattern in [("CyberShell (Quickshell)", "shell.qml"), ("Wallpaper Daemon", "awww-daemon|swww-daemon")]:
        res = subprocess.run(["pgrep", "-f", pattern], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if res.returncode == 0:
            print(f"  {GREEN}✅{RESET} {label} đang chạy")
        else:
            print(f"  {YELLOW}⚠️ {RESET} {label} chưa chạy")

    print()


if __name__ == "__main__":
    main()
