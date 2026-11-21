#!/usr/bin/env bash
# Restores the last selected wallpaper on Hyprland login (or picks a default one)

set -euo pipefail

CURRENT_WALL_FILE="${HOME}/.cache/current_wallpaper"
DEFAULT_WALL="${HOME}/Pictures/Wallpapers/Cachy_Topography.jpg"

if [[ -f "$CURRENT_WALL_FILE" ]]; then
    WALL="$(cat "$CURRENT_WALL_FILE")"
    if [[ -f "$WALL" ]]; then
        exec "${HOME}/.config/scripts/wallpaper-theme.sh" "$WALL"
    fi
fi

if [[ -f "$DEFAULT_WALL" ]]; then
    exec "${HOME}/.config/scripts/wallpaper-theme.sh" "$DEFAULT_WALL"
else
    exec "${HOME}/.config/scripts/wallpaper-theme.sh" --random
fi
