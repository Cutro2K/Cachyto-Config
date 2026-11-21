#!/usr/bin/env bash
# Screenshot utility for Hyprland (grim + slurp + wl-copy + notify-send)
# Usage: screenshot.sh [region|full]

set -euo pipefail

MODE="${1:-region}"
SAVE_DIR="${HOME}/Pictures/Screenshots"
mkdir -p "$SAVE_DIR"

FILE="${SAVE_DIR}/Screenshot_$(date +'%Y-%m-%d_%H-%M-%S').png"

case "$MODE" in
    region)
        GEOM="$(slurp)" || exit 0
        [[ -z "$GEOM" ]] && exit 0
        grim -g "$GEOM" "$FILE"
        ;;
    full|fullscreen)
        grim "$FILE"
        ;;
    *)
        echo "Usage: $0 [region|full]" >&2
        exit 1
        ;;
esac

if [[ -f "$FILE" ]]; then
    wl-copy < "$FILE"
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -a "Screenshot" -i "$FILE" "Captura guardada y copiada" "$(basename "$FILE")" || true
    fi
fi
