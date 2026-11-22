#!/usr/bin/env bash
# Dynamic wallpaper + Matugen color pipeline (Static images, Animated GIF/WebP, and Videos)
# Usage:
#   wallpaper-theme.sh                       -> Rofi visual picker from ~/Pictures/Wallpapers
#   wallpaper-theme.sh /path/to/media        -> Apply specific image, GIF, or video
#   wallpaper-theme.sh --random              -> Pick random wallpaper
#   wallpaper-theme.sh --mode light|dark     -> Set Material You mode (default: dark)
#   wallpaper-theme.sh --scheme <scheme>     -> Set Matugen scheme (default: scheme-tonal-spot)

set -euo pipefail

WALLPAPER_DIR="${HOME}/Pictures/Wallpapers"
CACHE_DIR="${HOME}/.cache"
THUMB_DIR="${CACHE_DIR}/wallpaper-thumbs"
CURRENT_WALL_FILE="${CACHE_DIR}/current_wallpaper"
CURRENT_WALL_LINK="${CACHE_DIR}/current_wallpaper.img"
CURRENT_FRAME_PNG="${CACHE_DIR}/current_wallpaper_frame.png"

MODE="auto"
SCHEME="scheme-tonal-spot"
RANDOM_PICK=false
WALLPAPER=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --mode|-m)
            MODE="${2:-dark}"
            shift 2
            ;;
        --scheme|-t)
            SCHEME="${2:-scheme-tonal-spot}"
            shift 2
            ;;
        --random|-r)
            RANDOM_PICK=true
            shift
            ;;
        --help|-h)
            sed -n '2,8p' "$0"
            exit 0
            ;;
        *)
            WALLPAPER="$1"
            shift
            ;;
    esac
done

mkdir -p "$WALLPAPER_DIR" "$CACHE_DIR" "$THUMB_DIR"

# Helper: find all supported wallpaper files (images, animated gif/webp, videos)
list_wallpapers() {
    find "$WALLPAPER_DIR" -maxdepth 2 -type f \( \
        -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \
        -o -iname '*.gif' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' \
    \) | sort
}

# Helper: return a Rofi-compatible icon path (extracts & caches PNG thumb for gif/video)
get_rofi_thumb() {
    local file="$1"
    local ext="${file##*.}"
    ext="${ext,,}"

    case "$ext" in
        gif|mp4|webm|mkv)
            local hash
            hash="$(printf '%s' "$file" | md5sum | awk '{print $1}')"
            local thumb="${THUMB_DIR}/${hash}.png"
            if [[ ! -f "$thumb" ]]; then
                ffmpeg -y -loglevel error -i "$file" -vframes 1 -vf "scale=320:-1" "$thumb" </dev/null || true
            fi
            if [[ -f "$thumb" ]]; then
                printf '%s' "$thumb"
            else
                printf '%s' "$file"
            fi
            ;;
        *)
            printf '%s' "$file"
            ;;
    esac
}

# 1. Resolve wallpaper path
if [[ "$RANDOM_PICK" == true ]]; then
    WALLPAPER="$(list_wallpapers | shuf -n 1)"
elif [[ -z "$WALLPAPER" ]]; then
    CHOICE="$(
        list_wallpapers | while IFS= read -r media; do
            icon="$(get_rofi_thumb "$media")"
            printf '%s\0icon\x1f%s\n' "$(basename "$media")" "$icon"
        done | rofi -dmenu -i -show-icons -p "Wallpaper"
    )"
    [[ -z "$CHOICE" ]] && exit 0
    WALLPAPER="$(find "$WALLPAPER_DIR" -maxdepth 2 -type f -name "$CHOICE" | head -n 1)"
fi

if [[ -z "$WALLPAPER" || ! -f "$WALLPAPER" ]]; then
    echo "Error: Wallpaper not found: $WALLPAPER" >&2
    exit 1
fi

WALLPAPER="$(realpath "$WALLPAPER")"

# If selected from Matuwall's animated proxy cache (~/.cache/matuwall-proxies/<orig>.png),
# resolve back to the actual animated file (.gif, .mp4, .webm, .mkv) in ~/Pictures/Wallpapers
if [[ "$WALLPAPER" == "${CACHE_DIR}/matuwall-proxies/"*.png ]]; then
    ORIG_NAME="$(basename "$WALLPAPER" .png)"
    if [[ -f "${WALLPAPER_DIR}/${ORIG_NAME}" ]]; then
        WALLPAPER="$(realpath "${WALLPAPER_DIR}/${ORIG_NAME}")"
    fi
fi

EXT="${WALLPAPER##*.}"
EXT="${EXT,,}"

# 2. Prepare static frame for Matugen & Hyprlock if source is GIF or Video
COLOR_SOURCE="$WALLPAPER"
case "$EXT" in
    gif|mp4|webm|mkv)
        ffmpeg -y -loglevel error -i "$WALLPAPER" -vframes 1 "$CURRENT_FRAME_PNG" </dev/null
        COLOR_SOURCE="$CURRENT_FRAME_PNG"
        ;;
esac

# Persist current wallpaper reference (useful for autostart, hyprlock & scripts)
printf '%s\n' "$WALLPAPER" > "$CURRENT_WALL_FILE"
ln -sfn "$COLOR_SOURCE" "$CURRENT_WALL_LINK"

# 3. Apply wallpaper (mpvpaper for videos, awww for static & animated GIF/WebP)
case "$EXT" in
    mp4|webm|mkv)
        pkill -x mpvpaper >/dev/null 2>&1 || true
        mpvpaper -f -p -o "no-audio loop --panscan=1.0" '*' "$WALLPAPER" >/dev/null 2>&1
        ;;
    *)
        # Stop mpvpaper if a video was previously active so it doesn't cover awww
        pkill -x mpvpaper >/dev/null 2>&1 || true
        if ! pgrep -x awww-daemon >/dev/null 2>&1; then
            awww-daemon >/dev/null 2>&1 &
        fi
        # Wait up to 3s for awww-daemon socket to be ready (prevents cold-boot race)
        for _ in $(seq 1 30); do
            awww query >/dev/null 2>&1 && break
            sleep 0.1
        done
        awww img "$WALLPAPER" \
            --transition-type grow \
            --transition-pos 0.5,0.5 \
            --transition-step 90 \
            --transition-fps 60 \
            --transition-duration 1
        ;;
esac

# 4. Auto-detect light vs dark mode from wallpaper luminance when MODE="auto"
if [[ "$MODE" == "auto" ]]; then
    TOP_LUMA="$(ffmpeg -v error -i "$COLOR_SOURCE" -vf "crop=iw:ih*0.35:0:0,format=gray,scale=1:1:flags=area" -frames:v 1 -f rawvideo - | od -An -tu1 | tr -d ' ' || echo 0)"
    FULL_LUMA="$(ffmpeg -v error -i "$COLOR_SOURCE" -vf "format=gray,scale=1:1:flags=area" -frames:v 1 -f rawvideo - | od -An -tu1 | tr -d ' ' || echo 0)"
    if [[ "${TOP_LUMA:-0}" -ge 170 || "${FULL_LUMA:-0}" -ge 135 ]]; then
        MODE="light"
    else
        MODE="dark"
    fi
fi

# 5. Generate Material You color files via Matugen (also runs post_hooks for waybar, swaync, kitty)
matugen image "$COLOR_SOURCE" \
    --source-color-index 0 \
    --mode "$MODE" \
    --type "$SCHEME"

# 6. Live-reload Qt6ct / KDE apps (Dolphin) after all Matugen templates are written
if [[ -x "${HOME}/.config/scripts/reload-qt-kde.sh" ]]; then
    "${HOME}/.config/scripts/reload-qt-kde.sh" || true
fi

# 5. Reload Hyprland so Lua border colors refresh
if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    hyprctl reload >/dev/null 2>&1 || true
fi
