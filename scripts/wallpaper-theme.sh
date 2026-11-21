#!/usr/bin/env bash
# Dynamic wallpaper + Matugen color pipeline
# Usage:
#   wallpaper-theme.sh                       -> Rofi visual picker from ~/Pictures/Wallpapers
#   wallpaper-theme.sh /path/to/image.jpg    -> Apply specific wallpaper
#   wallpaper-theme.sh --random              -> Pick random wallpaper
#   wallpaper-theme.sh --mode light|dark     -> Set Material You mode (default: dark)
#   wallpaper-theme.sh --scheme <scheme>     -> Set Matugen scheme (default: scheme-tonal-spot)

set -euo pipefail

WALLPAPER_DIR="${HOME}/Pictures/Wallpapers"
CACHE_DIR="${HOME}/.cache"
CURRENT_WALL_FILE="${CACHE_DIR}/current_wallpaper"
CURRENT_WALL_LINK="${CACHE_DIR}/current_wallpaper.img"

MODE="dark"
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

mkdir -p "$WALLPAPER_DIR" "$CACHE_DIR"

# 1. Resolve wallpaper path
if [[ "$RANDOM_PICK" == true ]]; then
    WALLPAPER="$(find "$WALLPAPER_DIR" -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | shuf -n 1)"
elif [[ -z "$WALLPAPER" ]]; then
    # Build Rofi list with thumbnails
    CHOICE="$(
        find "$WALLPAPER_DIR" -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | sort | while IFS= read -r img; do
            printf '%s\0icon\x1f%s\n' "$(basename "$img")" "$img"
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

# 2. Persist current wallpaper reference (useful for hyprlock & scripts)
printf '%s\n' "$WALLPAPER" > "$CURRENT_WALL_FILE"
ln -sfn "$WALLPAPER" "$CURRENT_WALL_LINK"

# 3. Apply wallpaper via awww
if ! pgrep -x awww-daemon >/dev/null 2>&1; then
    awww-daemon >/dev/null 2>&1 &
    sleep 0.4
fi

awww img "$WALLPAPER" \
    --transition-type grow \
    --transition-pos 0.5,0.5 \
    --transition-step 90 \
    --transition-fps 60 \
    --transition-duration 1

# 4. Generate Material You color files via Matugen (also runs post_hooks for waybar, swaync, kitty)
matugen image "$WALLPAPER" \
    --source-color-index 0 \
    --mode "$MODE" \
    --type "$SCHEME"

# 5. Reload Hyprland so Lua border colors refresh
if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    hyprctl reload >/dev/null 2>&1 || true
fi

# 6. Optional notification
if command -v notify-send >/dev/null 2>&1; then
    notify-send -a "Theme" -i "$WALLPAPER" "Wallpaper & Colores actualizados" "$(basename "$WALLPAPER") ($MODE)" || true
fi
