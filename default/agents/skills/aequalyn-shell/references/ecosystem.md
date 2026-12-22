# Ecosystem — Aequalyn skill reference

## Themes, plugins, security, IPC

- Themes: `theme-switcher/ThemeSwitcher.qml` exposes `ts.theme` + IPC
  `theme` (`wallpaper|follow|set|reapply|reload|current|toggle`).
  `applyTheme(t)` is the single propagation path — palette to terminal,
  lock screen, GTK/KDE, browser policy, Nautilus, and compositor accents
  (Hyprland `colors.lua`; niri `colors.kdl`/`look.kdl` via
  `aequalyn-theme-resolve` + the look tool). Folder themes go through
  `setFolderTheme(id)` (writes `theme.conf`, `aequalyn-themes set`, updates
  the `~/.config/aequalyn/current/theme` symlink). Shared state
  (`theme.conf`, `wallpaper.conf`, wallpaper-theme.json) is symlinked across
  variants — never copy a seed over a symlink. Picker UI is the atelier
  plugin; its settings pages are `Theme.qml`/`Picker.qml`. Full rules:
  `THEMES.md`.
- Plugins: `Plugins.js` is the registry (`{id,label,source,sandbox?,
  needsRoot?}` — the only place to register); `PluginInfo.js` carries icon,
  group (`screen|key|background`), keys, page, about. `PluginManager.qml`
  loads one `Loader` per plugin, binds `theme` (docks also `shellTheme`),
  toggles live without restart, and applies load-failure grace (10s →
  forced retry → off + notify). Store plugins live in
  `~/.local/share/aequalyn/plugins/*/plugin.json`, validated (id regex,
  entry file, group, needsRoot, bar-widget placement by plugin id, no
  built-in id collisions). Widget contract: `required property var bar`,
  explicit `screen`. IPC: `plugins rescan|reload <id>|list`.
- Security (`SECURITY.md`): first-party trusted plugins run in-process;
  Store/`background` plugins run sandboxed under
  `tools/watchdog/aequalyn-watchdog` (the shell itself runs under it too;
  RAM budgets, heartbeat, failure turn-off, refuses to run as root). Root
  only through the watchdog gate: actions declare pinned argv, caller is
  pinned via `SO_PEERCRED` + `/proc` ancestors, the escalation window names
  plugin + exact command, password goes to `sudo -S` on a pipe (never
  argv/log), 2-minute timeout = denial, and only `aequalyn-gate-rules`'
  fixed list may be auto-allowed. A tripwire kills/counts foreign
  `sudo/pkexec/su/doas` in plugin trees. Honest limits: 3s `/proc` sampling
  can miss short runs, and same-user code can do anything the user can —
  the gate is consent/audit, not a wall. Hotspots to avoid adding to:
  string-interpolated `sh -c` in QML, desktop-`Exec` via shell, colours
  interpolated into shell commands. IPC is unauthenticated locally — treat
  handlers as same-user trust level.
- IPC targets: `aequalyn` (Control Center: `settings`, `page`, `plugin`,
  `reveal`, …), `theme`, `wallpaper`, `atelier`, `bar`, `dock`, `plugins`,
  `watchdog`, `sandbox`, per-plugin ids, `aequalyn-fm`. Check with
  `qs ipc show`.
## Web apps

- `aequalyn-webapp` (`aequalyn/bin/`): state `~/.config/aequalyn/webapps.json`
  (`{version, browser, apps[{name,slug,url,key,icon,category,browser?}]}`).
  Per-app `browser` overrides the global one. `sync` writes desktop entries +
  icons and the Hyprland keybind lua. Test without launching:
  `AEQUALYN_WEBAPP_DRY_RUN=1 aequalyn-webapp launch <slug>`.
