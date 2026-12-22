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
- Layouts live in the catalogue script `aequalyn-layout` (`aequalyn/bin/`;
  `list|current|set|next|prev|cycle`, JSON in `~/.config/aequalyn/layouts.json`)
  and are applied by the shell's custom-layouts plugin with real window
  geometry — the thing niri/labwc cannot do. Workspaces with no picked
  layout fall back to Hyprland's own `dwindle|master|scrolling`.
- Idle/lock: `hypridle` + `hyprlock` via `aequalyn-idle` (generated config
  from the Power settings); portal is `xdg-desktop-portal-hyprland`.
  Webapp keybinds (`Super+Shift+<key>`) are generated into
  `~/.config/hypr/webapps.lua` by `aequalyn-webapp sync`.
- Dispatch: prefer Lua-era `hyprctl dispatch 'hl.dsp.…(...)'` forms that
  match `hyprland.lua`; avoid deprecated string dispatch/eval paths.
  Errors: first `ERROR: Failed to load configuration` + caused-by chain;
  layers via `hyprctl layers` (mind `HYPRLAND_INSTANCE_SIGNATURE` outside
  the session env). Gaming is this variant with another config — see
  `gaming.md`.
