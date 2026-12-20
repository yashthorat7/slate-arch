local mod = "SUPER"
local home = os.getenv("HOME")
local bin = home .. "/.local/bin"

-- Core Apps & Fuzzy Search
hl.bind(mod .. " + Return",    hl.dsp.exec_cmd("ghostty"),                                    { desc = "Terminal (Ghostty)" })
hl.bind(mod .. " + Space",     hl.dsp.exec_cmd("qs ipc call launcher toggle"),              { desc = "App Launcher" })
hl.bind(mod .. " + B",         hl.dsp.exec_cmd("google-chrome-stable"),                       { desc = "Browser (Chrome)" })
hl.bind(mod .. " + BackSpace", hl.dsp.exec_cmd("qs ipc call bar toggle"),                     { desc = "Toggle Top Bar" })
hl.bind(mod .. " + E",         hl.dsp.exec_cmd("ghostty -e yazi"),                            { desc = "TUI Explorer (Yazi)" })
hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd("thunar"),                                     { desc = "GUI Explorer (Thunar)" })
hl.bind(mod .. " + V",         hl.dsp.exec_cmd("qs ipc call clipboard toggle"),             { desc = "Clipboard History" })
hl.bind(mod .. " + SHIFT + V", hl.dsp.exec_cmd("qs ipc call clipboard clear"),              { desc = "Clear Clipboard" })
hl.bind("XF86Calculator",      hl.dsp.exec_cmd(bin .. "/workstation-calc.sh"),                { desc = "Calculator" })

-- Window Control
hl.bind(mod .. " + Q",         hl.dsp.window.close(),                                         { desc = "Close Window" })
hl.bind(mod .. " + A",         hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),  { desc = "Toggle Maximize (with gaps)" })
hl.bind(mod .. " + T",         hl.dsp.window.float({ action = "toggle" }),                    { desc = "Toggle Float" })
hl.bind(mod .. " + C",         hl.dsp.window.center(),                                        { desc = "Center Floating Window" })
hl.bind(mod .. " + O",         hl.dsp.window.pin(),                                           { desc = "Pin Floating Window" })
hl.bind(mod .. " + D",         hl.dsp.layout("togglesplit"),                                  { desc = "Toggle Split Orientation" })
hl.bind(mod .. " + SHIFT + P", hl.dsp.window.pseudo(),                                        { desc = "Toggle Pseudo-Tile" })
hl.bind("ALT + Tab",           hl.dsp.window.cycle_next(),                                    { desc = "Cycle Window Focus" })

-- Vim & Arrow Directional Focus, Move, Swap & Resize (Omarchy-inspired)
local dirs = {
  { "H", "left",  "Left"  },
  { "J", "down",  "Down"  },
  { "K", "up",    "Up"    },
  { "L", "right", "Right" },
}
for _, d in ipairs(dirs) do
  hl.bind(mod .. " + " .. d[1],           hl.dsp.focus({ direction = d[2] }),       { desc = "Focus " .. d[2] })
  hl.bind(mod .. " + " .. d[3],           hl.dsp.focus({ direction = d[2] }),       { desc = "Focus " .. d[2] })
  hl.bind(mod .. " + SHIFT + " .. d[1],   hl.dsp.window.move({ direction = d[2] }), { desc = "Move " .. d[2] })
  hl.bind(mod .. " + SHIFT + " .. d[3],   hl.dsp.window.move({ direction = d[2] }), { desc = "Move " .. d[2] })
  hl.bind(mod .. " + ALT + " .. d[1],     hl.dsp.window.swap({ direction = d[2] }), { desc = "Swap " .. d[2] })
  hl.bind(mod .. " + ALT + " .. d[3],     hl.dsp.window.swap({ direction = d[2] }), { desc = "Swap " .. d[2] })
end
hl.bind(mod .. " + CTRL + H",      hl.dsp.window.resize({ x = -40, y = 0,   relative = true }),  { desc = "Resize Left",   repeating = true })
hl.bind(mod .. " + CTRL + L",      hl.dsp.window.resize({ x = 40,  y = 0,   relative = true }),  { desc = "Resize Right",  repeating = true })
hl.bind(mod .. " + CTRL + K",      hl.dsp.window.resize({ x = 0,   y = -40, relative = true }),  { desc = "Resize Up",     repeating = true })
hl.bind(mod .. " + CTRL + J",      hl.dsp.window.resize({ x = 0,   y = 40,  relative = true }),  { desc = "Resize Down",   repeating = true })
hl.bind(mod .. " + CTRL + Left",   hl.dsp.window.resize({ x = -40, y = 0,   relative = true }),  { desc = "Resize Left",   repeating = true })
hl.bind(mod .. " + CTRL + Right",  hl.dsp.window.resize({ x = 40,  y = 0,   relative = true }),  { desc = "Resize Right",  repeating = true })
hl.bind(mod .. " + CTRL + Up",     hl.dsp.window.resize({ x = 0,   y = -40, relative = true }),  { desc = "Resize Up",     repeating = true })
hl.bind(mod .. " + CTRL + Down",   hl.dsp.window.resize({ x = 0,   y = 40,  relative = true }),  { desc = "Resize Down",   repeating = true })
hl.bind(mod .. " + minus",         hl.dsp.window.resize({ x = -40, y = 0,   relative = true }),  { desc = "Shrink Width",  repeating = true })
hl.bind(mod .. " + equal",         hl.dsp.window.resize({ x = 40,  y = 0,   relative = true }),  { desc = "Expand Width",  repeating = true })
hl.bind(mod .. " + SHIFT + minus", hl.dsp.window.resize({ x = 0,   y = -40, relative = true }),  { desc = "Shrink Height", repeating = true })
hl.bind(mod .. " + SHIFT + equal", hl.dsp.window.resize({ x = 0,   y = 40,  relative = true }),  { desc = "Expand Height", repeating = true })

-- Workspaces 1..5 + Cycling + Silent Move + Scratchpad
for i = 1, 5 do
  hl.bind(mod .. " + " .. i,         hl.dsp.focus({ workspace = i }),                      { desc = "Workspace " .. i })
  hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }),                { desc = "Move to WS " .. i })
  hl.bind(mod .. " + ALT + " .. i,   hl.dsp.window.move({ workspace = i, follow = false }), { desc = "Send Silently to WS " .. i })
end
hl.bind(mod .. " + Tab",         hl.dsp.focus({ workspace = "e+1" }),                { desc = "Next Workspace" })
hl.bind(mod .. " + SHIFT + Tab", hl.dsp.focus({ workspace = "e-1" }),                { desc = "Previous Workspace" })
hl.bind(mod .. " + mouse_down",  hl.dsp.focus({ workspace = "e+1" }),                { desc = "Scroll Next Workspace" })
hl.bind(mod .. " + mouse_up",    hl.dsp.focus({ workspace = "e-1" }),                { desc = "Scroll Prev Workspace" })
hl.bind(mod .. " + S",           hl.dsp.workspace.toggle_special("magic"),           { desc = "Toggle Scratchpad" })
hl.bind(mod .. " + SHIFT + S",   hl.dsp.window.move({ workspace = "special:magic" }), { desc = "Stash to Scratchpad" })

-- Instant-Freeze Screenshots (Compositor-intercepted — keeps menus & tooltips intact)
hl.bind("Print",                   hl.dsp.exec_cmd(bin .. "/screenshot.sh region"),   { desc = "Freeze Region Screenshot" })
hl.bind(mod .. " + P",             hl.dsp.exec_cmd(bin .. "/screenshot.sh region"),   { desc = "Freeze Region Screenshot" })
hl.bind("SHIFT + Print",           hl.dsp.exec_cmd(bin .. "/screenshot.sh annotate"), { desc = "Freeze & Annotate (Satty)" })
hl.bind(mod .. " + Print",         hl.dsp.exec_cmd(bin .. "/screenshot.sh full"),     { desc = "Fullscreen Screenshot" })
hl.bind(mod .. " + SHIFT + Print", hl.dsp.exec_cmd(bin .. "/screenshot.sh window"),   { desc = "Active Window Screenshot" })

-- Session, Power & Live Cheatsheet (Lock on SUPER+X to keep HJKL directional binds conflict-free)
hl.bind(mod .. " + X",         hl.dsp.exec_cmd("hyprlock"),                { desc = "Lock Screen" })
hl.bind(mod .. " + Escape",    hl.dsp.exec_cmd("qs ipc call bar togglePower"), { desc = "Power Menu" })
hl.bind(mod .. " + slash",     hl.dsp.exec_cmd("qs ipc call keybinds toggle"),              { desc = "Live Keybinds Cheatsheet" })

-- Audio Media Keys
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"), { desc = "Volume Up",   repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        { desc = "Volume Down", repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { desc = "Toggle Mute" })

-- Mouse Move / Resize
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Modal Submap 1: RESIZE (Super + R)
hl.define_submap("RESIZE", function()
  hl.bind("H",      hl.dsp.window.resize({ x = -35, y = 0,   relative = true }), { repeating = true })
  hl.bind("L",      hl.dsp.window.resize({ x = 35,  y = 0,   relative = true }), { repeating = true })
  hl.bind("K",      hl.dsp.window.resize({ x = 0,   y = -35, relative = true }), { repeating = true })
  hl.bind("J",      hl.dsp.window.resize({ x = 0,   y = 35,  relative = true }), { repeating = true })
  hl.bind("Left",   hl.dsp.window.resize({ x = -35, y = 0,   relative = true }), { repeating = true })
  hl.bind("Right",  hl.dsp.window.resize({ x = 35,  y = 0,   relative = true }), { repeating = true })
  hl.bind("Up",     hl.dsp.window.resize({ x = 0,   y = -35, relative = true }), { repeating = true })
  hl.bind("Down",   hl.dsp.window.resize({ x = 0,   y = 35,  relative = true }), { repeating = true })
  hl.bind("0",      hl.dsp.exec_cmd("hyprctl eval 'hl.dispatch(hl.dsp.layout(\"splitratio exact 1\")); hl.dispatch(hl.dsp.submap(\"reset\"))'"))
  hl.bind("equal",  hl.dsp.exec_cmd("hyprctl eval 'hl.dispatch(hl.dsp.layout(\"splitratio exact 1\")); hl.dispatch(hl.dsp.submap(\"reset\"))'"))
  hl.bind("Escape", hl.dsp.submap("reset"))
  hl.bind("Return", hl.dsp.submap("reset"))
end)
hl.bind(mod .. " + R", hl.dsp.submap("RESIZE"), { desc = "Enter Resize Mode" })

-- Modal Submap 2: LAYOUT (Super + W)
hl.define_submap("LAYOUT", function()
  hl.bind("S",      hl.dsp.exec_cmd("hyprctl eval 'hl.dispatch(hl.dsp.layout(\"togglesplit\")); hl.dispatch(hl.dsp.submap(\"reset\"))'"))
  hl.bind("C",      hl.dsp.exec_cmd("sh -c 'cur=$(hyprctl getoption general:layout -j | jq -r .str); [ \"$cur\" = \"dwindle\" ] && next=scrolling || next=dwindle; hyprctl eval \"hl.config({ general = { layout = \\\"$next\\\" } }); hl.dispatch(hl.dsp.submap(\\\"reset\\\"))\"'"))
  hl.bind("P",      hl.dsp.exec_cmd("hyprctl eval 'hl.dispatch(hl.dsp.window.pin()); hl.dispatch(hl.dsp.submap(\"reset\"))'"))
  hl.bind("Escape", hl.dsp.submap("reset"))
end)
hl.bind(mod .. " + W", hl.dsp.submap("LAYOUT"), { desc = "Enter Layout Mode" })

-- Modal Submap 3: CAPTURE (Super + Alt + Print)
hl.define_submap("CAPTURE", function()
  hl.bind("R",      hl.dsp.exec_cmd("hyprctl eval 'hl.dispatch(hl.dsp.submap(\"reset\"))' && " .. bin .. "/screenshot.sh region"))
  hl.bind("A",      hl.dsp.exec_cmd("hyprctl eval 'hl.dispatch(hl.dsp.submap(\"reset\"))' && " .. bin .. "/screenshot.sh annotate"))
  hl.bind("W",      hl.dsp.exec_cmd("hyprctl eval 'hl.dispatch(hl.dsp.submap(\"reset\"))' && " .. bin .. "/screenshot.sh window"))
  hl.bind("F",      hl.dsp.exec_cmd("hyprctl eval 'hl.dispatch(hl.dsp.submap(\"reset\"))' && " .. bin .. "/screenshot.sh full"))
  hl.bind("V",      hl.dsp.exec_cmd("hyprctl eval 'hl.dispatch(hl.dsp.submap(\"reset\"))' && " .. bin .. "/record-toggle.sh"))
  hl.bind("Escape", hl.dsp.submap("reset"))
end)
hl.bind(mod .. " + ALT + Print", hl.dsp.submap("CAPTURE"), { desc = "Enter Capture Mode" })
