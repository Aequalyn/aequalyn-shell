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
