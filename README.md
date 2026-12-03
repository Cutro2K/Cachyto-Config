# Dotfiles — CachyOS / Arch Linux + Hyprland (Stack Modular + Matugen)

Configuración completa, modular y automatizada para **Hyprland (Wayland)** con generación dinámica de paletas de colores **Material You (Modo Claro / Oscuro automático según el wallpaper)** sincronizada en todo el escritorio: Hyprland, Waybar, Rofi, SwayNC, Hyprlock, Matuwall, Kitty, Vim, GTK 3/4 y Dolphin (Qt6/KDE).

## Showcase

[![Showcase Preview](assets/showcase-preview.webp)](assets/showcase.mp4)

> **[▶ Ver / descargar video completo en 1080p 60fps con audio (`assets/showcase.mp4`)](assets/showcase.mp4)**

---

## 1. Arquitectura y Aplicaciones del Setup

| Categoría | Herramienta | Rol en el setup |
| :--- | :--- | :--- |
| **Compositor** | `hyprland` (0.57+, config en Lua) | Gestor de ventanas *tiling* modular en [`hypr/hyprland.lua`](hypr/hyprland.lua) |
| **Colores dinámicos** | `matugen` (v4.x) | Genera paletas Material You y actualiza todas las apps vía plantillas en [`matugen/`](matugen/) |
| **Wallpapers** | `awww` + `mpvpaper` + `matuwall` + `ffmpeg` | Fondos estáticos, `.gif`/`.webp` animados (`awww`), videos `.mp4`/`.webm`/`.mkv` (`mpvpaper`) y selector carrusel (`matuwall`) + fallback en `rofi` |
| **Barra superior** | `waybar` + `waybar-cava` + `waybar-gpu.sh` | Barra recta con sombra inferior, workspaces por categoría, visualizador FFT de audio en tiempo real y monitor de GPU |
| **Launcher / Menús** | `rofi` (v2.1+ Wayland) | Lanzador de apps (`drun`), cambiador de ventanas y menú de apagado ([`scripts/powermenu.sh`](scripts/powermenu.sh)) |
| **Notificaciones** | `swaync` | Demonio y centro de notificaciones con controles MPRIS, volumen y *No molestar* |
| **Bloqueo / Polkit** | `hyprlock` + `hyprpolkitagent` | Pantalla de bloqueo con *blur* del wallpaper actual + agente gráfico de autenticación |
| **Terminal & Shell** | `kitty` + `fish` + `starship` | Terminal transparente (sin blur) con paleta dinámica, shell `fish` y prompt `starship` |
| **TUI / Editores** | `yazi`, `btop`, `vim`, `fastfetch`, `micro` | Explorador de archivos TUI (alias `y`), monitor de sistema, Vim sincronizado con la paleta 16-colores |
| **Archivos & Temas** | `dolphin` + `qt6ct` + `kdeglobals` + `adw-gtk-theme` | Dolphin estilizado en vivo con QSS/paleta Matugen + consistencia GTK3/GTK4 |
| **Capturas / Video** | `grim`, `slurp`, `wl-clipboard`, `wf-recorder` | Captura de pantalla con copia al portapapeles ([`scripts/screenshot.sh`](scripts/screenshot.sh)) y grabación de pantalla |
| **Fuentes & Cursor** | `ttf-meslo-nerd`, `breeze-icons`, `Bibata-Modern-Ice` | Tipografía con íconos Nerd Font, íconos adaptativos claro/oscuro y cursor |

---

## 2. Guía de Instalación desde Cero (para Notebook / Nueva PC)

> **Distro recomendada:** **CachyOS** (trae `hyprland 0.57+` con soporte Lua, `awww`, `mpvpaper` y `yay` listos en repos oficiales) o **Arch Linux** actualizado con `yay`.

### Paso 1: Instalar todos los paquetes oficiales (`pacman`)

Ejecuta este comando en la nueva instalación:

```bash
sudo pacman -S --needed \
  hyprland uwsm hyprlock hyprpolkitagent \
  xdg-desktop-portal-hyprland xdg-desktop-portal-gtk qt6-wayland qt5-wayland \
  waybar rofi swaync matugen awww mpvpaper libnotify \
  pipewire pipewire-pulse wireplumber pavucontrol playerctl brightnessctl \
  grim slurp wl-clipboard wf-recorder ffmpeg \
  kitty fish starship yazi btop fastfetch vim micro ripgrep fd fzf jq \
  dolphin ffmpegthumbnailer qt6ct qt5ct nwg-look adw-gtk-theme breeze-icons \
  ttf-meslo-nerd awesome-terminal-fonts noto-fonts noto-fonts-emoji noto-fonts-cjk \
  gcc pkgconf git
```

*(En Arch puro, si `mpvpaper` no está en `extra`, instálalo con `yay -S mpvpaper` en el siguiente paso).*

### Paso 2: Instalar paquetes de AUR (`yay`)

```bash
yay -S --needed matuwall-bin bibata-cursor-theme-bin
```

**Aplicaciones opcionales usadas en las reglas de workspaces (instala las que uses):**

```bash
sudo pacman -S --needed firefox obsidian thunderbird
yay -S --needed visual-studio-code-bin spotify antigravity
```

---

### Paso 3: Clonar este repositorio en `~/.config`

Como el repositorio apunta directamente al contenido de `~/.config` (con `.gitignore` en modo *whitelist*), clónalo sin sobrescribir carpetas que ya existan en tu sistema:

```bash
mkdir -p ~/.config
cd ~/.config
git init -b main
git remote add origin https://github.com/Cutro2K/Cachyto-Config.git
git fetch origin
git checkout -f main
ln -sfn ~/.config ~/dotfiles
```

#### ⚠️ Si tu usuario en la notebook NO es `cutro2k`
Algunos archivos tienen la ruta absoluta `/home/cutro2k`. Reemplázala automáticamente por tu usuario actual (`$USER`):

```bash
sed -i "s|/home/cutro2k|/home/$USER|g" \
  ~/.config/dolphinrc \
  ~/.config/fish/config.fish \
  ~/.config/hypr/config/autostart.lua \
  ~/.config/matugen/templates/matuwall-config.toml \
  ~/.config/matugen/templates/qt6ct-conf.conf \
  ~/.config/waybar/config.jsonc
```

---

### Paso 4: Compilar el visualizador de audio (`waybar-cava`) y preparar binarios

1. Crea `~/.local/bin` y compila el visualizador FFT de audio en C:

```bash
mkdir -p ~/.local/bin
gcc -O3 ~/.config/scripts/waybar-cava.c -o ~/.local/bin/waybar-cava \
  $(pkg-config --cflags --libs libpulse-simple) -lm
```

2. Crea el enlace para `matuwall` (si lo instalaste desde AUR queda en `/usr/bin/matuwall`, y el wrapper lo busca en `~/.local/bin/matuwall`):

```bash
ln -sf /usr/bin/matuwall ~/.local/bin/matuwall
```

3. Asegura permisos de ejecución en todos los scripts:

```bash
chmod +x ~/.config/scripts/*.sh
```

---

### Paso 5: Configurar variables de entorno (`uwsm/env`), Shell y Servicios

1. Crea `~/.config/uwsm/env` para que Qt6, Dolphin, Electron y los cursores carguen los temas correctamente:

```bash
mkdir -p ~/.config/uwsm
cat << 'EOF' > ~/.config/uwsm/env
export BROWSER=firefox
export TERM=xterm-kitty
export QT_QPA_PLATFORM="wayland;xcb"
export QT_QPA_PLATFORMTHEME="qt6ct"
export ELECTRON_OZONE_PLATFORM_HINT=auto
export HYPRCURSOR_THEME="Bibata-Modern-Ice"
export HYPRCURSOR_SIZE=24
export XCURSOR_THEME="Bibata-Modern-Ice"
export XCURSOR_SIZE=24
EOF
```

2. Establece `fish` como tu shell por defecto:

```bash
chsh -s /usr/bin/fish
```

3. Habilita el agente gráfico de Polkit para que `pkexec` y apps administrativas pidan contraseña en Wayland:

```bash
systemctl --user enable --now hyprpolkitagent
```

---

### Paso 6: Copiar Wallpapers e inicializar Matugen

1. Crea la carpeta de wallpapers y copia tus imágenes/GIFs/videos (desde tu pendrive o `cachyos-wallpapers`):

```bash
mkdir -p ~/Pictures/Wallpapers ~/Pictures/Screenshots
# Ejemplo si tienes cachyos-wallpapers instalado:
# cp /usr/share/wallpapers/cachyos-wallpapers/* ~/Pictures/Wallpapers/
```

2. Ejecuta el script una primera vez (ya dentro de Hyprland) para generar todas las paletas y verificar Matuwall:

```bash
~/.config/scripts/wallpaper-theme.sh --random
~/.local/bin/matuwall --diagnose
```

---

## 3. Adaptaciones Específicas para Notebook

Al llevar este setup de una PC de escritorio con GPU AMD a una **notebook**, revisa estos 4 puntos:

1. **Indicador de Batería en Waybar:**
   * En [`waybar/config.jsonc`](waybar/config.jsonc), agrega `"battery"` en `modules-right` (junto a `pulseaudio`/`network`) y añade el bloque:
     ```jsonc
     "battery": {
         "states": { "warning": 30, "critical": 15 },
         "format": "{icon}  {capacity}%",
         "format-charging": "󰂄  {capacity}%",
         "format-icons": ["󰂎", "󰁺", "󰁼", "󰁾", "󰂀", "󰂂", "󰁹"]
     }
     ```
2. **Módulo de GPU (`custom/gpu`):**
   * [`scripts/waybar-gpu.sh`](scripts/waybar-gpu.sh) lee `/sys/class/drm/card*/device/gpu_busy_percent` (nativo de GPUs **AMD**).
   * Si tu notebook tiene gráficos integrados **Intel** o **NVIDIA**, puedes quitar `"custom/gpu"` de `modules-right` en [`waybar/config.jsonc`](waybar/config.jsonc) (o reemplazar el script por `nvidia-smi` en caso de NVIDIA).
3. **Teclado, Touchpad y Monitor:**
   * Revisa [`hypr/config/inputs.lua`](hypr/config/inputs.lua) para ajustar la distribución de teclado (`kb_layout`) y gestos/velocidad del touchpad.
   * [`hypr/config/monitors.lua`](hypr/config/monitors.lua) usa `mode = "preferred"` y `scale = "auto"`, por lo que debería detectar automáticamente la pantalla integrada de la notebook.
   * Las teclas de brillo (`XF86MonBrightnessUp`/`Down`) ya están conectadas a `brightnessctl` en [`hypr/config/binds.lua`](hypr/config/binds.lua).
4. **Extras que están fuera de `~/.config` (cópialos al pendrive si los quieres en la notebook):**
   * `~/.local/scripts/screenrecorder.sh` (usado por `ALT + Ctrl + P`).
   * `~/.local/bin/rhisper` y `~/.config/rhisper/env` (dictado por voz usado por `ALT + Ctrl + R`, junto con las variables universales de Fish `RHISPER_*`).
   * `~/.local/share/kxmlgui5/dolphin/dolphinui.rc` (barra de herramientas minimalista de Dolphin).

---

## 4. Atajos de Teclado y Workspaces

Modificador principal (`mainMod`): **`ALT`** (definido en [`hypr/config/binds.lua`](hypr/config/binds.lua)).

### Workspaces por Categoría (auto-asignados en [`hypr/config/windowrules.lua`](hypr/config/windowrules.lua))
| Workspace | Categoría | Ícono | Aplicaciones asignadas |
| :---: | :--- | :---: | :--- |
| **1** | Web | `󰈹` | Firefox, Zen, Brave, Chromium |
| **2** | Consola | `󰆍` | Kitty, Alacritty, Ghostty, Foot |
| **3** | Código | `󰨞` | VS Code, VSCodium, Cursor, Zed, JetBrains |
| **4** | Música | `󰓇` | Spotify, Rhythmbox, Elisa |
| **5** | Notas | `󰠮` | Obsidian, Logseq |
| **7** | Correo | `󰊠` | Thunderbird (flotante 90%) |
| **Special** | IA | `󰚩` | Antigravity, Claude, ChatGPT, Ollama |

### Atajos Principales
| Atajo | Acción |
| :--- | :--- |
| `ALT + Return` | Abrir terminal (`kitty`) |
| `ALT + Space` | Lanzador de aplicaciones (**Rofi** `drun`) |
| `ALT + Tab` | Cambiador de ventanas (**Rofi** `window`) |
| `ALT + E` / `ALT + Y` | Gestor de archivos (`dolphin`) / Explorador TUI (`yazi`) |
| `ALT + W` | Navegador (`firefox`) |
| `ALT + Q` / `ALT + V` / `ALT + F` | Cerrar ventana / Flotar / Pantalla completa |
| `ALT + 1..9` | Cambiar al workspace `1..9` |
| `ALT + Shift + 1..9` | Mover ventana activa al workspace `1..9` |
| `ALT + S` / `ALT + Shift + 0` | Mostrar workspace especial (IA) / Mover ventana al especial |
| `ALT + Shift + W` | **Selector de Wallpapers en carrusel (`Matuwall`)** |
| `ALT + Ctrl + Shift + W` | Selector de Wallpapers alternativo (`Rofi`) |
| `ALT + Ctrl + W` | Wallpaper aleatorio + cambio automático de paleta |
| `ALT + A` o `ALT + X` | Centro de notificaciones (`swaync`) |
| `ALT + L` | Bloquear pantalla (`hyprlock`) |
| `ALT + Ctrl + C` | Menú de sesión/apagado (`powermenu.sh`) |
| `ALT + Shift + S` / `Print` | Captura de pantalla por región (`grim` + `slurp` + `wl-copy`) |
| `ALT + Print` | Captura de pantalla completa |
| `ALT + Ctrl + P` | Grabador de pantalla (`screenrecorder.sh`) |
| `ALT + Ctrl + R` | Dictado por voz (`rhisper`) |
| `ALT + Shift + B` | Reiniciar Waybar |

---

Para consultar el mapa completo de **variables semánticas de colores de Matugen** (CSS, Rofi, Hyprland Lua, Hyprlock, Kitty y Qt6), revisa [`.AGENT`](.AGENT).
