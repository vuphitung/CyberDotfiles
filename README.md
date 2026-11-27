<p align="center">
  <img src="docs/banner.svg" alt="CyberDotfiles" width="100%" />
</p>

<div align="center">

![Last commit](https://img.shields.io/github/last-commit/vuphitung/CyberDotfiles?style=for-the-badge&labelColor=101418&color=ff7ac6)
![Stars](https://img.shields.io/github/stars/vuphitung/CyberDotfiles?style=for-the-badge&labelColor=101418&color=a78bfa)
![Repo size](https://img.shields.io/github/repo-size/vuphitung/CyberDotfiles?style=for-the-badge&labelColor=101418&color=58e1ff)
![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=for-the-badge&logo=archlinux&logoColor=white&labelColor=101418)

*Một cái desktop mà thanh bar, launcher, thông báo, khóa màn hình và cả trình chụp ảnh đều mọc ra từ cùng một khung viền.*

</div>




https://github.com/user-attachments/assets/f6489140-8045-43f0-9549-2d819c49b436





## Giới thiệu

CyberDotfiles là bộ dotfiles mình làm cho Arch Linux và Hyprland. Thay vì ghép waybar, rofi, swaync, wlogout... mỗi thứ một kiểu, mình viết hẳn một cái shell riêng tên **CyberShell** bằng Quickshell, và đặt ra một ý tưởng thiết kế cho nó: **Liquid Frame**.

Hình dung một khung viền bo góc ôm quanh màn hình. Thanh bên, bảng điều khiển, launcher, thông báo đều trượt ra từ mép khung đó như chất lỏng, rồi co lại vào khi xong việc. Không có cửa sổ nào bật lên một cách lạc lõng.

Ngoài ra còn có hình nền video, màn hình khóa chéo, trình chụp màn hình kiểu máy quay phim, hai giao diện tối sáng. Mình làm và dùng hằng ngày trên chiếc Dell Latitude E7470 đời 2016, nên máy bạn chắc chạy được.

## Ảnh chụp

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/previews/preview-desktop.jpg" alt="Liquid Frame và TopHub" />
      <br /><sub><b>Liquid Frame</b> (giao diện sáng Warm Ivory) và TopHub</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/previews/preview-wallfx.jpg" alt="Trình chọn hình nền" />
      <br /><sub><b>Trình chọn hình nền</b> với hiệu ứng chuyển cảnh</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/previews/preview-lockscreen.jpg" alt="Màn hình khóa" />
      <br /><sub><b>FRACTURE</b>, màn hình khóa</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/previews/preview-screenshot.jpg" alt="Chụp màn hình" />
      <br /><sub><b>ANAMORPHIC CINEMA</b>, trình chụp màn hình</sub>
    </td>
  </tr>
</table>

## Có gì trong đó

| | |
| :--- | :--- |
| **Liquid Frame** | Khung viền ôm màn hình, hai giao diện **Midnight Sakura** (tối) và **Warm Ivory** (sáng), đổi bằng một phím. |
| **TopHub** | Bảng thả xuống từ mép trên: lịch, thời tiết, nhạc đang phát với đĩa quay, theo dõi CPU/RAM, danh sách workspace. |
| **Thanh trái** | Wi-Fi, Bluetooth, pin, khay hệ thống. Bấm vào thì cụm này nở ra ngay tại chỗ. |
| **App Launcher** | Gõ là tìm, lọc theo danh mục, dùng phím mũi tên, ghim app hay dùng. |
| **Hình nền** | Ảnh và video đều được. Lướt qua dải ảnh kiểu accordion, đổi hình có 6 hiệu ứng chuyển cảnh điện ảnh. |
| **FRACTURE** | Màn hình khóa cắt chéo, lấy luôn hình nền đang dùng, mỗi phím gõ bắn một tia sáng, có đồng hồ và thanh tiến độ trong ngày. |
| **ANAMORPHIC CINEMA** | Chụp vùng màn hình với giao diện như màn hình máy quay: tọa độ, lưới 1/3, tự nhận khung 16:9, 21:9, nháy màn trập khi chụp. |
| **Tiện ích** | Lịch sử clipboard, bảng tra phím tắt, chọn màu từ màn hình, trung tâm thông báo, power menu. |

## Thành phần

- Window manager: [`Hyprland`](https://hypr.land) (0.57+, cấu hình bằng Lua)
- Shell: [`Quickshell`](https://quickshell.outfoxxed.me) (Qt 6 / QML)
- Hình nền: `awww` cho ảnh, `mpvpaper` cho video
- Terminal: Kitty, Zsh, Starship

## Cài đặt

Cần Arch Linux (hoặc distro nền Arch) đã có `git` và `base-devel`. Nên có sẵn `yay` hoặc `paru` để script tự cài các gói AUR.

```bash
git clone https://github.com/vuphitung/CyberDotfiles.git ~/CyberDotfiles
cd ~/CyberDotfiles
chmod +x install.sh
./install.sh
```

Script sẽ sao lưu cấu hình cũ của bạn vào `~/.dotfiles_backup/`, cài các gói cần thiết, tạo symlink và kiểm tra lại mọi thứ sau khi xong. Cấu hình cũ không bị mất.

Đang ở trong Hyprland thì áp dụng luôn bằng:

```bash
hyprctl reload
bash ~/CyberDotfiles/scripts/cybershell-launch.sh --restart
```

> [!NOTE]
> Màn hình độ phân giải cao (như 2560x1440 trên máy mình, cần `scale = 1.25`) thì mở `config/hypr/user.lua`, bỏ comment dòng `hl.monitor(...)` rồi sửa lại cho khớp, sau đó chạy `hyprctl reload`.

> [!TIP]
> Repo không kèm hình nền. Bạn bỏ ảnh hoặc video `.mp4` / `.webm` vào `~/Pictures/Wallpapers` rồi bấm `Super + W` là thấy.

## Phím tắt

| Phím | Làm gì |
| :--- | :--- |
| `Super + Q` | Mở terminal |
| `Super + Space` | App Launcher |
| `Super + D` | TopHub |
| `Super + W` | Chọn hình nền |
| `Super + L` | Power menu (khóa, ngủ, đăng xuất, khởi động lại, tắt máy) |
| `Super + Shift + S` | Chụp vùng màn hình |
| `Super + Shift + V` | Lịch sử clipboard |
| `Super + Shift + C` | Chọn màu |
| `Super + Shift + T` | Đổi giao diện tối / sáng |
| `Super + Shift + B` | Đổi chế độ nguồn: Eco, Balanced, Full |
| `Super + N` | Trung tâm thông báo |
| `Super + F1` | Bảng tra phím tắt |
| `Super + 1..10` | Chuyển workspace |

<details>
<summary>Cấu trúc thư mục</summary>

```text
CyberDotfiles/
├── install.sh
├── config/
│   ├── hypr/          # Hyprland: modules/, user.lua, hypridle, hyprlock
│   ├── quickshell/    # CyberShell: shell.qml, core/, components/, services/, surfaces/, shaders/
│   ├── kitty/
│   ├── chrome/
│   └── nano/
├── scripts/           # khởi động, hình nền, chế độ nguồn, chụp màn hình, kiểm tra sau cài
├── shell/             # alias Zsh, prompt Starship
├── system/tlp/        # cấu hình TLP tham khảo cho laptop
└── docs/              # banner, ảnh, video demo
```

</details>

## Lưu ý

- Blur và đổ bóng của Hyprland được tắt sẵn. Máy khỏe thì bật lại trong `config/hypr/user.lua`.
- Chưa có thanh OSD khi chỉnh âm lượng / độ sáng, và chưa có nút chống tắt màn hình. Sẽ bổ sung sau.
- Mình chỉ thử trên Arch với Hyprland 0.57+.

## Cảm hứng và lời cảm ơn
 
Dự án này đứng trên vai của rất nhiều người. Mình học hỏi, mượn ý tưởng và dùng lại công cụ của cộng đồng, nên ghi lại hết ở đây. Mỗi dự án bên dưới thuộc về tác giả của nó.
 
### Cảm hứng cho giao diện
 
- [**caelestia-dots/shell**](https://github.com/caelestia-dots/shell): nguồn cảm hứng lớn nhất cho giao diện. Ngôn ngữ khung viền ôm màn hình, ngăn kéo mọc ra từ mép, và cách đặt icon Material Symbols thành một component dùng chung đều bắt đầu từ đây.
- [**diegoMalagrida/pocket-dots**](https://github.com/diegoMalagrida/pocket-dots): ý tưởng một biến `reveal` điều khiển cả ngăn kéo bằng lò xo, hiệu ứng giãn nhẹ ở mép thanh, và cách xếp mặt flyout so le theo nhịp (lấy từ `NotchLayer`).
- [**GL Transitions**](https://github.com/gl-transitions/gl-transitions): ý tưởng toán học cho các hiệu ứng chuyển cảnh hình nền (LuminanceMelt, FilmBurn, Dreamy, Morph).
- [**pywal**](https://github.com/dylanaraps/pywal): cách lấy 16 màu ANSI của terminal từ hình nền.
- Cộng đồng **r/unixporn** và Hyprland: vô số ý tưởng, ảnh mẫu và câu trả lời trên diễn đàn.
### Nền tảng
 
- [**Hyprland**](https://hypr.land): compositor, cấu hình bằng Lua. Kèm `hypridle` và `hyprlock`.
- [**Quickshell**](https://quickshell.outfoxxed.me) của outfoxxed: toàn bộ CyberShell chạy trên nó, dùng các module Wayland, Hyprland, Io, SystemTray, Notifications, Mpris, Pam và Widgets.
- **Qt 6 / QML** và `qt6-shadertools` (`qsb`) để biên dịch shader GLSL.
### Công cụ đang dùng
 
| Việc | Công cụ |
| :--- | :--- |
| Hình nền ảnh và video | `awww` (trước đây là `swww`), [`mpvpaper`](https://github.com/GhostNaN/mpvpaper), `mpv`, `ffmpeg`, ImageMagick |
| Chụp màn hình, clipboard, màu | `grim`, `wl-clipboard`, [`cliphist`](https://github.com/sentriz/cliphist), [`hyprpicker`](https://github.com/hyprwm/hyprpicker) |
| Mạng, âm thanh, độ sáng | NetworkManager (`nmcli`), `bluez` (`bluetoothctl`), PipeWire / WirePlumber (`wpctl`), `playerctl`, [`brightnessctl`](https://github.com/Hummer12007/brightnessctl) |
| Thông báo, xử lý dữ liệu | `libnotify` (`notify-send`), `jq` |
| Pin laptop | TLP |
| Terminal và prompt | [Kitty](https://sw.kovidgoyal.net/kitty), Zsh, [Starship](https://starship.rs) |
 
### Font, icon, con trỏ
 
- [**Material Symbols Rounded**](https://github.com/google/material-design-icons) của Google: toàn bộ icon trong shell.
- **Inter** và **JetBrains Mono Nerd Font**: font giao diện và terminal.
- [**Orbitron**](https://github.com/theleagueof/orbitron): font chữ trên banner (giấy phép SIL OFL).
- [**Bibata**](https://github.com/ful1e5/Bibata_Cursor): bộ con trỏ chuột.
