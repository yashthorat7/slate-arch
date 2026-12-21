local theme = require("theme")

-- Smart Solo-Window Centering: strictly 1 TOTAL window on the workspace (not fullscreen/maximized, not special workspace)
-- 1920x1056 usable area with 132px V / 320px H gaps => 1280x792 (exact 50.0% area, 16:10 proportion)
-- Using w[1] (total windows) instead of w[t1] (tiled only) prevents dragging a tiled window
-- (Super + LMB) or floating one (Super+T) from falsely shrinking the remaining window to 50%.
-- Super+A toggles maximized (full usable area w/ top bar & 4px gaps) <-> 50% centered.
-- Opening a 2nd window snaps back to tight 2px/4px tiling automatically.
hl.workspace_rule({
  workspace = "w[1]f[-1]s[false]",
  gaps_out = {
    top = theme.solo_gap_v,
    right = theme.solo_gap_h,
    bottom = theme.solo_gap_v,
    left = theme.solo_gap_h,
  },
})

-- Solo window animation: pop in/out cleanly from the center instead of sliding up from the bottom.
-- Matches the exact same workspace selector as smart solo-window centering so opening/closing
-- the lone window on a workspace always pops smoothly using the shared winGlide curve & speed,
-- while multi-window workspaces keep the locked edge-to-edge slide animation.
hl.window_rule({
  name = "solo-window-popin",
  match = {
    workspace = "w[1]f[-1]s[false]",
  },
  animation = "popin 80%",
})

-- When reducing from 2+ total windows down to 1 lone tiled window (closing via Super+Q or
-- moving a window to another workspace via Super+Shift+N / Super+Alt+N), keep that last
-- remaining tiled window maximized (full usable area w/ top bar & 4px gaps) instead of
-- snapping back to 50%. Pressing Super+A toggles between full usable area and 50%.
local prev_total = {}
local prev_tiled = {}
local win_ws = {}
local syncing = false

local function is_normal_ws(ws)
  return ws and ws.id and ws.id > 0 and tostring(ws.name or ""):sub(1, 8) ~= "special:"
end

local function is_dummy_xwayland_helper(w)
  return w.xwayland and (w.class or "") == "" and (w.title or "") == ""
end

local function get_ws_windows(ws, exclude_addr)
  local all, tiled = {}, {}
  local ok, wins = pcall(hl.get_workspace_windows, ws.id)
  if not ok or type(wins) ~= "table" then return all, tiled end
  for _, w in ipairs(wins) do
    local addr = tostring(w.address or "")
    if addr ~= exclude_addr and w.mapped ~= false and not w.hidden and not is_dummy_xwayland_helper(w) then
      table.insert(all, w)
      if not w.floating then
        table.insert(tiled, w)
      end
    end
  end
  return all, tiled
end

local function is_stacked_vertically(w1, w2)
  if not w1 or not w2 or not w1.at or not w2.at then return false end
  local dx = math.abs((w1.at.x or 0) - (w2.at.x or 0))
  local dy = math.abs((w1.at.y or 0) - (w2.at.y or 0))
  return dy > dx
end

local function is_unmaximized(w)
  return not w.fullscreen or w.fullscreen == 0
end

local function sync_window_counts(trigger_reduce, exclude_addr, target_ws_id, trigger_pair_side_by_side)
  if syncing then return end
  syncing = true
  local ok, wss = pcall(hl.get_workspaces)
  if not ok or type(wss) ~= "table" then
    syncing = false
    return
  end
  local seen_ws = {}
  local seen_wins = {}
  local prev_active = hl.get_active_window()
  local prev_ws = hl.get_active_workspace()
  local prev_active_addr = prev_active and tostring(prev_active.address or "") or ""
  local has_exclude = exclude_addr ~= nil and exclude_addr ~= ""
  for _, ws in ipairs(wss) do
    if is_normal_ws(ws) then
      seen_ws[ws.id] = true
      local all, tiled = get_ws_windows(ws, exclude_addr)
      for _, w in ipairs(all) do
        local addr = tostring(w.address or "")
        if addr ~= "" then
          win_ws[addr] = ws.id
          seen_wins[addr] = true
        end
      end
      local cur_total = #all
      local cur_tiled = #tiled
      local prev = prev_total[ws.id] or 0
      local prev_t = prev_tiled[ws.id] or 0
      prev_total[ws.id] = cur_total
      prev_tiled[ws.id] = cur_tiled
      local ws_eligible = (not has_exclude and target_ws_id == nil) or (target_ws_id == ws.id)
      if trigger_pair_side_by_side and ws_eligible and prev_t == 1 and cur_tiled == 2 then
        local w1, w2 = tiled[1], tiled[2]
        if is_unmaximized(w1) and is_unmaximized(w2) and is_stacked_vertically(w1, w2) then
          local w1_addr = tostring(w1.address or "")
          local need_focus = prev_active_addr ~= w1_addr
          if need_focus then
            hl.dispatch(hl.dsp.focus({ window = w1 }))
          end
          hl.dispatch(hl.dsp.layout("togglesplit"))
          if need_focus then
            if prev_active and prev_active_addr ~= "" and prev_active_addr ~= exclude_addr then
              hl.dispatch(hl.dsp.focus({ window = prev_active }))
            elseif is_normal_ws(prev_ws) and prev_ws.id ~= ws.id then
              hl.dispatch(hl.dsp.focus({ workspace = prev_ws.id }))
            end
          end
        end
      end
      if trigger_reduce and ws_eligible and prev >= 2 and cur_total == 1 and cur_tiled == 1 then
        local last = tiled[1]
        if not last.fullscreen or last.fullscreen == 0 then
          local last_addr = tostring(last.address or "")
          local need_focus = prev_active_addr ~= last_addr
          if need_focus then
            hl.dispatch(hl.dsp.focus({ window = last }))
          end
          hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set" }))
          if need_focus then
            if prev_active and prev_active_addr ~= "" and prev_active_addr ~= exclude_addr then
              hl.dispatch(hl.dsp.focus({ window = prev_active }))
            elseif is_normal_ws(prev_ws) and prev_ws.id ~= ws.id then
              hl.dispatch(hl.dsp.focus({ workspace = prev_ws.id }))
            end
          end
        end
      end
    end
  end
  for id in pairs(prev_total) do
    if not seen_ws[id] then
      prev_total[id] = nil
      prev_tiled[id] = nil
    end
  end
  for addr in pairs(win_ws) do
    if not seen_wins[addr] then win_ws[addr] = nil end
  end
  syncing = false
end

local function handle_window_removed(closed)
  local addr = closed and tostring(closed.address or "") or ""
  local ws_id = (closed and closed.workspace and closed.workspace.id) or (addr ~= "" and win_ws[addr]) or nil
  if ws_id and closed and closed.workspace and not is_normal_ws(closed.workspace) then
    sync_window_counts(false, addr)
    return
  end
  sync_window_counts(true, addr, ws_id)
end

sync_window_counts(false)

hl.on("window.open", function()
  sync_window_counts(false, nil, nil, true)
end)

hl.on("window.update_state", function()
  sync_window_counts(false)
end)

hl.on("window.move_to_workspace", function()
  sync_window_counts(true, nil, nil, true)
end)

hl.on("window.active", function()
  sync_window_counts(false)
end)

hl.on("window.close", handle_window_removed)

hl.on("window.destroy", handle_window_removed)

-- Workspace 5: Horizontal scrolling layout for docs/logs
hl.workspace_rule({ workspace = "5", layout = "scrolling" })

-- Ignore client-initiated maximize requests (e.g. VS Code / Antigravity restoring saved
-- maximized state on launch). User keybinds (Super+A) and compositor dispatches still work.
hl.window_rule({
  name = "suppress-maximize-events",
  match = { class = ".*" },
  suppress_event = "maximize",
})

-- Prevent empty XWayland drag helper surfaces from stealing focus
hl.window_rule({
  name = "fix-xwayland-drags",
  match = {
    class = "^$",
    title = "^$",
    xwayland = true,
    float = true,
    fullscreen = false,
    pin = false,
  },
  no_focus = true,
})

-- Smart Auto-Float Matrix
hl.window_rule({ match = { class = "^(xdg-desktop-portal-gtk)$" }, float = true, center = true, size = "960 640" })
hl.window_rule({ match = { title = "^(Open File|Save File|Select Folder|All Files).*$" }, float = true, center = true, size = "960 640" })
local pip_margin = theme.gap_outer + theme.border_width
hl.window_rule({
  name = "picture-in-picture",
  match = { title = "^(Picture[- ]in[- ][Pp]icture)$" },
  float = true,
  pin = false,
  keep_aspect_ratio = true,
  no_max_size = true,
  size = "480 270",
  move = string.format("monitor_w-window_w-%d monitor_h-window_h-%d", pip_margin, pip_margin),
  no_initial_focus = true,
  focus_on_activate = false,
  suppress_event = "maximize fullscreen",
})
hl.window_rule({ match = { class = "^(google-chrome|Google-chrome)$", title = "^(Task Manager - Google Chrome|Developer Tools - .*|DevTools - .*)$" }, float = true, center = true, size = "1080 700" })
hl.window_rule({ match = { class = "^(pavucontrol|nm-connection-editor|hyprpolkitagent)$" }, float = true, center = true, size = "720 500" })
hl.window_rule({ match = { class = "^(thunar)$", title = "^(File Operation Progress|Rename.*)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^(swayimg)$" }, float = true, center = true, size = "1200 760" })
hl.window_rule({ match = { class = "^(mpv)$" }, idle_inhibit = "focus" })

-- Floating dialogs & popups animate with crisp center popin instead of sliding up
hl.window_rule({
  name = "floating-popin",
  match = {
    float = true,
  },
  animation = "popin 80%",
})

-- Zero animation on screenshot freeze/selection overlays
hl.layer_rule({ match = { namespace = "^(selection|wayfreeze)$" }, no_anim = true })

-- Let Quickshell top bar, drawers & toast stack animate natively (no compositor zoom/fade)
hl.layer_rule({ match = { namespace = "^(quickshell:topbar|quickshell:drawer|quickshell:toasts|quickshell:launcher|quickshell:clipboard|quickshell:keybinds)$" }, no_anim = true })
