---
name: aequalyn-shell
description: Develop the Aequalyn QuickShell desktop on Hyprland, niri, labwc and the gaming session (QML, plugins, bar, docks, settings, themes, store, security, watchdog, updates).
---

# Aequalyn Shell — development skill

Read this before editing the QuickShell desktop in any variant tree
(`variants/hyprland`, `variants/niri`, `variants/labwc` of `aequalyn-shell`),
the shared `common/` tree, or the installed copies.

## Session model — read this first

- The desktop is **one long-running `qs` process per session**, started by
  `aequalyn-session-start` under `aequalyn-watchdog`. Never start standalone
  Quickshell instances for components; sandboxed plugins are separate `qs`
  processes **only** under the watchdog supervisor.
- After editing QML: `aequalyn-watchdog restart shell` (or
  `aequalyn-shell-restart`). Copy changed files to the live config dir first
  (see Deploy). Plugin/sandbox restarts go through the watchdog, never by hand.
- Config dirs: Hyprland `~/.config/quickshell`, niri
  `~/.config/quickshell-niri`, labwc `~/.config/quickshell-labwc`; gaming uses
  the Hyprland shell/config (below).

## Where things live

- Repos (edit here): `~/Projects/aequalyn` (bin/ tools, `config/`,
  `install.sh`, `migrations/`), `~/Projects/aequalyn-shell` (this tree),
  `-installer`, `-pkgs`, `-themes`, `-market`, `-lockscreens`.
- Installed (root-owned, read-only — never edit): `/usr/share/aequalyn/`
  (the `aequalyn` repo clone; its `bin/` is also refreshed into
  `/usr/local/bin`) and `/usr/share/aequalyn/shell/` (the `aequalyn-shell`
  clone). `aequalyn-update` syncs both from GitHub (`main` on edge, newest
  released `vA.B.C.D` tag on stable) and re-applies to the home.
- Live copies your edits must reach: variant shell → the config dir above;
  `aequalyn` `bin/*` and `variants/*/bin/*` → `~/.local/bin/`;
  compositor configs → `~/.config/{hypr,niri,labwc}/…`.
- This skill: `default/agents/skills/aequalyn-shell/SKILL.md` is the copy
  provisioned to `~/.agents/skills/` (and claude/codex/pi/gemini equivalents)
  on update. The repo-root `SKILL.md` must stay **identical** to it.

## Variants and porting

- The three variant trees are **authored separately** — no patch step, no
  shared QML branching on the compositor. See `PORTING.md`.
- Compositor-facing change ⇒ land it in every variant, or mark it unsupported
  in that variant's `theme-contract.json` (`rejects`, with reason). Add shared
  `user.json` keys to `accepts` (type/range); add generated snippets to
  `generates`; update `manifests/variant.json` capabilities if user-visible.
- Never: `if compositor === "niri"` inside a variant, imports across variant
  trees, or compositor APIs (`hyprctl`, `niri msg`, `Quickshell.Hyprland`,
  `NiriService`) anywhere in `common/` (`variants.test.js` enforces this —
  including in translated strings that land in `common/i18n/*.js`).

## Layout

- `plugins/` — first-party plugins (bar widgets in `plugins/bar/widgets/`,
  docks, atelier picker, settings, launcher, store, console, …). Entry
  points are `Item`s, never `ShellRoot`.
- Bar is per-screen (`Variants` over `Quickshell.screens`); widgets declare
  `required property var bar` and take `screen` explicitly when needed
  (see `BarSlot.qml`).
- Settings pages: `settings/center/pages/`, registered in `Pages.js`
  (categories, page metadata, search words) and `SettingsIndex.js` (search
  index rows mirror the controls).
- Registry: `Plugins.js` (`{id,label,source,sandbox?,needsRoot?}`) +
  `PluginInfo.js` metadata; `PluginManager.qml` loads/toggles/sandboxes.
  Standard: `PLUGINS.md`. Themes: `THEMES.md`. Security: `SECURITY.md`.

## QML conventions

- `import "root:/…"` for cross-directory QML. Keep the surrounding style;
  comments concise.
- Control Center controls (`CcRow`, `CcSlider`, `CcToggle`, `CcChoice`,
  `CcField`, `CcButton`, `CcNote` in `settings/center/`) translate their own
  `title/sub/hint/text/label/placeholder`. **A `CcChoice` never goes inside a
  `CcRow`**: the row's height ignores trailing content and its title column
  takes all the width, so segments overflow and overlap following rows. Use a
  `RowLayout`: fixed-width label `Text` (180px, elide + HorizontalFit at 80%)
  + `CcChoice { Layout.fillWidth: true }` (see `pages/Bar.qml` quick panels).
  A `ColumnLayout` label in that slot also breaks allocation — keep it a
  single `Text`.
- Sliders save on release (`committed`), steppers commit immediately.
  `CcSlider` with `setting:` writes through `AequalynSettings.apply()`.

## Languages (i18n)

- Every visible string is English in source, translated via `Tr`
  (`import "root:/i18n"`, variant `i18n/` symlinks `common/i18n/`):
  `Tr.t("text", [args])` for new/formatted text (`%1`, never concatenation),
  `Tr.maybe(expr)` around existing bindings.
- Add the row (English + ro/nl/fr/es, tab-separated, same `%1`s) to
  `common/i18n/tables/*.tsv`, then run `python3 common/i18n/build.py`
  (regenerates `ro/nl/fr/es.js` in `common/`). Check layout in French
  (longest). Dates: `Tr.date(...)`, not `Qt.formatDateTime`.
- Single-line labels: `elide` + `fontSizeMode: Text.HorizontalFit` +
  `minimumPixelSize` 80%. Long titles wrap to two lines. Never a label in a
  `Row` without a width.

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

## Themes, plugins, security, IPC

- Themes: `theme-switcher/ThemeSwitcher.qml` exposes `ts.theme` + IPC
  `theme`; `applyTheme` propagates to terminal/lock/browser/Hyprland colours
  (niri writes `colors.kdl`/`look.kdl` instead). Shared state
  (`theme.conf`, `wallpaper.conf`) is symlinked across variants.
- Plugins: `Plugins.js` is the registry; `PluginManager.qml` loads one
  `Loader` per plugin, binds `theme`, handles enable/disable live and
  load-failure grace (10s → retry → off + notify). Store plugins live in
  `~/.local/share/aequalyn/plugins/*/plugin.json`, validated (id, entry,
  group, needsRoot, widget placement, no built-in collisions).
- Security (`SECURITY.md`): first-party trusted plugins run in-process;
  Store/`background` plugins run sandboxed under
  `tools/watchdog/aequalyn-watchdog` (the shell itself runs under it too).
  Root only through the watchdog gate: pinned argv per action,
  `SO_PEERCRED` caller check, escalation window, password via pipe (never
  argv/log). IPC is unauthenticated locally — treat handlers as same-user
  trust level.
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

## Deploy after editing

1. Copy changed shell files to the live config dir
   (`~/.config/quickshell{,-niri,-labwc}/…`), scripts to `~/.local/bin/`,
   compositor snippets to `~/.config/{niri,hypr,labwc}/…` where applicable.
2. Re-run the owning generator if settings/rendering changed
   (`aequalyn-niri-apply`, `aequalyn-niri-rules set …`, `aequalyn-labwc-apply`,
   `hyprctl reload`), then `aequalyn-watchdog restart shell`.
3. On other machines this all happens via `aequalyn-update` (needs sudo for
   `/usr/share/aequalyn` + `/usr/local/bin`); settings are backed up first,
   `migrations/*.sh` run once in name order.

## Testing

```sh
for v in hyprland niri labwc; do timeout 8 qs -p "variants/$v/shell.qml"; done
for t in tests/*.test.js; do node "$t"; done          # in aequalyn-shell
python3 ~/Projects/aequalyn/tests/test_niri_config.py # niri KDL generation
python3 common/i18n/build.py                          # after table edits
niri validate -c ~/.config/niri/config.kdl            # after KDL changes
grim out.png                                          # screenshot layout changes
```
Fault injection: `aequalyn-watchdog test <id> leak|hang|crash`.

## References

- Repos: github.com/Aequalyn/{aequalyn, aequalyn-shell, aequalyn-installer,
  aequalyn-pkgs, aequalyn-market, aequalyn-themes}
- Docs in-tree: `PORTING.md`, `PLUGINS.md`, `THEMES.md`, `SECURITY.md`,
  `Customisation.md`, `LABWC-PORT.md`
- Upstream: Hyprland wiki, niri wiki, labwc docs, Quickshell docs
  (quickshell.org), Qt QML reference.
