-- Personal Arch Workstation — Modular Hyprland 0.57 Entrypoint
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60.00000", position = "0x0", scale = 1 })

require("env")
require("appearance")
require("rules")
require("exceptions")
require("binds")

hl.on("hyprland.start", function()
  hl.exec_cmd("hyprlock --immediate-render --no-fade-in")
  hl.exec_cmd("systemctl --user start hyprpolkitagent")
  hl.exec_cmd("systemctl --user start quickshell.service")
  -- mako disabled: Quickshell handles org.freedesktop.Notifications natively with smooth toasts
  -- hl.exec_cmd("mako")
  hl.exec_cmd("hypridle")
  hl.exec_cmd("swaybg -i " .. os.getenv("HOME") .. "/workstation/assets/wallpapers/current -m fill")
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
