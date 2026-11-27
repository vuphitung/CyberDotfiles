#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════════════╗
# ║        CyberDotfiles — CyberShell Liquid Frame Installer (v8)           ║
# ║        Arch Linux · Hyprland 0.57+ Lua Native · Quickshell              ║
# ╚══════════════════════════════════════════════════════════════════════════╝
set -euo pipefail

G='\033[0;32m' B='\033[0;34m' Y='\033[1;33m' R='\033[0;31m' P='\033[0;35m' N='\033[0m'
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BAK="$HOME/.dotfiles_backup/$(date +%Y%m%d_%H%M%S)"

log()  { echo -e "\n${B}▸ $*${N}"; }
ok()   { echo -e "  ${G}✅ $*${N}"; }
warn() { echo -e "  ${Y}⚠️  $*${N}"; }
err()  { echo -e "  ${R}❌ $*${N}"; }

AUR_HELPER=""
for h in yay paru; do
    if command -v "$h" >/dev/null 2>&1; then
        AUR_HELPER="$h"
        break
    fi
done

install_aur() {
    local pkg="$1"
    if pacman -Qi "$pkg" &>/dev/null; then
        ok "$pkg (đã cài)"
        return 0
    fi
    if [[ -n "$AUR_HELPER" ]]; then
        warn "Cài từ AUR ($AUR_HELPER): $pkg..."
        "$AUR_HELPER" -S --needed --noconfirm "$pkg" || warn "Không thể cài $pkg — cài thủ công sau"
    else
        warn "Chưa có yay/paru — hãy cài thủ công từ AUR: $pkg"
    fi
}

lnk() {
    local src="$1" dst="$2"
    [[ -e "$src" ]] || { err "Không tìm thấy nguồn: $src"; return 1; }
    if [[ -e "$dst" && ! -L "$dst" ]]; then
        mkdir -p "$BAK"
        mv "$dst" "$BAK/"
        warn "Đã sao lưu cấu hình cũ: $dst → $BAK/"
    fi
    [[ -L "$dst" ]] && rm -f "$dst"
    mkdir -p "$(dirname "$dst")"
    ln -sfn "$src" "$dst" && ok "Linked: $dst"
}

echo -e "${P}"
cat << 'ART'
   ██████╗██╗   ██╗██████╗ ███████╗██████╗ ███████╗██╗  ██╗███████╗██╗     ██╗
  ██╔════╝╚██╗ ██╔╝██╔══██╗██╔════╝██╔══██╗██╔════╝██║  ██║██╔════╝██║     ██║
  ██║      ╚████╔╝ ██████╔╝█████╗  ██████╔╝███████╗███████║█████╗  ██║     ██║
  ██║       ╚██╔╝  ██╔══██╗██╔══╝  ██╔══██╗╚════██║██╔══██║██╔══╝  ██║     ██║
  ╚██████╗   ██║   ██████╔╝███████╗██║  ██║███████║██║  ██║███████╗███████╗███████╗
   ╚═════╝   ╚═╝   ╚═════╝ ╚══════╝╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝╚══════╝╚══════╝╚══════╝
ART
echo -e "  CyberDotfiles v9.5 — CyberShell Liquid Frame ($D)${N}"

# ── 1. OFFICIAL ARCH PACKAGES ────────────────────────────────────────────────
log "1/7 · CÀI ĐẶT GÓI HỆ THỐNG (ARCH OFFICIAL)"
OFFICIAL_PKGS=(
    hyprland hyprlock hypridle hyprpolkitagent hyprpicker
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    qt6-shadertools
    kitty nautilus wl-clipboard cliphist grim slurp jq bc
    pipewire pipewire-pulse wireplumber pamixer playerctl brightnessctl
    libnotify networkmanager bluez bluez-utils
    ffmpeg python lm_sensors
    inter-font ttf-jetbrains-mono-nerd noto-fonts-emoji papirus-icon-theme breeze
    fcitx5 fcitx5-gtk fcitx5-qt fcitx5-unikey
    starship nano zsh
)

TO_INSTALL=()
EXTRA_AUR=()
for p in "${OFFICIAL_PKGS[@]}"; do
    if pacman -Si "$p" &>/dev/null; then
        TO_INSTALL+=("$p")
    else
        EXTRA_AUR+=("$p")
    fi
done

if (( ${#TO_INSTALL[@]} > 0 )); then
    sudo pacman -S --needed --noconfirm "${TO_INSTALL[@]}" || warn "Một số gói pacman chưa cài được — kiểm tra log trên"
fi

# ── 2. AUR PACKAGES (Quickshell, Material Symbols, awww/swww, mpvpaper) ──────
log "2/7 · CÀI ĐẶT GÓI AUR (QUICKSHELL & GIAO DIỆN)"
AUR_PKGS=(
    quickshell
    ttf-material-symbols-variable
    awww
    mpvpaper
    bibata-cursor-theme
)
for p in "${EXTRA_AUR[@]}" "${AUR_PKGS[@]}"; do
    install_aur "$p"
done

# ── 3. SYMLINKS (CHỈ GẮN CẤU HÌNH CYBERSHELL — KHÔNG CÒN WAYBAR/ROFI/SWAYNC) ─
log "3/7 · LIÊN KẾT CẤU HÌNH (~/.config)"
mkdir -p "$HOME/.config"
if [[ "$D" != "$HOME/CyberDotfiles" && ! -e "$HOME/CyberDotfiles" ]]; then
    ln -sfn "$D" "$HOME/CyberDotfiles" && ok "Linked repo: ~/CyberDotfiles → $D"
fi
lnk "$D/config/hypr"       "$HOME/.config/hypr"
lnk "$D/config/quickshell" "$HOME/.config/quickshell"
lnk "$D/config/kitty"      "$HOME/.config/kitty"
lnk "$D/config/nano/nanorc" "$HOME/.config/nano/nanorc"
lnk "$D/shell/starship.toml" "$HOME/.config/starship.toml"

for f in chrome-flags.conf chromium-flags.conf; do
    ln -sf "$D/config/chrome/chrome-flags.conf" "$HOME/.config/$f" && ok "Linked: ~/.config/$f"
done

# Dọn symlink cũ nếu người dùng nâng cấp từ bản Waybar/Rofi/SwayNC/Wlogout trước đó
for legacy in waybar rofi swaync wlogout ags; do
    if [[ -L "$HOME/.config/$legacy" ]]; then
        rm -f "$HOME/.config/$legacy"
        ok "Đã dọn symlink cũ: ~/.config/$legacy"
    fi
done

# ── 4. SHELL ALIASES & PROMPT ────────────────────────────────────────────────
log "4/7 · CẤU HÌNH ZSH & STARSHIP"
if [[ -f "$HOME/.zshrc" ]] || command -v zsh >/dev/null 2>&1; then
    touch "$HOME/.zshrc"
    if ! grep -q "CyberDotfiles/shell/aliases.sh" "$HOME/.zshrc" 2>/dev/null; then
        printf '\n# CyberDotfiles aliases\nsource "%s/shell/aliases.sh"\n' "$D" >> "$HOME/.zshrc"
        ok "Đã thêm aliases vào ~/.zshrc"
    else
        ok "aliases.sh đã có trong ~/.zshrc"
    fi
    if ! grep -q "starship init" "$HOME/.zshrc" 2>/dev/null; then
        echo 'eval "$(starship init zsh)"' >> "$HOME/.zshrc"
        ok "Đã thêm starship init vào ~/.zshrc"
    else
        ok "starship init đã có trong ~/.zshrc"
    fi
fi

# ── 5. SCRIPTS & DIRECTORIES ─────────────────────────────────────────────────
log "5/7 · CẤP QUYỀN SCRIPTS & TẠO THƯ MỤC"
chmod +x "$D/scripts/"*.sh "$D/scripts/"*.py 2>/dev/null || true
mkdir -p "$HOME/Pictures/Screenshots" "$HOME/Pictures/Wallpapers"
ok "Đã cấp quyền thực thi scripts/ và tạo ~/Pictures/{Screenshots,Wallpapers}"

# ── 6. COMPILE GPU WALLPAPER TRANSITION SHADER & PRE-WARM THUMBNAILS ─────────
log "6/7 · BIÊN DỊCH GPU SHADER CHUYỂN CẢNH HÌNH NỀN"
if bash "$D/scripts/cybershell-wallpaper.sh" compile-shader; then
    ok "GPU Shader (wall_transition.frag.qsb) sẵn sàng"
else
    warn "Chưa biên dịch được shader (cài qt6-shadertools rồi chạy: bash scripts/cybershell-wallpaper.sh compile-shader)"
fi

if [[ -d "$HOME/Pictures/Wallpapers" ]]; then
    bash "$D/scripts/cybershell-wallpaper.sh" warm || true
fi

# ── 7. OPTIONAL TLP LAPTOP POWER TUNING & HEALTH CHECK ───────────────────────
log "7/7 · KIỂM TRA SỨC KHỎE HỆ THỐNG"
if command -v tlp >/dev/null 2>&1 && [[ -f "$D/system/tlp/90-cyber.conf" ]]; then
    ok "Phát hiện TLP — để áp dụng cấu hình tiết kiệm pin laptop, chạy:"
    echo "     sudo install -Dm644 \"$D/system/tlp/90-cyber.conf\" /etc/tlp.d/90-cyber.conf && sudo tlp start"
fi

python3 "$D/scripts/check_health.py" || true

echo -e "\n${P}══════════════════════════════════════════════════════════${N}"
echo -e "${G}⚡ CÀI ĐẶT HOÀN TẤT!${N}"
echo -e "   • Nếu đang ở trong Hyprland, chạy:"
echo -e "     ${B}hyprctl reload && bash \"$D/scripts/cybershell-launch.sh\" --restart${N}"
echo -e "   • Tùy chỉnh độ phân giải/scale màn hình riêng tại: ${B}config/hypr/user.lua${N}"
[[ -d "$BAK" ]] && echo -e "   • Cấu hình cũ đã được sao lưu an toàn tại: ${Y}$BAK${N}"
echo -e "${P}══════════════════════════════════════════════════════════${N}\n"
