# Gaming — Aequalyn skill reference

## Gaming session (`--runner gaming`)

- Gaming **is the Hyprland variant** with a different compositor config:
  `aequalyn-session --runner gaming` runs Hyprland with
  `~/.config/aequalyn/gaming/hyprland.lua`, sets `AEQUALYN_GAMING=1`, and the
  shell loads the `console` plugin (`plugins/console/`).
- No idle lock/screen-off/suspend (a controller is not idle input — hypridle
  is killed), no hyprbars (games are fullscreen, no titlebars).
- Games: `aequalyn-game` (in `aequalyn/bin/`) manages five slots (workspaces
  1–5) + console workspace 6 (+apps workspace 7 on a second screen), gamescope
  fullscreen where applicable; state in `$XDG_RUNTIME_DIR/aequalyn/games.json`.
  The updater restarts a running console/game session's pad reader too.
- `aequalyn-game` surface: `list` (Steam/Lutris/Heroic/Minecraft launchers'
  games + apps filed as games), `run <id> [slot]` or `run -- <command…>`
  (blocks until the game ends, then frees the slot), `focus <slot>`,
  `resume`, `close <slot>`, `state`, `screen [auto|name] [--mirror/--split]`,
  `apps`/`app <desktop-id>` (max five apps over the console), `window
  focus|close <address>`, `cycle next|prev`. Launcher-hosted games hide the
  launcher window while running; ROMs launch the system's emulator when one
  is installed. The shell side is the `console` plugin
  (`plugins/console/`: Console.qml/ConsoleView.qml) — it renders slots/apps
  and calls this script; it does not implement launching itself.
- Session plumbing: `aequalyn-session --runner gaming` writes the
  `$XDG_RUNTIME_DIR/aequalyn/gaming` marker, passes
  `AEQUALYN_GAMING_SESSION=true` into the session environment, and falls
  back/restores the normal Hyprland config if the gaming one is missing.
  Desktop entry: `aequalyn/assets/wayland-sessions/aequalyn-gaming.desktop`.
  Test changes with `tests/test_gaming.py` (core repo) plus a real
  `aequalyn-game state`/`screen` call — never by launching a game.
- What the console wears: `style/ConsoleLook.js` (choices, colors; the same file in all
  variants), `AequalynSettings.consoleCfg`/`setConsole` (`settings.json` → `console`),
  `plugins/console/ConsoleWear.qml` (reads the bar through `KitFollow` and the first dock
  from `docks.json`, as both plugins are off there) and the `Gaming` page of the Control
  Center. Tested by `tests/console-look.test.js`.
