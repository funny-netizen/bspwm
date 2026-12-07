# BSPWM Dotfiles

BSPWM tiling window manager configuration with **Quickshell** (Qt-based status bar and popup shell).

> **Inspired by:** [justaguylinux/bspwm-setup](https://codeberg.org/justaguylinux/bspwm-setup)

This configuration is adapted from the excellent [justaguylinux/bspwm-setup](https://codeberg.org/justaguylinux/bspwm-setup) repository. I want to express my gratitude to the original author for their outstanding work that serves as the foundation for this configuration.

## 🎯 Features

### Quickshell Bar
- **QtQuick/QML** based, modern and customizable
- **One global scale knob** for all popups (`popup-scale`)
- **Left-click** Layout button → layout picker
- **Right-click** Layout button → slider/tweaks popup

### Popups (all scaled via `Theme.ps()`)
- **Layout Picker** - 7 layouts + "Desktop Tweaks" button
- **Slider Popup** - Window Gap, Border Width, Bar Height, Element Scale, Split Ratio, Popup Scale
- **Weather** - Current conditions and forecast
- **Calendar** - Monthly calendar with navigation
- **Volume** - Mute toggle, output selector, pavucontrol
- **Media** - Now playing with controls
- **Notify** - Popup notifications
- **Commands** - Quick commands (reboot, screenshot, updates, etc.)
- **Wallpaper Picker** - Browse and set wallpapers
- **Color Picker** - HSL sliders + separate "Select Palettes" drop-down (Catppuccin, Dracula, Nord, Tokyo Night)

### System Integration
- **Polkit-Mate** authentication agent (MATE, not GNOME)
- **Power profiles** (TLP/power-profiles-daemon)
- **Night light** (redshift)
- **Screenshots** (import/maim)

## 📁 Structure

```
.
├── bspwmrc              # BSPWM startup script
├── sxhkd/
│   └── sxhkdrc         # Hotkey daemon
├── quickshell/         # Qt-based bar and popups
│   ├── shell.qml       # Main entry
│   ├── Theme.qml       # Colors and scaling rules
│   ├── Notifications.qml   # D-Bus notification server + history + DND
│   ├── NotificationToast.qml # Top-right toast stack
│   ├── qmldir          # QML module declarations
│   └── *.qml           # Bar modules and popups
├── scripts/            # Helper scripts
├── rofi/               # Launcher
├── kitty/              # Terminal config
├── picom/              # Compositor
├── tabbed/             # Generic X11 tabbed container (source)
├── fonts/              # Font files
├── wallpaper/          # Wallpaper images
│   └── [images here]   # Wallpaper files (auto-scanned by WallpaperPicker)
├── bar-height          # Bar height (px)
├── bar-scale           # Bar scale multiplier
├── popup-scale         # Popup scale multiplier (default: 1.5)
├── weather-location    # Weather API key
└── weather-units       # Weather units (C/F)
```

### Wallpaper Location

Wallpapers are stored in the `wallpaper/` directory. The **WallpaperPicker** popup automatically scans this folder and displays all supported image files (`.jpg`, `.jpeg`, `.png`, `.webp`).

To add new wallpapers:
```bash
# Copy images to wallpaper folder
cp /path/to/wallpaper.jpg ~/.config/bspwm/wallpaper/

# Or use the WallpaperPicker popup to browse and set
```

To change the wallpaper folder location, edit `quickshell/WallpaperPicker.qml`:
```qml
property string wallpaperDir: root.configDir + "/wallpaper"
```

## 🔧 Configuration

### Popup Scale
Edit `popup-scale` to change all popup sizes:
```bash
# Default: 1.5
echo "1.5" > ~/.config/bspwm/popup-scale

# Range: 0.7 - 2.0
```

Or use the **Popup Scale** slider in the tweaks popup.

### Bar Scale
Use the bar scale slider to adjust bar height and font sizes.

### Weather
Set your API key in `weather-location`:
```bash
echo "your_openweathermap_api_key" > ~/.config/bspwm/weather-location
```

## 🚀 Installation

```bash
# Install dependencies
sudo pacman -S \
    bspwm \
    sxhkd \
    qt6-declarative \
    polkit \
    mate-polkit \
    rofi \
    kitty \
    picom \
    redshift \
    brightnessctl \
    power-profiles-daemon \
    xdotool \
    xset \
    xsetroot \
    xbacklight \
    import \
    maim

# Copy config
cp -r /path/to/this/repo/* ~/.config/bspwm/

# Apply
bspc wm -r
```

## ⌨️ Hotkeys (sxhkd)

| Keybinding | Action |
|------------|--------|
| `Super + d` | Rofi app menu |
| `Super + c` | Helium browser |
| `Super + shift + c` | Helium incognito |
| `Super + n` | Network menu |
| `Super + shift + m` | Command menu |
| `Super + shift + t` | Wallpaper picker |
| `Super + grave` | Toggle notification history |
| `Super + alt + l` | Cycle layouts |
| `Super + alt + Left/Right` | Move window to prev/next workspace |
| `Super + ctrl + Left/Right` | Nearest occupied workspace |
| `Super + ctrl + h/j/k/l` | Resize window |
| `Super + shift + r` | Restart BSPWM |
| `Super + ctrl + r` | Restart quickshell bar |
| `Super + alt + a` | Audio scratchpad |
| `ctrl + alt + Delete` | Power menu |
| `XF86AudioRaiseVolume` | Volume up (+5%, cap 100%) |
| `XF86AudioLowerVolume` | Volume down (−5%) |
| `XF86AudioMute` | Toggle mute |
| `Print` | Screenshot (region) |
| `Super + p` | Fullscreen screenshot |

## 🛠️ Scripts

| Script | Description |
|--------|-------------|
| `scripts/bar` | Start/stop/restart quickshell bar |
| `scripts/layout` | Change BSPWM layout |
| `scripts/network` | Network menu |
| `scripts/power` | Power menu |
| `scripts/weather` | Weather popup |
| `scripts/wallpaper-theme` | Set wallpaper |

## 📝 Notes

- **Git repository**: Yes - All changes are tracked
- **Backup location**: `/tmp/opencode/`
- **Qt version**: 6.x (Quickshell built against Qt 6.12)

## 🙏 Acknowledgments

This configuration is heavily inspired by and adapted from:

- **[justaguylinux/bspwm-setup](https://codeberg.org/justaguylinux/bspwm-setup)** - The original BSPWM setup that serves as the foundation for this configuration.

Thank you to the original author for creating such a well-designed and functional BSPWM configuration that I could build upon.

## 📄 License

GPL-3.0-or-later

This project is licensed under the GNU General Public License v3.0 or later.
