# Labwc — Aequalyn skill reference

## labwc (`variants/labwc`)

- Config is `rc.xml`, rendered whole by `aequalyn-labwc-apply` from
  `settings.json` (`labwc:` section, falling back to `niri:` then
  `hyprland:` only until a labwc section exists). User keybind edits are
  preserved across rewrites by `keybinds-sync` (keydowns in
  `labwc/aequalyn/keybinds.json`).
- Monitors via `aequalyn-labwc-monitors` + `wlr-randr` (labwc has no outputs
  config); workspace switching is shell-mediated (`aequalyn-labwc-workspace`,
  synthesised Super+N) — never re-bind those keys in rc.xml (re-entry loop).
- No shell-side layout cycling or window geometry: Arrange/Window-look
  pages are mostly explanatory; tiling/floating is labwc's own. Capabilities:
  window snapping, monitor config/live-apply (see `LABWC-PORT.md`).
- Session start also runs `aequalyn-labwc-apply`, `aequalyn-idle-labwc`
  (swayidle) and `aequalyn-labwc-monitors restore` (Screens' saved outputs,
  since labwc itself has none). Lock is swaylock; portal is
  `xdg-desktop-portal-wlr`.
- Workspace state comes from the ext-workspace-v1 helper
  (`aequalyn-labwc-workspaces state|watch|goto N`, C source in
  `aequalyn/variants/labwc/src/` with `build-*.sh` rebuild scripts);
  `aequalyn-gestures` (same dir, source-built) turns 3-finger swipes into
  workspace switches by reading libinput directly. The window switcher's
  shortcut follows `AEQUALYN_ALTSCAPE_SHORTCUT` (alt|super|off) — off hands
  Alt+Tab back to labwc's own switcher.
- Per-variant bin helpers beyond apply: `labwc-binds`, `labwc-cursor`,
  `labwc-theme`, `gestures`, `pointer`, plus idle/monitors above. Anything
  labwc cannot expose (per-workspace layouts, geometry presets) is shown
  read-only in settings, not faked.
