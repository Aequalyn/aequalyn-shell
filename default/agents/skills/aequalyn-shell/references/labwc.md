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
