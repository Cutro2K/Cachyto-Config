#!/usr/bin/env bash
# Live-reloads Qt6ct (QPalette + QSS stylesheet) and KDE Frameworks (KColorScheme / Icons)
# across all running Qt/KDE apps (such as Dolphin) without restarting them.

set -euo pipefail

QT6CT_CONF="${HOME}/.config/qt6ct/qt6ct.conf"

# 1. Trigger qt6ct's QFileSystemWatcher::directoryChanged on ~/.config/qt6ct
if [[ -f "$QT6CT_CONF" ]]; then
    cp -f "$QT6CT_CONF" "${QT6CT_CONF}.tmp"
    mv -f "${QT6CT_CONF}.tmp" "$QT6CT_CONF"
fi

# 2. Emit KDE KGlobalSettings D-Bus signals (0=PaletteChanged, 2=StyleChanged, 4=IconChanged)
if command -v dbus-send >/dev/null 2>&1; then
    for change_type in 0 2 4; do
        dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange \
            int32:"$change_type" int32:0 >/dev/null 2>&1 || true
    done
fi
