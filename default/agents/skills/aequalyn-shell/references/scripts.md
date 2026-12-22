# Scripts — Aequalyn skill reference

## Scripts — canonical inventory, key commands, safety rules

The directories are the inventory — **run `ls`, don't trust a memorized
list** (this reference deliberately does not enumerate every tool):

```sh
ROOT=${AEQUALYN_ROOT:-/usr/share/aequalyn}   # installed tree; dev checkout: $HOME/Projects/aequalyn
ls "$ROOT"/bin/aequalyn-* "$ROOT"/variants/*/bin/*        # shared + per-compositor tools
find "${AEQUALYN_SHELL_DIR:-$ROOT/shell}"/tools \
     "${AEQUALYN_SHELL_DIR:-$ROOT/shell}"/variants/*/plugins \
     -path '*/bin/*' -type f 2>/dev/null                  # shell/plugin helpers
```

Installed copies: `~/.local/bin/` (per-user, from `install.sh`) and
`/usr/local/bin/` (system refresh by `aequalyn-update`).

**Usage lives in each script's header.** Every `aequalyn-*` script accepts
`-h`/`--help` and exits 0 printing its header/usage before doing any work
(argparse, its own richer help, or a uniform early intercept — verified
across all of the above, including the compiled labwc helpers). Read the
header before calling or changing arguments; update it when you change the
script, and give new scripts the same treatment. Several are interactive or
root-gated (`askpass`, `gate-rules`, `snapshot*`, `firewall`, `sddm`,
`store` installs): expect a password/confirmation; never call them blindly
from automation. Names below drop the `aequalyn-` prefix.

Load-bearing entry points (everything else: `ls` + `--help`):

- **Session/lifecycle:** `session` (`--runner hyprland|niri|labwc|gaming`),
  `session-start`, `shell-restart`, `compositor` (resolve the runner),
  `qs-ipc` (`call <target> <fn> [args…]`), `update` (sync + install +
  restart; edge = main, stable = newest release tag), `watchdog` (shell
  `tools/watchdog/`: supervisor, `exec-root` gate,
  `test <id> leak|hang|crash`).
- **Settings:** `settings` (`get/set <dotted.path> <json>` — prefer for
  simple edits; the shell watcher reloads), `theme-resolve` (regenerate
  colours/look), `theme`/`themes`/`wallpaper`, `export-settings`/
  `import-settings`, `restore-defaults`.
- **Compositor generators:** niri — `niri-apply` (look/input KDL),
  `niri-look`, `niri-layout` (column width only), `niri-rules`/
  `niri-layer-rules` (`list|set '<json>'`), `niri-keys`, `niri-binds`,
  `niri-cursor`, `niri-monitors`, `idle-niri`. labwc — `labwc-apply`
  (rc.xml), `labwc-binds`, `labwc-monitors`, `labwc-workspace(s)`,
  `idle-labwc`, `gestures`, `pointer`. Hyprland — `hypr-apply`,
  `hyprbars`, `idle`, plus `layout` (38-layout catalogue, Hyprland side).
- **Windows/apps:** `launch` (`[--cwd DIR] [--terminal] -- <cmd…>`),
  `webapp` (see ecosystem ref), `game` (gaming slots), `record`,
  `screenshot`, `universal` (Super+C/V/X/A translation on niri/labwc).
- **System:** `store` (`check|install|update|remove`), `pkg-install`,
  `pkg-aur-install`, `snapshot*` (Snapper+Limine via the gate), `firewall`,
  `sddm`, `gate-rules`, `keyring`, lock family (`lock*`, `apply-lock`),
  `logout`, `remove-compositor`, `restore-defaults`.
- **Plugin-owned helpers** (call through the plugin/IPC, not PATH):
  `aequalyn-fm`, `clipscape`, `altscape-binds`/`altscape-held`,
  `keybinds-sync`, shell `tools/` wifi/vpn helpers and `aequalyn-live-run`.
  `wayland-wall` is sandbox infrastructure, not a user command.
