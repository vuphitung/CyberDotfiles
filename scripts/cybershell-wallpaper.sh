#!/usr/bin/env bash
# CyberShell — Seamless Static + Live Video Wallpaper Engine (v6)
# - Auto-extracts BOTH 480x270 thumbnail AND 1280x720 poster for videos so GPU Shader transitions
#   work seamlessly across ALL 4 combinations: Image<->Image, Image->Video, Video->Video, Video->Image!
# - Ultra-cool mpvpaper VA-API flags + Apple Zero-RAM Sleep after 12s of app usage.

set -euo pipefail

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/cybershell"
THUMB_DIR="$CACHE_DIR/wallthumbs"
POSTER_DIR="$CACHE_DIR/wallposters"
CUR_FILE="$CACHE_DIR/current_wallpaper"
MPV_SOCK="/tmp/cybershell-mpv.sock"
mkdir -p "$CACHE_DIR" "$THUMB_DIR" "$POSTER_DIR"

count_media() {
    local dir="$1"
    find "$dir" -maxdepth 2 \
        \( -iname 'screenshots' -o -iname 'screenshot' -o -iname 'captures' -o -iname 'camera' -o -iname 'thumbnails' -o -iname '.cache' \) -prune \
        -o -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' \) -print 2>/dev/null | wc -l
}

detect_wall_dir() {
    if [[ -n "${CYBERSHELL_WALLPAPER_DIR:-}" && -d "${CYBERSHELL_WALLPAPER_DIR}" ]]; then
        printf '%s\n' "$CYBERSHELL_WALLPAPER_DIR"
        return 0
    fi

    local picker
    for picker in \
        "$HOME/CyberDotfiles/scripts/wall-picker.sh" \
        "$HOME/.local/bin/wall-picker.sh" \
        "$HOME/.config/hypr/scripts/wall-picker.sh" \
        "$HOME/scripts/wall-picker.sh"; do
        if [[ -r "$picker" ]]; then
            local found
            found=$(grep -Eo '(WALL_?DIR|WALLPAPER_?DIR|DIR)=["'\'']?[^"'\'' ;]+' "$picker" 2>/dev/null | head -n1 | cut -d= -f2- | tr -d "\"'" | sed "s|\\\$HOME|$HOME|g; s|^~|$HOME|") || true
            if [[ -n "$found" && -d "$found" && "$found" != "$HOME/Pictures" ]]; then
                printf '%s\n' "$found"
                return 0
            fi
        fi
    done

    local best_dir="" best_count=0 d c
    local -a candidates=(
        "$HOME/Pictures/Wallpapers"
        "$HOME/Pictures/wallpapers"
        "$HOME/Pictures/Wallpaper"
        "$HOME/Pictures/wallpaper"
        "$HOME/Wallpapers"
        "$HOME/wallpapers"
        "$HOME/CyberDotfiles/wallpapers"
        "$HOME/CyberDotfiles/assets/wallpapers"
        "$HOME/.config/hypr/wallpapers"
        "$HOME/Images/Wallpapers"
    )
    while IFS= read -r extra; do
        [[ -n "$extra" ]] && candidates+=("$extra")
    done < <(find "$HOME/Pictures" "$HOME/CyberDotfiles" -maxdepth 2 -type d -iname '*wall*' 2>/dev/null || true)

    for d in "${candidates[@]}"; do
        if [[ -d "$d" ]]; then
            c=$(count_media "$d")
            if (( c > best_count )); then
                best_count=$c
                best_dir="$d"
            fi
        fi
    done

    if [[ -n "$best_dir" && $best_count -gt 0 ]]; then
        printf '%s\n' "$best_dir"
        return 0
    fi

    printf '%s\n' "$HOME/Pictures"
}

detect_current_wallpaper() {
    local cur=""
    if [[ -r "$CUR_FILE" ]]; then
        cur=$(head -n1 "$CUR_FILE" 2>/dev/null || true)
    fi
    if [[ -z "$cur" ]]; then
        if command -v swww >/dev/null 2>&1 && pgrep -x swww-daemon >/dev/null 2>&1; then
            cur=$(swww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1) || true
        elif command -v awww >/dev/null 2>&1 && pgrep -x awww-daemon >/dev/null 2>&1; then
            cur=$(awww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1) || true
        fi
    fi
    printf '%s' "$cur"
}

is_video_file() {
    local low="${1,,}"
    [[ "$low" == *.mp4 || "$low" == *.webm || "$low" == *.mkv ]]
}

mpv_ipc() {
    local json="$1"
    [[ -S "$MPV_SOCK" ]] || return 0
    python3 - "$MPV_SOCK" "$json" <<'PY' >/dev/null 2>&1 || true
import socket, sys
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(0.25)
s.connect(sys.argv[1])
s.sendall((sys.argv[2] + "\n").encode("utf-8"))
s.close()
PY
}

stop_video_wallpaper() {
    if pgrep -x mpvpaper >/dev/null 2>&1; then
        pkill -x mpvpaper >/dev/null 2>&1 || true
        rm -f "$MPV_SOCK"
    fi
}

set_static_backend_instant() {
    local img="$1"
    if command -v awww >/dev/null 2>&1; then
        pgrep -x awww-daemon >/dev/null 2>&1 || (nohup awww-daemon >/dev/null 2>&1 & sleep 0.25)
        awww img "$img" --transition-type none >/dev/null 2>&1 &
    elif command -v swww >/dev/null 2>&1; then
        pgrep -x swww-daemon >/dev/null 2>&1 || (nohup swww-daemon >/dev/null 2>&1 & sleep 0.25)
        swww img "$img" --transition-type none >/dev/null 2>&1 &
    elif command -v hyprctl >/dev/null 2>&1 && pgrep -x hyprpaper >/dev/null 2>&1; then
        hyprctl hyprpaper preload "$img" >/dev/null 2>&1 || true
        hyprctl hyprpaper wallpaper ",$img" >/dev/null 2>&1 || true
        hyprctl hyprpaper unload unused >/dev/null 2>&1 || true
    elif command -v swaybg >/dev/null 2>&1; then
        pkill -x swaybg >/dev/null 2>&1 || true
        nohup swaybg -i "$img" -m fill >/dev/null 2>&1 &
    fi
}

ensure_video_poster() {
    local vid="$1"
    local key poster
    key=$(printf '%s' "$vid" | md5sum | awk '{print $1}')
    poster="$POSTER_DIR/${key}.jpg"
    if [[ ! -f "$poster" || "$vid" -nt "$poster" ]]; then
        if command -v ffmpeg >/dev/null 2>&1; then
            ffmpeg -nostdin -loglevel error -threads 1 -ss 00:00:00.5 -y -i "$vid" -vframes 1 \
                -vf "scale='min(2560,iw)':'min(1440,ih)':force_original_aspect_ratio=decrease" \
                -q:v 3 "$poster.tmp.jpg" 2>/dev/null && mv -f "$poster.tmp.jpg" "$poster" || rm -f "$poster.tmp.jpg"
        fi
    fi
    [[ -f "$poster" ]] && printf '%s' "$poster"
}

start_video_wallpaper() {
    local vid="$1"
    if ! command -v mpvpaper >/dev/null 2>&1; then
        if command -v notify-send >/dev/null 2>&1; then
            notify-send -u normal "CyberShell Live Wallpaper" "Chưa cài mpvpaper. Cài bằng: yay -S mpvpaper (hoặc paru -S mpvpaper)"
        fi
        echo "MISSING_MPVPAPER" >&2
        exit 4
    fi

    # Fast path: hot-swap Video -> Video in ~30ms via mpv IPC (zero pkill / zero VA-API cold boot!)
    if pgrep -x mpvpaper >/dev/null 2>&1 && [[ -S "$MPV_SOCK" ]]; then
        if python3 - "$MPV_SOCK" "$vid" <<'PYEOF' >/dev/null 2>&1
import json, socket, sys
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(0.35)
s.connect(sys.argv[1])
s.sendall((json.dumps({"command": ["loadfile", sys.argv[2], "replace"]}) + "\n").encode("utf-8"))
s.sendall((json.dumps({"command": ["set_property", "pause", False]}) + "\n").encode("utf-8"))
s.close()
PYEOF
        then
            (
                poster=$(ensure_video_poster "$vid")
                [[ -n "$poster" && -f "$poster" ]] && set_static_backend_instant "$poster"
            ) >/dev/null 2>&1 &
            echo "OK-VIDEO-HOTSWAP:$vid"
            return 0
        fi
    fi

    # Cold-boot path: start mpvpaper FIRST (maximum head-start during GPU shader), update poster in background
    stop_video_wallpaper
    # Ultra-cool Intel HD 520 VA-API flags: zero-copy GPU, 8MiB buffer, framedrop=vo, no Lua/OSD bloat
    nohup mpvpaper -o "no-config load-scripts=no ytdl=no osc=no osd-level=0 no-sub no-audio cache=no demuxer-max-bytes=8MiB demuxer-max-back-bytes=2MiB loop-file=inf hwdec=vaapi,auto-safe framedrop=vo profile=fast scale=bilinear dscale=bilinear cscale=bilinear dither=no deband=no interpolation=no panscan=1.0 input-ipc-server=$MPV_SOCK" "*" "$vid" >/dev/null 2>&1 &
    (
        poster=$(ensure_video_poster "$vid")
        [[ -n "$poster" && -f "$poster" ]] && set_static_backend_instant "$poster"
    ) >/dev/null 2>&1 &
    echo "OK-VIDEO:$vid"
}

cmd_list() {
    local wall_dir="${1:-}"
    if [[ -z "$wall_dir" || ! -d "$wall_dir" ]]; then
        wall_dir=$(detect_wall_dir)
    fi
    local cur
    cur=$(detect_current_wallpaper)

    python3 - "$wall_dir" "$THUMB_DIR" "$POSTER_DIR" "$cur" <<'PY'
import hashlib, os, shutil, subprocess, sys

wall_dir, thumb_dir, poster_dir, cur = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
img_exts = {".jpg", ".jpeg", ".png", ".webp"}
vid_exts = {".mp4", ".webm", ".mkv"}
skip_dirs = {"screenshots", "screenshot", "captures", "camera", "thumbnails", ".thumbnails", ".cache", "avatars", "icons"}
ffmpeg_bin = shutil.which("ffmpeg")
items = []

for root, dirs, files in os.walk(wall_dir):
    dirs[:] = [d for d in dirs if d.lower() not in skip_dirs and not d.startswith(".")]
    rel = os.path.relpath(root, wall_dir)
    depth = 0 if rel == "." else rel.count(os.sep) + 1
    if depth >= 2:
        dirs[:] = []
    for name in files:
        if name.startswith("."):
            continue
        ext = os.path.splitext(name)[1].lower()
        if ext in img_exts:
            kind = "image"
        elif ext in vid_exts:
            kind = "video"
        else:
            continue
        full = os.path.join(root, name)
        try:
            sz = os.stat(full).st_size
        except OSError:
            continue
        sz_str = f"{sz / (1024 * 1024):.1f} MB" if sz >= 1024 * 1024 else f"{max(1, sz // 1024)} KB"
        key = hashlib.md5(full.encode("utf-8", errors="surrogateescape")).hexdigest()
        thumb = os.path.join(thumb_dir, f"{key}.jpg")
        poster = os.path.join(poster_dir, f"{key}.jpg")

        if kind == "video" and ffmpeg_bin:
            mtime = os.path.getmtime(full)
            if not os.path.isfile(thumb) or mtime > os.path.getmtime(thumb):
                tmp = thumb + ".tmp.jpg"
                try:
                    subprocess.run(
                        [ffmpeg_bin, "-nostdin", "-loglevel", "error", "-threads", "1", "-ss", "00:00:00.5",
                         "-y", "-i", full, "-vframes", "1",
                         "-vf", "scale=480:270:force_original_aspect_ratio=increase,crop=480:270",
                         "-q:v", "4", tmp],
                        timeout=4, check=False
                    )
                    if os.path.isfile(tmp):
                        os.replace(tmp, thumb)
                except Exception:
                    if os.path.exists(tmp):
                        os.remove(tmp)
            if not os.path.isfile(poster) or mtime > os.path.getmtime(poster):
                tmp = poster + ".tmp.jpg"
                try:
                    subprocess.run(
                        [ffmpeg_bin, "-nostdin", "-loglevel", "error", "-threads", "1", "-ss", "00:00:00.5",
                         "-y", "-i", full, "-vframes", "1",
                         "-vf", "scale='min(2560,iw)':'min(1440,ih)':force_original_aspect_ratio=decrease",
                         "-q:v", "3", tmp],
                        timeout=4, check=False
                    )
                    if os.path.isfile(tmp):
                        os.replace(tmp, poster)
                except Exception:
                    if os.path.exists(tmp):
                        os.remove(tmp)

        thumb_out = thumb if os.path.isfile(thumb) else ""
        poster_out = poster if (kind == "video" and os.path.isfile(poster)) else (thumb_out if kind == "video" else full)
        items.append((0 if kind == "video" else 1, name.lower(), name, full, thumb_out, sz_str, ext.lstrip(".").upper(), kind, poster_out))

items.sort(key=lambda x: (x[0], x[1]))
print(f"META\t{wall_dir}\t{cur}\t{len(items)}")
for _, _, name, full, thumb_out, sz_str, ext_up, kind, poster_out in items:
    print(f"ITEM\t{name}\t{full}\t{thumb_out}\t{sz_str}\t{ext_up}\t{kind}\t{poster_out}")
PY
}

cmd_warm() {
    local wall_dir="${1:-}"
    if [[ -z "$wall_dir" || ! -d "$wall_dir" ]]; then
        wall_dir=$(detect_wall_dir)
    fi

    export MAGICK_THREAD_LIMIT=1
    export OMP_NUM_THREADS=1
    renice -n 19 $$ >/dev/null 2>&1 || true

    local total=0 built=0 skipped=0
    while IFS= read -r -d '' f; do
        total=$((total + 1))
        local key thumb
        key=$(printf '%s' "$f" | md5sum | awk '{print $1}')
        thumb="$THUMB_DIR/${key}.jpg"
        if [[ -f "$thumb" && "$thumb" -nt "$f" ]]; then
            skipped=$((skipped + 1))
            continue
        fi
        if is_video_file "$f"; then
            ensure_video_poster "$f" >/dev/null || true
            if command -v ffmpeg >/dev/null 2>&1; then
                ffmpeg -nostdin -loglevel error -threads 1 -ss 00:00:00.5 -y -i "$f" -vframes 1 \
                    -vf "scale=480:270:force_original_aspect_ratio=increase,crop=480:270" \
                    -q:v 4 "$thumb.tmp.jpg" 2>/dev/null && mv -f "$thumb.tmp.jpg" "$thumb" && built=$((built + 1)) || rm -f "$thumb.tmp.jpg"
            fi
        elif command -v ffmpeg >/dev/null 2>&1; then
            ffmpeg -nostdin -loglevel error -threads 1 -y -i "$f" \
                -vf "scale=480:270:force_original_aspect_ratio=increase,crop=480:270" \
                -q:v 4 "$thumb.tmp.jpg" 2>/dev/null && mv -f "$thumb.tmp.jpg" "$thumb" && built=$((built + 1)) || rm -f "$thumb.tmp.jpg"
        elif command -v magick >/dev/null 2>&1; then
            magick -limit thread 1 "$f[0]" -auto-orient -thumbnail '480x270^' -gravity center -extent 480x270 -strip -quality 82 \
                "$thumb.tmp.jpg" 2>/dev/null && mv -f "$thumb.tmp.jpg" "$thumb" && built=$((built + 1)) || rm -f "$thumb.tmp.jpg"
        elif command -v convert >/dev/null 2>&1; then
            convert -limit thread 1 "$f[0]" -auto-orient -thumbnail '480x270^' -gravity center -extent 480x270 -strip -quality 82 \
                "$thumb.tmp.jpg" 2>/dev/null && mv -f "$thumb.tmp.jpg" "$thumb" && built=$((built + 1)) || rm -f "$thumb.tmp.jpg"
        fi
    done < <(find "$wall_dir" -maxdepth 2 \
        \( -iname 'screenshots' -o -iname 'screenshot' -o -iname 'captures' -o -iname 'camera' -o -iname 'thumbnails' -o -iname '.cache' \) -prune \
        -o -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' \) -print0 2>/dev/null)

    printf 'OK: Thumbnail cache (%s): %d tệp · tạo mới %d · đã có sẵn %d\n' "$wall_dir" "$total" "$built" "$skipped"
}

cmd_apply_instant() {
    local img="${1:-}"
    if [[ -z "$img" || ! -f "$img" ]]; then
        echo "ERROR: File not found: $img" >&2
        exit 1
    fi
    printf '%s\n' "$img" > "$CUR_FILE"

    if is_video_file "$img"; then
        start_video_wallpaper "$img"
        return 0
    fi

    stop_video_wallpaper
    set_static_backend_instant "$img"
    echo "OK-INSTANT:$img"
}

cmd_apply() {
    cmd_apply_instant "${1:-}"
}

cmd_video_pause() {
    [[ -S "$MPV_SOCK" ]] || return 0
    mpv_ipc '{"command":["set_property","speed",0.45]}'
    sleep 0.14
    mpv_ipc '{"command":["set_property","pause",true]}'
    mpv_ipc '{"command":["set_property","speed",1.0]}'
}

cmd_video_sleep() {
    stop_video_wallpaper
}

cmd_video_wake() {
    local vid="${1:-}"
    if [[ -S "$MPV_SOCK" ]] && pgrep -x mpvpaper >/dev/null 2>&1; then
        mpv_ipc '{"command":["set_property","speed",1.0]}'
        mpv_ipc '{"command":["set_property","pause",false]}'
    elif [[ -n "$vid" && -f "$vid" ]]; then
        start_video_wallpaper "$vid"
    fi
}

cmd_optimize_video() {
    local src="${1:-}"
    if [[ -z "$src" || ! -f "$src" ]]; then
        echo "Usage: $0 optimize-video <input_video>" >&2
        exit 1
    fi
    local wall_dir
    wall_dir=$(detect_wall_dir)
    local base
    base=$(basename "$src")
    base="${base%.*}"
    local out="$wall_dir/${base}-hd520.mp4"
    echo "Đang chuyển đổi sang H.264 1080p@30fps tối ưu cho Intel HD 520..."
    ffmpeg -nostdin -y -i "$src" -an -c:v libx264 -profile:v high -level 4.1 -pix_fmt yuv420p \
        -vf "scale='min(1920,iw)':'min(1080,ih)':force_original_aspect_ratio=decrease,fps=30" \
        -crf 22 -preset fast -movflags +faststart "$out"
    echo "OK: Đã lưu video tối ưu tại $out"
    cmd_warm "$wall_dir"
}

cmd_restore() {
    local cur=""
    if [[ -r "$CUR_FILE" ]]; then
        cur=$(head -n1 "$CUR_FILE" 2>/dev/null || true)
    fi
    if [[ -n "$cur" && -f "$cur" ]]; then
        cmd_apply_instant "$cur"
        return 0
    fi
    # Fallback: first image in detected wallpaper dir
    local wdir first
    wdir=$(detect_wall_dir)
    first=$(find "$wdir" -maxdepth 2         \( -iname 'screenshots' -o -iname 'screenshot' -o -iname 'captures' -o -iname '.cache' \) -prune         -o -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print 2>/dev/null | LC_ALL=C sort | head -n1 || true)
    if [[ -n "$first" && -f "$first" ]]; then
        cmd_apply_instant "$first"
    fi
}

cmd_compile_shader() {
    local shader_dir="$HOME/CyberDotfiles/config/quickshell/shaders"
    local src="$shader_dir/wall_transition.frag"
    local out="$shader_dir/wall_transition.frag.qsb"
    local qsb_bin=""
    for b in /usr/lib/qt6/bin/qsb qsb qsb-qt6; do
        if command -v "$b" >/dev/null 2>&1; then
            qsb_bin="$b"
            break
        fi
    done
    if [[ -z "$qsb_bin" ]]; then
        echo "MISSING_QSB: Cai goi qt6-shadertools bang lenh: sudo pacman -S --needed qt6-shadertools" >&2
        exit 3
    fi
    "$qsb_bin" --glsl "100es,120,150" --hlsl 50 --msl 12 -o "$out" "$src"
    echo "OK: Da bien dich GPU shader -> $out"
}

case "${1:-list}" in
    list)           cmd_list "${2:-}" ;;
    warm)           cmd_warm "${2:-}" ;;
    apply)          cmd_apply "${2:-}" ;;
    apply-instant)  cmd_apply_instant "${2:-}" ;;
    restore)        cmd_restore ;;
    video-pause)    cmd_video_pause ;;
    video-sleep)    cmd_video_sleep ;;
    video-wake)     cmd_video_wake "${2:-}" ;;
    optimize-video) cmd_optimize_video "${2:-}" ;;
    compile-shader) cmd_compile_shader ;;
    *)              echo "Usage: $0 {list|warm|apply|apply-instant|video-pause|video-sleep|video-wake|optimize-video|compile-shader}" >&2; exit 1 ;;
esac
