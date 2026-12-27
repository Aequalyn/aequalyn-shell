# aequalyn-shell

The Aequalyn desktop, written in QML for [Quickshell](https://quickshell.org) on Hyprland, niri
and labwc:
the bar, up to 16 docks on each screen, the control center, the Store, the lock screen, launchers,
notifications, Aequalyn FM, Showcase desktop widgets and more than forty plugins, each on or
off at once.

![The desktop](common/docs/screenshots/desktop.jpg)

![A terminal and Aequalyn FM](common/docs/screenshots/desktop-apps.jpg)

Installed to `~/.config/quickshell` by [aequalyn](https://github.com/Aequalyn/aequalyn)'s
`install.sh`, which also provides the `aequalyn-*` commands the shell calls.

## Three compositor variants

The shell ships three standalone trees: `variants/hyprland/`, `variants/niri/` and
`variants/labwc/`. They are authored separately — there is no patch step and no runtime
`if compositor` branching inside a variant. All three are installed side by side at
`~/.config/quickshell`, `~/.config/quickshell-niri` and `~/.config/quickshell-labwc`; the
login screen's session entry (Aequalyn, Aequalyn (niri), Aequalyn (labwc)) chooses which one
QuickShell loads. Aequalyn Gaming runs the Hyprland tree, showing only its console.

![](common/docs/screenshots/gaming-console.jpg)

User preferences (theme, wallpaper, bar style, dock, plugins) are shared in
`~/.config/aequalyn/settings.json`. Before a session starts,
`aequalyn-theme-resolve` filters those preferences through the chosen variant's
`theme-contract.json`, drops details the compositor cannot honour with a warning,
and validates the generated compositor config (rolling back to the last good set
on failure). A read-only shared view is written to `~/.config/aequalyn/user.json`.

See `PORTING.md` before changing a compositor-facing file, and `LABWC-PORT.md` for what labwc
can and cannot do. What each session is like to use is in aequalyn's
[docs/sessions.md](https://github.com/Aequalyn/aequalyn/blob/main/docs/sessions.md).

## Control center

`Super + ,` — every setting, and a search over all of them (`Ctrl + K`).

| | |
| --- | --- |
| **Look** | Wallpaper (pick one, or change it over time), theme and colours, panels, the theme picker, text, fastfetch, screensaver, cursor, terminal cursor, login screen, gaming console |
| **Desktop** | Bar, dock, notifications, media, clipboard, files, screenshots, showcase, context menu |
| **Windows** | 38 layouts for any workspace, window look, window switcher |
| **Devices** | Screens, sound, keyboard and mouse, keyboard shortcuts, Bluetooth, Wi-Fi, VPN, printers |
| **System** | Start-up apps, lock and sleep, clock and time zone, language, updates, backup, firewall, report a problem, about |

Backup keeps your setup in one file, and also lists the system snapshots Limine can
start: take one, pick several and delete them, or restore the one this session booted
from. The snapshot list and changes go through the watchdog's approval window
(`aequalyn-snapshot-manager`, in the `aequalyn` repo); the list is only read when you
press Show or Refresh.

| Home | Bar | Dock |
| --- | --- | --- |
| ![](common/docs/screenshots/control-center.jpg) | ![](common/docs/screenshots/control-center-bar.jpg) | ![](common/docs/screenshots/control-center-dock.jpg) |
| **Theme** | **Arranging windows** | **Window look** |
| ![](common/docs/screenshots/control-center-theme.jpg) | ![](common/docs/screenshots/control-center-layouts.jpg) | ![](common/docs/screenshots/control-center-windows.jpg) |
| **Login screen** | **Files** | **Gaming console** |
| ![](common/docs/screenshots/control-center-login.jpg) | ![](common/docs/screenshots/control-center-files.jpg) | ![](common/docs/screenshots/control-center-gaming.jpg) |
| **Sound** | **Report a problem** | |
| ![](common/docs/screenshots/control-center-sound.jpg) | ![](common/docs/screenshots/control-center-report.jpg) | |

System → Updates checks GitHub and runs `aequalyn-update`; its **Channel** picks what an
update gets (`updateChannel` in settings.json): **Stable**, the newest published version
(`vA.B.C.D-N`, see the core repository's VERSIONING.md), or **Edge**, every change as soon
as it is pushed. The update runs in a terminal inside the page, and **Memory for installs**
there says how much memory an install or a build from the Store may use, so that a large one is
stopped before it takes the desktop with it. System → About shows the version installed and the
channel.

Devices → Wi-Fi joins captive portals, hidden and enterprise networks (eduroam, also from the
`.eap-config` file a school gives out) and tests the speed in a panel of its own. Devices → VPN
adds a WireGuard or OpenVPN file from a provider, a router or work (`tools/vpn/aequalyn-vpn`,
through NetworkManager); the Wi-Fi quick panel has a switch for each, and the bar a lock while
one is on. Devices → Printers finds a printer on the network or on USB, adds it, and shows its
paper, ink and what waits (`aequalyn-printing`, through CUPS); Aequalyn FM prints files with a
right click. Devices → Sound has an equaliser and takes background noise out of the microphone
(`aequalyn-sound`, through PipeWire).

## Themes and wallpapers

`Super + T` and `Super + W` open the picker. The whole shell previews the theme
you rest on; each collection remembers its layout, of eight: slices, showcase, carousel,
grid, filmstrip, radial, list and spotlight. Live wallpapers show as a picture of their first
frame, with a play mark.

| Grid | List | Radial |
| --- | --- | --- |
| ![](common/docs/screenshots/picker-themes-grid.jpg) | ![](common/docs/screenshots/picker-themes-list.jpg) | ![](common/docs/screenshots/picker-themes-radial.jpg) |
| **Showcase** | **Slices** | **Filmstrip** |
| ![](common/docs/screenshots/picker-wallpapers-showcase.jpg) | ![](common/docs/screenshots/picker-wallpapers-slices.jpg) | ![](common/docs/screenshots/picker-wallpapers-filmstrip.jpg) |

![Spotlight, over the whole screen](common/docs/screenshots/picker-wallpapers.jpg)

## Bar and docks

The bar is painted behind its widgets and the docks are painted by the same engine
(`style/`), so they can wear one look or each their own. The bar has 58 looks and a dock 32,
in five families (Calm, Isles, Pebbles, Glow, Crafted); 8 ensembles dress the bar and every
dock in one click. Most widgets open a quick panel under them, on the click you choose.
The bell counts the notifications that came since you last looked and opens the latest in
its own quick panel, with Do not disturb and the whole history. Notifications come as cards,
compact frames or single lines, one for each sender, with replies, quiet hours and a choice for
every app and website (a website shows by its own name). They pop up where
Control Center -> Desktop -> Notifications says (`appearance.notificationPosition`: a
corner, the middle of the top or bottom, or the middle of a side), always clear of the bar
and of every dock on screen on that edge, reserving space or not (`DocksService.edgeSpan`).
Right-click any dock for its settings.
The desktop's right-click menu (`plugins/desktopMenu`) wears the panel look (Atelier ->
Panels -> Context menu) and lists the items Control Center -> Desktop -> Context menu keeps.
On labwc it replaces labwc's own menu unless that page says otherwise (`labwc.contextMenu*`).
On Hyprland and niri it is off until that page turns it on (`desktopMenu.enabled`, `.items`);
then a transparent layer under the windows takes the desktop's right click. From a key or a
script: `aequalyn-qs-ipc call contextmenu open`.

| Battery | Clipboard |
| --- | --- |
| ![](common/docs/screenshots/quick-panel-battery.jpg) | ![](common/docs/screenshots/quick-panel-clipscape.jpg) |
| **Apps** | **Clipboard history** |
| ![](common/docs/screenshots/launcher.jpg) | ![](common/docs/screenshots/clipboard.jpg) |

**Quick looks** change the bar, the docks, the lock screen, the login screen, the cursor
(`Super + Ctrl + C`), Showcase's widgets (`Super + Ctrl + W`) and one look for all of them
(`Super + Ctrl + M`) from a list, without opening the control center:

| Bar · `Super + Ctrl + B` | Docks · `Super + Ctrl + D` |
| --- | --- |
| ![](common/docs/screenshots/quick-looks-bar.jpg) | ![](common/docs/screenshots/quick-looks-dock.jpg) |
| **Lock screen · `Super + Ctrl + K`** | **Login screen · `Super + Ctrl + G`** |
| ![](common/docs/screenshots/quick-looks-lock.jpg) | ![](common/docs/screenshots/quick-looks-login.jpg) |

Settings: `settings.json` → `barStyle` (checked by `style/BarLooks.js`), and
`~/.config/aequalyn/docks.json`.

## Store

`Super + Alt + S` — plugins, themes, cursors, wallpapers, looks, apps (Arch, AUR, Flathub,
Snap), web apps, AI tools and AppImages. What others made comes from the
[Market](https://github.com/Aequalyn/aequalyn-market), reviewed, and is installed and updated
only to the exact commit that was. A plugin may bring a bar widget of its own (`widget` in
its `plugin.json`). `Super + I` and `Super + R` choose what to install and remove.

| Plugins | Market |
| --- | --- |
| ![](common/docs/screenshots/store-plugins.jpg) | ![](common/docs/screenshots/store-market.jpg) |

## Lock screen

Thirty designs, set on the Lock and sleep page or with `Super + Ctrl + K`; `Super + Ctrl +
Shift + L` locks.

![](common/docs/screenshots/lock-screen.jpg)

## Aequalyn FM

`Super + Alt + F` — the file manager, and the open and save dialogs of every app.

![](common/docs/screenshots/files.jpg)

### Keys

Everything is in **Keyboard shortcuts** in the control center, and `Super + /` shows it. In
the picker:

| Key | |
| --- | --- |
| Arrows | Move |
| `Enter` / `Shift + Enter` | Apply and close / apply and keep browsing |
| Typing | Search |
| `Tab` | Themes or wallpapers |
| `Ctrl + 1…8` | Pick a layout |
| `Ctrl + F` | Favorite |
| `Ctrl + ,` | Its settings |
| `Esc` | Close |

### IPC

```sh
qs ipc show                              # everything there is
qs ipc call aequalyn page bar            # a page of the control center
qs ipc call aequalyn plugin docks off    # on | off | toggle
qs ipc call atelier toggle themes        # themes | wallpapers (the rest opens its control center page)
qs ipc call atelier layout radial        # slices | showcase | carousel | grid | filmstrip | radial | list | spotlight
qs ipc call wallpaper next               # prev | random | set <file> | mode <mode>
qs ipc call theme set tidal              # a theme's id
qs ipc call theme follow                 # colours follow the wallpaper again
qs ipc call dock add                     # toggle | show | hide | add | settings <n>
qs ipc call store section plugin         # a page of the Store
qs ipc call quickLooks bar               # bar | dock | lock | login | cursor | showcase | all
```

### Adding a layout

**Panels** (Control Center -> Look -> Panels) set how panels look, with every part the bar
and the docks have (ends, surface, lines, ornaments, fill, border, shadow; the Atelier's
`StyleEditor`, painted by `style/PanelBody.qml` through `Paint.js`, ends and patterns kept
bar-sized), plus corners and opacity of the panel, its surface, lines and ornaments: for
all panels at once or per family (quick panel, bar widgets' panels, launchers,
notifications, OSD, power menu, dialogs, Control Center, Store, keybinds and clipboard,
welcome, installer). `settings.json` keeps it as `panelLook` (`{"all": {...}, "<family>":
{...}}`); a panel reads `AequalynSettings.panelStyle("<family>")`: the defaults, then
`all`, then one look everywhere (Theme -> "The panels join", `panelLookOver` from
`KitFollow`), then the family's own. A panel grows by what its ends and ornaments need, so
what it holds stays inside; guards keep it readable (no surface or glass thins its fill
below 60% of its opacity; `clear` is frosted) and paint it only when it changes.

**Live looks** move the lines, the surface and the ornaments of the bar, the docks, the
panels, Aequalyn FM and the gaming console (Every part -> Live; off until chosen). The look
itself is still painted once: `style/live/Live.qml` paints the one part again as a mask, and
`live.frag` moves light and colour over it on the graphics card. `settings/LiveClock.qml` is
the one clock of all of them, and stands still while none can be seen, under a fullscreen
app, and on battery when asked to. Put `Live { look; pal; params }` over a Canvas painted by
`Paint.js` to have it anywhere. After a change to `live.frag`, compile it again (the command
is at its top) and run `node tests/live-looks.test.js`.
The border of the window you use can move too (Windows → Window look), in every session.

Looks carry it too: a community look's `panels` piece (`aequalyn-store apply-look <id>
--piece panels`), and its `parts`, new ends, surfaces and ornaments as data that
`style/parts/Community.js` draws, read from `~/.local/share/aequalyn/parts.json` (written
by the Store) before the settings, so a chosen part is never cleaned away. A part whose
look is removed falls back to the default.

A layout of the picker is one file in `plugins/atelier/layouts/` taking `theme`, `font`, `items`
and `currentIndex`, exposing `columns` (for Up / Down) and emitting
`hovered(index)` and `picked(index)`. Add it to `layouts/qmldir`, to `layoutKeys` in
`Atelier.qml` and `PickerPreview.qml`, and to the switch in `Switcher.qml`.

## Screenshots

`Print` takes a part of the screen, which stands still while you choose, and opens it in the
editor (`plugins/screenshot`): arrows, lines, boxes, a pen, a highlighter, text, numbers, blur and
crop, then copy or save. It is the same in every session, wears the panels' look, and is set in
Desktop → Screenshots.

![](common/docs/screenshots/screenshot-editor.jpg)

## Watchdog and plugin sandbox

One broken plugin must never take the desktop down. `aequalyn-watchdog`
(`tools/watchdog/`, a Python supervisor) runs the shell and watches it, and
runs the risky plugins out of process so a failure costs only that one
plugin — never the shell, never the other plugins.

| | |
| --- | --- |
| **Sandboxed** | Plugins marked `sandbox: true` in `Plugins.js` (`batteryGuard`, `breaks`, `diskWatch`, `nightLight` and the two self-tests) and Store plugins whose manifest group is `background`: each runs as its own Quickshell instance with its own RAM budget, heartbeat and IPC. A crash, hang or leak restarts it; three failures in ten minutes turn it off, with a notification saying why. |
| **Watched, not sandboxed** | The bar, docks, panels and every visual plugin share the shell's process (their pixels are painted on its windows). A plugin that keeps failing to load -- after a moment's grace, so an update swapping the config tree never turns anything off by mistake -- is disabled with a notification; the shell itself is supervised: crash restart, freeze detection by heartbeat, a 2048 MiB memory ceiling. |

```sh
aequalyn-watchdog status                     # shell + sandboxed plugins: pid, RAM, failures
aequalyn-watchdog restart shell              # in place, what aequalyn-shell-restart now does
aequalyn-watchdog sandboxed                  # what would run out of process, and why
aequalyn-watchdog test <id> leak|hang|crash  # inject a fault and watch the policy work
```

**See it happen**: control center → Plugins → **Watchdog self-test**. Turned on, that
plugin crashes, leaks and crashes again on purpose -- three narrated failures
in its own process -- while the shell never goes down, until the watchdog
turns it off with a notification. Turn it on again to watch once more.

**Root goes through one gate, too.** A plugin that wants root declares its
actions in its manifest (command pinned, printed by the Store before
installing) and asks through `aequalyn-watchdog exec-root`; a window names
the plugin and the exact command, and the password feeds `sudo -S` on a
pipe. Anything that looks like sudo/pkexec outside the gate is stopped and
counts as a failure. The supervisor itself refuses to run as root: the
whole chain is the user's session. The full story is in
[`tools/watchdog/README.md`](tools/watchdog/README.md).

Started at login by `aequalyn-session-start` (and by the shell itself if it
finds no supervisor), it adopts an already-running shell instead of
replacing it. The full contract — failure classes, budgets
(`~/.config/aequalyn/watchdog.json`), the sandbox host, what a plugin can
expect out of process — is in [`tools/watchdog/README.md`](tools/watchdog/README.md);
`PLUGINS.md` says how to mark a plugin for the sandbox.

## Layout

```
variants/          one complete shell a session, written separately (see PORTING.md):
  hyprland/          the Hyprland shell; niri/ and labwc/ are laid out the same (niri adds config/)
    shell.qml          entry point, shares the palette as ts.theme
    Plugins.js         every plugin; PluginInfo.js what its card says; PluginManager.qml loads them
    plugins/           one folder a plugin: bar/ (Bar.qml, BarSlot.qml, widgets/, quick/), docks/,
                       atelier/, store/, lock/, aequalynfm/, showcase/, media/, kit/ (shared parts) ...
    settings/          AequalynSettings.qml (settings.json), UserPlugins.qml (the Store's plugins),
                       ControlCenter.qml and center/ (its parts Cc*.qml and pages/)
    style/             the painter shared by bar and docks, AequalynLooks.js (looks, ensembles)
    theme-switcher/    Theme.qml: the colours of the current theme
    manifests/         variant.json: what this session's shell can do
    theme-contract.json  the shared settings this session accepts or rejects
common/            assets and screenshots every variant shares
default/           the aequalyn-shell skill given to the user's AI coding agents
dev/               run.sh, build.sh and check.sh for a checkout
tools/             the watchdog, Wi-Fi helpers and generators, copied into every variant
tests/             node tests, run against every variant
```

`dev/build.sh <variant>` copies a variant into `~/.config/quickshell` (`-niri`, `-labwc` for
the others) as it is, with no patching; the installer and `aequalyn-update` build all three.

## Web apps

The Store's **Web apps** page turns a website into a window of its own: it appears in the
launcher, gets an icon, and has a `Super + Shift + <letter>` shortcut.

- Each web app opens in the browser you pick for it (any installed one), or in the
  default browser chosen on the same page. Chromium-based browsers use `--app=URL`
  in the browser's own profile, so each one is a clean window with the site's own
  title bar, signed in like the browser, and still its own dock icon. Firefox-based
  browsers open it as a new window of the browser, in its own profile too (Firefox
  gives every window of a process one class and has no app mode on Linux, so it
  sits under the browser's dock icon). Either way the web app shares the browser's
  sessions and cookies. Either browser can be changed at any time and the
  shortcuts keep working.
- Add or remove apps from the same page, or with the `aequalyn-webapp` command
  (`list`, `add`, `remove`, `set-browser`, `set-app-browser`, `seed`). State lives in
  `~/.config/aequalyn/webapps.json`; launchers are written to
  `~/.local/share/applications/aequalyn-webapp-<slug>.desktop` and the shortcuts
  to `~/.config/hypr/webapps.lua`.
- The installer seeds Reddit, ChatGPT, YouTube, YouTube Music, WhatsApp, Gmail and GitHub
  (shortcuts D, G, T, Y, H and E) when the *Seed web apps* option is on, using the
  browser chosen at install time.

## Languages

The desktop speaks twelve languages: English, Romanian, Dutch, French, Spanish, German,
Portuguese, Polish, Swedish, Norwegian, Danish and Finnish: Control Center → System → Language. "Auto" follows the system's `LANG` (the installer sets it from the language picked
there); apps keep following the system's language themselves.

- `common/i18n/` (each session's `i18n/` links to it): `Tr.qml` is the singleton,
  `Tr.t("Some text", [args])` the text in the desktop's language, `%1`, `%2` filled from
  `args`; `Tr.maybe(x)` translates `x` when it is a text with a translation and passes
  anything else through. Reading `Tr.catalog` in a binding makes it follow a change at once.
- The translations are `common/i18n/tables/`: `*.tsv` has one row per English text (English,
  then Romanian, Dutch, French and Spanish, separated by tabs), and every later language a
  folder of its own, `tables/<lang>/*.tsv` (English and that language), with its name and
  locale in `NAMES` in `build.py`. `python3 common/i18n/build.py` checks them (the cells, no
  English twice, the same `%` marks in every language), says what a language still lacks, and
  writes `<lang>.js` and `Languages.js`. A text with no row shows in English; a language is
  offered once nine texts in ten are translated.
- The Control Center's controls (`CcPage`, `CcSection`, `CcToggle`, `CcChoice`, `CcNote`,
  `CcButton`, `CcField`, `CcSlider`, `CcRow`, `CcCard`, `CcMore`) translate what they are
  given, so a page keeps writing plain English; its search matches the translated words too.
  Plain `Text` items in the pages and plugins show `Tr.maybe(...)` of their text, and so do
  the plugins' own text types (Aequalyn FM's `LText`, the `Txt` of Clipscape, Showcase and
  Altscape): they do not translate by themselves. What shows a file name, a clip or a window
  title stays as it is, and so does a key or a controller button's name in a hint.
- Community items (Market or git plugins, themes, wallpapers, apps, cursors, looks) are not
  Aequalyn's to translate: the Store and the Bar page show their names and descriptions as
  their creators wrote them, and a plugin's own windows say what it makes them say. That
  holds for the shell's shared parts too: a `CcButton`, `CcRow` or `KitPanel` placed by a
  file in `~/.local/share/aequalyn/plugins` keeps its words as they are. `Tr.ours(obj)`
  tells, from the file the part is declared in; each shared part keeps it in `translated`
  and shows its texts through `Tr.maybeIf(translated, text)`, and a shared part inside
  another takes the outer one's `translated`, so a new shared part does the same. A
  creator who wants more languages, Aequalyn's or any others, reads `Tr.lang`
  (`import "root:/i18n"`) and shows its own texts; they stay inside that plugin.
- A new text: write it in English as before, then add its row to a table and run
  `build.py`. Join sentences with `%1` (`Tr.t("Found on %1", [disk])`) rather than with
  `+`, so each language can order its words. A word the catalog knows means the same
  everywhere, so give a label its own wording when it would clash with a name ("Arched",
  "Snap to grid": "Arch" and "Snap" stay names). A text with an icon in front
  ("\u{F0425}  Power") is looked up by its words.
- Dates go through `Tr.date(date, format)` (same formats as `Qt.formatDateTime`), so day
  and month names follow the language; `Tr.locale` is its `Qt.locale`.
- Text must fit in every language: a single line that elides first shrinks by up to a
  fifth (`fontSizeMode: Text.HorizontalFit` with a `minimumPixelSize`), titles and
  descriptions in rows, cards and quick panels wrap to two lines, and a label in a `Row`
  gets a `width` so it can shrink or elide instead of running past its box. A button's
  natural width comes from its label's `implicitWidth` (not its `Row`'s), so a narrower
  button shrinks the label without a binding loop. The Control Center's pages list and the
  Store's sections list keep their font size and show names only, centered: they are as wide
  as their longest name, measured over every category, so the width is the same in every
  category. Only the catalog of the language in use is loaded (`Tr.catalog`).
- Package descriptions in the Store, app and product names, and the two developer self-test plugins stay in English.

## Tests

```sh
for t in tests/*.test.js; do node "$t"; done
```

[tests/README.md](tests/README.md) explains every unit test and how to read its
output. For a live session, `python3 tests/live/shell_test.py` checks keybinds,
opens/screenshots every plugin and restores any plugin the watchdog killed
during the run; see [tests/live/README.md](tests/live/README.md).

## Run from a checkout

```sh
dev/run.sh hyprland        # or niri, labwc: runs that variant's tree straight from the checkout
dev/build.sh hyprland      # builds it into ~/.config/quickshell (niri: -niri, labwc: -labwc)
```

On a running Aequalyn desktop, restart the installed shell with `aequalyn-watchdog restart shell`
rather than starting a second one.

## Credits

[nightdevil00](https://github.com/nightdevil00) contributed to the code here.

## License

This project is licensed under the GNU General Public License v3.0 (GPL-3.0).
See [LICENSE](LICENSE) for the full text.

## Documentation

- `SECURITY.md` — security model and concerns.
- `SKILL.md` — development/install skill reference.
- `PLUGINS.md` — how a plugin is made; `plugins.md` — how they are loaded.
- `PORTING.md` — keeping the three variants in step; `LABWC-PORT.md` — the labwc variant.
- `THEMES.md` — how the shell takes a theme.
- `tools/watchdog/README.md` — the supervisor and the sandbox.
