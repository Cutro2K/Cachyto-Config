#!/usr/bin/env bash
# Wrapper for Matuwall that syncs static PNG proxies for animated wallpapers (.gif, .mp4, .webm, .mkv)
# so they appear in Matuwall's carousel and resolve back to the animated file in wallpaper-theme.sh.

set -euo pipefail

WALLPAPER_DIR="${HOME}/Pictures/Wallpapers"
PROXY_DIR="${HOME}/.cache/matuwall-proxies"
MATUWALL_BIN="${HOME}/.local/bin/matuwall"

mkdir -p "$WALLPAPER_DIR" "$PROXY_DIR"

# 1. Remove stale proxies whose original animated file no longer exists
for proxy in "$PROXY_DIR"/*.png; do
    [[ -e "$proxy" ]] || continue
    orig_name="$(basename "$proxy" .png)"
    if [[ ! -f "${WALLPAPER_DIR}/${orig_name}" ]]; then
        rm -f "$proxy"
    fi
done

# 2. Generate static PNG proxies for any .gif, .mp4, .webm, .mkv in ~/Pictures/Wallpapers
while IFS= read -r media; do
    [[ -n "$media" ]] || continue
    base="$(basename "$media")"
    proxy="${PROXY_DIR}/${base}.png"
    if [[ ! -f "$proxy" ]]; then
        ffmpeg -y -loglevel error -i "$media" -vframes 1 "$proxy" </dev/null || true
    fi
done < <(find "$WALLPAPER_DIR" -maxdepth 1 -type f \( -iname '*.gif' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' \))

# 3. Launch Matuwall (or toggle if already open)
if pgrep -x matuwall >/dev/null 2>&1; then
    pkill -x matuwall
    exit 0
fi

exec "$MATUWALL_BIN" "$@"
