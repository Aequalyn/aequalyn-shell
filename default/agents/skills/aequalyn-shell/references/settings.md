# Settings — Aequalyn skill reference

## Settings model

- State: `~/.config/aequalyn/settings.json`, written atomically (tmp + mv)
  by `AequalynSettings` (`settings/AequalynSettings.qml`). Sections:
  `appearance`, `power`, `dock`, `atelier`, `barStyle`, … plus one per
  compositor: `hyprland`, `niri`, `labwc`.
- `_data()` builds the compositor section as `Object.assign({}, diskSection,
  { shell-owned keys })`: keys this file owns (sliders/toggles bound to its
  properties) always win; keys owned by the compositor's helper tools are
  preserved from disk. **Never flip that order** (a moved slider once saved
  its old value back). Helper-tool-owned keys on niri: `columnWidth`,
  `layouts`, ring/colours/blur/shadow keys (`aequalyn-niri-look`),
  `windowRules`, `layerRules`. The shell also keeps the `hyprland:` section
  written in step with current values.
- External edits (tools, agents, imports) are picked up live: the watcher
  reloads `settings.json` and re-applies (niri/labwc look, Hyprland apply,
  idle). Tools that write settings must still render their KDL/Lua/XML.
- A generator reads a foreign compositor's section **only before its own
  section exists** (migration); afterwards missing keys take that
  compositor's defaults, never stale cross-section values.
