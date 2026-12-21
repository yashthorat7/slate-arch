// ==========================================================================
// Zen Browser — Performance, Compact UI & Catppuccin Arch Defaults (user.js)
// Place in: <zen-profile>/user.js
// ==========================================================================

// Enable userChrome.css & userContent.css
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

// Native Wayland smooth rendering + hardware video decoding (NVIDIA/VAAPI)
user_pref("gfx.webrender.all", true);
user_pref("layers.acceleration.force-enabled", true);
user_pref("media.ffmpeg.vaapi.enabled", true);
user_pref("widget.use-xdg-desktop-portal.file-picker", 1);

// Compact density & crisp typography
user_pref("browser.uidensity", 1);
user_pref("font.name.sans-serif.x-western", "Geist");
user_pref("font.name.monospace.x-western", "JetBrainsMono Nerd Font");
user_pref("ui.systemUsesDarkTheme", 1);
user_pref("layout.css.prefers-color-scheme.content-override", 0);

// Fast & lightweight feel
user_pref("browser.tabs.warnOnClose", false);
user_pref("browser.aboutConfig.showWarning", false);
user_pref("toolkit.cosmeticAnimations.enabled", true);
user_pref("general.smoothScroll", true);
user_pref("mousewheel.default.delta_multiplier_y", 100);
user_pref("apz.overscroll.enabled", false);

// Disable bloat / telemetry / pocket
user_pref("toolkit.telemetry.enabled", false);
user_pref("toolkit.telemetry.unified", false);
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("extensions.pocket.enabled", false);
user_pref("browser.newtabpage.activity-stream.feeds.telemetry", false);
user_pref("browser.newtabpage.activity-stream.telemetry", false);

// Clean Picture-in-Picture (native Firefox/Zen borderless PiP!)
user_pref("media.videocontrols.picture-in-picture.enabled", true);
user_pref("media.videocontrols.picture-in-picture.video-toggle.enabled", true);
