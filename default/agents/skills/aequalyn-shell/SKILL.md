---
name: aequalyn-shell
description: Develop the Aequalyn QuickShell desktop on Hyprland, niri, labwc and the gaming session (QML, plugins, bar, docks, settings, themes, store, security, watchdog, updates). Use for shell/UI/variant work; for core-repo install, bin/ scripts and migrations use the aequalyn skill.
---

# Aequalyn Shell — development skill (router)

This skill is split for progressive disclosure: **this file always;
open the one reference for your task before editing.** Matching by hand
works; matching by search is faster:

```sh
python3 ~/.agents/skills/aequalyn-shell/scripts/docfind.py <words...>  # e.g. column width niri
# from an aequalyn-shell checkout instead:
python3 default/agents/skills/aequalyn-shell/scripts/docfind.py <words...>
```

References live next to this file in `references/` (`porting.md`,
`qml-i18n.md`, `settings.md`, `hyprland.md`, `niri.md`, `labwc.md`,
`gaming.md`, `ecosystem.md`, `scripts.md`, `deploy-test.md`,
`troubleshooting.md`). The
repo-root `SKILL.md` is a symlink to this file — one source of truth.
Topic → reference: settings not landing → `settings.md`; GUI overflowing
or untranslated text → `qml-i18n.md`; a script/command → `scripts.md`;
compositor quirk → its file; shipping/testing → `deploy-test.md`;
themes/plugins/security/webapps → `ecosystem.md`; something broken →
`troubleshooting.md`.

## Session model — read this first

- The desktop is **one long-running `qs` process per session**, started by
  `aequalyn-session-start` under `aequalyn-watchdog`. Never start standalone
  Quickshell instances for components; sandboxed plugins are separate `qs`
  processes **only** under the watchdog supervisor.
- After editing QML: copy files to the live config dir first (Deploy in
  `deploy-test.md`), then `aequalyn-watchdog restart shell` (or
  `aequalyn-shell-restart`). Plugin/sandbox restarts go through the
  watchdog, never by hand.
- Config dirs: Hyprland `~/.config/quickshell`, niri
  `~/.config/quickshell-niri`, labwc `~/.config/quickshell-labwc`; gaming
  uses the Hyprland shell/config (see `gaming.md`).

## Start here — task recipes

**Add/change a Control Center setting (end to end):** (1) add the control
to the page (`CcSlider/CcChoice/CcToggle`, respecting the `CcChoice`
placement rule in `qml-i18n.md`); (2) decide ownership — shell-owned: add
the property to `AequalynSettings.qml`, wire `_data()` **and** `load()`;
tool-owned (niri look/rules, labwc): add the key to the generator tool
instead (see `settings.md`); (3) teach the generator to render it and
validate (`niri validate`, `hyprctl reload`, rc.xml parse); (4) add the
`SettingsIndex.js` search row; (5) translate every new string
(`qml-i18n.md`); (6) deploy + restart + screenshot (Deploy/Testing).

**Add/change a compositor-facing feature:** follow `PORTING.md` — variant
ownership first, `theme-contract.json` accepts/rejects, `generates` list,
manifest capabilities, then per-variant load checks. Mark unsupported
explicitly; never branch on the compositor inside a variant. Details in
`porting.md`.

**Add/change a script:** put it in the owning tree (`aequalyn/bin/`,
`variants/<runner>/bin/`, shell `tools/` or a plugin's `bin/`); header
docstring with purpose + usage; `-h`/`--help` exits 0 before any work
(argparse or the uniform intercept — see `scripts.md`); no side effects on
help; root/interactive scripts go through the gate/askpass patterns.
Verify: `<script> --help`, `<script> -h`, one normal run.

**Add/change a plugin:** registry entry + `PluginInfo.js` metadata; entry
point is an `Item`; bar widgets follow the `bar`/`screen` contract; declare
`sandbox`/`needsRoot` honestly (pinned argv only); IPC via a named
`IpcHandler`; load-failure grace is the manager's job (`ecosystem.md`,
full standard in `PLUGINS.md`).

**Fix a bug:** reproduce → isolate (load checks, logs, bisect the newest
change) → fix in the owning file → add/extend the nearest regression test →
verify live with the original reproduction. Symptom table and the full
recipe: `troubleshooting.md`.

## Where things live

- Source repos: `aequalyn` (bin/ tools, `config/`, `install.sh`,
  `migrations/`), `aequalyn-shell` (this tree), `-installer`, `-pkgs`,
  `-themes`, `-market`, `-lockscreens`. **Dev checkouts are optional**: on
  the maintainer's machine they live in `~/Projects/…`; a normal user's
  machine has no checkout — detect with `test -d` and fall back to the
  installed tree + live copies below. Never assume `~/Projects` exists.
- Installed (root-owned, read-only — never edit): `/usr/share/aequalyn/`
  (its `bin/` also refreshed into `/usr/local/bin`) and
  `/usr/share/aequalyn/shell/`. `aequalyn-update` syncs both from GitHub
  (`main` on edge, newest released `vA.B.C.D` tag on stable) and
  re-applies to the home.
- Live copies edits must reach: variant shell → its config dir;
  `aequalyn` `bin/*` and `variants/*/bin/*` → `~/.local/bin/`;
  compositor configs → `~/.config/{hypr,niri,labwc}/…`.
- XDG layout on installed systems: config in `~/.config/` (shells,
  compositors, `aequalyn/settings.json`), per-user scripts in
  `~/.local/bin/` (system copies also refreshed into `/usr/local/bin/`),
  data in `~/.local/share/` (webapp entries/icons, Store plugins, themes),
  state in `~/.local/state/aequalyn/`. Honour `$XDG_CONFIG_HOME` /
  `$XDG_DATA_HOME` / `$XDG_STATE_HOME` when set; `/usr/share/aequalyn/`
  stays read-only installed source.
- This skill: `default/agents/skills/aequalyn-shell/` is provisioned to
  `~/.agents/skills/` (and claude/codex/pi/gemini equivalents) on update,
  references and `scripts/docfind.py` included. Repo-root `SKILL.md` is a
  symlink to it. The core repo's `SKILL.md` is provisioned alongside it as
  the `aequalyn` skill (linked to the resolved core tree by
  `aequalyn-provision-user`).

## Variants and porting (short form)

- The three variant trees are **authored separately** — no patch step, no
  shared QML branching on the compositor.
- Compositor-facing change ⇒ land it in every variant, or mark it
  unsupported in that variant's `theme-contract.json` (`rejects`, with
  reason); shared `user.json` keys go to `accepts`; generated snippets to
  `generates`; user-visible changes update `manifests/variant.json`.
- Never: `if compositor === "niri"` inside a variant, imports across
  variant trees, or compositor APIs (`hyprctl`, compositor IPC,
  `Quickshell.Hyprland`, `NiriService`) anywhere in `common/` — including
  translated strings (`variants.test.js` enforces; reword such strings,
  e.g. “niri's pick-window message”).

## Layout (short form)

- `plugins/` — first-party plugins; bar widgets in `plugins/bar/widgets/`
  (`required property var bar`, explicit `screen`, see `BarSlot.qml`);
  entry points are `Item`s, never `ShellRoot`.
- Settings pages: `settings/center/pages/`, registered in `Pages.js` and
  mirrored in `SettingsIndex.js`. Registry: `Plugins.js` + `PluginInfo.js`;
  manager `PluginManager.qml`. Details: `porting.md`, `ecosystem.md`.

## Non-negotiables (details in references)

- Every `aequalyn-*` script accepts `-h`/`--help`, exit 0, before any work;
  usage lives in its header — read it first, and never probe an unfamiliar
  script blindly. Root/interactive ones expect a password/confirmation.
- Settings ownership: `_data()` is disk-section first, shell-owned keys
  last (never flip); helper-tool keys survive shell saves; a generator
  reads a foreign compositor's section only before its own exists.
- niri: no geometry API — Arrange is column widths; per-user rules include
  last and win; validate KDL with `niri validate` (26.04 rejects newer
  wiki properties). Hyprland: `r~N` persistent blocks (see `hyprland.md`).
  labwc: rc.xml rendered whole, workspace keys shell-mediated.
- Visible strings go through `Tr` + TSV tables + `build.py` (see
  `qml-i18n.md`); check French layout.
- Root only through the watchdog gate; IPC is same-user trust
  (`ecosystem.md`).

## Testing (short form)

Per-variant `qs` load checks, `tests/*.test.js` loop,
`test_niri_config.py`, i18n build, `niri validate`, `grim` screenshots —
exact commands in `deploy-test.md`.
