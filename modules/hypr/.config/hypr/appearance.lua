local theme = require("theme")

hl.config({
  general = {
    gaps_in = theme.gap_inner,
    gaps_out = theme.gap_outer,
    border_size = theme.border_width,
    col = {
      active_border = theme.active_border,
      inactive_border = theme.inactive_border,
    },
    layout = "dwindle",
    resize_on_border = false,
    hover_icon_on_border = false,
  },
  decoration = {
    rounding = theme.radius,
    rounding_power = 2.5,
    border_part_of_window = true,
    blur = { enabled = false },
    shadow = { enabled = false },
  },
  animations = {
    enabled = true,
    workspace_wraparound = false,
  },
  dwindle = {
    preserve_split = false,
    force_split = 2,
    smart_split = false,
    smart_resizing = true,
    use_active_for_splits = true,
    split_width_multiplier = 1.0,
    precise_mouse_move = true,
  },
  input = {
    kb_layout = "us",
    follow_mouse = 1,
    repeat_rate = 35,
    repeat_delay = 250,
  },
  cursor = { no_hardware_cursors = true },
  xwayland = { force_zero_scaling = true },
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    middle_click_paste = false,
    animate_manual_resizes = false,
    animate_mouse_windowdragging = false,
    background_color = theme.bg_base,
  },
  binds = {
    allow_pin_fullscreen = true,
  },
})

-- Unified motion system compiled from theme/palette.toml [motion]
-- Shared identically with Quickshell top bar (DrawerShell / NotifToasts / Tooltip)
local m = theme.motion
hl.curve("barEnter",   { type = "bezier", points = m.bezier_enter })  -- Ease-out quint
hl.curve("barExit",    { type = "bezier", points = m.bezier_exit })   -- Ease-in cubic
hl.curve("barInOut",   { type = "bezier", points = m.bezier_in_out }) -- Ease-in-out cubic
hl.curve("barQuick",   { type = "bezier", points = m.bezier_quick })  -- Crisp ease-out
hl.curve("winGlide",   { type = "bezier", points = m.bezier_enter })  -- Locked curve for In/Out/Move
hl.curve("wsSwipe",    { type = "bezier", points = m.bezier_swipe })  -- Fluid horizontal swipe
hl.curve("linear",     { type = "bezier", points = { {0.00, 0.00}, {1.00, 1.00} } })

-- Global fallback
hl.animation({ leaf = "global",              enabled = true,  speed = m.win_ds,            bezier = "winGlide" })

-- Window lifecycle: ONE shared curve & speed across In, Out & Move so new/closing windows
-- and resizing neighbors travel locked edge-to-edge (no popin overlap, no speed mismatch).
hl.animation({ leaf = "windows",             enabled = true,  speed = m.win_ds,            bezier = "winGlide" })
hl.animation({ leaf = "windowsIn",           enabled = true,  speed = m.win_ds,            bezier = "winGlide", style = "slide" })
hl.animation({ leaf = "windowsOut",          enabled = true,  speed = m.win_ds,            bezier = "winGlide", style = "slide" })
hl.animation({ leaf = "windowsMove",         enabled = true,  speed = m.win_ds,            bezier = "winGlide" })

-- Borders & focus states
hl.animation({ leaf = "border",              enabled = true,  speed = m.switch_ds,         bezier = "barQuick" })
hl.animation({ leaf = "borderangle",         enabled = false })

-- Fades: keep backgrounds 100% solid opaque from frame 1 (no translucent ghosting)
hl.animation({ leaf = "fade",                enabled = true,  speed = m.switch_ds,         bezier = "barQuick" })
hl.animation({ leaf = "fadeIn",              enabled = false })
hl.animation({ leaf = "fadeOut",             enabled = false })
hl.animation({ leaf = "fadeSwitch",          enabled = false })
hl.animation({ leaf = "fadeDim",             enabled = false })

-- Workspaces: ONE shared curve & speed for a seamless sliding strip
hl.animation({ leaf = "workspaces",          enabled = true,  speed = m.ws_ds,             bezier = "wsSwipe",  style = "slide" })

-- Special workspace / scratchpad
hl.animation({ leaf = "specialWorkspace",    enabled = true,  speed = m.enter_ds,          bezier = "barEnter", style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true,  speed = m.enter_ds,          bezier = "barEnter", style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true,  speed = m.exit_ds,           bezier = "barExit",  style = "slidevert" })

-- Layers (Fuzzel & popups; Quickshell drawers/toasts animate natively via no_anim layer rule)
hl.animation({ leaf = "layers",              enabled = true,  speed = m.layer_ds,          bezier = "barEnter", style = "fade" })
hl.animation({ leaf = "layersIn",            enabled = true,  speed = m.layer_in_ds,       bezier = "barEnter", style = "popin 96%" })
hl.animation({ leaf = "layersOut",           enabled = true,  speed = m.layer_out_ds,      bezier = "barExit",  style = "fade" })
hl.animation({ leaf = "fadeLayersIn",        enabled = true,  speed = m.layer_fade_in_ds,  bezier = "barEnter" })
hl.animation({ leaf = "fadeLayersOut",       enabled = true,  speed = m.layer_fade_out_ds, bezier = "barExit" })

-- Client popups & zoom
hl.animation({ leaf = "fadePopups",          enabled = true,  speed = m.popup_ds,          bezier = "barQuick" })
hl.animation({ leaf = "fadePopupsIn",        enabled = true,  speed = m.popup_ds,          bezier = "barEnter" })
hl.animation({ leaf = "fadePopupsOut",       enabled = true,  speed = m.popup_out_ds,      bezier = "barExit" })
hl.animation({ leaf = "zoomFactor",          enabled = true,  speed = m.win_ds,            bezier = "winGlide" })
