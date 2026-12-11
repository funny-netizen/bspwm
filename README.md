# BSPWM Dotfiles

A personal **BSPWM** tiling-window-manager setup with a **Quickshell** (QtQuick/QML)
desktop shell: status bar, popups, app launcher, power menu, notification server,
network manager, and wallpaper-driven theming.

[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue)](LICENSE)
[![Qt 6](https://img.shields.io/badge/Qt-6.12-41CD52)](https://www.qt.io/)
[![Shell: Quickshell](https://img.shields.io/badge/shell-Quickshell-1f6feb)](https://quickshell.outfoxxed.me/)
[![WM: bspwm](https://img.shields.io/badge/wm-bspwm-informational)](https://github.com/baskerville/bspwm)

> Inspired by and adapted from [justaguylinux/bspwm-setup](https://codeberg.org/justaguylinux/bspwm-setup).

## Features

### Quickshell bar
- QtQuick/QML bar with clickable, glanceable modules.
- One global scale knob for every popup (`popup-scale`).
- Left-click the Layout button opens the layout picker; right-click opens the
  desktop-tweaks sliders.

### Popups (all scaled via `Theme.ps()`)
- **Layout Picker** — 9 layouts + a "Desktop Tweaks" button.
- **Slider Popup** — window gap, border width, bar height, element scale, split
  ratio, popup scale.
- **Weather** — current conditions and a 3-day forecast.
- **Calendar** — monthly calendar with navigation.
- **Volume** — mute toggle, output picker, pavucontrol.
- **Media** — now playing with controls.
- **Notifications** — history with clear-all and DND.
- **Commands** — quick settings: power profile, keep-awake, mic mute, night
  light, DND, pomodoro, brightness, and pacman updates.
- **Wallpaper Picker** — browse, set, and re-theme from an image.
- **Color Picker** — HSL sliders plus a preset drop-down (7 palettes:
  Catppuccin Frappé/Latte/Macchiato/Mocha, Dracula, Nord, Tokyo Night).

### Standalone shell windows
- **App Launcher** (managed window, typeable search).
- **Power Menu** (keyboard- and mouse-driven).
- **Keybinding Help** (parsed from `sxhkdrc`).
- **Network app** — Wi-Fi, VPN, and Bluetooth manager (own Quickshell instance).

### System integration
- **Polkit** GUI agent — prefers `polkit-gnome`, falls back to `mate-polkit`.
- Notifications served by Quickshell (Dunst is stopped and masked).
- Power profiles (`power-profiles-daemon`), night light (`redshift`),
  screenshots (`flameshot`).

## Structure

```text
.
├── bspwmrc                    # BSPWM startup script
├── sxhkd/sxhkdrc              # Hotkey daemon
├── picom/picom.conf           # Compositor
├── kitty/kitty.conf           # Terminal (palette is session-local, see below)
├── rofi/                      # Legacy rofi theme (help/weather scripts)
├── dunst/dunstrc              # Dunst config (service is masked; Quickshell owns notifications)
├── fonts/                     # Font files
├── scripts/                   # Helper scripts (see table below)
├── quickshell/                # Qt bar + popups (main qs instance)
│   ├── shell.qml              # Main entry
│   ├── Theme.qml              # Colors + scaling rules
│   ├── Wm.qml / Tags.qml      # bspwm backend + workspace pill bar
│   ├── WeatherSettings.qml    # IPC loader for the weather config window
│   ├── WeatherSettingsWindow.qml
│   ├── menu -> ../quickshell-menu                    # import link
│   ├── help -> ../quickshell-help                    # import link
│   ├── notifications -> ../quickshell-notifications  # import link
│   ├── qmldir                 # QML module declarations
│   └── *.qml                  # Bar modules and popups
├── quickshell-menu/           # App launcher + power menu
├── quickshell-help/           # Keybinding cheatsheet (parses sxhkdrc)
├── quickshell-notifications/  # D-Bus notification server + toast stack
└── quickshell-network/        # Network app (own Quickshell instance)
```

### Runtime files (gitignored)

These live in the checkout because it is symlinked to the live
`~/.config/bspwm`, but they hold machine-local state and are **not** tracked:

| File | Written by | Meaning |
|------|-----------|---------|
| `bar-height` | Quickshell tweaks | Bar height in px |
| `bar-scale` | Quickshell tweaks | Bar scale multiplier |
| `popup-scale` | Quickshell tweaks | Popup scale multiplier (default `1.5`) |
| `pomodoro` | Quickshell Commands | Pomodoro state |
| `weather-location` | Weather settings | City / ZIP / airport (absent = auto by IP) |
| `weather-units` | Weather settings | `auto`/`c`/`r`/`f`/`k` (absent = locale default) |
| `colors.ini`, `colors.sh` | `scripts/wallpaper-theme` | Generated palette |
| `kitty/current-theme.conf` | `scripts/wallpaper-theme` | Session-local kitty palette |
| `AGENTS.md` | Local notes | Repo guidance |

`~/.config/kitty` stays untouched for other WMs; the session-local palette is
exported via `KITTY_CONFIG_DIRECTORY` in `bspwmrc`.

## Installation

### Dependencies (Arch)

```bash
sudo pacman -S \
    bspwm sxhkd picom kitty quickshell \
    xorg-xsetroot xorg-xrandr xorg-xbacklight \
    xwallpaper \
    polkit polkit-gnome mate-polkit \
    pamixer libnotify flameshot redshift brightnessctl \
    power-profiles-daemon \
    networkmanager network-manager-applet bluez bluez-utils \
    xdotool curl python

# Optional apps launched by keybindings
sudo pacman -S lxtask thunar geany
```

`polkit-gnome` is used when present; `mate-polkit` is the fallback. `rofi` is
only needed for the legacy `scripts/help` and `scripts/weather` front-ends.

Helium (bound to `Super + c`) is not in the Arch repos; install it separately.

### Install the config

```bash
cp -r /path/to/this/repo/* ~/.config/bspwm/
```

Runtime files listed above are absent after a fresh copy and fall back to their
built-in defaults (or auto-detection).

### Apply

```bash
bspc wm -r   # or Super + Shift + r
```

## Usage

The bar is driven mostly by mice and scroll. Every module opens its own popup.

| Module | Left click | Right click | Middle | Scroll |
|--------|-----------|-------------|--------|--------|
| Launcher | App launcher | Wallpaper picker | Random wallpaper | — |
| Desktop | Focus | — | Send focused window | Cycle occupied workspaces |
| Layout | Layout picker | Desktop tweaks | — | Cycle layouts |
| Media | Play/pause | Now-playing popup | Dismiss until track changes | Previous/next track |
| Weather | 3-day forecast | Weather settings | — | — |
| Volume | Mute | Volume popup | — | ±2% |
| Network | Network app | `nm-connection-editor` | — | — |
| Tray | Activate | Menu | Secondary | — |
| Clock | Calendar | — | — | — |
| Commands | Command menu | — | — | — |
| Screenshot | `flameshot gui` | — | — | — |

The Settings/Config popups (weather, color, wallpaper) use the same `Popout`
chrome; the launcher and power menu are managed windows so they receive
keyboard focus.

## Hotkeys

The active set comes from `sxhkd/sxhkdrc` (full cheatsheet: `Super + /`). `bspwmrc`
creates 9 desktops distributed across monitors; the `10–12` bindings exist in
`sxhkdrc` but are inert until you add those desktops.

| Keybinding | Action |
|------------|--------|
| `Super + Return` | Terminal (kitty) |
| `Super + d` | App launcher |
| `Super + c` / `Super + Shift + c` | Helium / Helium incognito |
| `Super + n` | Network app |
| `Super + Shift + m` | Command menu |
| `Super + Shift + t` | Wallpaper picker |
| `Super + /` | Keybinding help |
| `Super + grave` | Notification history |
| `Super + e` / `Super + t` | Thunar / Lxtask |
| `Super + Space` / `Super + f` | Toggle floating / fullscreen |
| `Super + Alt + l` | Cycle layouts |
| `Super + {h,j,k,l}` | Focus west/south/north/east |
| `Super + Shift + {h,j,k,l}` | Swap with that window |
| `Super + Ctrl + {h,j,k,l}` | Resize window |
| `Super + Shift + r` | Restart BSPWM |
| `Super + Ctrl + r` | Restart the Quickshell bar |
| `Super + Escape` | Reload sxhkd |
| `Super + Shift + e` | Power menu |
| `Super + q` / `Super + Shift + q` | Close window / quit bspwm |
| `Super + Alt + a` | Audio scratchpad |
| `Super + Alt + {1,2,3}` | Scratchpad slots (add / toggle) |
| `Super + {1-9,0}`, `Super + {minus,equal}` | Focus workspace 1–10, 11–12 |
| `Super + Shift + {1-9,0}` | Move window to workspace 1–10 |
| `Super + Tab` / `Super + Shift + Tab` | Next / previous occupied workspace |
| `Super + Alt + Left/Right` | Move window to previous / next workspace |
| `XF86AudioRaiseVolume` / `XF86AudioLowerVolume` / `XF86AudioMute` | Volume ±5% (cap 100%) / mute |
| `XF86MonBrightnessUp` / `XF86MonBrightnessDown` | Brightness ±10 |
| `Print` / `Super + p` | Screenshot region / fullscreen |

## Scripts

| Script | Description |
|--------|-------------|
| `scripts/bar` | Start / stop / restart the Quickshell bar, tail its log, or pass any `qs` subcommand |
| `scripts/changevolume` | Volume up / down / mute with a notification (5% steps, 100% cap) |
| `scripts/layout` | Layout engine (`get` / `list` / `next` / `prev` / `set`) + reflow daemon |
| `scripts/network` | Toggle the network manager window |
| `scripts/network-backend` | Report the active backend (NetworkManager vs dhcpcd) |
| `scripts/power` | Open the power menu (Quickshell IPC) |
| `scripts/raise-notification-toast` | Raise the notification toast above other windows |
| `scripts/scratchpad` | Toggle the dropdown scratchpad terminal |
| `scripts/scratchpad-promote` | Promote a focused window to a scratchpad slot |
| `scripts/wallpaper-theme` | Apply a wallpaper and regenerate the palette |
| `scripts/weather` | Legacy rofi weather-config front-end |
| `scripts/help` | Legacy rofi keybind cheatsheet |
| `scripts/wm-rules` | bspwm external rules (reads the EWMH window name) |

## Configuration

### Popup scale
```bash
# Default: 1.5
echo "1.5" > ~/.config/bspwm/popup-scale   # range 0.7 - 2.0
```
Or drag the **Popup Scale** slider in the tweaks popup.

### Bar height / scale
Use the tweaks sliders, or write the files directly:
```bash
echo 48 > ~/.config/bspwm/bar-height       # 36 - 72 px
echo 1.2 > ~/.config/bspwm/bar-scale       # 0.7 - 2.0x
```

### Weather
Set a location (city, ZIP, or airport code) and optional units:
```bash
echo "Cleveland" > ~/.config/bspwm/weather-location
echo "f" > ~/.config/bspwm/weather-units   # auto | c | r | f | k; absent = locale default
```
`auto` follows the region (imperial → °F/mph, metric → °C/km/h); `r` is Réaumur,
`k` is Kelvin. Easiest path: right-click the weather item (or run
`qs -p ~/.config/bspwm/quickshell ipc call weather-settings toggle`).

### Wallpapers
Wallpapers live outside the repo, in `~/Pictures/Wallpapers`. The picker scans
that folder for `.jpg`, `.jpeg`, and `.png` on every open:
```bash
cp /path/to/wallpaper.jpg ~/Pictures/Wallpapers/
```
To change the folder, edit `property string wallpaperDir` in
`quickshell/WallpaperPicker.qml`.

## Notes

- **Qt**: 6.12 (Quickshell 0.3.x).
- Machine-local runtime files are gitignored — see *Runtime files* above.

## Contributing

This is a personal dotfiles repository and is not accepting pull requests.
If you adapt it, keep the machine-local runtime files listed above out of version
control and adjust the `qs`/`bspc` paths to your own system.

## Acknowledgments

This configuration is heavily inspired by and adapted from
[justaguylinux/bspwm-setup](https://codeberg.org/justaguylinux/bspwm-setup).
Thank you to the original author for a well-designed foundation to build on.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
