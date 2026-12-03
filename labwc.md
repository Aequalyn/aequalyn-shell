# Porting the Aequalyn shell to labwc

This document is the design for a third variant, `variants/labwc/`, alongside
`variants/hyprland/` and `variants/niri/`. It follows the rules in `PORTING.md`:
a variant is a full, standalone tree; no patch generator, no compositor
branches inside shared files, no imports from another variant.

## Why labwc is different

labwc is an Openbox-style, wlroots-based compositor. It deliberately exposes
no compositor-specific IPC or layout engine: configuration is XML (`rc.xml`),
workspaces are global across all outputs, window snapping is built in, and
integration with the rest of the desktop happens through standard Wayland
protocols (`ext_workspace_manager_v1`, `zwlr_foreign_toplevel_manager_v1`,
`zwlr_layer_shell_v1`, `wlr-output-management`). This is closer to niri than to
Hyprland, but without niri's JSON event stream or scrollable tiling.

Consequences for the shell:

- **No compositor-specific IPC.** There is no `labwc msg`, but wlroots'
  `ext-workspace-v1` exposes the real workspace list, active state and an
  activate request, so `LabwcService` reads and drives workspaces through that
  protocol instead of guessing. Window state still comes from `ToplevelManager`.
- **Global workspaces.** One workspace set covers every output, so the bar's
  per-monitor filtering collapses to "show the same pills everywhere".
- **No custom layouts.** The 38 Aequalyn layouts and the snap-layout plugin's
  compositor calls do not apply; labwc's own `SnapToEdge`/regions are used.
- **No compositor blur / per-window opacity / rounding control.** The shell
  keeps its painted fallbacks.
- **Monitor changes need a reload.** labwc reads `rc.xml`/outputs via
  `wlr-randr`; live apply is not available.

## Variant skeleton

`variants/labwc/` is seeded from `variants/niri/` and then de-nirified:

- `manifests/variant.json` — id `labwc`, config dir `~/.config/quickshell-labwc`,
  data dir `~/.config/aequalyn/labwc`, compositor config `~/.config/labwc/rc.xml`,
  packages `labwc swaylock swayidle xdg-desktop-portal-gtk xdg-desktop-portal-wlr
  wlr-randr libinput wtype`.
- `plugins/compositor/LabwcService.qml` — singleton exposing the same surface as
  `NiriService` (`workspaces`, `windows`, `outputs`, `focusedWorkspace`,
  `focusedWindow`, `focusedMonitor`, `available`, `activateWorkspace`,
  `focusWindow`, `closeWindow`, `reload`, `resync`) so the rest of the tree
  keeps compiling. Windows come from `ToplevelManager`; workspaces come from
  `aequalyn-labwc-workspaces watch` (ext-workspace-v1), and
  `activateWorkspace` sends a real activate request through the same helper.
  Native `W-1`..`W-9` switches therefore update the bar too.
- `Workspaces.qml` filter widened to treat `output === "all"` as global.
- Settings use a `labwc` section in `settings.json` and call
  `aequalyn-labwc-apply` / `aequalyn-idle-labwc`.
- Keybinds page renamed to `KeybindsLabwc.qml`.

## Capability matrix

| Feature | Hyprland | niri | labwc |
|---|---|---|---|
| Bar / docks / launcher / notifications / lock / settings / store | yes | yes | yes |
| Workspaces | per-monitor, r~N | per-output, persistent | global, numbered |
| Window switcher (altscape) | 12 layouts, live previews | the same, icons for previews | the same, icons for previews, one "All windows" group |
| Snap / tiling layouts | 38 layouts | scrollable columns | labwc native snap only |
| Monitor config (Super + O) | live apply | live apply, kept in outputs.kdl | live apply (wlr-randr), set again at login |
| Idle / lock | hypridle/hyprlock | swayidle/swaylock | swayidle/swaylock |
| Blur / opacity / rounding | compositor | painted fallback | painted fallback |
| Cursor (Plume) | hyprcursor, effects from the Hyprland socket | XCursor, effects from aequalyn-pointer (libinput + screencopy) | XCursor, effects from aequalyn-pointer (cursor capture); no auto-hide |
| Keybinds | Lua | KDL | rc.xml |

## Required new glue (not yet implemented)

1. `aequalyn-labwc-apply` — generate `~/.config/labwc/rc.xml` fragments
   (keybinds, margins, theme) and `~/.config/labwc/aequalyn/colors` from the
   resolved theme; validate with `labwc --reconfigure`.
2. `aequalyn-idle-labwc` — write `swayidle` config from power settings.
3. `aequalyn-labwc-keys` — generate the `<keybind>` block from Aequalyn's
   keybind catalogue into `rc.xml`.
4. An ext-workspace-v1 bridge (`aequalyn-labwc-workspaces`) so the shell can
   read and activate labwc workspaces without simulated keys.
5. Monitor page using `wlr-randr` instead of compositor IPC.

## Known gaps in the scaffold

- `plugins/snap/Snap.qml` and `clipscape` still call niri-specific commands and
  are non-functional on labwc; they should be disabled or rewritten.
- Workspace changes are watched through ext-workspace-v1; per-window workspace
  membership is still unknown (labwc's foreign-toplevel protocol has no
  workspace field), so `windows[].workspace_id` stays 0.
- No labwc session entry / wrapper / autostart yet (`aequalyn-labwc.desktop`,
  `aequalyn-shell-labwc`).

## Next steps

1. Build the apply/idle/keys helpers.
2. Add a labwc session entry and autostart.
3. Wire `dev/build.sh` (done) and test `dev/check.sh labwc`.
4. Decide which of the 38 layouts and snap features are in scope for labwc.

## Requirements

Install these before running the labwc variant. Package names are Arch Linux
names; equivalents may differ on other distributions.

### Core session
- `labwc` — compositor.
- `quickshell` — shell runtime (`qs`).
- `aequalyn-session` / `aequalyn-watchdog` — session and shell supervisor.
- `xdg-desktop-portal-gtk`, `xdg-desktop-portal-wlr` — file dialogs and screen capture.

### Shell helpers
- `awww` — wallpaper daemon used by `aequalyn-wallpaper`.
- `matugen` — palette generation.
- `wtype` — synthesises keys for clipscape and `aequalyn-universal` (workspace
  switching no longer uses it).
- `fuzzel` — application launcher fallback.
- `grim`, `slurp`, `wl-clipboard` (`wl-copy`) — screenshots and clipboard.

### Idle, lock, display power
- `swayidle` — idle daemon driven by `aequalyn-idle-labwc`.
- `swaylock` — lock screen.
- `wlopm` — DPMS power on/off for `aequalyn-dpms` (optional but recommended).
- `wlr-randr` — monitor listing and configuration.

### Optional
- `mpvpaper` — live/video wallpapers.
- `kitty` / `foot` — terminal (configurable via `XDG_TERMINAL`).
- `nautilus` — file manager (configurable via `XDG_FILE_MANAGER`).
- `chromium` — browser (configurable via `XDG_BROWSER`).

### Runtime expectations
- `AEQUALYN_COMPOSITOR=labwc`
- `AEQUALYN_QS_CONFIG=~/.config/quickshell-labwc`
- `QS_CONFIG_PATH=$AEQUALYN_QS_CONFIG`
- `XDG_CURRENT_DESKTOP=labwc`

## Porting progress (continued)

- Keybinds are generated into `~/.config/labwc/rc.xml` by `aequalyn-labwc-apply`. The Keyboard shortcuts page lists every bind and can edit its keys, description and command through `plugins/keybinds/bin/keybinds-sync`; edits are kept in `~/.config/labwc/aequalyn/keybinds.json` and marked in `rc.xml` with `<!-- aequalyn: id="…" label="…" -->`.
- Snap layouts plugin disabled (labwc has no column-width model).
- Window switcher (altscape) is the Hyprland one over `LabwcService` (foreign toplevel): its Shortcut setting picks the rc.xml keys (`aequalyn-labwc-apply`), Shift goes back and letting go of Alt picks (`bin/altscape-held` covers a quick tap). Quickshell captures single windows only through Hyprland, and labwc does not tell a window's workspace or place.
- Monitor manager retargeted to `aequalyn-labwc-monitors` (`wlr-randr`).
- Power menu logout falls back to `pkill labwc`.
- Manual and settings compositor page updated for labwc.
- Removed niri/hyprland-specific helper scripts from the labwc variant.
- Installed session entry: `/usr/share/wayland-sessions/aequalyn-labwc.desktop`.

### Touchpad gestures (3-finger swipe)
- `aequalyn-gestures` — labwc gesture client (`variants/labwc/src/aequalyn-gestures.c`),
  built against `libinput` + `libudev` + `wayland-scanner`. It ships in
  `variants/labwc/bin/`, so `install.sh` puts it in `~/.local/bin`.
- `libinput` / `libudev` — runtime library deps.
- `libinput-tools` — optional diagnostics (`libinput list-devices`, `libinput debug-events`).
- **User must be in the `input` group** to read `/dev/input/event*` (`sudo usermod -aG input $USER`, re-login).
- `aequalyn-labwc-workspace` — `next`/`prev` entry point used by the gesture
  client and the scroll/page keybinds; it calls `aequalyn-labwc-workspaces`.
- `wtype` — only for clipscape and `aequalyn-universal`; workspaces use
  ext-workspace-v1.
- `AEQUALYN_GESTURES_INVERT=1` (optional) — flip swipe direction.
- `AEQUALYN_GESTURES_DEBUG=1` (optional) — log swipe events.
