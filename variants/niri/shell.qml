// Aequalyn -- a QuickShell desktop shell for Hyprland.
//
// Entry point. Modules are kept independent (each has its own DefaultTheme
// fallback) so any one of them can be swapped out or disabled. `ts.theme` is
// the shared palette: a folder theme, one of the curated palettes or the
// matugen palette generated from the current wallpaper.
//@ pragma UseQApplication
//@ pragma DefaultEnv QT_QPA_PLATFORMTHEME=gtk3
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QSG_RENDER_LOOP=threaded
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import Quickshell
import Quickshell.Io
import QtQuick
import "plugins/bar"
import "plugins/appLauncher"
import "plugins/notifications"
import "theme-switcher"
import "plugins/atelier"
import "plugins/osd"
import "plugins/monitorManager"
import "plugins/idleInhibitor"
import "settings"
import "plugins/clipboard"
import "plugins/powerMenu"
import "plugins/docks"
import "plugins/watchdog"
import "plugins/desktopMenu"
import "root:/plugins/wifi"
import "root:/settings"

// Root scope: instantiates every UI module once and shares a single active
// theme object (`ts.theme`) from ThemeSwitcher. Modules are otherwise
// independent (services/panels/overlays each own their Wayland surfaces,
// IPC handlers, and state). Load order here defines what exists in the shell;
// disabling a feature is as simple as removing its component instance.
Scope {
  // Central theme provider: manages curated themes and matugen/wallpaper
  // palette generation. Exposes the active palette as `ts.theme`.
  ThemeSwitcher {
    id: ts
  }

  // All shell elements are loaded as plugins (see PluginManager.qml), so each
  // can be enabled/disabled independently from the Store's plugin section.
  PluginManager {
    id: pm
    theme: ts.theme
    themeSwitcher: ts
  }

  // The in-shell side of the plugin sandbox: the external supervisor pings it
  // (a hang goes unanswered and the shell is restarted) and turns plugins on
  // and off through it. It is also where the root-escalation window lives:
  // the supervisor sends every plugin's root request here, and the answer
  // (with the password, on a pipe) goes back through its decide command.
  // plugins/watchdog/Watchdog.qml; see tools/watchdog/.
  Watchdog {
    pluginManager: pm
    theme: ts.theme
  }

  // the desktop's right-click menu, in the panel look: off until Control Center ->
  // Context menu turns it on
  DesktopMenu {
    theme: ts.theme
  }

  // the focused window's live border, in this theme's colours
  Binding { target: WindowBorder; property: "theme"; value: ts.theme }

  // the internet speed test's panel, made the first time it is opened
  SpeedTest {
    theme: ts.theme
  }
}
