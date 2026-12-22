# Scripts — Aequalyn skill reference

## Scripts — what exists, what they do, how to call them

Canonical inventories (run these; never guess a name or its flags):

```sh
ls ~/Projects/aequalyn/bin/aequalyn-*                       # ~70 shared tools
ls ~/Projects/aequalyn/variants/<runner>/bin/*              # per-compositor tools
find ~/Projects/aequalyn-shell/tools \
     ~/Projects/aequalyn-shell/variants/*/plugins \
     -path '*/bin/*' -type f                                # shell/plugin helpers
```

Installed copies: `~/.local/bin/` (per-user, from `install.sh`) and
`/usr/local/bin/` (system refresh by `aequalyn-update`). **Usage lives in
each script's header** — read it before calling or changing its arguments,
and update the header when you change a script. Every `aequalyn-*` script
accepts `-h`/`--help` and exits 0 printing its header/usage (many via
argparse or their own richer help; the rest via a uniform early intercept —
verified across `bin/`, `variants/*/bin/`, shell `tools/` and plugin `bin/`,
including the compiled labwc helpers). When adding a script, the intercept
(or argparse) is part of shipping it. Several are interactive or
root-gated (`askpass`, `gate-rules`, `snapshot*`, `firewall`, `sddm`,
`store` installs): expect a password/confirmation; never call them blindly
from automation. Names below drop the `aequalyn-` prefix.

- **Session/lifecycle:** `session` (`--runner hyprland|niri|labwc|gaming`),
  `session-start`, `shell-restart`, `shell-{hyprland,niri,labwc}` wrappers,
  `compositor` (resolve the runner), `watchdog` (shell `tools/watchdog/`:
  supervisor, `exec-root` gate, `test <id> leak|hang|crash`), `qs-ipc`
  (`call <target> <fn> [args…]` without `qs` config discovery),
  `provision-user` (link agent skills), `detect` (hardware/profile, in
  installer), `boot` (`status`/`tune` boot times), `update` (sync + install
  + restart; edge = main, stable = newest release tag).
- **Settings/state:** `settings` (`get/set <dotted.path> <json>` on
  `settings.json` — prefer it over hand-editing for simple changes; the shell
  watcher reloads), `theme-resolve` (regenerate colours/look for the current
  theme), `theme`, `themes`, `builtin-themes`, `wallpaper`, `apply-palette`,
  `app-themes`, `nautilus-palette`, `apply-fonts`, `browser`, `browser-theme`,
  `default-apps`, `export-settings`/`import-settings` (profile transfer),
  `restore-defaults`, `clock`, `fastfetch`, `temperature`, `battery-limit`,
  `bluetooth-audio` (system readings/actions behind bar widgets).
- **Compositor generators:** niri — `niri-apply` (look/input KDL),
  `niri-look` (`status|set|theme-colors`), `niri-layout`
  (`list|current|status|set|width|apply…`, scrolling + column width only),
  `niri-rules`/`niri-layer-rules` (`list|set '<json>'`),
  `niri-keys`, `niri-binds`, `niri-cursor`, `niri-monitors`, `idle-niri`,
  `qt-screen-fix`. labwc — `labwc-apply` (rc.xml), `labwc-binds`,
  `labwc-cursor`, `labwc-monitors`, `labwc-theme`, `labwc-workspace(s)`,
  `idle-labwc`, `gestures`, `pointer`. Hyprland — `hypr-apply`,
  `hyprbars` (builds/loads the titlebar `.so`), `idle`.
- **Windows/apps:** `layout` (the 38-layout catalogue:
  `list|current|set|next|prev|cycle` — Hyprland shell side), `launch`
  (`[--cwd DIR] [--terminal] -- <cmd…>`, scale-aware app start), `webapp`
  (above), `game` (gaming slots; see Gaming), `record` (screen recorder),
  `screenshot`, `universal` (Super+C/V/X/A → app shortcuts on niri/labwc via
  `wtype`), `pad` (gaming controller reader).
- **System/root-gated:** `store` (`check|install|update|remove` for plugins,
  themes, cursors, wallpaper packs, looks, AppImages), `pkg-install`,
  `pkg-aur-install`, `add-packages`, `snapshot`/`snapshot-manager`/
  `snapshot-restore-run` (Snapper + Limine via the watchdog gate),
  `firewall` (nftables render/apply), `sddm`, `gate-rules` (fixed sudoers
  allowlist), `askpass` (graphical password prompt), `keyring`, `dpms`,
  lock family (`lock`, `lock-face`, `lock-info`, `lock-media`,
  `lock-stranded`, `lock-wake`, `apply-lock`), `logout`,
  `remove-compositor`, `plymouth-calibrate`, `qt5-dialogs`,
  `gparted`/`discord-patch` (compat helpers), `ai-tool`.
- **Plugin-owned helpers** (call through the plugin/IPC, not PATH):
  `aequalyn-fm` (file-manager daemon), `clipscape`, `altscape-binds`,
  `altscape-held`, `keybinds-sync` (preserves user binds across labwc
  rc.xml rewrites), shell `tools/` (`aequalyn-vpn`, `aequalyn-wifi-*`,
  `aequalyn-live-run` test harness). `wayland-wall` is the walled-plugin
  sandbox's only screen connection — infrastructure, not a user command.
