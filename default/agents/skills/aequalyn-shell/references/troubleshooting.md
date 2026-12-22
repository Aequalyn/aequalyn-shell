# Troubleshooting — Aequalyn skill reference

## Symptom → diagnosis → fix → verify

Work top-down: capture evidence first (log line, screenshot, `git diff`),
change one thing, re-check the same symptom. Commands use the live install;
in a dev checkout add the repo paths from `scripts.md`.

### Shell won't start / blank desktop / restart loop

| Check | How |
|---|---|
| Supervisor state | `aequalyn-watchdog status` |
| Supervisor + shell logs | `~/.local/state/aequalyn/watchdog.log`, `~/.local/state/aequalyn/logs/` |
| QML load error | `timeout 8 qs -p ~/.config/quickshell{,-niri,-labwc}/shell.qml` — read the first `ERROR` + caused-by chain (diagnosis only; don't leave a second instance running) |
| Session journal | `journalctl --user -e` around the failure time |
| Recovery | `aequalyn-watchdog restart shell`; if the config itself is broken, fix the QML error first — restarting won't help |

### A setting change does nothing

1. Is the key shell-owned or tool-owned? (Settings model in `settings.md`.)
   Shell-owned sliders write through `AequalynSettings.apply()`; tool-owned
   keys (niri look/rules, column width) need their generator re-run.
2. Check the rendered file actually changed (`look.kdl`, `input.kdl`,
   `window-rules.kdl`, Hyprland fragments) — if not, the generator didn't
   run or read a different section (foreign-section fallback only applies
   before the compositor's own section exists).
3. Validate compositor config (`niri validate -c ~/.config/niri/config.kdl`,
   `hyprctl reload`) and restart the shell. Watcher reloads external
   `settings.json` edits; a stale value usually means ownership/order, not
   caching — see the `_data()` rule in `settings.md`.

### Windows wrong size / wrong place (niri)

- Column width: `niri.columnWidth` in settings **and**
  `default-column-width` in `look.kdl` must agree — regenerate with
  `aequalyn-niri-apply`. Opening-time properties only apply to *new*
  windows; continuous ones (opacity, blur) apply live.
- A per-app rule not firing: rules run in order, later wins, and the
  user's `window-rules.kdl`/`layer-rules.kdl` include **last**. Check
  matchers with `niri msg windows` / `niri msg layers` values, and remember
  app-id+title on one `match` line must *both* match. Floating windows have
  no column width.
- Hyprland workspace pills shifted: `r~N` positioning — persistent id
  blocks in `hyprland.lua` (see `hyprland.md`), never number by `w.id`.

### GUI looks wrong (overflow, clipping, overlap)

Screenshot first: `grim out.png`. Usual causes: a `CcChoice` inside a
`CcRow` (use label + full-width choice in a `RowLayout` — `qml-i18n.md`),
a long untranslated-length label without elide/HorizontalFit, or a label
in a `Row` without a width. Check French for length.

### Text untranslated / wrong language

English source string must exist verbatim as a TSV key; add the row to
`common/i18n/tables/*.tsv` and run `python3 common/i18n/build.py` (in a
checkout). Concatenated strings won't match — use `Tr.t("…%1…", [x])`.
Language follows Control Center → System → Language (`auto` = system).

### Plugin won't load / acts up

`qs ipc call plugins list`; check `~/.local/state/aequalyn/logs/` for the
plugin and `watchdog.log` for sandbox/grace-period notes (10s grace →
retry → off + notify). Toggle via Control Center or
`aequalyn-watchdog disable|enable <id>` paths in `ecosystem.md`. Fault
injection to reproduce deliberately: `aequalyn-watchdog test <id>
leak|hang|crash`. Store plugins: validate `plugin.json` first (id, entry,
group, needsRoot, widget placement).

### Script misbehaves / wrong arguments

Read the header first (`<script> --help` prints it, exit 0, no work done).
Check the owning generator's rendered output rather than guessing state.
Root-gated helpers (`snapshot*`, `firewall`, `store` installs) must go
through the watchdog gate — if the approval window never appears, check
`aequalyn-gate-rules` and `watchdog.log`, don't add ad-hoc `sudo`.

### labwc workspaces misbehave

Never re-bind workspace keys in rc.xml (shell-mediated Super+N loop —
`labwc.md`). State comes from `aequalyn-labwc-workspaces state`; monitors
from `aequalyn-labwc-monitors restore` + `wlr-randr`.

### Gaming session stuck

`aequalyn-game state` shows slots; `aequalyn-game close <slot>` frees one.
Console workspace is 6 (apps 7 on a second screen). No idle lock there by
design — if the screen sleeps in gaming, hypridle wasn't killed: re-enter
the session rather than editing idle settings.

### Update broke something / settings lost

Updates back settings up first: `~/.local/state/aequalyn/backups/`.
Re-run `aequalyn-update` (idempotent; migrations retry when recorded
exit 3 = not ready). `aequalyn-restore-defaults` reverts theme/bar/fonts
to shipped defaults; `aequalyn-import-settings` restores an exported
profile. Migrations are recorded in `/var/lib/aequalyn/migrations.done`.

### Webapp opens in the wrong browser / wrong icon

Per-app `browser` in `~/.config/aequalyn/webapps.json` wins over the
global one. Preview the exact launch with
`AEQUALYN_WEBAPP_DRY_RUN=1 aequalyn-webapp launch <slug>`, then
`aequalyn-webapp sync` to rewrite desktop
entries/icons after edits.

## Bugfix recipe

1. **Reproduce**: capture the exact symptom (log excerpt, screenshot,
   command + output). No fix without a reproduction you can re-run.
2. **Isolate**: load-check the suspect config (`qs` load test,
   `niri validate`, script `--help` + one normal dry run); bisect by
   disabling the newest change (git stash/diff), not by guessing.
3. **Locate the owner**: docfind or the index above → the file/tool that
   owns the behavior (settings ownership, generator, plugin). Fix there,
   not at the symptom's surface.
4. **Fix minimal**: smallest change in the owning tree(s); port per
   `porting.md` if compositor-facing.
5. **Regression test**: run the nearest existing suite (Testing in
   `deploy-test.md`); if the bug is untested, add the smallest test that
   fails before / passes after (node suite in `tests/` or python suite in
   core `tests/`).
6. **Verify live**: deploy (copy + regenerate + restart), re-run the
   original reproduction, screenshot if visual. Then commit (split
   feature/i18n where applicable, as in recent history).
