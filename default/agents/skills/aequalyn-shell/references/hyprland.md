# Hyprland — Aequalyn skill reference

## Hyprland (`variants/hyprland`)

- Config is Lua (`config/hypr/hyprland.lua` in `aequalyn`, installed to
  `~/.config/hypr/hyprland.lua`); `hyprctl reload` to apply. Rendered from
  settings by `aequalyn-hypr-apply` (gaps, borders, blur, layout, …).
- Workspaces: `r~N` = Nth workspace **on that monitor** (by global id), not
  id N. Hyprland destroys empty workspaces, shifting positions — reserve a
  persistent id block of 10 per monitor (`hl.workspace_rule({workspace =
  tostring(id), monitor = mon.name, persistent = true})`) and number bar
  pills by position in the monitor's id-sorted list, never by `w.id`.
- Capabilities other variants lack: custom layouts (38 presets, per-workspace
  cycling Super+L), snap grid (Super+G), night-light shader, hyprbars
  titlebars (loaded late by `aequalyn-hyprbars`, ~10s after start — loading
  earlier crashes Hyprland), hyprcursor, lock designs.
