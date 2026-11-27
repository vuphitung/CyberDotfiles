# CyberDotfiles

Bộ dotfiles Arch Linux + Hyprland, giao diện viết bằng Quickshell (Qt 6 / QML). Tên cái shell là **CyberShell**, kiểu giao diện mình gọi là **Liquid Frame**: một khung viền bao quanh màn hình, mọi thanh và ngăn kéo mọc ra từ mép khung đó.

Mình làm cái này vì chán cảnh ghép `waybar` + `rofi` + `swaync` + `wlogout` + `hyprlock` + `slurp` lại với nhau. Mỗi cái một cấu hình, một kiểu giao diện, và chạy chung trên laptop cũ thì hơi nặng. Nên mình gom hết vào **một tiến trình Quickshell duy nhất**: thanh trạng thái, launcher, thông báo, power menu, chọn hình nền, màn hình khóa, chụp màn hình.

Máy mình dùng để viết và thử là Dell Latitude E7470 đời 2016, chỉ có iGPU, nên mọi thứ đều được chỉnh để chạy ổn trên máy yếu.

[![Demo](docs/previews/demo-thumb.jpg)](docs/demo.mp4)

*Bấm vào ảnh để xem video demo (khoảng 80 giây).*

## Ảnh chụp

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/previews/preview-desktop.jpg" alt="Liquid Frame và TopHub" />
      <br /><sub>Liquid Frame (giao diện sáng Warm Ivory) và TopHub</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/previews/preview-wallfx.jpg" alt="Trình chọn hình nền" />
      <br /><sub>Trình chọn hình nền kèm hiệu ứng chuyển cảnh GPU</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/previews/preview-lockscreen.jpg" alt="Màn hình khóa" />
      <br /><sub>Màn hình khóa FRACTURE</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/previews/preview-screenshot.jpg" alt="Chụp màn hình" />
      <br /><sub>Chụp màn hình ANAMORPHIC CINEMA</sub>
    </td>
  </tr>
</table>

## Máy thử nghiệm

| | |
| :--- | :--- |
| Máy | Dell Latitude E7470 (2016) |
| CPU | Intel Core i7-6600U (2 nhân / 4 luồng) |
| GPU | Intel HD Graphics 520, không có card rời |
| Màn hình | 14" 2560x1440 @ 60Hz, chạy `scale = 1.25` |
| RAM | 8 GB |

## Có gì trong này

- **Liquid Frame và 2 giao diện:** viền khung 8px bo góc lõm, đổi giữa Midnight Sakura (tối) và Warm Ivory (sáng) bằng `Super + Shift + T`.
- **TopHub** (`Super + D`): 4 tab gồm Dashboard (lịch, nhiệt độ, CPU/RAM/ổ đĩa, nhạc đang phát), Media, Performance và Workspaces.
- **Thanh trái và flyout:** Wi-Fi (`nmcli`), Bluetooth (`bluetoothctl`), 3 chế độ pin, khay hệ thống. Các cụm này co giãn tại chỗ thay vì mở ra cửa sổ mới.
- **App Launcher** (`Super + Space`): tìm app, lọc theo danh mục, điều khiển bằng bàn phím, có app ghim.
- **Chọn hình nền** (`Super + W`): hỗ trợ ảnh tĩnh và video nền, có 6 shader GLSL cho hiệu ứng chuyển cảnh.
- **Màn hình khóa FRACTURE:** dùng `WlSessionLock` và PAM, lấy luôn hình nền hiện tại làm nền, nối với `hypridle` để tự khóa.
- **Chụp màn hình ANAMORPHIC CINEMA** (`Super + Shift + S`): chọn vùng bằng giao diện kiểu màn hình máy quay, lưu PNG bằng `grim` và tự copy vào clipboard.
- **Tiện ích:** lịch sử clipboard (`cliphist`), bảng tra phím tắt đọc thẳng từ `hyprctl binds -j`, chọn màu (`hyprpicker`).

## Mấy chỗ mình đã tối ưu cho máy yếu

- Các ngăn kéo dùng `Loader`, chỉ dựng khi mở và dỡ hẳn khi đóng, nên lúc không dùng gần như không tốn RAM.
- Số liệu CPU/RAM/uptime đọc trực tiếp từ `/proc` bằng `FileView`, không gọi tiến trình ngoài. Cảm biến nhiệt `hwmon` chỉ quét một lần.
- Hiệu ứng chuyển hình nền chạy hoàn toàn trên GPU, mỗi pixel chỉ lấy mẫu 2 đến 4 texture.
- Video nền chạy bằng `mpvpaper` với VA-API, đổi video qua IPC nên không phải khởi động lại. Nó tự tạm dừng khi có cửa sổ che và tự thoát sau 12 giây không dùng.
- Cấu hình chung để tự nhận màn hình (`preferred, auto, 1.0`), thông số màn hình riêng của mình nằm trong `config/hypr/user.lua`.

## Công nghệ

| | |
| :--- | :--- |
| Hệ điều hành, compositor | Arch Linux, Hyprland 0.57+ (cấu hình bằng Lua) |
| Shell | Quickshell (Qt 6 / QML, `WlSessionLock`, `PamContext`, `Mpris`, `SystemTray`) |
| Hình nền | `awww` (ảnh), `mpvpaper` + VA-API (video), GLSL 440 biên dịch bằng `qsb` |
| Tiện ích | `grim`, `wl-clipboard`, `cliphist`, `hyprpicker`, `libnotify` |
| Terminal | Kitty, Zsh, Starship |
| Mạng, âm thanh, nguồn | NetworkManager, bluez, PipeWire/WirePlumber, `brightnessctl`, TLP (tùy chọn) |

## Cài đặt

Cần Arch Linux (hoặc distro nền Arch) có sẵn `git` và `base-devel`. Nên có `yay` hoặc `paru` để script tự cài các gói AUR (`quickshell`, `awww`, `mpvpaper`, `ttf-material-symbols-variable`, `bibata-cursor-theme`).

```bash
git clone https://github.com/vuphitung/CyberDotfiles.git ~/CyberDotfiles
cd ~/CyberDotfiles
chmod +x install.sh
./install.sh
```

`install.sh` sẽ:

1. Sao lưu cấu hình cũ vào `~/.dotfiles_backup/<thời gian>`.
2. Cài các gói cần thiết từ repo chính thức và AUR.
3. Tạo symlink cho `hypr`, `quickshell`, `kitty`, `nano`, `starship`, `chrome-flags.conf`.
4. Biên dịch shader (`wall_transition.frag.qsb`), tạo thư mục `~/Pictures/{Wallpapers,Screenshots}` và chạy `scripts/check_health.py` để kiểm tra.

Nếu đang ở sẵn trong Hyprland, chạy thêm để áp dụng ngay:

```bash
hyprctl reload
bash ~/CyberDotfiles/scripts/cybershell-launch.sh --restart
pkill -x hypridle 2>/dev/null || true; nohup hypridle >/dev/null 2>&1 &
```

### Chỉnh màn hình

Mặc định cấu hình tự nhận màn hình. Nếu dùng màn hình độ phân giải cao (như máy mình, 2560x1440 cần `scale = 1.25`), mở `config/hypr/user.lua`, bỏ comment dòng `hl.monitor(...)`, sửa thông số rồi chạy `hyprctl reload`.

### Hình nền

Repo không kèm hình nền để tránh vấn đề bản quyền. Bạn bỏ ảnh hoặc video `.mp4`/`.webm` vào `~/Pictures/Wallpapers` rồi bấm `Super + W`.

## Phím tắt

| Phím | Chức năng |
| :--- | :--- |
| `Super + Q` | Mở Kitty |
| `Super + Space` / `Alt + A` | App Launcher |
| `Super + W` / `Alt + W` | Chọn hình nền và video nền |
| `Super + Shift + S` | Chụp vùng màn hình |
| `Super + Shift + V` | Lịch sử clipboard |
| `Super + Shift + C` | Chọn màu, copy mã Hex |
| `Super + F1` / `Super + /` | Bảng tra phím tắt |
| `Super + D` | TopHub |
| `Super + L` | Power menu (khóa, ngủ, đăng xuất, khởi động lại, tắt máy) |
| `Super + N` / `Super + I` | Trung tâm thông báo |
| `Super + Shift + T` | Đổi giao diện tối / sáng |
| `Super + Shift + B` | Đổi chế độ nguồn (Eco, Balanced, Full) |
| `Super + 1..10` | Chuyển workspace (cũng click hoặc cuộn chuột được trên thanh trái) |

## Cấu trúc thư mục

```text
CyberDotfiles/
├── install.sh                    # cài đặt tự động, có sao lưu
├── config/
│   ├── hypr/                     # Hyprland (Lua): modules/, cybershell-perf.lua, user.lua, hypridle, hyprlock
│   ├── quickshell/               # CyberShell: shell.qml, core/, components/, services/, surfaces/, shaders/
│   ├── kitty/
│   ├── chrome/                   # cờ Wayland cho Chrome/Chromium
│   └── nano/
├── scripts/
│   ├── startup.sh                # khởi động phiên Hyprland và CyberShell
│   ├── cybershell-launch.sh      # chạy / chạy lại CyberShell
│   ├── cybershell-wallpaper.sh   # quét hình nền, tạo thumbnail, biên dịch shader
│   ├── cybershell-power.sh       # 3 chế độ nguồn
│   ├── screenshot.sh
│   └── check_health.py           # kiểm tra sau khi cài
├── shell/                        # alias Zsh, prompt Starship
├── system/tlp/                   # cấu hình TLP tham khảo (tùy chọn)
└── docs/                         # ảnh và video demo
```

## Hạn chế hiện tại

- `cybershell-perf.lua` tắt `blur` và `shadow` của Hyprland để máy yếu không giật và không nóng. Máy có GPU mạnh hơn thì bật lại trong `config/hypr/user.lua`.
- Chưa có thanh OSD khi bấm phím âm lượng / độ sáng, và chưa có nút chống tắt màn hình (idle inhibitor). Hai cái này sẽ làm ở bản sau.
- Chỉ test trên Arch với Hyprland 0.57+. Các distro khác chưa thử.

## Nguồn cảm hứng

Code QML, Lua, GLSL và Bash trong repo là mình tự viết, nhưng ý tưởng thì có tham khảo từ:

- [diegoMalagrida/pocket-dots](https://github.com/diegoMalagrida/pocket-dots): cách dùng `SpringAnimation`, ngăn kéo mở ra từ mép thanh và chuyển động lệch nhịp (`stagger`).
- Caelestia và cộng đồng Quickshell: ngôn ngữ khung viền Liquid Frame.
- [GL Transitions](https://github.com/gl-transitions/gl-transitions): ý tưởng toán học cho các hiệu ứng chuyển cảnh (LuminanceMelt, FilmBurn, Dreamy, Morph).
- Hyprland và r/unixporn.
