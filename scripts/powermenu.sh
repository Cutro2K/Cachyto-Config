#!/usr/bin/env bash
# Rofi Power Menu powered by Matugen colors

set -euo pipefail

LOCK="󰌾  Bloquear"
SUSPEND="󰤄  Suspender"
LOGOUT="󰍃  Cerrar sesión"
REBOOT="󰜉  Reiniciar"
SHUTDOWN="󰐥  Apagar"

CHOICE="$(printf '%s\n%s\n%s\n%s\n%s\n' "$LOCK" "$SUSPEND" "$LOGOUT" "$REBOOT" "$SHUTDOWN" \
    | rofi -dmenu -i -p "Sesión" -theme-str 'window { width: 340px; } listview { lines: 5; } element-icon { enabled: false; }')"

case "$CHOICE" in
    "$LOCK")
        hyprlock
        ;;
    "$SUSPEND")
        systemctl suspend
        ;;
    "$LOGOUT")
        loginctl terminate-session "${XDG_SESSION_ID:-}" 2>/dev/null || loginctl terminate-user "$USER"
        ;;
    "$REBOOT")
        systemctl reboot
        ;;
    "$SHUTDOWN")
        systemctl poweroff
        ;;
esac
