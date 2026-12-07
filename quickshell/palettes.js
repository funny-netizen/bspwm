//pragma library

// Ready-made palettes for ColorPicker's "Select Palettes" section.
// Each entry carries the 8 semantic colors (in ColorPicker.names order) and
// the upstream 16-color ANSI table (color0..color15), so applying a preset
// also themes kitty instead of padding ANSI with the background color.
//
// Keep the array in alphabetical order by `name`: the four Catppuccin
// flavors stay together (Frappé, Latte, Macchiato, Mocha), then Dracula,
// Nord and Tokyo Night.

var presets = [
    {
        id: "catppuccin-frappe",
        name: "Catppuccin Frappé",
        source: "https://catppuccin.com/palette/ · https://github.com/catppuccin/kitty/blob/main/themes/frappe.conf",
        semantic: ["#303446", "#414559", "#c6d0f5", "#51576d",
                   "#ca9ee6", "#8caaee", "#e78284", "#737994"],
        ansi16: ["#51576d", "#e78284", "#a6d189", "#e5c890",
                 "#8caaee", "#f4b8e4", "#81c8be", "#a5adce",
                 "#626880", "#e67172", "#8ec772", "#d9ba73",
                 "#7b9ef0", "#f2a4db", "#5abfb5", "#b5bfe2"]
    },
    {
        id: "catppuccin-latte",
        name: "Catppuccin Latte",
        source: "https://catppuccin.com/palette/ · https://github.com/catppuccin/kitty/blob/main/themes/latte.conf",
        semantic: ["#eff1f5", "#ccd0da", "#4c4f69", "#bcc0cc",
                   "#8839ef", "#1e66f5", "#d20f39", "#9ca0b0"],
        ansi16: ["#5c5f77", "#d20f39", "#40a02b", "#df8e1d",
                 "#1e66f5", "#ea76cb", "#179299", "#acb0be",
                 "#6c6f85", "#de293e", "#49af3d", "#eea02d",
                 "#456eff", "#fe85d8", "#2d9fa8", "#bcc0cc"]
    },
    {
        id: "catppuccin-macchiato",
        name: "Catppuccin Macchiato",
        source: "https://catppuccin.com/palette/ · https://github.com/catppuccin/kitty/blob/main/themes/macchiato.conf",
        semantic: ["#24273a", "#363a4f", "#cad3f5", "#494d64",
                   "#c6a0f6", "#8aadf4", "#ed8796", "#6e738d"],
        ansi16: ["#494d64", "#ed8796", "#a6da95", "#eed49f",
                 "#8aadf4", "#f5bde6", "#8bd5ca", "#a5adcb",
                 "#5b6078", "#ec7486", "#8ccf7f", "#e1c682",
                 "#78a1f6", "#f2a9dd", "#63cbc0", "#b8c0e0"]
    },
    {
        id: "catppuccin-mocha",
        name: "Catppuccin Mocha",
        source: "https://catppuccin.com/palette/ · https://github.com/catppuccin/kitty/blob/main/themes/mocha.conf",
        semantic: ["#1e1e2e", "#313244", "#cdd6f4", "#45475a",
                   "#cba6f7", "#89b4fa", "#f38ba8", "#6c7086"],
        ansi16: ["#45475a", "#f38ba8", "#a6e3a1", "#f9e2af",
                 "#89b4fa", "#f5c2e7", "#94e2d5", "#a6adc8",
                 "#585b70", "#f37799", "#89d88b", "#ebd391",
                 "#74a8fc", "#f2aede", "#6bd7ca", "#bac2de"]
    },
    {
        id: "dracula",
        name: "Dracula",
        source: "https://draculatheme.com/spec",
        semantic: ["#282a36", "#44475a", "#f8f8f2", "#6272a4",
                   "#bd93f9", "#8be9fd", "#ff5555", "#6272a4"],
        ansi16: ["#21222c", "#ff5555", "#50fa7b", "#f1fa8c",
                 "#bd93f9", "#ff79c6", "#8be9fd", "#f8f8f2",
                 "#6272a4", "#ff6e6e", "#69ff94", "#ffffa5",
                 "#d6acff", "#ff92df", "#a4ffff", "#ffffff"]
    },
    {
        id: "nord",
        name: "Nord",
        source: "https://www.nordtheme.com/docs/colors-and-palettes/",
        semantic: ["#2e3440", "#3b4252", "#d8dee9", "#4c566a",
                   "#88c0d0", "#81a1c1", "#bf616a", "#4c566a"],
        ansi16: ["#2e3440", "#3b4252", "#434c5e", "#4c566a",
                 "#d8dee9", "#e5e9f0", "#eceff4", "#8fbcbb",
                 "#88c0d0", "#81a1c1", "#5e81ac", "#bf616a",
                 "#d08770", "#ebcb8b", "#a3be8c", "#b48ead"]
    },
    {
        id: "tokyo-night",
        name: "Tokyo Night",
        source: "https://github.com/folke/tokyonight.nvim/blob/main/extras/kitty/tokyonight_night.conf",
        semantic: ["#1a1b26", "#292e42", "#c0caf5", "#414868",
                   "#7aa2f7", "#bb9af7", "#f7768e", "#565f89"],
        ansi16: ["#15161e", "#f7768e", "#9ece6a", "#e0af68",
                 "#7aa2f7", "#bb9af7", "#7dcfff", "#a9b1d6",
                 "#414868", "#ff899d", "#9fe044", "#faba4a",
                 "#8db0ff", "#c7a9ff", "#a4daff", "#c0caf5"]
    }
];

function find(id) {
    for (var i = 0; i < presets.length; ++i)
        if (presets[i].id === id)
            return presets[i]
    return null
}
