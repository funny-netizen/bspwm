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
- **Layout Picker** - 9 layouts + "Desktop Tweaks" button
- **Slider Popup** - Window Gap, Border Width, Bar Height, Element Scale, Split Ratio, Popup Scale
- **Weather** - Current conditions and forecast
- **Calendar** - Monthly calendar with navigation
- **Volume** - Mute toggle, output selector, pavucontrol
- **Media** - Now playing with controls
- **Notify** - Notification history with clear-all
- **Commands** - Quick commands (power profile, keep awake, mic, night light, DND, pomodoro, brightness, updates)
- **Wallpaper Picker** - Browse, set, and theme from wallpapers
- **Color Picker** - HSL sliders + separate "Select Palettes" drop-down (Catppuccin, Dracula, Nord, Tokyo Night)

### System Integration
- **Polkit-Mate** authentication agent (MATE, not GNOME)
- **Power profiles** (power-profiles-daemon)
- **Night light** (redshift)
- **Screenshots** (flameshot)

## 📁 Structure

```
.
├── bspwmrc              # BSPWM startup script
├── sxhkd/
│   └── sxhkdrc         # Hotkey daemon
├── quickshell/                # Qt-based bar and popups
│   ├── shell.qml              # Main entry
│   ├── Theme.qml              # Colors and scaling rules
│   ├── menu -> ../quickshell-menu          # import link
│   ├── help -> ../quickshell-help          # import link
│   ├── notifications -> ../quickshell-notifications  # import link
│   ├── WeatherSettings.qml    # IPC + open-on-demand loader
│   ├── WeatherSettingsWindow.qml  # Location + unit picker (no rofi)
│   ├── qmldir                 # QML module declarations
│   └── *.qml                  # Bar modules and popups
├── quickshell-menu/           # App launcher + power menu (own QML module)
│   ├── MenuWindow.qml         # Shared centered-window chrome
│   ├── AppLauncher.qml        # IPC + open-on-demand loader
│   ├── AppLauncherWindow.qml  # Search field + icon grid
│   ├── PowerMenu.qml          # IPC + open-on-demand loader
│   ├── PowerMenuWindow.qml    # Actions + confirmation
│   └── qmldir                 # QML module declarations
├── quickshell-help/           # Keybinding cheatsheet (own module, no bar tie)
│   ├── Help.qml               # IPC + open-on-demand loader
│   ├── HelpWindow.qml         # sxhkdrc parser + filterable list
│   └── qmldir
├── quickshell-notifications/  # D-Bus notification server + toast stack
│   ├── Notifications.qml      # Server + history + DND
│   ├── NotificationToast.qml  # Top-right toast stack
│   ├── NotifyPopup.qml        # Notification history popup
│   └── qmldir
├── scripts/            # Helper scripts
├── kitty/              # Terminal config
├── picom/              # Compositor
├── colors.ini          # Shared wallpaper-generated palette
├── fonts/              # Font files
├── bar-height          # Bar height (px)
├── bar-scale           # Bar scale multiplier
├── popup-scale         # Popup scale multiplier (default: 1.5)
├── weather-location    # City / ZIP / airport code (absent = auto by IP)
└── weather-units       # auto/c/r/f/k (absent = locale default)
```

### Wallpaper Location

Wallpapers are stored outside this repo, in `~/Pictures/Wallpapers`. The **WallpaperPicker** popup scans that folder and displays `.jpg`, `.jpeg`, and `.png` files.

To add new wallpapers:
```bash
cp /path/to/wallpaper.jpg ~/Pictures/Wallpapers/
```

The picker re-scans the folder every time it opens.

To change the wallpaper folder location, edit `quickshell/WallpaperPicker.qml`:
```qml
property string wallpaperDir: "$HOME/Pictures/Wallpapers"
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
Set your location (city, ZIP code, or airport code) in `weather-location`:
```bash
echo "Cleveland" > ~/.config/bspwm/weather-location
```

Leave the file absent or empty to auto-detect the location by IP. Units live in `weather-units`:
```bash
echo "f" > ~/.config/bspwm/weather-units   # auto | c | r | f | k; absent = locale default
```

`auto` follows the region (imperial → °F/mph, metric → °C/km/h); `r` is Réaumur and `k` is Kelvin. The easiest way to set both is to right-click the weather item on the bar (or run `qs -p ~/.config/bspwm/quickshell ipc call weather-settings toggle`) — this opens the Quickshell picker that replaced the old rofi script.

## 🚀 Installation

```bash
# Install dependencies
sudo pacman -S \
    bspwm \
    sxhkd \
    quickshell \
    kitty \
    picom \
    xwallpaper \
    polkit \
    mate-polkit \
    pamixer \
    libnotify \
    flameshot \
    redshift \
    brightnessctl \
    power-profiles-daemon \
    xdotool \
    xorg-xsetroot \
    xorg-xbacklight \
    python

# Optional apps launched by keybindings
sudo pacman -S lxtask thunar geany

# Copy config
cp -r /path/to/this/repo/* ~/.config/bspwm/

# Apply
bspc wm -r
```

Helium (used by `Super + c`) is not in the Arch repos; install it separately.

## ⌨️ Hotkeys (sxhkd)

| Keybinding | Action |
|------------|--------|
| `Super + d` | App launcher (Quickshell) |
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
| `scripts/changevolume` | Volume up/down/mute with notification (5% steps, 100% cap) |
| `quickshell-help/Help.qml` | Quickshell keybinding cheatsheet (IPC `help toggle`) |
| `scripts/layout` | BSPWM layout engine (get/list/next/prev/set) |
| `scripts/network` | Network manager window |
| `scripts/power` | Power menu (Quickshell popup) |
| `scripts/raise-notification-toast` | Raise the notification toast above other windows |
| `scripts/scratchpad` | Toggle the dropdown scratchpad terminal |
| `scripts/scratchpad-promote` | Promote the focused window to a scratchpad slot |
| `scripts/wallpaper-theme` | Apply wallpaper and regenerate the theme palette |
| `quickshell/WeatherSettings.qml` | Set weather location and units (IPC `weather-settings toggle`) |
## 📝 Notes

- **Git repository**: Yes - All changes are tracked
- **Qt version**: 6.x (Quickshell built against Qt 6.12)

## 🙏 Acknowledgments

This configuration is heavily inspired by and adapted from:

- **[justaguylinux/bspwm-setup](https://codeberg.org/justaguylinux/bspwm-setup)** - The original BSPWM setup that serves as the foundation for this configuration.

Thank you to the original author for creating such a well-designed and functional BSPWM configuration that I could build upon.

## 📄 License

GPL-3.0-or-later

This project is licensed under the GNU General Public License v3.0 or later.
