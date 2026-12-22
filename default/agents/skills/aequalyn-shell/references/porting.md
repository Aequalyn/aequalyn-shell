# Porting — Aequalyn skill reference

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
