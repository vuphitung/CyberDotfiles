<div align="center">

```text
   ██████╗██╗   ██╗██████╗ ███████╗██████╗ ███████╗██╗  ██╗███████╗██╗     ██╗
  ██╔════╝╚██╗ ██╔╝██╔══██╗██╔════╝██╔══██╗██╔════╝██║  ██║██╔════╝██║     ██║
  ██║      ╚████╔╝ ██████╔╝█████╗  ██████╔╝███████╗███████║█████╗  ██║     ██║
  ██║       ╚██╔╝  ██╔══██╗██╔══╝  ██╔══██╗╚════██║██╔══██║██╔══╝  ██║     ██║
  ╚██████╗   ██║   ██████╔╝███████╗██║  ██║███████║██║  ██║███████╗███████╗███████╗
   ╚═════╝   ╚═╝   ╚═════╝ ╚══════╝╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝╚══════╝╚══════╝╚══════╝
```

### **CyberDotfiles · Liquid Frame Shell**
**Arch Linux · Hyprland 0.57+ Lua Native · Quickshell (Qt 6 / QML)**

*Một bộ desktop Wayland hợp nhất toàn bộ thanh trạng thái, ngăn kéo hệ thống, trình chọn hình nền GPU, màn hình khóa và trình chụp màn hình vào **một tiến trình Quickshell duy nhất** — viết và tinh chỉnh thực tế để chạy mượt 60fps ngay cả trên laptop Intel đời cũ.*

<p>
  <img src="https://img.shields.io/badge/OS-Arch%20Linux-1793D1?style=for-the-badge&logo=archlinux&logoColor=white" alt="Arch Linux" />
  <img src="https://img.shields.io/badge/WM-Hyprland%200.57%2B%20Lua-58E1FF?style=for-the-badge&logo=hyprland&logoColor=black" alt="Hyprland Lua" />
  <img src="https://img.shields.io/badge/Shell-Quickshell%20Qt6-A78BFA?style=for-the-badge&logo=qt&logoColor=white" alt="Quickshell" />
  <img src="https://img.shields.io/badge/GPU%20Target-Intel%20HD%20520%2060fps-34D399?style=for-the-badge" alt="Intel HD 520 60fps" />
</p>

[Demo Video](#-video-giới-thiệu) · [Ảnh thực tế](#-hình-ảnh-thực-tế) · [Bài toán giải quyết](#-dự-án-này-giải-quyết-vấn-đề-gì) · [Cài đặt](#-cài-đặt-trên-máy-arch-mới) · [Phím tắt](#-bảng-phím-tắt) · [Credits](#-cảm-hứng--credits)

</div>

---

## 🎬 Video giới thiệu

> **Lưu ý khi đăng lên GitHub:** GitHub chỉ phát trực tiếp trình phát video khi bạn mở chỉnh sửa `README.md` trên web GitHub rồi **kéo-thả tệp `.mp4`** của bạn vào ngay dòng bên dưới (GitHub sẽ tự sinh link `https://github.com/user-attachments/assets/...` và hiển thị video player).

<!-- KÉO-THẢ TỆP VIDEO DEMO (.mp4) VÀO ĐÂY TRÊN GIAO DIỆN GITHUB -->

---

## 📸 Hình ảnh thực tế

*(Ảnh cắt trực tiếp từ video quay màn hình thực tế trên máy thử nghiệm — không qua chỉnh sửa)*

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/previews/preview-desktop.jpg" alt="Liquid Frame & TopHub" />
      <br /><sub><b>Liquid Frame (Warm Ivory) & TopHub Dashboard</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/previews/preview-wallfx.jpg" alt="Kinetic Wallpaper Picker & GPU Shader" />
      <br /><sub><b>Trình chọn hình nền Kinetic Accordion & GPU Shader</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/previews/preview-lockscreen.jpg" alt="FRACTURE Monolith Lockscreen" />
      <br /><sub><b>Màn hình khóa FRACTURE · MONOLITH PRO (WlSessionLock)</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/previews/preview-screenshot.jpg" alt="Anamorphic Cinema Screenshot" />
      <br /><sub><b>Trình chụp màn hình ANAMORPHIC CINEMA (Super + Shift + S)</b></sub>
    </td>
  </tr>
</table>

---

## 🧠 Dự án này giải quyết vấn đề gì?

Phần lớn các bộ rice Hyprland đẹp trên mạng được xây cho máy bàn GPU rời mạnh, ghép nhiều công cụ rời rạc (`waybar` + `rofi` + `swaync` + `wlogout` + `hyprlock` + `slurp`) nên trên laptop cũ thường gặp: ăn RAM nền cao, giật khung hình vì blur đa tầng, xung đột phím tắt và trạng thái nguồn.

**CyberDotfiles** được xây dựng và kiểm thử trực tiếp trên phần cứng khiêm tốn để giải quyết triệt để các điểm đó:

| Hạng mục | Cấu hình máy thử nghiệm thực tế |
| :--- | :--- |
| **Máy** | Dell Latitude E7470 (Laptop 2016) |
| **CPU** | Intel Core i7-6600U (2 nhân / 4 luồng) |
| **GPU** | Intel HD Graphics 520 (iGPU tích hợp, **không card rời**) |
| **Màn hình** | 14" 2560×1440 @ 60Hz (chạy logic 2048×1152 ở `scale = 1.25`) |
| **RAM** | 8 GB |

### Những tối ưu kỹ thuật có thật trong mã nguồn
- **Hợp nhất 1 tiến trình duy nhất (Quickshell):** Thay thế hoàn toàn Waybar, Rofi, SwayNC, Wlogout, Slurp và màn hình khóa mặc định bằng một shell Qt6/QML thống nhất.
- **Lazy-load ngăn kéo (`Loader`):** Các ngăn kéo (`TopHub`, `AppLauncher`, `LeftFlyout`, `RightControls`, `NotificationDrawer`, `UtilityDrawer`, `PowerMenu`, `WallpaperPicker`, `ScreenshotOverlay`) chỉ được dựng khi mở và dỡ sạch khi đóng để giữ RAM/surface nền ở mức tối thiểu.
- **Chuyển động lò xo vật lý đồng nhất (`SpringAnimation`):** Các ngăn kéo mọc liền mạch từ mép khung (`clip: true` + `reveal 0→1`); cụm **Wi-Fi / Bluetooth / Pin / Khay hệ thống** co giãn kích thước trực tiếp tại chỗ thay vì đóng mở lại.
- **Đọc thông số hệ thống không fork tiến trình:** `SystemStatsAdapter` đọc `/proc/stat`, `/proc/meminfo`, `/proc/uptime` bằng `FileView` và chỉ quét `hwmon` 1 lần để tránh giật vi mô trên CPU 2 nhân.
- **Chuyển cảnh ảnh & video nền thuần GPU (2–4 texture tap):** 6 hiệu ứng GLSL 440 nhẹ cho ảnh tĩnh và video động (`mpvpaper` VA-API + đổi video nóng qua IPC ~30ms), tự động tạm dừng khi mở cửa sổ và giải phóng `mpvpaper` về 0 MB RAM sau 12 giây làm việc.
- **Tách rạch ròi cài đặt máy cá nhân:** Cấu hình chung tự nhận mọi màn hình (`preferred, auto, 1.0`); thông số màn hình riêng nằm gọn trong `config/hypr/user.lua`.

---

## ✨ Tính năng hiện có

| Thành phần | Mô tả thực tế |
| :--- | :--- |
| **Liquid Frame & 2 Skin** | Viền khung 8px bo góc lõm liền mạch, chuyển nhanh giữa **Midnight Sakura (Tối)** và **Warm Ivory (Sáng)** bằng `Super + Shift + T`. |
| **TopHub (`Super + D`)** | 4 tab: Dashboard (lịch, nhiệt độ, CPU/RAM/Disk, đĩa nhạc MPRIS xoay), Media, Performance, Workspaces. |
| **LeftBar & LeftFlyout** | Thanh trái tối giản + cụm **Wi-Fi (`nmcli`)**, **Bluetooth (`bluetoothctl`)**, **3 chế độ pin** và **System Tray menu (`QsMenuOpener`)** co giãn lò xo tại chỗ. |
| **App Launcher (`Super + Space`)** | Tìm kiếm ứng dụng nhanh theo danh mục, bàn phím mũi tên / Enter, hỗ trợ app ghim. |
| **Wallpaper Engine (`Super + W`)** | Dải chọn ảnh tĩnh + video động kiểu Kinetic Accordion kèm **6 shader GLSL điện ảnh** (Anamorphic Prism, Liquid Silk Ripple, Celestial Ink Wash, Calligraphic Contour, 35mm Luminance Melt, Dreamy Optical Morph). |
| **FRACTURE LockScreen** | Màn hình khóa native Wayland (`WlSessionLock` + PAM) dùng chính hình nền desktop hiện tại, lát cắt chéo `-11°`, tia xung sáng theo từng phím gõ, Origami Astrolabe + thanh tiến độ 24h (`DAY ARC`), tích hợp cả khóa tự động `hypridle`. |
| **ANAMORPHIC CINEMA Shot (`Super + Shift + S`)** | Trình chụp vùng màn hình thuần GPU 60fps phong cách monitor máy quay (chấm trạng thái, tọa độ X/Y sống, lưới 1/3, tự nhận tỷ lệ `16:9`/`21:9`/`4:3`/`1:1`, cú chớp màn trập, lưu PNG mức nén 1 qua `grim` + tự copy `wl-copy`). |
| **Tiện ích Native** | Lịch sử Clipboard (`Super + Shift + V` qua `cliphist`), bảng tra cứu phím tắt sống (`Super + F1` / `Super + /` đọc từ `hyprctl binds -j`), Color Picker (`Super + Shift + C` qua `hyprpicker`). |

---

## 🛠️ Công nghệ sử dụng (Tech Stack)

| Lớp hệ thống | Công cụ |
| :--- | :--- |
| **Hệ điều hành & Compositor** | Arch Linux · Hyprland 0.57+ (Lua Native API) |
| **Desktop Shell & Lockscreen** | Quickshell (Qt 6 / QML · `WlSessionLock` · `PamContext` · `Mpris` · `SystemTray`) |
| **Hình nền & Video động** | `awww` (ảnh tĩnh) · `mpvpaper` + VA-API (video) · GLSL 440 (`qt6-shadertools` / `qsb`) |
| **Chụp màn hình & Tiện ích** | `grim` · `wl-clipboard` · `cliphist` · `hyprpicker` · `libnotify` |
| **Terminal & Prompt** | Kitty (có `cursor_trail`) · Zsh · Starship |
| **Mạng, Âm thanh & Nguồn** | `NetworkManager` (`nmcli`) · `bluez` (`bluetoothctl`) · `PipeWire` / `WirePlumber` · `brightnessctl` · `TLP` (tùy chọn) |

---

## 🚀 Cài đặt trên máy Arch mới

### Yêu cầu trước khi cài
- Arch Linux (hoặc distro nền Arch) đã cài sẵn `git` và `base-devel`.
- Nên có sẵn AUR helper (`yay` hoặc `paru`) để cài tự động các gói AUR (`quickshell`, `awww`, `mpvpaper`, `ttf-material-symbols-variable`, `bibata-cursor-theme`).

### Bước 1 · Tải về và chạy trình cài đặt
```bash
git clone https://github.com/<ten-tai-khoan>/CyberDotfiles.git ~/CyberDotfiles
cd ~/CyberDotfiles
chmod +x install.sh
./install.sh
```

`install.sh` sẽ tự động:
1. Sao lưu cấu hình cũ (nếu có) vào `~/.dotfiles_backup/<timestamp>`.
2. Cài toàn bộ gói hệ thống từ Arch Official Repo và AUR.
3. Gắn symlink cho `hypr`, `quickshell`, `kitty`, `nano`, `starship`, `chrome-flags.conf` (tự động liên kết `~/CyberDotfiles` ngay cả khi bạn clone ở thư mục khác).
4. Biên dịch sẵn GPU shader (`wall_transition.frag.qsb`), tạo thư mục `~/Pictures/{Wallpapers,Screenshots}` và chạy kiểm tra sức khỏe `scripts/check_health.py`.

### Bước 2 · Khởi chạy trong phiên Hyprland
Nếu bạn đang ở sẵn trong Hyprland:
```bash
hyprctl reload
bash ~/CyberDotfiles/scripts/cybershell-launch.sh --restart
pkill -x hypridle 2>/dev/null || true; nohup hypridle >/dev/null 2>&1 &
```

### Bước 3 · Tùy chỉnh màn hình của riêng bạn (nếu cần)
Mặc định cấu hình tự nhận mọi màn hình (`preferred, auto, 1.0`). Nếu bạn dùng màn hình HiDPI (ví dụ 14" `2560×1440` cần `scale = 1.25`), mở `config/hypr/user.lua`, bỏ comment dòng `hl.monitor(...)` và chỉnh lại thông số rồi chạy `hyprctl reload`.

---

## ⌨️ Bảng phím tắt

| Phím tắt | Chức năng |
| :--- | :--- |
| `Super + Q` | Mở terminal **Kitty** |
| `Super + Space` / `Alt + A` | Mở / đóng **App Launcher** |
| `Super + W` / `Alt + W` | Mở **Trình chọn hình nền & Video động** |
| `Super + Shift + S` | Chụp vùng màn hình (**ANAMORPHIC CINEMA**) |
| `Super + Shift + V` | Mở **Lịch sử Clipboard Native** |
| `Super + Shift + C` | **Color Picker** (chọn màu & copy mã Hex) |
| `Super + F1` / `Super + /` | Mở **Bảng tra cứu phím tắt sống** |
| `Super + D` | Mở **TopHub** (Dashboard · Media · Performance · Workspaces) |
| `Super + L` | Mở **Eclipse Power Menu** (Khóa · Ngủ · Đăng xuất · Khởi động lại · Tắt máy) |
| `Super + N` / `Super + I` | Mở **Trung tâm thông báo** |
| `Super + Shift + T` | Đổi giao diện **Tối (Midnight Sakura) ↔ Sáng (Warm Ivory)** |
| `Super + Shift + B` | Chuyển chế độ nguồn (**Eco → Balanced → Full**) |
| `Super + 1..10` | Chuyển Workspace (hỗ trợ click / cuộn chuột trên thanh trái) |

---

## 📂 Cấu trúc thư mục

```text
CyberDotfiles/
├── install.sh                    # Trình cài đặt tự động (có sao lưu an toàn)
├── config/
│   ├── hypr/                     # Hyprland 0.57+ Lua Native (modules/, cybershell-perf.lua, user.lua, hypridle/hyprlock)
│   ├── quickshell/               # CyberShell (shell.qml, core/, components/, services/, surfaces/, shaders/)
│   ├── kitty/                    # Cấu hình Kitty (font, cursor_trail, sakura-glass)
│   ├── chrome/                   # Cờ Wayland native cho Chrome / Chromium
│   └── nano/                     # Cấu hình Nano
├── scripts/
│   ├── startup.sh                # Điều phối khởi động phiên Hyprland + CyberShell
│   ├── cybershell-launch.sh      # Khởi chạy / khởi động lại CyberShell
│   ├── cybershell-wallpaper.sh   # Quét ảnh/video, cache thumbnail, VA-API mpvpaper & biên dịch shader
│   ├── cybershell-power.sh       # Điều khiển 3 chế độ nguồn (Eco / Balanced / Full)
│   ├── screenshot.sh             # Chụp màn hình nhẹ (grim -l 1 + wl-copy)
│   └── check_health.py           # Kiểm tra nhanh tình trạng cài đặt
├── shell/                        # Zsh aliases & Starship prompt
├── system/tlp/                   # Cấu hình TLP tham khảo cho laptop (tùy chọn)
└── docs/                         # Ảnh preview, tài liệu phím tắt & xử lý sự cố
```

---

## ⚠️ Giới hạn hiện tại (nói thẳng)

- **Tắt blur/shadow của compositor mặc định:** Để đảm bảo 60fps ổn định và không nóng máy trên iGPU Intel HD 520, `cybershell-perf.lua` tắt `blur` và `shadow` của Hyprland. Nếu máy bạn có GPU mạnh hơn, bạn có thể bật lại dễ dàng trong `config/hypr/user.lua`.
- **Chưa tích hợp sẵn:** Thanh OSD nổi khi bấm phím cứng loa/độ sáng và nút Chống ngủ màn hình (Idle Inhibitor) sẽ được bổ sung ở bản sau.
- **Hình nền cá nhân không đi kèm repo:** Để tôn trọng bản quyền tác giả ảnh/video, repo không đính kèm bộ hình nền cá nhân — bạn chỉ cần thả ảnh hoặc video `.mp4`/`.webm` vào `~/Pictures/Wallpapers` rồi bấm `Super + W`.

---

## 🎨 Cảm hứng & Credits

Toàn bộ mã nguồn QML, Lua, GLSL và Bash trong dự án được viết và tinh chỉnh riêng cho CyberDotfiles, đồng thời lấy cảm hứng thiết kế và chuyển động từ cộng đồng Linux:

- **[diegoMalagrida/pocket-dots](https://github.com/diegoMalagrida/pocket-dots):** Cảm hứng về kiến trúc vật lý `SpringAnimation`, cơ chế mở rộng liền mạch từ viền thanh và chuyển mặt tách nhịp (`stagger`).
- **Hệ sinh thái Caelestia & Quickshell:** Cảm hứng về ngôn ngữ khung viền Liquid Frame hợp nhất trên Qt 6 / Wayland.
- **[GL Transitions](https://github.com/gl-transitions/gl-transitions):** Cảm hứng toán học cho các hiệu ứng chuyển cảnh điện ảnh (`LuminanceMelt`, `FilmBurn`, `Dreamy`, `Morph`).
- **Hyprland & cộng đồng r/unixporn:** Nền tảng compositor Lua Native 0.57+ và cảm hứng giao diện tối giản hiện đại.
