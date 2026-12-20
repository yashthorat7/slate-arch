local theme = require("theme")

hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("FREETYPE_PROPERTIES", "truetype:interpreter-version=40 cff:no-stem-darkening=0 autofitter:no-stem-darkening=0")
hl.env("GBM_BACKEND", "nvidia-drm")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- Locked 20px dual-format cursor parity
hl.env("HYPRCURSOR_THEME", theme.cursor_theme)
hl.env("HYPRCURSOR_SIZE", tostring(theme.cursor_size))
hl.env("XCURSOR_THEME", theme.cursor_theme)
hl.env("XCURSOR_SIZE", tostring(theme.cursor_size))
