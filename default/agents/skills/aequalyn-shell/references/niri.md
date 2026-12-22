# Niri — Aequalyn skill reference

## niri (`variants/niri`)

- Config is KDL. `~/.config/niri/config.kdl` includes `aequalyn.kdl`
  (shipped, `variants/niri/config/niri/`), which includes generated files in
  `~/.config/niri/aequalyn/`: `env`, `look`, `colors`, `keys`, `user-keys`,
  `altscape`, `outputs`, `cursor`, `input`, `window-rules`, `layer-rules`.
  Per-user rules are included **last** so they win over Aequalyn's built-ins.
- Generators (in `aequalyn/variants/niri/bin/`, installed to `~/.local/bin`):
  `aequalyn-niri-apply` (look.kdl + input.kdl from `niri.*` settings),
  `aequalyn-niri-look` (Window look edits), `aequalyn-niri-layout`
  (Arranging: column width + scrolling only), `aequalyn-niri-rules` /
  `-layer-rules` (Window/Layer rules pages), `-keys`/`-binds`, `-cursor`.
  `aequalyn-session-start` seeds the generated files empty so niri never
  warns about missing optional includes; tools re-render on change and the
  live compositor reloads the config file by itself.
- niri has **no geometry/focus-grab API**: no rect layouts, no per-workspace
  layout cycling, no snap. Arrange = scrolling columns + column width
  (25/33/42/50/75/100% in `niri.columnWidth`, rendered as
  `default-column-width`; applied live to open windows and to new ones).
  Window rules are the per-app mechanism (matchers are regexes; later rules
  override, properties can be set but not unset — Booleans need
  On/Off/Not-set choices). Validate edits: `niri validate -c
  ~/.config/niri/config.kdl`. Version here is 26.04 — the wiki's newest
  pages describe newer features; check a property with `niri validate`
  before wiring it (e.g. `offscreen-fps` is rejected by 26.04).
