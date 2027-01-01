# Customisation

Everything the Aequalyn shell lets you change, page by page, for all three compositor
variants: **Hyprland**, **niri** and **labwc**.

Open the Control Center with **`Super + ,`**. Everything is in its sidebar and **`Ctrl + K`**
searches every control. Most changes apply immediately; where a compositor has to be
reloaded the page says so. In this document **H** = Hyprland, **N** = niri, **L** = labwc.
A page or control with no tag is the same in all three variants.

## Contents

- [How settings are stored](#how-settings-are-stored)
- [Variants at a glance](#variants-at-a-glance)
- [Keyboard shortcuts](#keyboard-shortcuts)
- [Home](#home)
- [Look](#look)
  - [Wallpaper](#wallpaper) · [Theme](#theme) · [Panels](#panels) · [Picker / Theme picker](#picker--theme-picker) · [Text](#text) · [Fastfetch](#fastfetch) · [Screensaver](#screensaver) · [Cursor (Plume)](#cursor-plume) · [Terminal cursor](#terminal-cursor) · [Login screen](#login-screen) · [Gaming console](#gaming-console)
- [Desktop](#desktop)
  - [Bar](#bar) · [Dock](#dock) · [Notifications](#notifications) · [Media](#media) · [Clipboard (Clipscape)](#clipboard-clipscape) · [Showcase](#showcase) · [Context menu](#context-menu)
- [Windows](#windows)
  - [Arrange](#arrange) · [Window look](#window-look) · [Window switcher (Altscape)](#window-switcher-altscape) · [Window decorations (L)](#window-decorations-l)
- [Devices](#devices)
  - [Screens](#screens) · [Sound](#sound) · [Input](#input) · [Keybinds](#keybinds) · [Bluetooth](#bluetooth) · [Wi-Fi](#wi-fi) · [VPN](#vpn) · [Printers](#printers)
- [System](#system)
  - [niri (N)](#niri-n) · [labwc (L)](#labwc-l) · [Start-up](#start-up) · [Lock and sleep](#lock-and-sleep) · [Clock](#clock) · [Language](#language) · [Updates](#updates) · [Backup](#backup) · [Firewall](#firewall) · [Report a problem](#report-a-problem) · [About](#about)
- [Appendix A — Style parts and options](#appendix-a--style-parts-and-options)
- [Appendix B — Built-in bar, dock and ensemble looks](#appendix-b--built-in-bar-dock-and-ensemble-looks)
- [Appendix C — Built-in window layouts (38)](#appendix-c--built-in-window-layouts-38)

---

## How settings are stored

All shell settings live in **`~/.config/aequalyn/settings.json`**. It is the contract
between the Control Center, the shell and the helper scripts (`aequalyn-wallpaper`,
`aequalyn-theme`, `aequalyn-settings-*`, `aequalyn-hypr-apply`, `aequalyn-niri-*`,
`aequalyn-labwc-apply`, …). You can edit it by hand, script it, or back it up.

On login the shared settings are filtered through the variant's `theme-contract.json`:
keys that compositor cannot honour are dropped with a warning instead of failing the
session. A read-only shared view is written to `~/.config/aequalyn/user.json`.

| What | Where |
|---|---|
| Shell settings | `~/.config/aequalyn/settings.json` |
| Docks | `~/.config/aequalyn/docks.json` |
| Saved layouts catalogue | `~/.config/aequalyn/layouts.json` |
| Your own themes | `~/.config/aequalyn/themes/<name>/theme.json` + `backgrounds/` |
| Wallpapers | `~/Pictures/Wallpapers` (default; changeable on Wallpaper) |
| Plugin state (Showcase, Media, Clipscape, Plume, Altscape, …) | `~/.local/state/aequalyn-*` and plugin folders under `~/.local/state/aequalyn/` |
| Hyprland keybinds | `~/.config/hypr/keybinds.lua` (check status `~/.local/state/aequalyn/keybinds/binds-check.txt`) |
| Hyprland idle/lock config | `~/.config/aequalyn/hypridle.conf` and lock designs under `~/.config/hypr/lockscreens` |
| niri generated config | `~/.config/niri/aequalyn/{keys,look,colors,user-keys}.kdl`; `~/.config/niri/config.kdl` includes `aequalyn.kdl` |
| labwc generated config | `~/.config/labwc/rc.xml` and theme files |

Many plugin pages show live plugin state rather than editing `settings.json` directly;
those pages name their file or helper in the text below.

---

## Variants at a glance

Sidebar categories and pages (`settings/center/Pages.js`):

| Category | Pages |
|---|---|
| **Look** | Wallpaper, Theme, Panels, Picker (Theme picker), Text, Fastfetch, Screensaver, Cursor, Terminal cursor, Login screen |
| **Desktop** | Bar, Dock, Notifications, Media, Clipboard, Showcase, Context menu |
| **Windows** | Arrange, Window look, Window switcher; **L** also Window decorations |
| **Devices** | Screens, Sound, Input, Keybinds, Bluetooth, Wi-Fi, VPN |
| **System** | **N** starts with `niri`; **L** starts with `labwc`; **H** has no compositor page. Then Start-up, Lock and sleep, Clock, Language, Updates, Backup, Firewall, Report a problem, About |

Differences inside shared pages:

- **Context menu** is off in **H** and **N** until its page turns it on (`desktopMenu`). In **L** it replaces labwc's own menu (`labwc.contextMenu*`). Only H's items have **Reload Hyprland**, and only L's **Reconfigure labwc**.
- **Cursor (Plume)** hides its "Hiding" controls (`hideAfter`, `hideTyping`) in **L**, because labwc cannot hide the pointer by itself. Everything else matches.
- **Panels** in **H** hides the **Context menu** family while `desktopMenu.enabled` is off; **N/L** always list it.
- **Input** in **H** has an extra row linking to keyboard shortcuts; N/L omit it.
- **Lock and sleep / Login screen** use the shell lock plugin in **N** and **L**; Hyprland's `hyprlock` designs (`LockDesigns.js`) apply only in **H** (in N/L `setLockStyle` only stores the style name and does not call `aequalyn-lockscreen`).
- Variant wording differences: **About** names the compositor; **Login screen** subtitle says which compositor SDDM boots into; **Screens** hint mentions mirroring on H but not N; **Arrange / Window look / Keybinds / Window switcher** are compositor-specific pages described below.
- Extra files: N has `pages/Niri.qml`; L has `pages/Labwc.qml`, `pages/WindowDecorations.qml`, plus `TitlebarButtons.qml` and `DecorationPreview.qml` (standalone helper components, not imported by the page).

---

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| `Super + ,` | Open the Control Center |
| `Ctrl + K` (inside Control Center) | Search all settings |
| `Super + /` | Show shortcuts |
| `Super + Alt + K` | Open the keyboard shortcut editor |
| `Super + Shift + C` | Keep awake now (caffeine toggle) |
| `Super + Ctrl + M` | Toggle "One look everywhere" |
| `Super + T` | Open the theme picker |
| `Super + W` | Open the wallpaper picker |
| `Super + Ctrl + Space` | Step through the active theme's backgrounds (in theme-set wallpaper mode) |
| `Super + Ctrl + V` | Open the clipboard picker |
| `Super + Ctrl + B` / `D` / `C` / `W` / `K` / `G` | Quick looks for the Bar / Docks / Cursor / Showcase widgets / Lock screen / Login screen |
| `Super + O` | Arrange screens panel (H/N/L) |
| `Super + L`, `Super + Shift + L`, `Super + Ctrl + L` | Cycle layouts / cycle backwards / (H layouts); see Arrange |
| `Super + Alt + S` | Store (plugins, themes, cursors, wallpapers, looks, apps) |
| `Super + I`, `Super + R` | Install / remove what a Store item installs |
| `Print` / `Super + Ctrl + S`, `Shift + Print` / `Super + Ctrl + Shift + S` | Screenshot of a part / of everything, then the editor (see Screenshots) |
| `Super + Print` | Screenshot of a part, only saved |
| `Alt + Print` (N/L) | Screenshot of a window |

IPC helpers used by pages and scripts:

```
qs ipc call atelier toggle [themes|wallpapers|layouts|rotation|palette|bar|docks|panel]
qs ipc call atelier open <tab> | close | layout <picker type>
qs ipc call aequalyn settings          # open Control Center
qs ipc call wallpaper next | prev
qs ipc call screensaver start [scene]
qs ipc call monitors toggle
qs ipc call showcase settings
qs ipc call dock add
```

On niri/labwc the same calls are usually wrapped by `aequalyn-qs-ipc`.

---

## Home

The first page is a clickable miniature of your desktop:

- **Hotspots** on the picture: wallpaper, bar and dock open their pages, window areas open Arrange/Window look.
- **Quick idea chips**: Wallpaper, Theme, Bar, Arrange, Bluetooth, Screens, Lock and sleep.
- **Status cards** showing Wi-Fi, Bluetooth, Theme, Screens, Updates and Lock and sleep; each opens its page.

Home has no persistent settings of its own.

---

## Look

### Wallpaper

*Page: Wallpaper — title "Wallpaper"; subtitle reflects whether colours follow the wallpaper
("Your colours are made from it") or a theme ("Changing it keeps your theme's colours").
Tabs: **Pick one**, **Change it over time**.*

Primary action: **Browse wallpapers** (`atelier open wallpapers`).

**Pick one**

- Stage preview of the desktop with the current wallpaper and bar.
- Current wallpaper section: file name (or "Right now"); hint "`Super + W` opens the wallpaper picker over your desktop, from anywhere."
- Buttons: **Previous** (`aequalyn-wallpaper prev`), **Next** (`aequalyn-wallpaper next`), **Surprise me** (`aequalyn-wallpaper random`), **Open the folder** (`xdg-open <folder>`).
- Row: "Colours follow the wallpaper" / "Your theme's wallpapers and your own" with explanation and **Theme page** action.

**Change it over time** (Atelier `RotationPane`; stored under `wallpaper` in `settings.json`)

| Control | Key / values | Default | Effect |
|---|---|---|---|
| Mode cards | `mode`: `static` Static ("One wallpaper until you pick another."); `theme` Theme set ("The active theme's backgrounds. `Super+Ctrl+Space` steps through them."); `slideshow` Slideshow ("A new wallpaper from your folder on a timer."); `daytime` Time of day ("Dawn, day, dusk and night sets that follow the clock."); `workspace` Workspaces ("Every workspace keeps its own wallpaper."); `live` Live ("Looping videos behind your windows (mpvpaper).") | `static` | How the wallpaper is chosen |
| Folder | `folder` | `~/Pictures/Wallpapers` | Source folder; hidden for theme mode. Hint: daytime uses `dawn/ day/ dusk/ night/` subfolders or phase in filename; live accepts videos (mp4, webm, mkv, mov); others use images here and up to two levels below |
| Every (slideshow) | `interval`: 5, 15, 30, 60, 180, 720, 1440 minutes | `30` | Time between slideshow changes |
| Shuffle / In order | `order`: `shuffle` / `sequential` | `shuffle` | Shown in slideshow and theme modes |
| Phases (daytime) | `daytime.dawn`, `.day`, `.dusk`, `.night`: 0–23 | 6, 9, 18, 21 | Hour each phase starts; hint shows current phase |
| Recolour on every switch (workspace) | `workspacePalette` boolean | `false` | Regenerate palette per workspace wallpaper; off keeps one palette and switches faster. Hint: unassigned workspaces get their own pick from the folder; Enter in Wallpapers assigns selection to focused workspace |
| Playback (live) | Fill sets `liveOptions` `"no-audio loop panscan=1.0 hwdec=auto"`; Fit sets `"no-audio loop hwdec=auto"` | Fill options in defaults | How videos are fitted. Hint: colours come from a still frame; needs `mpvpaper` and `ffmpeg` |
| Monitors | `outputs`: `same` Same everywhere / `different` Different per monitor | `same` | Shown for all modes except live and workspace |
| Transition | `transition`: `fade`, `wipe`, `wave`, `grow`, `outer` (Shrink), `center` (Centre), `left` (Slide), `simple` (Cut), `random` (Surprise me) | `fade` | Animation when wallpaper changes |
| Duration | `transitionDuration` 0.2–5 s, step 0.2 | `1` | Transition length |
| Paint one from the palette | Chips **Solid**, **Gradient**, **Aurora**, **Dusk** call `AtelierService.generate(...)` | — | Generates a palette-coloured wallpaper sized to the largest monitor (needs ImageMagick) |

Other `wallpaper` defaults: `workspaces: {}`, `transitionFps: 60`.

### Theme

*Page: Theme — subtitle "Colours and wallpapers that belong together, or colours made from your
wallpaper. Super + T picks one from anywhere." Tabs: **Themes**, **How colours are made**.*

Action: **Browse themes** (`atelier open themes`).

**Themes tab**

- Stage preview with bar and docks.
- **Colours come from** choice: `theme` "The theme" or `wallpaper` "The wallpaper". Hint explains: wallpaper mode repaints desktop, apps and terminals on every new wallpaper; theme mode keeps the theme's colours whatever the wallpaper. Choosing wallpaper calls `setWallpaperMode()` + `retheme()`; choosing theme calls `useThemeColours(id)`.
- **A theme brings its wallpapers** (`atelier.themeWallpapers`, default `true`): On = picking a theme also puts on its first wallpaper; Off = only colours, existing wallpaper stays.
- **One look everywhere** group:
  - **Everything matches** (`matchCfg.on`, default `false`): shape, surface, lines, ornaments and shadow are shared by bar, docks, Showcase, cursor, panels and text. Hint mentions `Super + Ctrl + M`.
  - Sub-toggles (each default `true` except `panels`): `bar` "The bar joins"; `dock` "The docks join"; `showcase` "Showcase joins"; `cursor` "The cursor joins" ("The one made in Plume."); `panels` "The panels join" ("Every panel wears the leading look; a kind of panel set on its own in Panels keeps what you set for it."); `text` "The text joins" ("One font: Showcase is in the UI font, or the UI font is Showcase's while Showcase leads."); `colors` "Their colours too" ("Off: only the look; each keeps its own colours.").
  - **They take the look of** (`matchCfg.lead`): `last` Whichever I change last (default), `bar`, `dock`, `showcase`, `cursor`. Hint changes depending on `last`.
  - **Each theme's look** (`matchCfg.perTheme`): `off` "The same with every theme" (default), `remember` "Its own" (theme remembers the look worn with it), `auto` "Its own, picked for new ones". **Forget the looks** button calls `KitMatch.forget()` and appears when `perTheme !== "off"` and saved looks exist.
- **Your themes** grid: folder themes from `~/.config/aequalyn/themes` with preview, six palette swatches, name and background count. Clicking calls `setFolderTheme(id)`; current theme is highlighted. Empty note when none.
- Toggles:
  - **Apps use these colours too** (`themeApps`, `settings.json`, default `true`): Files, terminals, editors, notes, Discord and more match the desktop; off puts every app's own settings back.
    - **Which apps** (`themeAppsOff`, default none): the installed apps that can follow, one switch each. Terminals: Alacritty, Ghostty, Konsole, Xfce Terminal. In the terminal: tmux, Zellij, bat, Helix, Neovim, cava. Windows: Discord, Vesktop, Zed, VS Code and its relatives, Thunderbird, qutebrowser, Obsidian, OBS Studio, Zathura, KDE's apps, GIMP, darktable (photos stay on neutral grey), Blender, mpv's controls, VLC (its own dark or light look), Element, and JetBrains IDEs and Android Studio from 2024.1 on. Telegram too, once its theme file is chosen inside Telegram. Under each: whether it changes while open or the next time it opens. Signal, WhatsApp, Zoom, Steam, Spotify, Bitwarden and Audacity offer no way to give them colours.
  - **Open apps again so they change too** (`themeReopen`, default `true`): apps that read their colours only at start are closed and opened again after a theme change, on their own workspace; one with more than one window, a private window, a download, sound or a document that would not come back is left alone.
  - **Show each theme on the whole desktop while choosing** (`atelier.livePreview`, default `true`): in the picker, bar/dock/panels/windows take the previewed theme's colours until picked or closed.
  - **Browsers use these colours too** (`themeBrowser`, default `true`): Chromium/Chrome/Brave/Edge receive the bar's base colour via managed policy; off removes it; each change asks admin permission.
- **Add your own theme** (`CcMore`): hint to create `~/.config/aequalyn/themes/<name>` with `theme.json` + `backgrounds/`; button **Open the themes folder**.

**How colours are made tab** (Atelier `PalettePane`; stored under `palette`)

| Control | Key / values | Default | Effect |
|---|---|---|---|
| Source cards | `themeMode == "wallpaper"` shows **The wallpaper** ("Every new wallpaper repaints the shell, Hyprland, GTK, Qt and terminals."); else **A fixed theme** ("Your theme's colours, whatever the wallpaper. Super + T picks another theme." / "Pinned: <name>") | `wallpaper` | Switching to wallpaper calls `setWallpaperMode()` + `retheme()` |
| Lock the palette | `palette.locked` boolean | `false` | Keep colours while wallpapers change (e.g. slideshow) |
| Brightness mode | `palette.mode`: `dark`, `light`, `auto` | `dark` | Palette brightness. When `auto`, two steppers appear: **Light from** `lightFrom` 0–23 (default 7) and **Dark from** `darkFrom` 0–23 (default 19) |
| Character scheme | `palette.scheme` options: `scheme-tonal-spot` Balanced (default); `scheme-content` Faithful; `scheme-fidelity` Exact; `scheme-expressive` Playful; `scheme-fruit-salad` Bold; `scheme-rainbow` Rainbow; `scheme-neutral` Muted; `scheme-monochrome` Mono | `scheme-tonal-spot` | How matugen derives colours from the image/theme |
| Contrast | `palette.contrast`: −0.5 Soft, 0 Standard, 0.5 Medium, 1 High | `0` | Contrast of generated palette |
| Theme third-party apps | `themeApps` toggle (same as above) | `true` | Generated GTK/terminal/editor/browser/Discord colours; `themeAppsOff` leaves single apps out |
| Current palette | 13 swatches shown uppercase hex: `bgBase`, `bgSurface`, `bgHover`, `bgSelected`, `bgBorder`, `textPrimary`, `textSecondary`, `textMuted`, `accentPrimary`, `accentCyan`, `accentGreen`, `accentOrange`, `accentRed` | live | Informational palette preview |

### Panels

*Page: Panels — shared panel look (all surfaces: Control Center, quick panels, pickers, menus,
OSDs, notifications, etc.).*

- **Which panels**: family chips **All** plus `quick` Quick panel, `widgets` Bar widget panels, `launchers` Launchers, `notifications` Notifications, `osd` On-screen display, `power` Power menu, `contextmenu` Context menu, `dialogs` Dialogs, `cc` Control Center, `store` Store, `keybinds` Keybinds, `welcome` Welcome, `installer` Installer, `live` Updates and installs. Hint: "All panels share one look; a kind of panel set on its own keeps what you change for it."
  - In **H** the `contextmenu` family is hidden while `desktopMenu.enabled` is off; **N/L** always include it.
- **The updates and installs window** (while `live` is chosen): **Follow the panels' look** (`livePanelLook`, default on) gives the window an update or an install prints in the shared look, or the one set here for it; off, it keeps a plain frame. A run that failed always has a red border.
- **Shape** sliders (stored in `panelLook` in `settings.json`, applied through `setPanelLook`):
  - Corners `radius` 0–32 px step 1, default `16`.
  - Opacity `opacity` 40–100 % step 5, default `100`.
  - Surface opacity `surfaceOpacity` 0–100 % step 5, default `100`.
  - Lines and border opacity `linesOpacity` 0–100 % step 5, default `100`.
  - Ornament opacity `ornamentOpacity` 0–100 % step 5, default `100`.
- **Every part**: `StyleEditor` for the full Style system (ends, surface, lines, ornaments, fill, border & shadow, plus the extra parameters — see Appendix A). The same editor is used for the bar and docks.
- **Live looks**: **Let looks move** (`liveStyles`, default on) is the main switch of everything chosen under **Live** in **Every part**, for the bar, docks, panels, Showcase, the media plate, Aequalyn FM and the gaming console; off, all of it is still and the choices are kept. **Live looks on battery** (`liveBattery`): `same` The same, `slow` Fewer pictures (default; 12 a second instead of 30), `still` Still. Nothing moves until you choose a movement, and all of it rests while an app fills the screen.
- **Live window border** (Windows → Window look): the border of the window you use moves, **Flowing colours** or **Running light** (`windowBorder`: none, flow, run; default none), at a **Speed** (`windowBorderSpeed`: slow, normal, fast), in the theme's border colours. It starts as soon as it is chosen and no menu is open, and follows **Let looks move** and the battery choice; with **Fewer pictures** Hyprland turns it at half the speed on battery, because it draws at the screen's own pace. On niri and labwc it starts at the next login after it is chosen for the first time.
- When the selected family has its own override: row **It has a look of its own** ("Back to the look all panels share.") and action **Use the shared look** (clears each per-family key).
- Colours come from the theme (`Colors.fromTheme`).

### Picker / Theme picker

The **Picker** page is titled **Theme picker** (alias `panel`). Subtitle: "What Super + T
and Super + W open, over your blurred desktop." Tabs: **Type**, **Shape**, **Place and size**,
**What it shows**. Action **Try it** runs `atelier open <showing>`. A live stage preview sits
at the top.

Stored in `settings.json` under `atelier` (picker types, live preview) and `picker` (shape,
placement, parts), separately for collections `themes` and `wallpapers`:

- The first choice selects which picker is being edited: **Theme picker (Super + T)** or **Wallpaper picker (Super + W)**. Each has its own type, shape, place, size and Showcase parts; hint: "Each has its own type, shape, place and size: the tabs set the one shown above."

**Type**

| Picker type key | Label | Description |
|---|---|---|
| `slices` | Slices | Default; large cards with neighbouring slices |
| `showcase` | Showcase | Large card with theme/wallpaper preview and optional parts |
| `carousel` | Carousel | Card-based |
| `grid` | Grid | Card-based |
| `filmstrip` | Filmstrip | Card-based |
| `radial` | Radial | Card-based |
| `list` | List | Card-based |
| `spotlight` | Spotlight | Card-based |

Stored in `atelier.layouts[themes|wallpapers]`, default `"slices"`. Theme hint: "How Super + T lays out themes. Ctrl + 1 to 8 switches it while it is open." Wallpaper hint: "How Super + W lays out wallpapers."

**Shape** ("Shape of the preview windows")

- Options per collection: `original` **Default for this layout**, `bar` **Same as the bar**, or any `Style.ends` shape (rounded, capsule, square, chamfer, slant, arrow, ribbon, bite, leaf, stepped, tab, drop, swoop, bullet, folded, zigzag, scallop, bulge, wave, brace, castle, teeth, puzzle, needle, puff/carved/fleur/scroll/dome/corbel — full list in Appendix A).
- Stored as an explicit override in picker `cards[collection]` / `shape`; shared across picker modes.
- What "original" means: `slices` = `slant`; `showcase` = the bar's ends if set, otherwise `slant`; all other types = `rounded`.

**Place and size** ("Where on the screen: Slices/Showcase")

Shown for `slices` and `showcase`; other types show "Card based layouts use their own placement."

- Position: `center` Middle (default), `top` Top, `bottom` Bottom, `left` Left, `right` Right. Left/right run top to bottom.
- Size: 60–140 % step 10, default 100.

**What it shows** ("What the Showcase shows: theme/wallpaper picker") — only meaningful for the Showcase picker type; each toggle defaults on (`parts[key] !== false`):

| Key | Label | Effect |
|---|---|---|
| `palette` | Theme colours on the large card | Shows palette swatches |
| `backgrounds` | The theme's wallpapers in a second row | Pick one with the theme |
| `three` | Neighbours as cards, not slices | Alternative neighbour presentation |
| `live` | A small desktop drawn in the theme's colours | Live mini preview |
| `badges` | Badges: favourite, video, light or dark | Metadata badges |
| `actions` | Shuffle, favourite, folder and add buttons | Action buttons on the card |

**Preview themes on the whole desktop** (`atelier.livePreview`, default `true`): bar, dock and panels take previewed theme colours until picked or closed, as described on the Theme page.

---

### Text

*Page: Text — "Fonts and text size used across the shell, terminals, and apps." Tabs:
**Fonts**, **Text**.*

**Fonts tab**

- Font list: installed families from `fc-list` (unique sorted), with curated first:
  Aequalyn, Aequalyn Mono, JetBrainsMono Nerd Font, Noto Sans Mono, Adwaita Mono,
  Liberation Mono, Noto Sans, DejaVu Sans, Adwaita Sans, Figtree; any other installed
  font follows. Choices are searchable.
- **Use same font everywhere** — **Same font for UI and mono** (`fontSame` default `false`; toggling on copies UI font to mono): section hint "When on, the selected font is used for both interface and monospace text." Sets `uiFont` / `monoFont` via `setFont`.
- **Font** (`uiFont`, default `Inter`): searchable choice; hint changes when same: "Used everywhere: shell, panels, terminals, and supported apps." vs "Pick interface and monospace fonts separately."
- **Monospace font** (`monoFont`, default `JetBrainsMono Nerd Font`): shown only when `!fontSame`; hint "Used by terminals, code, keys, and technical text."
- Note: any installed font works and changes apply at once; non-monospaced fonts are fitted to the terminal grid.

**Text tab**

- **Text size** section: **Font size** (`fontSize`) 8–20 pt, step 1, default `11`; hint "Applies across the shell and supported apps/terminals."
- **Text rendering** section:
  - **Antialiasing** (`fontAntialiasing`, default `true` when absent): smooth font edges.
  - **Hinting** (`fontHinting`, default `slight`): `none`, `slight`, `medium`, `full`.
  - **Subpixel order** (`fontSubpixel`, default `rgb`): `rgb`, `bgr`, `vrgb` (Vertical RGB), `vbgr` (Vertical BGR), `none`.

### Fastfetch

*Page: Fastfetch — "The logo shown beside your system details when Fastfetch runs in a
terminal." Tabs: **ae**, **aequalyn**, **Arch Linux**.*

Reads available logos/settings from `aequalyn-fastfetch list --json`. Controls call
`aequalyn-fastfetch <operation> ...` and show a status line.

| Control | Keys / values | Default | Effect |
|---|---|---|---|
| **Layout** | `auto` Automatic, `left` Logo left, `right` Logo right, `top` Logo above, `bottom` Logo below → `aequalyn-fastfetch position <key>` | `auto` | Where the logo goes. Automatic puts wide logos (aequalyn, ae aequalyn) above details, others beside; right/below works through Aequalyn's bash/zsh launcher |
| **Colour** | Available colours from JSON (`default` displays "Text colour", others capitalized; includes theme accent) → `aequalyn-fastfetch color <key>` | from tool | One colour for every logo except Fastfetch's own Arch Linux logos, which keep theirs |
| **Gradient** | `off` Off, available gradient names capitalized, `custom` Your own → `aequalyn-fastfetch gradient <key>` | `off` | Several colours across the logo; `theme` follows theme colours |
| **Direction** | `vertical` Top to bottom, `horizontal` Left to right, `diagonal` Corner to corner → `aequalyn-fastfetch direction <key>` | `vertical` | Shown when gradient is not off |
| **Custom stops** | Field placeholder "Your own colours, two to nine: #4fc1b0 #6fb7d8 #9b8cff"; needs at least two valid `#rrggbb` values; button **Use these colours** runs `aequalyn-fastfetch gradient custom <stops...>` | — | Shown when gradient is custom |
| Logo gallery | Tabs `ae`, `aequalyn`, `Arch Linux`; preview tiles in mono 11 px (builtin kind uses `accentCyan`); click runs `aequalyn-fastfetch set <id>` | — | Current logo shows "In use · <style>". Tab hints: ae = mark in three sizes (dots finest, pixels, solid blocks) plus original; aequalyn = name alone, large, or beside mark, wide logos go above in automatic layout; Arch Linux = drawn in your colours plus Fastfetch's own logos |
| **Show Fastfetch in a terminal** | Runs `aequalyn-fastfetch run || fastfetch` in `xdg-terminal-exec`/kitty/foot, with press-enter prompt | — | Try it section; hint shows "In use: <name> (<style>)." |
| Status | Success/short "Not changed: …" messages; error "The logos could not be read (is aequalyn-fastfetch installed?)." | — | Feedback line |

### Screensaver

*Page: Screensaver (plugin `screensaver`) — "A moving scene with the ae mark or the
aequalyn name when the computer has been left alone. Any key or move of the mouse brings
the desktop back."* Defaults: `enabled: true`, `minutes: 5`, `scene: "random"`, `change: 3`,
`colors: "scene"`, `clock: false`.

| Control | Key / options | Default | Effect |
|---|---|---|---|
| **When** section hint | — | — | "It waits while something keeps the screen awake, a video for instance." |
| **Show the screensaver** | `enabled` boolean | `true` | Turns idle screensaver on/off |
| **After** | `minutes` 1–60 step 1 min | `5` | Idle minutes before it starts |
| **Scene** | `scene`: `random` or any scene id from `Scenes.js` | `random` | 16:9 live preview loops scene animation (max height ~300). Random hint: "A different scene every few minutes, never the same one twice running."; otherwise scene `about`. |
| **A new scene every** | `change` 1–15 step 1 min | `3` | Shown only for Random |
| **Colours** | `colors`: `scene` As made, `theme` Theme, `color` Turning colours, `mono` Greys | `scene` | Hint: "As each scene is made (in the theme's colours, in turning colours, or in greys), or all of them one way." |
| **Show the time** | `clock` boolean; sub "A small clock in a corner of every scene." | `false` | Clock overlay on every scene |
| **Preview** | Button runs `qs ipc call screensaver start <scene or "">` | — | Plays the chosen scene now (Try it section) |

Built-in scenes (`plugins/screensaver/Scenes.js`), with the palette mode each is made for:

| id | Name | About | mode |
|---|---|---|---|
| `breathe` | Breathe | The mark breathing in a soft light | theme |
| `draw` | Draw | The mark drawn stroke by stroke and taken back | theme |
| `orbit` | Orbit | Small marks circling a large one | theme |
| `stars` | Stars | A twinkling sky over the name | mono |
| `aurora` | Aurora | Bands of light drifting above the name | color |
| `tide` | Tide | The mark riding waves of dots | theme |
| `letters` | Letters | The name's letters falling like rain | mono |
| `spectrum` | Spectrum | Every colour turning behind a white mark | color |
| `grid` | Grid | A wave of light through a field of squares | theme |
| `ripples` | Ripples | Rings spreading out from the mark | theme |
| `kaleido` | Kaleidoscope | A turning rosette of marks | color |
| `bounce` | Bounce | The mark gliding from wall to wall | color |
| `typewriter` | Typewriter | The name typed and taken back | mono |
| `neon` | Neon | The mark as a humming neon sign | color |
| `dust` | Dust | Dust drifting through a beam of light | mono |
| `spiral` | Spiral | A sunflower spiral turning around the mark | theme |
| `eclipse` | Eclipse | The a's ring passing before a light | mono |
| `mosaic` | Mosaic | Tiles turning colour in waves | color |
| `stripes` | Stripes | Slanted stripes sliding behind the mark | theme |
| `lissajous` | Lissajous | A trail of light tracing a closed figure | color |
| `pendulums` | Pendulums | Pendulums drifting apart and meeting again | theme |
| `bloom` | Bloom | Petals opening around the mark | color |
| `cloud` | Cloud | Marks of every size rising past each other | theme |
| `sunrise` | Sunrise | A whole day over the name on the horizon | color |
| `prism` | Prism | Bands of light adding up where they cross | color |
| `wave` | Wave | A wave running through the name | theme |
| `halo` | Halo | A ring of light turning around the mark | theme |
| `tunnel` | Tunnel | Rings rushing out of the dark | mono |
| `lava` | Lava | Soft blobs melting into each other | color |
| `clock` | Clock | The time, with a ring of seconds | theme |

### Cursor (Plume)

*Page: Cursor (plugin `plume`) — "Design your own cursor, and give the pointer trails and
halos that follow it." Tabs are Plume's panes: **Looks**, **Follow**, **Trail**, **Halo**,
**Colors**, **Cursor**, **Find**, **Behavior**. The About tab and the popup's own colour
controls (`panel*`) are hidden in the Control Center in all variants; **L** also hides the
Hiding controls (`hideAfter`, `hideTyping`) because labwc cannot hide the pointer itself.*

Header/stage: live cursor preview (`FxArt`), "Plume is turned off" note when the service is
unavailable; actions **Effects on/off** (`svc.setSetting("enabled", !cfg.enabled)`), **Find the
pointer** (`svc.find()`). Note when "One look everywhere" is on: "One look everywhere is on:
the look here comes from %1 (Theme page). What you set is kept." (via `KitFollow.ledBy("cursor")`).
When off: "Plume draws your cursor and the trails and halos around it. Turn it on above, and
it starts at once." Reset: CcMore **Start over** → **Reset Plume** (`svc.store.resetAll(Schema.defaults())`;
"Every Plume setting back to how it came. Your saved looks stay.").

**Looks tab** — Plume's `LooksPage`: saved looks grid; apply, save or update a look (keeps your settings otherwise).

**Follow tab**

- `followColors`: `own` My own (default), `theme` Theme, `bar` Bar, `dock` Dock — colours of the cursor made in Plume, its trail and halo. Theme takes theme colours; Bar/Dock take that surface's colours and follow changes.
- `followStyle`: `own` My own (default), `bar` Bar, `dock` Dock — cursor gets surface, fill, texture, depth, lines, ornaments, shadow and opacity of the bar/first dock, with the arrow nearest its ends, and is remade when it changes. Without a dock, Dock uses the bar.

**Trail tab**

| Key | Control / options | Default | Effect |
|---|---|---|---|
| `trail` | `none`, `comet`, `beads`, `ribbon`, `sparks`, `echoes`, `bubbles` | `comet` | What the pointer leaves behind |
| `trailLife` | Length 15–150 s step 5 | `45` | How long the trail stays |
| `trailSize` | Thickness 2–30 step 1 | `8` | Trail thickness |
| `trailStrength` | Strength 10–100 step 5 | `85` | How solid; low is a faint wisp |

Shown when `trail !== "none"`.

**Halo tab**

| Key | Control / options | Default | Effect |
|---|---|---|---|
| `halo` | `none`, `glow`, `ring`, `pulse`, `spotlight`, `crosshair`, `target` | `glow` | What sits around the pointer |
| `haloSize` | Size 20–240 step 4 | `64` | Halo size |
| `haloStrength` | Strength 10–100 step 5 | `70` | Halo opacity/strength |
| `haloShow` | `always` Always, `moving` While moving, `still` When still | `always` | When still waits a moment after pointer stops, then fades in |

Shown when `halo !== "none"`.

**Colors tab** (trail and halo; hidden `panel*` controls omitted here)

| Key | Control / options | Default | Effect |
|---|---|---|---|
| `colorMode` | `theme` Theme, `palette` Theme palette, `border` Window border, `custom` Custom, `gradient` Gradient, `rainbow` Rainbow, `fade` Drift, `speed` Speed | `theme` | Colour scheme; shown when `followColors === "own"` |
| `customColor` | Colour picker/hex | `#7aa2f7` | Shown for custom/gradient |
| `customColor2` | Colour picker/hex | `#f7768e` | Gradient end; shown for gradient |

**Cursor tab** (own design, active when cursor theme is `*plume`; fields marked † show only when `followColors === "own"`, ‡ when `followStyle === "own"`)

| Key | Control / options | Default | Effect / shown when |
|---|---|---|---|
| `pointerTheme` | `""` As the system sets it, `*plume` Made in Plume, or an installed cursor theme | `""` | Which cursor is used |
| `pointerSize` | 16–96 step 2 | `24` | Shown when `pointerTheme !== ""` |
| `cursorShape` | `classic`, `slim`, `chunky`, `wedge`, `dart`, `kite`, `needle`, `teardrop`, `leaf`, `bullet`, `crest`, `chevron`, `feather`, `spear`, `crystal`, `comet`, `shard`, `pixel`, `volt`, `barb`, `rune`, `bloom`, `prism`, `talon`, `orbit`, `glint`, `fin`, `diamond`, `club`, `heart`, `spade`, `dot` | `classic` | Arrow shape (plume + †‡) |
| `cursorTilt` | −30…30 step 2 degrees | `0` | Turns arrow about tip; plume, shape not dot |
| `cursorRound` | 0–100 step 5 | `30` | Roundness; sharp 0 → pebbly 100 (plume + ‡) |
| `cursorSurface` | Same 31 surface options as Style surfaces: filled, faint, twotone, split, frost, bevel, keycap, metal, carbon, crt, candy, halftone, holo, comet, damask, velvet, marble, ledge, band, underglow, spiderweb, wood, terrazzo, crackle, topo, nebula, leather, stained, shadow, clear | `filled` | Body material (plume + ‡) |
| `cursorFill` | `solid`, `gradient`, `glass` | `solid` | Fill style (plume + ‡) |
| `cursorGradientTo` | `second` Second colour, `lighter`, `darker`, `accent`, `palette`, `border` | `second` | Gradient end (gradient only) |
| `cursorGradientDir` | `along` Tip to tail, `across`, `diagonal`, `theme` Like window border | `along` | Gradient direction |
| `cursorPattern` | `none`, `stripes`, `dots`, `grid` | `none` | Texture (plume + ‡) |
| `cursorDepth` | `flat`, `raised`, `sunken` | `flat` | Depth (plume + ‡) |
| `cursorOpacity` | 30–100 step 5 | `100` | Cursor opacity (plume + ‡) |
| `cursorTint` | 0–40 step 2 | `0` | Accent wash (plume + ‡) |
| `cursorColor` | `accent`, `foreground`, `background`, `border`, `border2` Border second, `custom`, `white`, `black` | `foreground` | Primary paint (plume + †) |
| `cursorColorCustom` | Colour picker | `#7aa2f7` | Custom primary (plume + † + custom) |
| `cursorColor2` | Same options as `cursorColor`, default `accent` | `accent` | Second paint for two-tone/split, stripes/chips, ornaments, tip dot, badges (plume + †) |
| `cursorColor2Custom` | Colour picker | `#f7768e` | Custom second (plume + † + custom) |
| `cursorLine` | Same 21 line options as Style lines (none, solid, double, triple, glow, neon, dashed, dotted, dashdot, stitched, inset, mat, rail, wavy, sawtooth, rope, chain, beads, ladder, sketch, gilded, glitch) | `solid` | Edge (plume + ‡) |
| `cursorLineColor` | `auto`, `subtle`, `accent`, `foreground`, `background`, `border`, `border2`, `custom`, `white`, `black` | `auto` | Auto picks dark/light contrast; subtle is soft (shown when line ≠ none) |
| `cursorLineCustom` | Colour picker | `#101010` | Custom line colour |
| `cursorLineWidth` | 1–4 step 1 | `2` | Line width (line ≠ none) |
| `cursorLineGradient` | Boolean | `false` | Fade line into second colour (line ≠ none) |
| `cursorLineFadeTo` | `lighter`, `second`, `accent`, `palette`, `border` | `lighter` | Gradient end (line gradient on) |
| `cursorLineFadeDir` | `along` Tip to tail, `diagonal`, `across`, `theme` | `along` | Fade direction (line gradient on) |
| `cursorOrnament` | Same 18 ornament options as Style ornaments: none, studs, rivets, pearls, crosses, stars, brackets, rosettes, diamonds, fleurons, filigree, flourish, scrolls, chevrons, fans, deco, crown, laurels | `none` | Decoration (plume + ‡) |
| `cursorOrnamentSize` | 3–16 step 1 | `7` | Ornament size (ornament ≠ none) |
| `cursorOrnamentsOn` | `arrow` The arrow, `all` Every cursor | `arrow` | The arrow also covers cursors built on it: help, copy, link, menu, background busy (ornament ≠ none) |
| `cursorCap` | `none`, `tip`, `tail`, `both` | `none` | Theme accent dot on arrow ends (plume, shape not dot, ‡) |
| `cursorDetail` | `none`, `tip`, `spine`, `spark` | `none` | Small arrow detail (plume, shape not dot) |
| `cursorShadow` | `none`, `soft`, `strong`, `hard`, `long` | `soft` | Shadow (plume + ‡) |
| `cursorShadowColor` | `dark`, `accent` | `dark` | Accent makes a glow (shadow ≠ none) |
| `cursorShadowDir` | `below`, `around` | `below` | Fall direction (shadow not none/long) |
| `cursorShadowStrength` | 10–100 step 5 | `60` | Shadow strength (shadow ≠ none) |
| `cursorHand` | `hand`, `arrow` Arrow and dot, `ring` | `hand` | Cursor over links (plume) |
| `cursorBeam` | `beam`, `slim`, `caret` | `beam` | Cursor over text (plume) |
| `cursorBusy` | `ring`, `dots`, `orbit` | `ring` | Busy cursor (plume) |
| `cursorBusySpeed` | `slow`, `normal`, `fast` | `normal` | Busy animation speed (plume) |
| `hideAfter` | `keep` As the system sets it, `0` Never, `2`, `5`, `10`, `30` seconds | `keep` | Hide pointer after resting; **hidden in L** |
| `hideTyping` | `keep`, `on`, `off` | `keep` | Hide while typing; **hidden in L** |

**Find tab**

| Key | Control / values | Default | Effect |
|---|---|---|---|
| `shake` | Shake to find boolean | `true` | Shake mouse left/right to send rings from pointer |
| `shakeSensitivity` | 1–10 step 1 | `5` | Low needs a big shake, high a little wiggle |
| `findSize` | 30–160 step 5 | `60` | Ring size |

**Behavior tab**

| Key | Control / values | Default | Effect |
|---|---|---|---|
| `enabled` | Effects boolean | `true` | Trail, halo and find rings; bar button can also toggle |
| `fullscreen` | `hide`, `show` | `hide` | Over fullscreen games/videos |
| `fps` | `30` or `60` frames | `60` | Smoothness; nothing drawn while pointer rests |
| `startLook` | `keep` As I left it or saved look 1–12 | `keep` | Look applied at login |

### Terminal cursor

*Page: Terminal cursor — "A light, a trail and a halo around the text cursor in your terminals."
Off until it is turned on. Kept in `settings.json → terminalCursor`; given to the terminals by
`aequalyn-terminal-cursor`, again with every theme change.*

- **Light up the text cursor**: on or off. Each terminal's settings file gets one marked part, or
  one import, and turning it off takes it out again.
- **Terminals**: one switch per installed terminal, with what it can do:

| Terminal | What it gets |
|---|---|
| kitty (0.50 or newer, with `shader-slang`), Ghostty | Lantern, embers, trail, halo, shape, blinking, colour |
| Rio | A trail of its own, shape, blinking, colour |
| Alacritty, foot, WezTerm | Shape, blinking, colour |

- Open windows follow every change, with no restart. Only a kitty or Ghostty window opened before
  this was first turned on keeps the shape its shell gives it.
- **Install shader-slang for kitty** shows when kitty needs it; the approval window decides.
- **Look**: **Made here**, or **Same as the mouse cursor** (Plume's trail, halo and colours,
  changing with them; needs the Cursor plugin).
- **Lantern**: **Light the letters** near the cursor while typing, **How far** 2–30 letters, **How
  bright** 10–100 %, and **Embers**.
- **Trail**: None, Comet, Beads, Ribbon, Sparks, Echoes, Bubbles, with **Length** 0.15–1.5 s,
  **Thickness** 10–150 % of a line of text and **Strength**.
- **Halo**: None, Glow, Ring, Pulse, Spotlight, Crosshair, Target, with **Size** 100–1200 % of a
  line, **Strength**, and **While typing** or **Always**.
- **Colours**: **Theme**, **Theme palette**, **Custom**, **Gradient**, **Rainbow**, **Drift**.
- **Shape**: As the terminal has it, Block, Thin line, Underline; **Blinking**: as it is, on, off.

The idea comes from two MIT-licensed shaders: ghostty-lantern-cursor by Alex Arrufat and its kitty
port, kitty-lantern-cursor by kastormdz.

### Login screen

*Page: Login screen (alias LockScreens) — "The login screen shown by SDDM: pick a theme,
turn autologin on (boots straight into Hyprland, no greeter) or preview one for a few
seconds."* In **N** the subtitle says niri; in **L** labwc. Actions call `aequalyn-sddm`.

- Stage/preview area: shows "Current: <theme>" or "No theme set".
- **Installed SDDM themes** section: tiles from `aequalyn-sddm list` (the ten Aequalyn ones, and any you put there); screenshots tried at `/usr/share/sddm/themes/<theme>/{screenshot.png,bg.png,screenshot.jpg,<theme>.jpg,<theme>.png,preview.png,assets/screenshots/Screenshot_1.png,screenshots/hi_IN.png}`. Current tile shows "(current)" and an **Applied** button; others have **Apply**. Clicking a tile previews it live for 10 seconds (`aequalyn-sddm preview <name> 10`, detached with display env). Empty note: "No SDDM themes found. Install some into /usr/share/sddm/themes first."
- **Apply** section: hint "Selected: <name>" or "Pick a theme above to preview and apply it." Buttons **Apply selected** (`aequalyn-sddm apply <name>` via root approval gate; status "Applying %1…", "Applied %1.", "Apply failed: …"), **Preview selected (10s)** (status "Previewing %1 for 10 seconds…"), **Refresh list**.
- **Use my theme's colours** toggle (`aequalyn-sddm palette status/on/off`, default on): Aequalyn login screens take the picked theme's colours and follow changes; one login screen serves everyone. Status line reports result.
- **SDDM autologin** toggle (`aequalyn-sddm autologin status/on/off`): when on SDDM is skipped and boot goes straight into the variant's compositor; login theme is not shown.

### Gaming console

*Page: Gaming console: how the Aequalyn Gaming session looks. Set it from any desktop
(`settings.json` → `console`); the console shows it live, or the next time it starts.*

- **Look**: whose shape, surface, lines, ornaments and shadow its cards wear: the games', launchers' and apps' tiles (a cover is cut to the same shape), the rows of Playing and Settings, and the app picker. **Like the panels** (default), **Like the bar**, **Like the first dock** (a dock that follows the bar, or no dock, is the bar) or **Its own**.
- **Shape, Surface, Fill, Lines, Ornaments**: every one the bar and the docks have, also in the console's own Settings with the controller (left and right to change it). Picking one gives the console a look of its own, which starts from what it wears.
- A look of its own also has what the bar and the docks have on top: tint, palette, line fade, where the shadow falls, end cap, bracket size, and the opacity of the surface, lines and ornaments. Following the bar or a dock brings those along.
- **A look of its own** (when picked): corners 0–32 px, opacity 40–100%, and the same style editor as the panels. It starts from the look all panels share; only what you change is the console's (`panelLook` → `console`).
- **Colors**: **The theme's** (default), **The bar's**, **The first dock's**, or **Your own** background, text and accent (`#rrggbb`). A text too close to its background becomes black or white, so it stays readable.
- **On its screen**: wallpaper behind the console 0–100% (40), text size 80–130% (100), Aequalyn's mark, battery, and the line that says what the buttons do.
- **Game covers**: small, medium (default) or large; the picture inside the card, with the surface and ornaments around it and the name on it (default), or over the whole card.
- **Back to how it came**: follows the panels and the theme again.

With a controller: the console's Settings tab has **Console look** and **Console colors** (A
or right goes to the next one, left to the one before, and it shows at once), every shape, surface,
fill, line and ornament the same way, and **More of the console's look**, which opens this page.

## Desktop

### Bar

*Page: Bar (plugin `bar`) — "The strip along the top of the screen: how it looks and what it
shows." Tabs: **Ready-made**, **Shape and colours**, **Size and place**, **What it shows**.
Look settings are stored in `settings.json → barStyle` (cleaned by
`style/BarLooks.js`); visit/order settings use core keys in `settings.json`.*

A live stage preview is at the top and scrolls with the page (tabs 0–2 show the desktop with bar and docks;
tab 3 shows the widget strip in left/middle/right parts).

#### Ready-made and look (`StyleEditor` / `BarLooks.js`)

**Bar and docks together** (tab 0) — eight ensemble cards (`AequalynLooks.ensembles`); applying one dresses the bar and every dock, colours stay yours:

| Ensemble | Bar | Docks | Note |
|---|---|---|---|
| Still | Horizon | follow (same as bar) | Plain rounded |
| Tide | Shoal | Lagoon | Floating bar, frosted docks |
| Islands | Archipelago | follow | Docks as fourth island |
| Harbour | Atoll | Strata | Hanging bar, strata shelf |
| Hearth | Ember | follow | Glow everywhere |
| Aurora | Borealis | follow | Theme gradient |
| Midnight | Nocturne | Veil | Night sky + bare dock |
| Workshop | Basalt | Loom | Stone bar, stitched leather docks |

**Shape** (tab 1, "Shape and colours") — **Shaped bar** toggle (`barStyle.enabled`, default true; off leaves the plain bar) and shape cards (`barStyle.shape`):

| Shape key | Label | Meaning |
|---|---|---|
| `full` | Band | Edge to edge |
| `pill` | One floating shape | Single floating pill |
| `islands` | One per group | Separate left/middle/right islands |
| `widgets` | Pebbles | One shape per widget |

**Looks** (tab 0) — family chips All, Calm, Isles, Pebbles, Glow, Crafted; 58 bar looks (see Appendix B). Picking one replaces the whole shape/surface/lines/ornaments/fill/etc. look except colours; history keeps `lastLook` and `undoLook`.

**Fixed or free** (tab 2 "Size and place"; `appearance.barFree`, `style/BarFree.js`): fixed (default), the bar is in one piece at an edge. Free (`on`), its left, middle and right part each go anywhere on the screen at their own size (60 to 200%). *Arrange*, the grip at a part's start, or `qs ipc call bar arrange` shows them to drag, with guides at the screen's edges and middle and at the other parts; a corner or the wheel sizes them, the round arrow turns one vertical (`parts.<part>.vertical`), Esc ends it. `locked` hides the grips, `clear` (default on) keeps windows off parts along an edge of the screen, `under` lays them on the desktop. Places are shares of the room there is, so they hold on another screen and when widgets grow. `qs ipc call bar free` switches between the two. *Where it sits*, below, is for a fixed bar.

**Placement** (tab 2 "Size and place"; stored in `barStyle`):

| Label | Key | Range / values | Default | Visible when |
|---|---|---|---|---|
| Float | `floatGap` | 0–40 step 2 px | `0` | always |
| Padding | `padding` | 0–24 px | `6` | always |
| Corners | `radius` | 0–24 px | `10` | always |
| Edge gap | `edgeGap` | 0–24 px | `6` | shape ≠ full |
| Side gap | `sideGap` | 0–80 step 2 px | `10` | shape ≠ full |
| Thicker | `fullExtra` | 0–16 px | `0` | shape = full |
| Merge | `mergeGap` | 0–60 step 2 px | `4` | shape = islands |
| Middle | `centerMin` | 0–600 step 20 px | `0` | shape = islands |
| Spacing | `pillGap` | 0–12 px | `2` | shape = widgets |
| Hang from the edge | `attach` | boolean | `false` | shape ≠ full |
| Curve into the edge | `concave` | boolean | `true` | shape ≠ full and attach |
| Only as long as the widgets | `pillFit` | boolean | `false` | shape = pill |
| Sides the same width | `mirrorSides` | boolean | `false` | shape = islands |
| Painted | `regions` | `all` Everywhere, `sides` Sides, `center` Middle | `all` | shape = islands or widgets |
| Pointing | `pointingBar` | `right` Right, `left` Left, `both` Both, `outward` Outward, `inward` Inward | `right` | always |

**Widgets** (tab 1, "Shape and colours"):

| Label | Key | Options / range | Default |
|---|---|---|---|
| Hover | `hover` | `none` Nothing, `fill` Fill, `underline` Underline, `glow` Glow, `dot` Dot | `fill` |
| In | `hoverColor` | `text` Text colour, `accent` Accent | `text` (enabled when hover ≠ none) |
| Between | `separators` | `none` Nothing, `line` Line, `dot` Dot, `slash` Slash | `none` |
| Strength | `sepOpacity` | 10–100 step 5 | `30` (separators ≠ none) |
| Open | `openMark` | `line` Line, `fill` Fill, `dot` Dot, `glow` Glow, `none` Nothing | `line` |
| Dividers between groups | `dividers` | boolean | `false` |
| Accent line underneath | `edgeLine` | boolean | `false` (shape = full) |
| Widget backgrounds | `chips` | boolean | `true` (shape ≠ widgets) |

**Colors** (tab 1):

| Label | Key | Options / range | Default |
|---|---|---|---|
| From | `colorMode` | `theme` Theme, `palette` Every shape its own, `borders` Window borders, `custom` Your own, `monochrome` Greys | `theme` |
| Middle | `centerStyle` | `same` Same, `tinted` Tinted, `accent` Accent edge | `same` |
| Widget text | `widgetText` | `auto` Always readable, `theme` Theme, `custom` My text colour | `auto` |
| Palette | `paletteUse` | `accent` On the outlines, `fill` In the fill | `accent` (when colorMode = palette) |
| One colour per side | `groupColors` | boolean | `false` |
| Left | `leftColor` | colour | `#7aa2f7` (when groupColors) |
| Middle | `centerColor` | colour | `#d4a35a` (when groupColors) |
| Right | `rightColor` | colour | `#a7c080` (when groupColors) |
| Opacity | `opacity` | 10–100 step 5 | `100` |
| Tint | `barTint` | 0–40 | `0` |
| Custom palette | `customBg` Background, `customFg` Text, `accentColor` Accent | colour pickers | `#141414`, `#e0e0e0`, `#ff6a1f` (when colorMode = custom) |

**Widgets' colours on the bar** (Bar page, tab 1; core keys):

- **The widgets' colours** `barInk`: `own` Their own (default; each widget usual colour) / `theme` The theme's (take theme colours in turn along bar).
- **In what pattern** `barInkPattern`: `all` Every colour in turn (default), `a` All the accent, `ab`, `abb`, `aab`, `aabb`, `abc`; `a/b/c` are theme palette colours and this pattern also drives the bar's Palette colours. A 12-icon preview shows the result.

**Every part** (tab 1) — `StyleEditor` with tabs **Ends**, **Surface**, **Lines**, **Ornaments**, **Fill**, **Border & shadow**. All options and defaults are in Appendix A; changes write into `barStyle` (bar) or the chosen dock look. Extra controls in the editor:

| Control | Key / values | Default / behaviour |
|---|---|---|
| Pointing | `pointing` `right`/`left`/`both` | `right`; enabled for pointing ends |
| Flat side | `flatSide` `none`/`edge`/`windows` | `none` |
| Line side | `railSide` `windows`/`edge`/`both` | `windows` |
| Fill | `fill` `solid`/`gradient`/`glass` | bar default `solid` (Style default `gradient`); disabled on surfaces without gradient |
| Gradient into | `gradientTo` `accent`/`lighter`/`darker`/`border`/`palette`/`spectrum` | bar `accent`; enabled when fill = gradient |
| Gradient across | `gradientAcross` boolean | `false`; across instead of end to end |
| Pattern | `pattern` `none`/`stripes`/`dots`/`grid` | `none`; disabled for surfaces without texture |
| Depth | `depth` `flat`/`raised`/`sunken` | `flat`; disabled for surfaces without depth |
| Border | `border` `subtle`/`text`/`accent`/`border`/`custom` | `subtle`; disabled for colourless lines |
| Border color | `borderColor` `#rrggbb` | `#7fdbca`; a swatch or a typed colour, shown when border = `custom` |
| Width | `borderWidth` 1–4 px | `1` |
| Border gradient | `outlineGradient` boolean | `true` (Style default; bar keeps it true; panels default `false`) |
| Border to | `outlineGradientTo` `lighter`/`accent`/`palette`/`border`/`spectrum` | `spectrum` |
| Shadow | `shadow` `none`/`soft`/`strong` | bar `none` (Style `soft`) |
| Shadow colour | `shadowColor` `dark`/`accent` | `dark` |

**Details** (tab 1):

| Label | Key | Options / range | Default |
|---|---|---|---|
| Shadow | `shadowDir` | `around` All around, `windows` Toward the windows | `around` |
| Line fade | `outlineGradientDir` | `along` Along, `diagonal`, `across`, `theme` Theme's border | `along` |
| Bracket | `bracket` | 3–16 | `7` (shown when ornaments = brackets) |
| End cap | `accentCap` | `none`, `start`, `end`, `both` | `none` (hidden when attach) |

**Motion** (tab 1):

| Label | Key | Options / range | Default |
|---|---|---|---|
| Speed | `speed` | 0–600 step 20 ms | `180` |
| Easing | `easing` | `smooth`, `springy`, `linear` | `smooth` |
| Resting fade | `idleOpacity` | 20–100 step 5 % | `100` |
| Fade time | `fadeTime` | 0–1500 step 50 ms | `300` (shown when idleOpacity < 100) |

**Screen edges** (tab 2, "Size and place"):

| Label | Key | Options / range | Default |
|---|---|---|---|
| Rounded corners | `corners` | boolean | `false` |
| Which | `cornerWhich` | `all` All four, `top` Top two, `bottom` Bottom two | `all` |
| Roundness | `cornerSize` | 4–40 px | `14` |
| Colour | `cornerColor` | `black` Black, `bar` Bar's | `black` |
| Screen frame | `screenFrame` | boolean | `false` |
| Width | `screenFrameWidth` | 1–8 px | `2` |
| Colour | `screenFrameColor` | `accent` Accent, `border` Window borders, `bar` Bar's, `black` Black | `accent` |

**Bar button** (tab 2; the small Showcase button; `barStyle` keys):

| Label | Key | Options / range | Default |
|---|---|---|---|
| Show | `barButton` | `icon` Icon, `text` Text, `hidden` Hidden | `icon` |
| Button text | `barText` | string, max 12 chars | `"Bar"` |
| Right click | `rightClick` | `shape` Next shape, `look` Next look, `none` Nothing | `shape` |
| Middle click | `middleClick` | `toggle` On/off, `look` Next look, `none` Nothing | `toggle` |
| Open as | `openAs` | `panel` Bar panel, `window` Own window | `panel` |
| Width | `windowWidth` | 480–1000 step 20 | `580` |
| Height | `windowHeight` | 460–1000 step 20 | `680` |
| Spacing | `density` | `compact`, `comfortable`, `spacious` | `comfortable` |
| Roundness | `cornerRadius` | 0–20 step 2 | `6` |
| Text size | `fontScale` | 80–150 step 5 % | `100` |
| Panel tint | `surfaceTint` | 0–30 | `0` |
| Panel opacity | `panelOpacity` | 50–100 step 2 | `96` |
| Colored outline | `frame` | boolean | `false` |
| Outline follows window border | `frameGradient` | boolean | `true` |
| Outline colour | `frameColor` | `accent`, `first`, `middle`, `last` | `accent` |

**Your looks** (tab 0) — 20 saved slots (`barStyle.savedLooks`, each keeps whole look; colours stay yours):

- **Next look** cycles saved/preset looks; **Undo** restores `undoLook` (enabled when present).
- Click an empty slot to save the current look, click a filled slot to load it, right-click to clear it. Hint: "Click an empty place to save, a filled one to load, right click to clear."
- Buttons: **Docks follow the bar** (all docks set `followBar`), **Docks** (opens Dock page), **Back to Horizon** (`setBarStyle(barStyleDefaults)` resets the bar look to Horizon).

#### Size and place (core bar keys, tab 2)

| Control | Key / values | Default | Effect |
|---|---|---|---|
| **Where it sits** | `barPosition`: `top`, `bottom`, `left`, `right` | `top` | Any edge of every screen. Panels open on the windows' side; left/right stack widgets with shortened readings and window title runs along the bar |
| **Height** | `barHeight` 24–48 step 2 px | `32` | Bar thickness |
| **How solid it is** | `barOpacity` 40–100 step 5 % | `100` | Lower lets wallpaper show through |
| When a part of the bar is full | CcMore group | — | Contains the two percentages below (hint: each part scrolls when full) |
| Each side may use | `barSidePercent` 0–100 step 1 % | `33` | Maximum width of side regions; 33 = equal thirds, 0 = as wide as fits |
| The middle may use | `barCenterPercent` 0–100 step 1 % | `33` | Maximum width of middle region |

Other core bar/workspace/clock defaults in `AequalynSettings`: `showClock true`, `showCalendar true`, `showWorkspaces true`, `workspaceCount 5`, `workspaceLabelStyle "numbers"`, `workspaceShowEmpty true`, `showMedia true`, `showVolume true`, `showBrightness true`, `showCpu true`, `showNetwork true`, `showBattery true`, `showTemperature false`, `showTray true`, `showBluetooth true`, `showSettingsButton true`, `showClipscape true`, `showAppsMenu true`, `showPower true`, `showScreenRecorder true`, `showScreenshot true`, `showTitle true`, `showCaffeine true`, `showNotifications true`, `showAtelier true`, `showLayouts true`, `glanceRefreshIntervalSec 30`.

#### What it shows (tab 3)

- Hint: "Move a widget with the arrows, or hide it with its switch. When a part is full, its widgets scroll."
- A preview strip shows **Left**, **Middle**, **Right** parts with only visible widgets.
- Each widget row has arrows **Up**, **Down**, **To the part on the left**, **To the part on the right**, and a visibility switch. Visibility uses the plugin's toggle key (or core `show*`/`pluginToggleKey` mapping); order and left/center/right placement are saved via `AequalynSettings.moveBarPlugin` and `pluginOrder`/`barLeft`/`barCenter`/`barRight`.
- **Workspaces on the bar** (CcMore):
  - **Workspace slots** `workspaceCount` 1–10 step 1 (default 5) — show 1–10 workspaces on each screen.
  - **Workspace label style** `workspaceLabelStyle`: `numbers` 1 2 3 4 5 (default), `roman` I II III IV V, `japanese` 一 二 三 四 五, `symbols` ● ◆ ▲ ■ ★.
  - **Show empty workspaces** `workspaceShowEmpty` (default true) — keep every slot visible even with no windows.
- **Their quick panels**: for every widget whose plugin is enabled and that has a quick panel, a choice `barClicks[widgetId]`: `left` Left click, `right` Right click, `middle` Middle click, `none` None (default comes from `Widgets.quickDefault`). Hint: "Which click opens each widget's quick panel. If it takes the left click, the right click does what the left one did."
- **The quick panel** (gear button; stored under `quickPanel`):
  - Tiles: **Wi-Fi tile** (`wifi`), **Bluetooth tile** (`bluetooth`), **Notifications tile** (`notifications`), **Keep awake tile** (`caffeine`), **Night light tile** (`nightLight`), **Power mode tile** (`power`), **Microphone tile** (`mic`), **Airplane mode tile** (`airplane`); kept in the panel's own default order.
  - **Microphone level** (`quickPanel.mic`, default true) — slider under volume.
  - **What is playing** (`quickPanel.media`, default true).
  - **Quick actions** (`quickPanel.actions`, default true) — screenshot, recording, colour picker, clipboard, calculator, keyboard shortcuts while plugins are on.
- **The Themes and Layouts buttons** (CcMore):
  - **Themes button** (sub "A click opens the theme picker.") and **Layouts button** (sub "A click opens Arranging windows.").
  - Each has **Show the name beside the icon** (`atelier.atelierShowName` / `atelier.layoutsShowName`, default true).
  - Right-click and middle-click choices (`atelier.atelierRightClick`, `atelierMiddleClick`, `layoutsRightClick`, `layoutsMiddleClick`): `next-layout`, `prev-layout`, `next-wallpaper`, `random-wallpaper`, `themes`, `quick` Its quick panel, `none`. Defaults: Themes right = `next-wallpaper`, middle = `random-wallpaper`; Layouts right = `next-layout`, middle = `prev-layout`.

### Dock

*Page: Dock (plugin `docks`) — "The apps you keep at hand. Up to 4 docks on each edge of each
screen; right-click a dock to come here." Tabs: **Your docks**, **Look**, **Hiding**.
Action: **Add a dock** (`dock add` IPC). Stored in `~/.config/aequalyn/docks.json`.*

Stage preview marks the focused dock; caption shows "Docks are off" when disabled.

**Open apps that aren't pinned** (`dockUnpinned`, core setting):

| Option | Label | Hint |
|---|---|---|
| `primary` | On the primary dock | Default. They show on the primary dock, Dock 1, after its pinned apps while open. Delete Dock 1 and the next dock becomes primary. |
| `none` | Nowhere | Docks show only the apps pinned to them. |

**Your docks tab**

- **Docks** plugin toggle (`AequalynSettings.togglePlugin("docks", v)`, default enabled): sub "Up to 16 on each screen, 4 on each edge. Right-click a dock to come back here."
- Dock cards numbered with look name and, when a dock shows on more than one screen, how many (`×2`), plus **Add a dock** (`svc.addDock`, on the selected dock's screen; refused once that screen has 16). "Turn the docks on to set them up." when off.
- Per-dock section **Dock N [· Primary]** (sub shows app count; primary adds note that unpinned apps show there when `dockUnpinned === "primary"`):

| Control | Key | Range / options | Default |
|---|---|---|---|
| Screen | `monitor` | `""` Main + screen names; shown only when >1 screen. The dock's own screen: moving it there takes it off that screen's "Also on" | Main |
| On every screen | `also: ["*"]` | boolean; >1 screen. The same dock on every screen, ones plugged in later too | `false` |
| Also on *screen* | `also` | one toggle per other screen; >1 screen, hidden while "On every screen" is on | off |
| Edge | `edge` | `bottom`, `top`, `left`, `right` | bottom |
| Along it | `align` | `start` Start, `center` Middle, `end` End | center |
| Size | `size` | 1–64 px step 1 | `44` |
| Icons | `iconScale` | 50–200 step 5 % | `100` |
| Margin | per edge via `svc.marginOf(edge)` / `svc.setMargin(edge, v)` | 0–64 | `6` |
| Full length | `stretch` | boolean | `false` |
| Keep windows clear | `reserve` | boolean; "Shared by every dock on this edge" | `false` |
| **Remove this dock** | button (`svc.removeDock`) | shown when >1 dock | — |
| **All docks**: On every screen / Also on *screen* / Only on their own screen | buttons (`svc.showOn(-1, …)`, `svc.hideOn(-1, "*")`) | >1 screen | — |

A dock shown on more screens is the same dock: its icons, look and settings, with a window on
each. Every place it shows keeps the rules: 4 docks on an edge of a screen (so 16 on a screen),
and no more icons than fit in its share of that edge at its size, so a dock shows only on the
screens that hold all its icons, and pinning stops at the fewest any of them holds. A screen it
can't show on is left out with a notice saying why (that edge already has 4, or the screen holds
fewer icons). While its own screen is unplugged a dock moves to the main one; its other screens
wait. `qs ipc call dock showOn <n> <screen|all>` and `hideOn <n> <screen|all>` do the same (`n`
0: every dock). The rules are in `plugins/docks/DockPlan.js`, tested by `tests/dock-plan.test.js`.

**Hiding tab** ("Out of the way until the pointer reaches the edge"; controls shown when auto-hide is on)

| Control | Key | Options / range | Default |
|---|---|---|---|
| Auto-hide | `autohide` | boolean | `false` |
| Effect | `hideEffect` | `svc.hideEffects` / `Fx.labels`: `slide` Slide, `fade` Fade, `glide` Glide, `zoom` Zoom, `fold` Fold, `bounce` Bounce, `pop` Pop, `wave` Wave | "" (disabled unless autohide) |
| Speed | `hideSpeed` | 60–800 step 20 ms | `180` |
| Show after | `showDelay` | 0–1000 step 50 ms | `0` |
| Hide after | `hideDelay` | 0–2000 step 50 ms | `450` |
| Edge strip | `revealStrip` | 1–12 px | `3` |
| A line where it waits | `edgeHint` | boolean | `true` |
| Attention | `attention` | `off` Nothing, `dot` Dot, `pulse` Pulse | "" |

**Look tab** ("Wear the bar's look and change with it, or a look of the dock's own.")

- **Look from**: true **Same as the bar** (default) / false **Its own look** (`svc.setFollow`).
- **Apply to** (`scope`): `one` Dock N (default), `edge` Its edge, `all` Every dock.
- Family chips All + five families; 32 dock looks (Appendix B); click applies `svc.applyLook(sel, key, scope)`. Badge shows family.
- Buttons: **Undo** (when `canUndo`), **Dress the bar like this dock** (`svc.lookToBar`), **Reset dock** (`svc.resetDock`).
- **Colors** section (sub "From the bar; a change here gives the dock its own look" when following / "Theme follows your colours"):

| Control | Key | Options / range | Default |
|---|---|---|---|
| From | `style` | `theme` Theme, `custom` Your own, `monochrome` Greys, `category` Per app kind | `theme` |
| Opacity | `opacity` | 1–100 | `90` |
| Corners | `radius` | 1–64 | `16` |
| Palette (custom only) | `customBg` Background, `customFg` Text, `accentColor` Accent | colour swatches | `#141414`, `#e0e0e0`, `#ff6a1f` |

- **Every part** — full `StyleEditor` shared with the bar; `onChanged` writes through `setLook` with the selected scope. Edge shown as top if dock edge is top, else bottom.

### Island, modes, overlay and screen time

Four plugins, off until turned on (Store → Plugins). Each keeps its own settings in
`~/.local/state/aequalyn/<id>/`.

- **Island** (`island`, Super + Alt + I): opens from the middle of the screen's top edge, by key or with the pointer against it (`edge`, after `wait` ms). *Now* has what plays, the week and quick switches; *Tray* keeps files close: drag them to the edge, and out again to any window. The files stay where they are. With KDE Connect installed and a phone paired, dropping files on the phone sends them.
- **Modes** (`modes`, Super + Alt + M): *Work*, *Personal*, *Gaming* and *Sleep* each set do not disturb, keep awake, the power profile and a wallpaper of their own. Enter starts one until you end it, 1 and 2 for that many hours; ending it puts everything back. `qs ipc call modes start gaming 60`, `modes end`.
- **Overlay** (`overlay`, Super + Alt + O): the sound of each app, the processor and memory, what plays, notes and a crosshair, in small windows you drag anywhere. A pinned one stays when it closes, and clicks go through it.
- **Screen time** (`screenTime`, Super + Alt + J): how long each app was in front of you, for today, 7 and 30 days. Nothing is counted after two idle minutes; 60 days are kept, on this computer only.

### Everyday help

Plugins (Store → Plugins), off until turned on, except that a new installation starts with
*How do I…?* and *Tip of the day*. Each keeps its own file in `~/.local/state/aequalyn/<id>/`.

- **Window memory** (`windowMemory`; Start-up, *Open what was open last time*): the open apps are noted in `~/.local/state/aequalyn/windows.json` seconds after something opens or closes, so a crash or a cut in the power loses nothing. At the next login they open again on their screens and workspaces, besides the start-up apps you chose; an app in both opens once. Viewers and editors come back with their file when it can be told. Unsaved text can't come back. On labwc an app returns to the workspace it was opened on.
- **Undo** (`undo`, Super + Alt + Z; with Shift, the list): a setting, a closed window (the app opens again), what Aequalyn FM moved, renamed or binned, a wallpaper you picked. The last 30, until the shell restarts.
- **Today** (`today`, Super + Alt + Y): what was copied, downloaded, captured and opened, today or in 7 days. It reads what is there already (`aequalyn-today`) and leaves out clips that looked like passwords.
- **Privacy moment** (`privacy`, Super + Alt + P): covers the screens with the wallpaper, mutes the microphone, pauses what plays and holds messages back; again, or Esc, puts it back. It is not a lock. It can hold messages back while the screen is shared.
- **How do I…?** (`howto`, Super + Alt + G): guides that open the real settings and light them up (`plugins/howto/Guides.js`).
- **Tip of the day** (`tips`): one a day at the hour you choose, for the first week (`period` `week`), a number of days (`days`) or always (`always`). What you already use is left out.

- **What's new** (`whatsNew`, on by default): after an update that brought something, one card with it (`plugins/whatsNew/News.js`), each thing with a button that shows it or turns it on. Once for each version; *Don't show this again* turns it off.
- **Plugged in** (`plugged`, on for new installations): a card for a USB stick, drive, card, camera or phone: open, import photos, eject. Nothing is mounted before you ask. Photos go to `Pictures/Imported/<day>`, each only once, and nothing on the device changes (`aequalyn-plugged`).
- **Tidy files** (`tidy`, rules in the Store's plugin settings): each rule has a folder, which files (kinds, endings, a word in the name, or single files), how long they must have been left alone, and where they go: a folder (also one for each kind or month) or the bin. *What would it do now?* shows it first, *Ask me first* waits for your yes, and every run can be undone (`aequalyn-tidy look | run | undo`). Hidden and unfinished files, files in use, links and git projects are left alone.
- **Keep an eye** (`pinView`, Super + Alt + W): a live view of a part of a window, on top of everything. Drag it, scroll to size it, click it to go to its window. labwc gives no picture of one window, so there it is a part of the screen.

Right-click a notification to have it back in an hour, tonight (20:00) or tomorrow (9:00), also
after a restart. *Lock and sleep* → *If this computer gets lost* puts a name and a contact on the
lock screen (`power.lockOwner`) and says what protects the computer (`aequalyn-lost-check`).

### Folders and glued apps on a dock

Hold an app over another one for a moment and let go: they share a folder. Click the folder to see
what is in it, beside the dock and in the dock's own look; the pencil (or a right click) names it and
takes apps out, and + adds one. Right-click an app to glue it to the one beside it: one click on either
opens both, and each takes half of the screen (on a tiling layout they stand side by side anyway).
Kept in `docks.json` as `folders` and `pairs`, beside `apps`. `qs ipc call dock combine 1 <app> <onto>`
and `dock glue 1 <left> <right>` do the same.

### Calendars

Clock → *Calendars* adds a calendar by its secret iCal link (Google, Outlook, Nextcloud, iCloud) or an
`.ics` file. Its events show in the calendar under the clock, with *Join* for a Meet, Zoom, Teams, Webex
or Jitsi call, and a reminder comes before each. Calendars are read every 15 minutes and never written
to. The links are kept for your account only in `~/.local/state/aequalyn/calendar/`, never in the
settings, which go into exports (`aequalyn-calendar add | list | events`).

### Notifications

*Page: Notifications — "How messages from apps and websites pop up, and which ones may."*

All but the position and Do not disturb is one object, `notifications` in settings.json
(`AequalynSettings.notificationsCfg`, changed with `setNotifications({...})`). Its defaults,
its checks and what becomes of each message are in `plugins/notifications/js/Rules.js`.

- **Try it**: *Send one* or *Send several* (`notify-send -a Aequalyn`).
- **Style** (`style`): `card` (default), `compact` (a large picture, framed in the accent colour) or `line` (one line). All are painted with the look of the panels (Look → Panels, `notifications`). Also **Width** (`width`, 300 to 560, default 380), **Text size** (`text`: `small`, `normal`, `large`), **Pictures and icons** (`icons`), **Show the time left** (`bar`) and **Hide what messages say** (`hideText`).
- **Where they pop up** (`notificationPosition`): `top-left`, `top-center`, `top-right` (default), `middle-left`, `middle-right`, `bottom-left`, `bottom-center`, `bottom-right`; with more than one screen, on every one or the one in use (`screen`: `all`, `focused`).
- **How long and how many**: `seconds` (0 as each app asks, -1 until closed; urgent ones always stay), `max` cards on screen (1 to 10, default 5) and **One card for each sender** (`group`, default on): many at once become one card with their number.
- **Do not disturb**: now, every day between two hours (`hours`, `from`, `to`), and whether urgent ones come through (`urgent`). What does not pop up is kept in the history.
- **Websites while the browser is closed** (`background`, a list of browsers, default none): keeps a Chromium-based browser running without a window, so messages arrive one by one instead of all at once when it opens. The shell runs `aequalyn-web-notifications keep` for it. Firefox and the browsers made from it can't do this.
- **Apps and websites** (`apps`): for each sender *Shown*, *Always* (`always`, also during do not disturb), *History only* (`quiet`) or *Never* (`off`). A website is `site:<host>`, an app `app:<desktop entry>`.

- **Open web apps in their own window** (`ownWindow`, default on): a click on a web app's message goes to that web app's window, and opens it when it is closed. The browser alone would open a tab. It shows the web app as it was, not that one message. Off, the website decides. Other websites always open in the browser.

A website's message shows the site's name, or that of your web app for it, not the browser's.
On a pop-up: click opens it in its app, right click has *Only in the history*, *Never show* and
*Settings*, middle click closes it, the pointer holds it, and `+3` lists the older ones. Apps that
take an answer have a field for it.

`qs ipc call notifications`: `dismiss_all`, `dismiss_last`, `open_last`, `dnd_toggle`, and the
history's own.

### Media

*Page: Media (plugin `media`) — "What is playing, on the bar: a live visualizer, the title,
the cover and the buttons." Tabs: **Looks**, then the plugin schema tabs **Player**,
**Visual**, **Colors**, **Text**, **Cover**, **Shape**, **Surface**, **Edge**, **Live**, **Effects**,
**Behavior**. The plugin's own Window tab and the cover's "In this panel" group are hidden
because Aequalyn uses the bar panel/CC. Changes go through the Media service and save at
once.*

When Media is off: note "Media is off: the bar shows the plain Now playing. Turn it on
above, and it starts at once." **Looks** is Media's saved-looks page (apply/save/update a
look). CcMore **Start over** → **Reset Media** (two-step, 2.5 s); "Every Media setting back
to how it came. Your saved looks stay."

**Player tab**

- Custom **Follow a player** choice: `auto` Auto (default) or any running player from `svc.playerList` (`cfg.player`). Hint "Choose a player, or let Media follow whichever one is active." Choosing a specific player calls `svc.switchTo(key)`. Note when none: "No media players are available yet. Start a music app or play audio in a browser."

| Group / label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| Players: **Pause the old player** | `pauseOthers` | bool | `false` | When another player starts, pause the one playing before |
| At login: **Follow at login** | `startPlayer` | `last` The last one picked / `auto` Auto | `last` | Keep last picked player or start on Auto |
| At login: **Start playing at login** | `autoPlay` | bool | `false` | Asks followed player to play once shell is up (only for already-open players) |

**Live tab**: how the plate's lines, surface and ornaments move (`liveLines`, `liveSurface`,
`liveOrnaments`, `liveSpeed`, `liveStrength`, as in Appendix A), as pictures that move. The
plate has to be on. All still by default.

**Visual tab**

| Group / label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| Style: **Style** | `vizStyle` | `bars` Bars, `mirror`, `wave`, `scope`, `dots`, `led`, `ring`, `area`, `peaks`, `capsules`, `steps`, `neon`, `lightning`, `heartbeat`, `ripple`, `helix`, `comet`, `stellar`, `meter`, `orb`, `waterfall`, `fountain`, `vinyl`, `skyline`, `ridges`, `lissajous`, `vu` VU needles, `strings`, `bounce`, `barcode`, `sonar`, `tunnel`, `spiral`, `polar` | `bars` | How music is drawn; mouse wheel over widget flips styles |
| Style: **Placement** | `vizSide` | `left`, `right`, `both`, `hidden` | `left` | Side of the text; `both` mirrors it |
| Style: **Width** | `vizWidth` | 24–240 step 4 | `72` | Visualizer width; round styles stay square; when side ≠ hidden |
| Style: **Left one** | `vizLeftOrient` | `normal`, `flipped` Upside down, `mirrored`, `turned` | `normal` | Orientation left/both |
| Style: **Right one** | `vizRightOrient` | `auto`, `normal`, `flipped`, `mirrored`, `turned` | `auto` | Orientation right/both; auto mirrors when both show |
| Style: **Bar count** | `barCount` | 6–64 step 2 | `20` | Fewer chunky, more fine (bar-like styles) |
| Response: **Sensitivity** | `sensitivity` | 25–400 step 5 | `100` | How tall it gets (1 = normal, 2 = twice as tall) |
| Response: **Smoothing** | `smoothing` | 0–100 step 5 | `60` | Higher = bars fall more gently |
| Response: **Frame rate** | `fps` | 15–60 step 5 | `30` | Smoother motion costs CPU |
| Response: **Engine** | `engine` | `auto`, `cava`, `builtin` | `auto` | Auto uses cava if installed, else built-in |

**Colors tab**

| Label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| **Color** | `colorMode` | `theme`, `fade`, `rainbow`, `custom`, `gradient`, `palette`, `border`, `cover`, `heat`, `pulse`, `duotone`, `sunset`, `ocean`, `aurora`, `chromatic`, `fire`, `synthwave` | `theme` | Visualizer colour scheme; Theme follows bar |
| **Custom color** | `customColor` | colour/hex | `#7aa2f7` | Shown for custom/gradient |
| **Second color** | `customColor2` | colour/hex | `#f7768e` | Gradient end on the right |

**Text tab**

| Group / label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| What: **Show track text** | `showText` | bool | `true` | Artist and title next to visualizer |
| Format | `textFormat` | `artist-title`, `title-artist`, `title`, `artist` | `artist-title` | What/order shown |
| Separator | `separator` | string | `" - "` | Between artist and title (both-title formats) |
| Size and motion: **Shrink to short titles** | `compactText` | bool | `true` | Short titles sit next to buttons; off keeps fixed width |
| Max text width | `textWidth` | 60–400 step 10 | `160` | Longer titles scroll instead of growing widget |
| Scroll | `scrollDirection` | `left`, `right`, `bounce`, `off` | `left` | Off cuts titles short |
| Scroll speed | `scrollSpeed` | 10–120 step 5 | `35` | Higher faster (scroll ≠ off) |
| Pause before scroll | `scrollPause` | 0–5000 step 250 | `1500` | Wait before scrolling; label says seconds (ms value) |
| Alignment | `textAlign` | `left`, `center`, `right` | `left` | For text short enough not to scroll |

All Text rows except the tab title obey `showText = true` where noted above (`textFormat`, `separator`, `compactText`, `textWidth`, `scrollDirection`, scroll speed/pause, alignment).

**Cover tab**

| Group / label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| On the bar: **Cover on the bar** | `coverSide` | `hidden`, `left`, `center`, `right` | `hidden` | Show song cover on bar; center puts it right before text |
| Cover size | `coverSize` | 10–36 step 2 | `16` | Shown when visible |
| Shape: **Shape** | `coverShape` | `square`, `circle` | `square` | On bar and panel |
| Spin like a record | `coverSpin` | `off`, `left`, `right` | `off` | Round cover turns while playing; stops paused |
| Seconds per turn | `spinTime` | 2–30 step 1 | `8` | Lower spins faster |

`showAlbumArt` ("Cover in this panel", default true) exists in the plugin schema but its
"In this panel" group is hidden in the Control Center.

**Shape tab**

| Group / label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| Plate: **A plate behind the widget** | `plate` | bool | `false` | Shape behind visualizer, text and buttons; all Shape/Surface/Edge rows apply to it |
| Color | `plateColor` | `lifted` A shade off the bar, `accent`, `custom` | `lifted` | Plate material |
| Custom plate color | `plateCustom` | colour | `#2a2320` | Shown when plateColor = custom |
| Opacity | `plateOpacity` | 10–100 step 5 | `85` | Lower lets bar show through |
| Height | `plateHeight` | 40–100 step 5 | `80` | Percent of bar height |
| Room at the ends | `platePad` | 0–24 step 1 | `6` | Space between plate ends and contents |
| Ends | `ends` | rounded, capsule, square, chamfer, slant, arrow, ribbon, bite, leaf, stepped, tab, drop, swoop, bullet, folded, zigzag, scallop, bulge, wave, brace, castle, teeth, puzzle, needle, cloud, cartouche, fleur, plaque, oval, stamp, dome, corbel | `rounded` | Plate end shape |
| Pointing | `pointing` | `right`, `left`, `both` | `right` | Shown for pointing ends |
| Square corners | `flatSide` | `none`, `edge` Toward the edge, `windows` Toward the windows | `none` | Flush side |
| Roundness | `radius` | 0–16 step 1 | `8` | Shown when ends = rounded |

**Surface tab** (all shown when `plate = true`)

| Group / label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| Made of: **Surface** | `surface` | filled, faint, twotone, split, frost, bevel, keycap, metal, carbon, crt, candy, halftone, holo, comet, damask, velvet, marble, ledge, band, underglow, spiderweb, wood, terrazzo, crackle, topo, nebula, leather, stained, shadow, clear | `filled` | Plate material |
| Fill | `fill` | `solid`, `gradient`, `glass` | `solid` | Glass adds bright top line |
| Gradient into | `gradientTo` | `accent`, `lighter`, `darker`, `border` | `accent` | Gradient end (when fill = gradient) |
| Gradient across | `gradientAcross` | bool | `false` | Top-down instead of left-right |
| Texture | `pattern` | `none`, `stripes`, `dots`, `grid` | `none` | Faint texture |
| Depth | `depth` | `flat`, `raised`, `sunken` | `flat` | Edge light/shade |
| Shadow: **Shadow** | `shadow` | `none`, `soft`, `strong` | `none` | Thin bar shows shadow mostly at ends |
| Shadow color | `shadowColor` | `dark`, `accent` | `dark` | Accent makes glow (shadow ≠ none) |

**Edge tab** (all shown when `plate = true`)

| Group / label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| Lines: **Lines** | `lines` | none, solid, double, triple, glow, neon, dashed, dotted, dashdot, stitched, inset, mat, rail, wavy, sawtooth, rope, chain, beads, ladder, sketch, gilded, glitch | `solid` | Plate edge |
| Line color | `border` | `subtle`, `text`, `accent`, `window` Window border | `subtle` | Window border draws active border gradient at its angle |
| Line width | `borderWidth` | 1–4 step 1 | `1` | Pixels |
| Rail side | `railSide` | `windows`, `edge`, `both` | `windows` | When lines = rail |
| Gradient lines | `outlineGradient` | bool | `false` | Fade line lighter along plate |
| Ornaments | `ornaments` | none, studs, rivets, pearls, crosses, stars, brackets, rosettes, diamonds, fleurons, filigree, flourish, scrolls, chevrons, fans, deco, crown, laurels | `none` | Decoration on plate |

**Effects tab**

| Group / label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| Visualizer: **Glow** | `vizGlow` | `none`, `soft`, `strong` | `none` | Halo around visualizer in its colours |
| While nothing plays | `idleMode` | `still`, `breathe`, `line` | `still` | Breathe moves gently; line shows thin line |
| On the beat: **Moves with the bass** | `beat` | `off`, `cover`, `plate`, `both` | `off` | Cover swells/plate brightens on each beat |
| Song changes: **New song** | `textChange` | `none`, `fade`, `slide` | `none` | How title arrives |
| Progress: **Progress line** | `seekBar` | `off`, `hover`, `always` | `off` | Thin line under title; click to seek where player allows |

**Behavior tab**

| Group / label | Key | Type / options | Default | Effect |
|---|---|---|---|---|
| Buttons: **Playback buttons** | `showControls` | bool | `true` | Previous/play-pause/next |
| Previous | `showPrevious` | bool | `true` | Shown when controls on |
| Play / Pause | `showPlayPause` | bool | `true` | On a side bar the only button |
| Next | `showNext` | bool | `true` | Shown when controls on |
| Buttons side | `controlsSide` | `left`, `right` | `right` | Which end holds them |
| Settings button | `showGear` | bool | `true` | Gear at widget end; right-click still opens settings |
| Mouse: **Left click** | `clickAction` | `playPause`, `next`, `none` | `playPause` | Left click on visualizer/text; middle click always skips |
| Scroll wheel | `wheelAction` | `track`, `volume`, `style`, `none` | `track` | Volume changes player's own volume; style changes saved |
| Showing: **Hide the widget** | `hideWhen` | `never`, `stopped`, `paused` | `stopped` | Off bar when nothing plays / also when paused |
| Look at login | `startLook` | `keep` As I left it, saved looks `1`–`12` | `keep` | Start each session with a saved look |

### Clipboard (Clipscape)

*Page: Clipboard (plugin `clipscape`) — "Everything you copied, text and images: what is
kept, how it pastes, and how the picker looks." Tabs: **History**, **Pasting**, **Picker**,
**Colors**, **Appearance**, **Window**, **Bar**. Search field at top; plugin on/off toggle
from the page header. Action **Open picker** (`svc.openPicker("")`).*

Note when plugin off: "The clipboard history is off. Turn it on above, and copied text and
images start collecting at once." **Shortcut** section: row "Open the clipboard history" —
`Super + Ctrl + V`. CcMore **Start over**: **Reset settings** (two-step, keeps saved clips
and paused state; "Every clipboard setting back to how it came. Your saved clips stay."),
**Clear history** (two-step 4 s; `clips.clearAll`).

**History tab**

| Label | Key | Type / values | Default | Effect |
|---|---|---|---|---|
| Clips kept | `historyLimit` | 50–2000 step 50 | `500` | Most clips kept; oldest dropped first; pinned don't count/never dropped |
| Forget clips after | `keepFor` | `hour` 1 hour, `day` 1 day, `week` 1 week, `month` 30 days, `never` | `never` | Unused clips forgotten after; pinned stay |
| Keep pictures | `images` | bool | `true` | Screenshots and copied images in Clipscape's folder |
| Largest picture | `maxImageMB` | 1–50 step 1 | `20` | Pictures above this MB not kept (images on) |
| Longest text | `maxTextKB` | 16–1024 step 16 | `256` | Text above this KB not kept |
| Never keep copies from | `skipApps` | string | `"keepassxc, bitwarden, 1password, proton pass"` | Comma-separated window classes; secret-marked copies always skipped |
| Clips that look like secrets | `secrets` | `mask` Hide and forget, `skip` Don't keep, `keep` Keep as is | `mask` | Password/token/key/card-like clips; mask shows dots, hides from search, forgets after a while |
| Forget secrets after | `secretMinutes` | 1–240 step 1 | `10` | Minutes before hidden secret forgotten unless pinned (secrets = mask) |
| Clear a pasted secret after | `clearSecretSeconds` | 0–120 step 5 | `0` | Seconds before clipboard emptied after pasting a secret from Clipscape if it still holds it; 0 leaves it |

**Pasting tab**

| Label | Key | Type / values | Default | Effect |
|---|---|---|---|---|
| Enter and click | `enterAction` | `paste` Paste it, `copy` Copy it | `paste` | Enter/click pastes into previous window; copy only copies; Shift+Enter does the other |
| Paste with | `pasteKeys` | `shift-insert`, `ctrl-v`, `ctrl-shift-v`, `type` Type it out | `shift-insert` | Keys pressed for you; type-out for fields blocking paste |
| Used clips move up | `usedToTop` | bool | `true` | Pasted/copied clip returns to top |
| Pinned clips first | `pinnedFirst` | bool | `true` | Pinned above history in All; off keeps copy position |
| Join marked clips with | `joinWith` | `newline` New line, `space`, `none` Nothing | `newline` | Mark clips with Ctrl+Space; Enter pastes them together in marked order |

**Picker tab**

| Label | Key | Type / values | Default | Effect |
|---|---|---|---|---|
| Opens | `openAt` | `center`, `mouse` | `center` | Where Super+Ctrl+V opens picker |
| Picker width | `pickerWidth` | 560–1400 step 20 | `860` | Picker width |
| Picker height | `pickerHeight` | 380–1000 step 20 | `560` | Picker height |
| Darken behind | `dim` | 0–80 step 5 | `30` | Desktop dimming behind picker; 0 = none |
| Preview | `preview` | bool | `true` | Whole clip beside list: text, picture, colour, files |
| Rows | `rows` | `detailed` Two lines, `compact` One line | `detailed` | Detailed adds type/size/app/time |
| App names | `showApp` | bool | `true` | App copied from on second line (when detailed) |
| Numbers 1 to 9 | `numbers` | bool | `true` | First nine rows show Alt+1…Alt+9 to paste directly |
| Opens on | `startFilter` | `all`, `pinned`, `last` The last filter | `all` | Filter picker opens with |

**Colors tab**

| Label | Key | Type / values | Default | Effect |
|---|---|---|---|---|
| Colors | `colorMode` | `theme`, `borders`, `custom`, `monochrome` | `theme` | Theme / window-border accent / custom / greys |
| Custom colors | `customBg` Background, `customFg` Text, `accentColor` Accent (palette row `customColors`) | colours / hex | `#141414`, `#e0e0e0`, `#ff6a1f` | Used exactly as picked |
| Text | `textColor` | `auto` Always readable, `theme` Theme, `custom` My text color | `auto` | For theme/borders; auto switches black/white when background too light/dark; custom uses `customFg` |

**Appearance tab**

| Label | Key | Type / values | Default | Effect |
|---|---|---|---|---|
| Row style | `cardStyle` | `soft`, `outline`, `flat` | `soft` | Soft fills rows lightly; outline border only; flat neither |
| Spacing | `density` | `compact`, `comfortable`, `spacious` | `comfortable` | Air between things |
| Roundness | `cornerRadius` | 0–20 step 2 | `4` | 0 square, 20 very round |
| Text size | `fontScale` | 80–150 step 5 | `100` | 1 = normal, 1.25 = quarter bigger |

**Window tab**

| Label | Key | Type / values | Default | Effect |
|---|---|---|---|---|
| Panel width | `windowWidth` | 400–1000 step 20 | `520` | Bar panel width |
| Panel height | `windowHeight` | 420–1100 step 20 | `640` | Bar panel height |
| Open as | `openAs` | `panel` Bar panel, `window` Own window | `panel` | Where bar button opens Clipscape; header can pop out/dock back until restart |
| Window outline | `frame` | bool | `false` | Coloured window-border edge; picker gets it too |
| Outline gradient | `frameGradient` | bool | `true` | Full border gradient at same angle (frame on) |
| Outline color | `frameColor` | `accent`, `first`, `middle`, `last` | `accent` | Single outline colour when not gradient |
| Window tint | `surfaceTint` | 0–30 step 2 | `0` | Accent wash over background |
| Window opacity | `opacity` | 50–100 step 1 | `97` | 100 solid |

**Bar tab**

| Label | Key | Type / values | Default | Effect |
|---|---|---|---|---|
| Bar button shows | `barShows` | `icon`, `count` Icon and count, `last` Icon and last clip | `icon` | Last clip cut short; secrets never shown |
| Middle click | `middleClick` | `picker` Open picker, `pause` Pause/resume, `none` | `picker` | What middle click does |

### Showcase

*Page: Showcase (plugin `showcase`) — "Widgets behind your windows: clocks, dates, readings,
music and notes, with looks and cards." Tabs come from the plugin schema: **Looks**,
**Widgets**, **Follow**, **Shape**, **Surface**, **Lines**, **Type**, **Colors**, **Motion**,
**Desktop**, **Panel**. A search field filters controls across all tabs. Actions: **Arrange**
(`svc.arrange(true)`), **Next look** (`svc.nextLook()`).*

When Showcase is off: "Showcase is off. Turn it on above, and your desktop widgets come
back." When "One look everywhere" leads from another surface: "One look everywhere is on:
the look here comes from %1 (Theme page). What you set is kept." Changes go through the
Showcase service (`setValue`) and save at once. Default state from the schema includes two
desktop widgets: Clock `w1` (plain, size 170, x 500, y 125) and Date `w2` (line, size 40,
x 500, y 235). The editor lets you delete them; removing them is saved.

**Looks tab**

| Control | Key | Type / default | Effect |
|---|---|---|---|
| Widgets on the desktop | `enabled` | bool, default `true` | Off clears desktop, keeping all widgets and settings |
| Start from a look | `preset` | preset grid (`PresetGrid`) | Sets widgets, cards, colours and type in one go; later changes are yours |
| Keep my widgets | `keepWidgets` | bool, default `false` | On: a look changes only how widgets look, not which exist or where |
| Your looks | `savedLooks` | 20 slots, default 20 × `null` (`LookSlots`) | Keep desktop as it is now, widgets and all |

**Widgets tab**

- **On your desktop** (`widgets`): the list editor (`WidgetsEditor`) — add widgets, pick one to edit, or **Arrange** them by hand on the desktop (drag/resize). Each widget has the common controls below plus kind-specific controls (`Kinds.js`).
- Common controls for every widget kind:

| Control | Key | Range / options | Default | Effect |
|---|---|---|---|---|
| Style | `style` | kind-specific list (below) | kind default | Face/how it draws |
| Size | `size` | 30–900 step 10 | kind default | Height in px; drag corner in Arrange |
| Width | `stretch` | 50–300 step 5 | `100` | Width percent of style's own shape |
| Across | `x` | 0–1000 step 10 | `500` | Horizontal middle, 0 left edge to 1000 right edge (kind default schema; default clock/date widgets use 500) |
| Down | `y` | 0–1000 step 10 | `300` | Vertical middle, 0 top to 1000 bottom (kind default; default widgets use 125 / 235) |
| Show on | `screen` | `""` main, every screen, or a screen | `""` | Per-screen copy in same place; drag to another screen in Arrange |
| Card | `card` | `auto` Like the Card tab, `none` No card | `auto` | No card = ink only, ignoring Card tab |
| Accent | `accent` | `auto` From Colors, `1`–`6` Palette 1–6 | `auto` | Palette colour for just this widget |
| Opacity | `opacity` | 15–100 step 5 | `100` | Per-widget strength |
| Caption | `caption` | string | `""` | Small line under widget, e.g. city under world clock |

- **Clock** (`kind: clock`, default style `plain`, default size `150`; styles: plain, stacked, sidecar, editorial, words, rough, grid, binary, lcd, flip, matrix, nixie, odometer, roman, totem, bars, classic, minimal, ornate, orbit, rings, bauhaus, pie, radar, daydial):
  - `h24` **24 hours** bool default `true` (off counts 12h with AM/PM where room)
  - `seconds` **Seconds** bool default `false` (faces without room leave them out)
  - `lead` **Leading zero** bool default `true` (09:05 vs 9:05)
  - `blink` **Blink the colon** bool default `false`
  - `zone` **Time zone** string default `""` (empty = own time; e.g. `Asia/Tokyo`; put city in Caption)
- **Date** (`kind: date`, default style `line`, default size `90`; styles: line, stacked, tearoff, letter, iso, week, month, year, progress, moon):
  - `monday` **Weeks start on Monday** bool default `true` (off = Sunday)
- **System** (`kind: system`, default style `rings`, default size `140`; styles: rings, bars, readout, graphs, dots, gauges, big):
  - `metrics` **Show** multi: `cpu` CPU, `mem` Memory, `disk` Disk, `bat` Battery, `temp` Heat, `net` Network, `load` Load, `up` Uptime, `swap` Swap; default `["cpu","mem","disk"]`; pick in order shown; Battery/Heat only where present
  - `every` **Update every** 1–30 step 1 s, default `2`
  - `fahrenheit` **Fahrenheit** bool default `false` (Heat in °F instead of °C)
  - `path` **Disk** string default `"/"` (folder whose disk Disk measures)
- **Now playing** (`kind: media`, default style `cover`, default size `110`; styles: cover, album, line, vinyl, marquee):
  - `idle` **When nothing plays** `hide` Hide it (default) / `show` Say so
  - `player` **Only from** string default `""` (empty follows whatever plays; a name restricts to that app)
- **Text** (`kind: text`, default style `plain`, default size `100`; styles: plain, quote, headline, terminal, banner, counter, gothic):
  - `mode` **Shows**: `note` A note (default), `quote` Quotes (new one each day from text split by `|`), `greeting` A greeting, `countdown` A countdown, `since` Time since
  - `text` **Text** default `"Make something beautiful today."` — note, quotes, countdown title, or line under greeting
  - `line2` **Small line** default `""` — author of a note or name a greeting says
  - `when` **Date** default `""` — `YYYY-MM-DD`, optional time e.g. `2027-05-15 21:00` (countdown/since)
  - `unit` **Count in**: `auto` Best fit (default), `days`, `hours`, `full` Days, hours, minutes (countdown/since)
  - `done` **When it's here** default `"It's here!"` (countdown)

**Follow tab**

| Control | Key | Options | Default | Effect |
|---|---|---|---|---|
| Colors | `followColors` | `own` My own, `theme` Theme, `bar` Bar, `dock` Dock | `own` | Theme takes theme colours; Bar/Dock take that surface's colours and follow changes. Colors tab waits until My own |
| Shape and surface | `followStyle` | `own` My own, `bar` Bar, `dock` Dock | `own` | Every card gets shape, surface, fill, texture, depth, lines, ornaments, shadow and opacity of bar/first dock, and changes with it. Without dock, Dock = bar. Tabs wait until My own |

**Shape tab** (shown when `followStyle = own` except `padding` which shows when frame ≠ none or followStyle ≠ own)

| Control | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| Shape | `frame` | `none` No card, `rounded`, `square`, `pill`, `cut` Cut corners, `ticket`, `stamp`, `cloud` Scalloped, `arch` Arched, `ogee`, `cartouche`, `plaque`, `crest`, `hexagon`, `tab` Folder, `polaroid` Instant photo, `oval`, `circle`, `slant` Slanted, `arrow` Arrows, `ribbon`, `bite` Scooped, `leaf`, `stepped`, `tabbed` Tab, `drop`, `swoop` Sail, `bullet`, `folded` Folded corner, `zigzag`, `scallop` Scalloped ends, `bulge` Bulging, `wave`, `brace` Braces, `castle` Battlement, `teeth`, `puzzle`, `needle`, `puff` Cloud, `carved` Carved corners, `fleur`, `scroll`, `dome` Onion dome, `corbel` | `none` | Card each widget sits on |
| Pointing | `pointing` | `right`, `left`, `both` | `right` | Direction of pointing shapes (slant, arrow, leaf, stepped, tabbed, drop, swoop, bullet, folded, corbel) and lean of split/halftone/comet |
| Square corners | `flatCorners` | `none`, `top`, `bottom` | `none` | Keeps one side square, other side round; also for ends that round corners; shown for rounded/pill/tabbed/drop/bullet/scroll/leaf |
| Roundness | `radius` | 0–48 step 2 | `14` | For shapes with round corners (frame ≠ none) |
| Room inside | `padding` | 0–30 step 1 | `12` | Space between card edge and widget as part of widget's size |

**Surface tab** (all shown when `followStyle = own` and frame ≠ none; dependent conditions noted)

| Control | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| Surface | `surface` | filled, faint, twotone, split, frost, bevel, keycap, metal, carbon, crt, candy, halftone, holo, comet, damask, velvet, marble, ledge, band, underglow, spiderweb, wood, terrazzo, crackle, topo, nebula, leather, stained, shadow, clear | `filled` | What the card is made of |
| Card opacity | `cardOpacity` | 0–100 step 5 | `80` | How much wallpaper shows through |
| Fill | `fill` | `solid`, `gradient`, `glass` | `gradient` | Glass adds a shine along top; hidden for frost/metal/comet/velvet/shadow/clear |
| Gradient into | `gradientTo` | `accent`, `palette` Next theme color, `spectrum` Theme colors, `border`, `lighter`, `darker` | `spectrum` | Gradient end; shown when fill=gradient and surface allows it |
| Gradient runs | `gradientDir` | `corner` Corner to corner, `down` Top to bottom | `corner` | Direction of fade |
| Texture | `pattern` | `none`, `stripes`, `dots`, `grid` | `none` | Faint texture; hidden for surfaces with built-in texture |
| Depth | `depth` | `flat`, `raised`, `sunken` | `flat` | Light/dark edge makes card stand out or sink in |
| Shadow | `shadow` | `none`, `soft`, `deep`, `lifted`, `glow` | `soft` | Under card; glow shines in accent |

**Lines tab**

| Control | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| Lines | `lines` | none, solid, double, triple, inset, mat, rail, glow, neon, dashed, dotted, dashdot, wavy, sawtooth, stitched, rope, chain, beads, ladder, sketch, gilded, glitch | `solid` | Card edge follows shape |
| Line color | `border` | `subtle`, `text`, `accent`, `border` Window border, `custom` | `subtle` | Window border mirrors active border gradient/angle; hidden when lines none/rail/neon/gilded |
| Line's own color | `borderColor` | `#rrggbb` | `#7fdbca` | Shown when Line color = `custom`; follows a bar or dock's custom border |
| Rail on | `railSide` | `bottom`, `top`, `both`, `left`, `right` | `bottom` | Side rail runs on (lines = rail); borderWidth sets thickness |
| Line width | `borderWidth` | 1–6 step 1 | `1` | Pixels (lines ≠ none) |
| Gradient lines | `outlineGradient` | bool | `true` | Fades lines into second colour |
| Fade into | `outlineGradientTo` | `lighter`, `accent`, `palette`, `spectrum`, `border` | `spectrum` | Second colour; applies to lines, rails and brackets when enabled |

All Lines rows shown when `followStyle = own` and frame ≠ none (with sub-conditions above).

**Ornaments tab**

- `ornaments`: `none` (default), `studs`, `rivets`, `pearls`, `crosses`, `stars`, `brackets`, `rosettes`, `diamonds`, `fleurons`, `filigree`, `flourish`, `scrolls`, `chevrons`, `fans`, `deco`, `crown`, `laurels`. Decoration in accent; sit where card shape has corners. Shown when frame ≠ none and followStyle own.

**Live tab**: the digits and words of every widget can move (`liveInk`: `none` Still, `drift`
Drifting colours, `sheen` Sheen, `twinkle` Twinkle, `breathe` Breathing, `flicker` Old tube;
default `none`), and so can the lines, surface and ornaments of their cards (`liveLines`,
`liveSurface`, `liveOrnaments`), at `liveSpeed` and `liveStrength`. A cover never moves. The
widgets rest behind an app that fills the screen, like all live looks.

**Type tab**

| Control | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| Font | `font` | `""` UI font, `*mono` Mono font, Inter, Playfair Display, Cormorant Garamond, Space Grotesk, JetBrains Mono, Bebas Neue, UnifrakturMaguntia, or any installed font (searchable) | `Inter` | UI/Mono follow Text page live; others ship with Showcase |
| Styles with their own lettering | `fontScope` | `own` Keep theirs, `same` Use this font too | `own` | Use this font for widgets with their own serif/mono/display; with UI font, mono lettering uses Mono font; picking a font turns this on |
| Weight | `weight` | 100–900 step 100 | `300` | 100 hairline, 900 black; nearest available used |
| Text effect | `textEffect` | `none`, `soft` Soft shadow, `deep`, `glow` | `soft` | Helps widgets without a card read on any wallpaper; glow in accent |

**Colors tab**

| Control | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| Colors | `colorMode` | `theme` Follow theme, `palette` Theme palette, `borders` Window borders, `custom`, `monochrome` | `theme` | Shown when followColors = own. Palette gives every widget its own theme colour; borders spreads border colours; monochrome uses no hue |
| Custom colors | `customColors` → `customBg`, `customFg`, `accentColor` | palette row | schema colours | Card, text, accent; shown when colorMode custom |
| Text without a card | `bareInk` | `theme` Theme text, `bar` Bar text, `accent` Accent | `theme` | Colour of widgets sitting straight on wallpaper |
| Widget opacity | `opacity` | 20–100 step 5 | `100` | Strength of every widget; each can be lighter still |

**Motion tab**

| Control | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| Appearing | `appear` | `fade`, `zoom`, `rise`, `drop`, `slide`, `pop`, `unfold`, `none` | `rise` | How widgets come in: shell start, switching on, look change |
| One after another | `stagger` | bool | `true` | Each widget comes in a moment after previous |
| Speed | `speed` | 0–1500 step 20 | `420` | Milliseconds; 0 turns every animation off |
| Sweeping second hands | `sweep` | bool | `false` | Second hands glide instead of tick (more power) |
| Flip and roll | `flipMotion` | bool | `true` | Flip and Odometer animate digit changes |

**Desktop tab**

| Control | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| Show widgets | `visibility` | `always`, `empty` On empty workspaces, `nofull` Unless fullscreen | `always` | Widgets always sit behind windows; empty hides while windows open; nofull hides under fullscreen |
| Fade | `fadeTime` | 0–1500 step 50 ms | `300` | Hide/return time when visibility ≠ always |
| Everything's size | `scale` | 40–250 step 5 % | `100` | Scale every widget at once for high-res screens |
| Sizes follow | `sizing` | `fixed` Pixels, `screen` Each screen's height | `fixed` | Fixed keeps same size everywhere; screen grows/shrinks with screen height |
| Main screen | `mainScreen` | screen choice, `""` Automatic | `""` | Where widgets set to Main screen go; automatic = first screen Hyprland lists |
| When a screen is unplugged | `lostScreen` | `main` Move its widgets to main screen, `hide` Hide until back | `main` | Widgets keep screen in settings and return when replugged |
| Snap to a grid | `snap` | bool | `true` | Drag in Arrange lines up on grid; hold Shift to place freely |
| Grid size | `grid` | 4–80 step 2 | `20` | Pixels between grid lines (when snap true) |
| Shade while arranging | `arrangeDim` | 0–90 step 5 | `45` | How dark desktop gets behind widgets in Arrange |

**Panel tab**

| Control | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| Bar button | `barButton` | `icon`, `text`, `hidden` | `icon` | Hidden keeps Showcase working with no button; settings IPC `qs ipc call showcase aequalyn.showcase settings` |
| Button text | `barText` | string | `"Showcase"` | Shown when barButton = text |
| Middle click | `middleClick` | `toggle` Show/hide, `arrange`, `none` | `toggle` | Middle click on bar button |
| Right click | `rightClick` | `arrange`, `next` Next look, `none` | `arrange` | Right click on bar button |
| Open as | `openAs` | `panel` Bar panel, `window` Own window | `panel` | Header can always pop out or dock back |
| Panel width | `windowWidth` | 480–1100 step 20 | `600` | Panel width |
| Panel height | `windowHeight` | 460–1100 step 20 | `700` | Panel height |
| Spacing | `density` | `compact`, `comfortable`, `spacious` | `comfortable` | Air between things |
| Panel roundness | `cornerRadius` | 0–20 step 2 | `6` | 0 square, 20 very round |
| Window outline | `panelFrame` | bool | `false` | Coloured edge instead of neutral line |
| Outline gradient | `panelFrameGradient` | bool | `true` | Follow theme window-border gradient at its angle (frame on) |
| Outline color | `panelFrameColor` | `accent`, `first`, `middle`, `last` | `accent` | Single colour when not gradient |
| Text size | `fontScale` | 80–150 step 5 | `100` | 1 normal, 1.25 quarter bigger |
| Panel tint | `surfaceTint` | 0–30 step 1 | `0` | Accent wash over panel background |
| Panel opacity | `panelOpacity` | 50–100 step 2 | `96` | Panel background opacity |

### Context menu

*Page: Context menu (alias `contextmenu`), in all three. In **L** it edits labwc's menu instead:
`labwc.contextMenu` in `settings.json`, written to `~/.config/labwc/menu.xml` by
`aequalyn-labwc-apply`, with the choice of the shell's panel look or labwc's own, and **Apply**.
What follows is **H** and **N**, whose items differ only in **Reload Hyprland**
(`hyprctl reload`).* Stored in `settings.json → desktopMenu`
(`enabled`, `items`); drawn by `plugins/desktopMenu/DesktopMenu.qml` in the panel look
(Atelier → Panels → Context menu).

- **Right-click menu** section → **Desktop right-click menu** toggle (`desktopMenu.enabled`,
  default `false`): "A right click on the desktop opens this menu, in the look Atelier gives
  it (Panels: Context menu)." Off means desktop takes no click.
- When on, the item list shows one section per item: title is the label (or "— separator —")
  plus its 1-based position; hint shows the command. Each row:
  - **↑** / **↓** reorder.
  - **make item** / **make sep** converts between command item and separator (`separator` boolean).
  - **remove** (danger) deletes it.
  - **Label** field (placeholder "Label"; Enter saves trimmed non-empty label).
  - **command** field (placeholder "command"; Enter saves trimmed command). Hidden/ignored for separators.
- **Add item** section: Label + command fields and **Add** button; adds a new item at the top (`unshift`).
- **Add separator** section: **Add separator** button; inserts a separator at the top.
- Default item list (`desktopMenuDefaults.items` is empty, so the page supplies these):
  1. Terminal — `kitty`
  2. Files — `nautilus --new-window`
  3. Browser — `aequalyn-browser`
  4. — separator —
  5. App launcher — `aequalyn-qs-ipc call launcher toggle`
  6. Control center — `aequalyn-qs-ipc call aequalyn settings`
  7. Themes — `aequalyn-qs-ipc call atelier toggle themes`
  8. Wallpapers — `aequalyn-qs-ipc call atelier toggle wallpapers`
  9. Screenshot region — `aequalyn-screenshot region-clip`
  10. — separator —
  11. Arrange screens — `aequalyn-qs-ipc call monitors toggle`
  12. Keyboard shortcuts — `aequalyn-qs-ipc call aequalyn page keybinds`
  13. — separator —
  14. Reload Hyprland — `hyprctl reload` **(H only; removed in N/L's default list)**
  15. Log out — `aequalyn-logout`

---

### Screenshots

Page `screenshots` (`plugins/screenshot`), the same in every session. A screenshot is saved to
`~/Pictures/Screenshots` and opens in the editor. The settings are in
`~/.local/state/aequalyn/screenshot/settings.json`.

| Setting | Key | Default | What it does |
|---|---|---|---|
| After taking one | `after` | `edit` | `edit` opens the editor, `message` says where it is with an **Edit** button, `quiet` only says where it is |
| Keep the screen still | `freeze` | `true` | Videos and menus stop while a part is chosen |

The last tool, colour and thickness are kept too (`tool`, `color`, `size`).

While choosing, drag over a part, or click an empty place for that whole screen; on Hyprland a
click on a window takes the window.

**In the editor**

| Key | Tool | Key | Tool |
|---|---|---|---|
| `A` | Arrow | `H` | Highlighter |
| `L` | Line | `T` | Text |
| `R` | Box | `N` | Numbers, counting up |
| `O` | Oval | `B` | Blur |
| `P` | Pen | `C` | Crop |
| `V` | Move what you drew, `Delete` removes it | `1` `2` `3` | Thin, medium, thick |

`Enter` saves and copies, `Ctrl + C` copies, `Ctrl + S` saves, `Ctrl + Z` and
`Ctrl + Shift + Z` step back and forward, `Esc` leaves (twice when something is drawn).
`Shift` keeps lines straight and boxes square.

An edited picture is saved next to the original, as `...-edited.png`; the original always
stays. So after blurring something, share the edited one. A picture is only copied when
the editor closes, so what you blur does not reach the clipboard history first.

The bar's capture panel and this page open the last screenshot again; `aequalyn-screenshot edit
[file]` opens any picture.

## Windows

The **Arrange** and **Window look** pages change shape completely per compositor: **H**
uses Hyprland/Atelier and Hyprland's own effects, **N** uses niri's scrolling columns and
`aequalyn-niri-look`, **L** edits labwc's `rc.xml`. **Window switcher (Altscape)** and
**Window decorations (L)** are the same plugin/page logic across variants, with the
compositor-specific shortcut and wording noted below.

### Arrange

*Page: Arranging windows — "How windows share the screen. Each workspace keeps its own
choice."*

#### Arrange on Hyprland (H)

Tabs: **Layouts** and **Without a layout**. The Layouts tab is Atelier's `LayoutsPane`
(backed by `LayoutService` and `aequalyn-layout`); the second tab is shown below.

**Layouts tab** — reads the layout catalogue from `~/.config/aequalyn/layouts.json` (38
built-ins listed in Appendix C). `aequalyn-layout status` reports the active layout per
workspace; `aequalyn-layout set <id> --workspace <ws>` applies one to the selected
workspace; `aequalyn-layout cycle <ids...>` sets which layouts `Super + L` cycles through;
`aequalyn-layout option <key> <value>` writes layout options.

| Control | Key / values | Default | Effect |
|---|---|---|---|
| Workspace chips | `1`–`10` | current workspace | Which workspace to arrange; selecting a chip picks the layout shown for that workspace |
| Group chips | `All`, `Focus`, `Panes`, `Grids`, `Flow`, `Hyprland`, each with a count | `All` | Filter layout tiles |
| Layout tiles | 5 × 3 per page (15 per page), with pager arrows and "1–15 of 38" indicator | — | Click a tile to apply that layout to the selected workspace; active tile has a check mark; a dot toggles whether the layout is part of the `Super + L` cycle (at least one must stay selected); keyboard arrows/Enter/Space move/apply |
| Search | Filters by name, group or hint | empty | Narrows tiles |
| **Main pane** | `pane` 30–85 % step 2 | `62` (`0.62`) | Main pane share for pane layouts |
| **Gap** | `gap` 0–120 px step 4 | `24` | Gap used by Aequalyn layouts |
| **Resize step** | `step` 0.25–5 % step 0.25 | `1` (`0.01` stored) | One press of `Super + −` / `Super + =` resizes by this share (Alt: a quarter; Ctrl: four times) |
| **Show the layout's name when it changes** | `notify` boolean | `true` | On-screen name when switching |
| **Outline** | `outline`: `theme` As set, `0` None, `1`, `2`, `3`, `4`, `6`, `8`, `10` | `theme` | Border width of windows on Aequalyn layouts; `theme` follows Window look |
| **Other windows** | `others`: `theme` Theme's inactive, `same` Same as focused, `hidden` No outline | `theme` | Outline for unfocused windows |
| **Light up both windows of a swap** | `flash` boolean | `true` | Brief highlight on both windows when swapped |

Layout hint bar shows the active layout's description. `layoutOf(ws)` reads
`status.workspaces` and falls back to `dwindle`; the cycle list defaults to every layout
if empty.

**Without a layout tab**

| Control | Key / options | Default | Effect |
|---|---|---|---|
| **Hyprland's own arrangement** | `layout`: `dwindle` "Split in half, again and again", `master` "One big, the rest stacked", `scrolling` "A scrolling row" | `dwindle` | Used on workspaces where no layout is picked |

Note: "Super + L steps through the layouts marked with a dot, Super + Shift + L goes
back. Super + Ctrl + L, then a number, picks one."

#### Arrange on niri (N)

Read-only page for what niri supports — no tabs. Title/sub: "Arranging windows" — "niri
uses scrolling columns. Other layout modes are not available."

- Section **niri** (hint "The only arrangement on this compositor."): row **Scrolling columns** — "Windows open side by side in columns you scroll through." (highlighted).
- Section **Not available on niri** (hint "These modes need window geometry or a focus grab that niri does not expose."): disabled rows **Hyprland layouts** (`Dwindle, Master, Scrolling, Monocle.`), **Aequalyn presets** (`Portrait, Landscape, Stage, Bento, Mosaic and the rest.`), **Per-workspace layout cycling** (`Super + L does not change layouts on niri.`).
- Section **Column width** (hint "How much of the screen a window takes. Applied to every open window and to new ones."): choice reads `settings.json → niri.columnWidth` (default `"0.42"`) and runs `aequalyn-niri-layout width <key>`:
  - `0.25` 25%, `0.33333` 33%, `0.42` 42% · niri, `0.5` 50%, `0.75` 75%, `1` 100% · maximized.
- Section **Space and borders** (hint "These still apply to niri's columns."): sliders **Gaps** `gapsIn` 0–32 px, **Border width** `borderSize` 0–12 px, **Corner radius** `rounding` 0–40 px, **Inactive opacity** `inactiveOpacity` 0.2–1 step 0.05 (2 decimals). These share keys with core settings and are written to `~/.config/niri/aequalyn/look.kdl` and reloaded on change.
- Note: "Settings are written to ~/.config/niri/aequalyn/look.kdl and reloaded as soon as they change."

#### Arrange on labwc (L)

Read-only page — no tabs. Title/sub: "Arranging windows" — "labwc handles tiling and
floating natively; window layout is set in rc.xml keybinds."

- Section **labwc** (hint "Window arrangement is managed by the compositor itself."): highlighted row **Tiling and floating** — "Windows tile or float according to labwc's built-in rules and keybinds."
- Section **Not controlled by the shell** (hint "Aequalyn's shell does not override labwc's window layout."): disabled rows **Shell-side layout cycling** — "labwc does not expose per-workspace layout cycling to the shell."; **Aequalyn presets** — "Portrait, Landscape, Stage, Bento, Mosaic and the rest."
- Section **Space and borders** (hint "Around every window, as soon as you let go."): sliders **Border width** `borderSize` 0–12 px, **Corner radius** `rounding` 0–40 px. labwc has no opacity for windows.
- Note: "Window layout is configured in ~/.config/labwc/rc.xml; run labwc --reconfigure to apply."

### Window look

*Page: Window look — "Space, corners and effects around every window, and what shows
behind panels like this one."* The page is **H** (Hyprland), **N** (niri) or **L** (labwc)
as described below.

#### Window look on Hyprland (H)

Tabs: **Windows** and **Behind panels**. A pinned stage preview shows two windows over the
wallpaper and updates live.

**Windows tab**

| Control | Key / options | Range / default | Effect |
|---|---|---|---|
| **Space between windows** | `gapsIn` | 0–20 step 1 px, default `5` | Inner gap |
| **Space at the screen's edges** | `gapsOut` | 0–30 step 1 px, default `10` | Outer gap |
| **Rounded corners** | `rounding` | 0–24 step 1 px, default `12` (`zeroText: Square`) | Window corner radius |
| **Border** | `borderSize` | 0–8 step 1 px, default `2` (`zeroText: None`) | Border width |
| **Lighter desktop** | `performance`: `auto` / `light` / `full` | Auto decides (`weak` machine turns it on); toggle checked when `light` | "No blur, shadows or pointer effects: faster on old hardware." Writes `performance` (`auto` if weak machine, else `light`/`full`) |
| **Blur behind see-through windows** | `blurEnabled` boolean | `true` | "The bar, menus and see-through windows soften what is behind them." |
| **Animations** | `animationsEnabled` boolean | `true` | "Windows glide when they open, close and move." |

CcMore (Window tab):

| Control | Key / range | Default | Effect |
|---|---|---|---|
| **Blur strength** | `blurSize` 1–20 step 1 | `6` (AequalynSettings) | Enabled only when `blurEnabled` |
| **The window you're using** | `activeOpacity` 0.6–1 step 0.05 | `1` | Shown as "% solid" |
| **Other windows** | `inactiveOpacity` 0.6–1 step 0.05 | `0.95` | Shown as "% solid" |

**Behind panels tab** — stored in `settings.json → backdrop` (`style`, `colour`,
`strength`, `dim`). Hint: "How the desktop looks behind this window, the theme and
wallpaper pickers, the clipboard, the power menu, the launcher and Screens. Pick one and
it plays behind this window; point at one to see it come and go." Applies behind the
Control Center, theme picker, wallpaper picker, clipboard, power menu, launcher and
Screens.

Style tiles from `style/backdrop/Styles.js` (invalid style falls back to `smooth`):

| Key | Label | Sub |
|---|---|---|
| `smooth` | Smooth blur | The desktop melts into a blur and back (default) |
| `zoom` | Blur and zoom | It blurs and sinks back a little |
| `frost` | Frost | A pale, frosted glass |
| `iris` | Iris | The blur opens out from the middle |
| `mosaic` | Mosaic | It breaks into soft tiles |
| `maelstrom` | Maelstrom | It swirls into a whirlpool |
| `instant` | Instant | Live blur, no transition |
| `dim` | Dim only | Just darker, no blur |

Every style except `instant` is drawn by the shell on a still picture of the desktop
captured as the panel opens, so it can come and go smoothly; `instant` uses the
compositor's live blur with no transition.

- **Colour** (`backdrop.colour`): `theme` From the theme (default; theme background as the shade plus a touch of accent in the blur) / `neutral` Neutral (black shade and plain blur whatever the theme).
- **Blur strength** (`backdrop.strength`, 0–100 step 5, default `60`; formatted Light / % / Strong): disabled for `instant` (uses Window tab blur strength) and `dim` (no blur).
- **Darkness** (`backdrop.dim`, 0–100 step 5, default `50`): how much each panel darkens the desktop behind it; `50` is each panel's own shade, `0` not darker.

#### Window look on niri (N)

Title/sub: "Window look" — "Gaps, corners, borders, opacity, blur and shadows as niri
draws them." Read/write controls back by `aequalyn-niri-look status` (JSON) and each
change runs `aequalyn-niri-look set <key> <value>`. Changes are written to
`~/.config/niri/aequalyn/look.kdl` and applied at once.

| Section / control | Key | Range / options | Default |
|---|---|---|---|
| **Space and corners** → **Gaps** | `gaps` | 0–32 px step 1 | `8` |
| **Corner radius** | `rounding` | 0–40 px step 1 | `12` |
| **Focus ring** | `focusRingWidth` | 0–12 px step 1 | `2` |
| **Borders** → **Show borders** | `borderOn` | boolean | `true` |
| **Border width** | `borderSize` | 0–12 px step 1 | `2` |
| **Active colour** (sub "Focused window") | `activeColor` | hex text field | `#89b4fa` |
| **Inactive colour** (sub "Every other window") | `inactiveColor` | hex text field | `#45475a` |
| **Urgent colour** (sub "Window asking for attention") | `urgentColor` | hex text field | `#f38ba8` |
| Button **Use the current theme's colours** | runs `aequalyn-niri-look theme-colors` | — | — |
| **Opacity** → **Focused window** | `activeOpacity` | 0.2–1 step 0.05 (2 decimals) | `1` |
| **Other windows** | `inactiveOpacity` | 0.2–1 step 0.05 (2 decimals) | `0.95` |
| **Background blur** (hint "Needs translucent windows; niri blurs the wallpaper behind them.") → **Blur windows** | `blurEnabled` | boolean | `true` |
| **Passes** | `blurPasses` | 1–5 step 1 | `3` |
| **Offset** | `blurOffset` | 0.5–10 step 0.5 (1 decimal) | `3` |
| **Noise** | `blurNoise` | 0–0.2 step 0.01 (2 decimals) | `0.02` |
| **Saturation** | `blurSaturation` | 0–4 step 0.1 (1 decimal) | `1.5` |
| **Shadows** → **Draw window shadows** | `shadowEnabled` | boolean | `false` |
| **Softness** | `shadowSoftness` | 0–100 step 1 | `30` |
| **Spread** | `shadowSpread` | 0–50 step 1 | `5` |
| **Offset** | `shadowOffset` | 0–50 step 1 | `5` |

Note: "Changes are written to ~/.config/niri/aequalyn/look.kdl and applied by niri at
once."

#### Window look on labwc (L)

Title/sub: "Window look" — "The borders, corners and shadows of labwc's windows." A single read/action page:

- Section **Configure in rc.xml** (hint "Edit ~/.config/labwc/rc.xml, then run labwc
  --reconfigure to apply."):
  - Row **Open rc.xml** — sub `~/.config/labwc/rc.xml (corners, shadows)`, action **Open** runs `kitty vim ~/.config/labwc/rc.xml`.
  - Row **Apply changes** — sub "Reload labwc's configuration after editing rc.xml.", action **Reload** runs `labwc --reconfigure`.
- Note: "Window layout (tiling/floating) is controlled by labwc keybinds in rc.xml, not by the shell."

### Window switcher (Altscape)

*Page: Window switcher (plugin `altscape`) — Alt + Tab: every window in one of twelve
layouts, with live previews. Tabs: **Layouts**, then Altscape's schema groups **Switcher**,
**Previews**, **Look**, **Motion**, **Backdrop** (its own **Panel** group is filtered out
of the Control Center).* Action **Open switcher** runs `svc.openSwitcher("open")`.
Note when unavailable: "The window switcher shows every window when you press Alt + Tab.
Turn it on above, and it starts at once."

The page subtitle is live: it shows the number of open windows and the shortcut state.
- **H**: "… The shortcut is written, but Hyprland is not using it." / "Alt + Tab opens the switcher, Shift goes back." / "No shortcut: Aequalyn's own Alt + Tab is on." (when `shortcut` is `off`).
- **N**: same wording with **niri** ("No shortcut: niri's own Alt + Tab is on." / "… but niri is not using it.").
- **L**: same wording with **labwc**.
- When the shortcut cannot be written, appends "The shortcut could not be set: <error>".

**Layouts tab** — `VisualisersView`: twelve layout tiles with a live preview of your own
windows; picking one sets `mode`:

| Key | Label | Hint |
|---|---|---|
| `grid` | Grid | Windows in rows, a block per workspace. (default) |
| `strip` | Strip | One row of windows across the screen, split by workspace. |
| `carousel` | Carousel | The selected window up front, the others turning away. |
| `ring` | Ring | Windows around a circle, the selection at the top. |
| `list` | List | A column of small previews, the selection big beside it. |
| `overview` | Overview | Every workspace as a little screen, windows where they really are. |
| `stack` | Stack | A deck of windows; the next ones wait behind the selection. |
| `dock` | Dock | Small previews along the bottom, growing around the selection. |
| `compact` | Compact | Every window the same size, close together in one panel, the title underneath. Like Windows and macOS. |
| `spread` | Spread | Every window at its own shape, as big as fits, in rows that fill the screen. |
| `columns` | Columns | A column per workspace, its windows stacked under its name. |
| `fan` | Fan | The windows spread like a hand of cards, the selected one pulled up. |

CcMore **Start over** → **Reset the switcher** resets all settings to schema defaults
while keeping the selected layout (`mode`).

**Switcher tab**

| Label | Key | Options | Default | Hint / effect |
|---|---|---|---|---|
| **Show windows from** | `scope` | `all` All workspaces, `others` Other workspaces, `monitor` This monitor, `workspace` This workspace | `all` | All lists every open window; Others leaves out the current workspace; This monitor keeps to the screen; This workspace only the windows in front of you |
| **Order** | `order` | `workspace` By workspace, `recent` Most recent first | `workspace` | Grouped under workspaces, or classic last-used-on-top order |
| **Shortcut** | `shortcut` | `alt` Alt + Tab, `super` Super + Tab, `off` Off | `alt` | Written at end of `~/.config/hypr/hyprland.lua` (H) so it wins over Aequalyn's own Alt + Tab; Off gives that one back; Shift goes backwards. In N/L the compositor's own Alt + Tab is restored when Off |
| **Switch on release** | `pickOnRelease` | bool | `true` | Let go of Alt/Super to jump to selection; off keeps switcher open until Enter/click |
| **Scratchpads** | `showSpecial` | bool | `false` | Include windows on special workspaces |
| **Empty workspaces** | `showEmpty` | bool | `false` | Overview also draws workspaces with no windows (shown when `order` = `workspace`) |

**Previews tab**

| Label | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| **Window previews** | `previews` | `live` Live, `still` Snapshot, `off` Icons only | `live` | Live keeps previews moving; Snapshot one frame; Icons only is lightest |
| **Preview size** | `tileSize` | 120–520 step 10 px | `300` | Width of a window preview |
| **Space between windows** | `tileGap` | 0–48 step 2 | `12` | 0 packs edge to edge |
| **Same size for every window** | `equalSizes` | bool | `false` | Give every preview same shape, window inside; Compact always does |
| **Icon size** | `iconSize` | 16–96 step 4 | `40` | App icons on previews (or in place of unfinished previews) |
| **Window titles** | `showTitles` | bool | `false` | Title under each window; off shows only windows |
| **Window title size** | `titleSize` | 8–28 step 1 | `11` | Size under previews and selected title in Compact; follows Text size |
| **Attention** | `attention` | `pulse` Pulse, `ring` Ring, `off` Off | `pulse` | How a window asking for attention stands out |

**Look tab**

| Label | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| **Colors** | `colorMode` | `theme` Follow theme, `custom` Custom, `monochrome` Monochrome, `category` By category | `theme` | Theme matches live; Custom sets bg/text/accent; Monochrome removes hue; Category gives each app its own colour |
| **Custom colors** | `customColors` | palette: `customBg` `#141414`, `customFg` `#e0e0e0`, `accentColor` `#ff6a1f` | schema colours | Background, Text, Accent swatches/hex (shown when `colorMode` = `custom`) |
| **Card style** | `cardStyle` | `soft` Soft, `outline` Outline, `flat` Flat | `soft` | Edge around each window: faint line, clear line, none (selection always marked) |
| **Spacing** | `density` | `compact`, `comfortable`, `spacious` | `comfortable` | Air between things |
| **Roundness** | `cornerRadius` | 0–20 step 2 | `6` | 0 square, 20 very round |
| **Window outline** | `frame` | bool | `false` | Coloured panel edge using window border gradient/colour or accent |
| **Outline gradient** | `frameGradient` | bool | `true` | Full border gradient at same angle (shown when `frame`) |
| **Outline color** | `frameColor` | `accent`, `first`, `middle`, `last` | `accent` | Single colour when not gradient (shown when `frame`); falls back to accent if theme border has none |
| **Text size** | `fontScale` | 80–150 step 5 % | `100` | 1 normal, 1.25 quarter bigger |
| **Window tint** | `surfaceTint` | 0–30 step 1 | `0` | Accent wash over background |
| **Opacity** | `opacity` | 50–100 step 2 | `96` | Panel background; previews stay solid |

**Motion tab**

| Label | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| **Opening effect** | `effect` | `fade`, `zoom`, `slide`, `rise`, `pop`, `drop`, `unfold`, `none` | `zoom` | How the switcher appears |
| **Closing effect** | `closeEffect` | same options | `fade` | How it goes away after picking (window focused straight away) |
| **Changing windows** | `selectEffect` | `grow`, `lift`, `glow`, `spotlight`, `bounce`, `outline`, `none` | `grow` | How the selected window stands out as Tab is pressed |
| **Speed** | `speed` | 40–600 step 20 ms | `140` | Effect duration |

**Backdrop tab**

| Label | Key | Options / range | Default | Effect |
|---|---|---|---|---|
| **Behind the switcher** | `backdrop` | `clear` Clear, `dim` Darken, `blur` Blur | `clear` | Clear leaves desktop; Darken shades; Blur blurs behind windows |
| **Blur strength** | `blurAmount` | 5–100 step 5 | `45` | Softness of blur (shown when `backdrop` = `blur`) |
| **Blur color** | `blurTint` | `clear` See-through, `theme` Theme color | `clear` | Theme color washes blur with Colors choice (shown when `backdrop` = `blur`) |
| **Color intensity** | `tintStrength` | 0–100 step 5 | `35` | How strongly colour covers blur (when `backdrop` = `blur` and `blurTint` = `theme`) |
| **Backdrop opacity** | `backdropOpacity` | 10–100 step 5 | `100` | Lower lets sharp desktop show through (shown for `dim`/`blur`) |

### Window decorations (L)

*Labwc only: page Window decorations — "Titlebar buttons, shape, padding, border and
colours for labwc."* Stored under `settings.json → labwc`: decoration keys live under
`labwc.windowDecoration`, titlebar/behaviour keys under top-level `labwc` keys. Actions
call `AequalynSettings.setIn("labwc", ...)` and regenerate with
`aequalyn-labwc-apply`, `labwc --reconfigure` and theme reapply.

Header actions: **Reset** clears `labwc.windowDecoration` to `{}`; **Apply** runs the
regeneration chain. A live **Preview** section draws a sample decorated window using the
rounded corners, border width/colour, titlebar colours and button icons.

**Buttons section** — hint: "labwc `<titlebar><layout>`: identifiers icon, menu, iconify,
max, close, shade, desk; commas = within a section, colon = left/right split. 'icon' =
window icon."

| Control | Key (under `labwc`) | Default | Effect |
|---|---|---|---|
| Titlebar layout field (placeholder `icon:iconify,max,close`) | `titlebarLayout` | `icon:iconify,max,close` | On Enter saves the layout string via `setLab` |
| Note | — | — | "Edit the layout string; drag not available in this QML environment." |
| **Show window title** | `showTitle` | `true` | Toggle |
| **Keep border when undecorated** | `keepBorder` | `true` | Toggle |
| Maximized decoration choice | `maximizedDecoration`: `titlebar`, `none` | `titlebar` | Choice |
| **Drop shadows** | `dropShadows` | `false` | Toggle |

**Shape section** — values stored under `labwc.windowDecoration` (except corner radius
and border fallback):

| Label | Key | Range / step | Default |
|---|---|---|---|
| **Button width** | `window.button.width` | 8–48 px step 1 | `26` |
| **Button height** | `window.button.height` | 8–48 px step 1 | `26` |
| **Button spacing** | `window.button.spacing` | 0–24 px step 1 | `4` |
| **Button hover corner radius** | `window.button.hover.bg.corner-radius` | 0–24 px step 1 | `0` |
| **Titlebar padding width** | `window.titlebar.padding.width` | 0–32 px step 1 | `0` |
| **Titlebar padding height** | `window.titlebar.padding.height` | 0–32 px step 1 | `0` |
| **Window corner radius** | `AequalynSettings.rounding` | 0–40 px step 1 | current `rounding` (`12`) |
| **Border width** | `AequalynSettings.borderSize`, the one of Arranging windows | 0–12 px step 1 | `2` |

**Colors section** — hint: "◉ extracts a pixel on screen; ▣ opens the colour chooser;
type/paste #hex, #rgb or rgb(). Empty = inherit theme." Each of the 11 fields is a text
field with placeholder "inherit theme", a **◉** button that runs the screen eyedropper
(`slurp -p` → `grim` → `magick` hex) and a **▣** button that opens the colour popup.

| Field key | Note |
|---|---|
| `window.active.title.bg.color` | Titlebar base (active) |
| `window.active.title.bg.colorTo` | Titlebar accent-gradient target (active) |
| `window.inactive.title.bg.color` | Titlebar base (inactive) |
| `window.active.border.color` | Active border |
| `window.inactive.border.color` | Inactive border |
| `window.active.label.text.color` | Active title text |
| `window.inactive.label.text.color` | Inactive title text |
| `window.active.button.unpressed.image.color` | Button icons (active) |
| `window.inactive.button.unpressed.image.color` | Button icons (inactive) |
| `window.active.button.close.unpressed.image.color` | Close button icon (active) |
| `window.button.hover.bg.color` | Button hover background |

The colour popup ("Choose a colour") shows current colour preview, hex field (placeholder
`#rrggbb, #rgb or rgb(r, g, b)`), theme colours and recent Color picker history swatches,
plus **Pick on screen** (◉), **Cancel** and **Use colour**. Input accepts `#rrggbb`,
`#rgb`, `#aarrggbb` (alpha dropped) and `rgb(r, g, b)`.

---

## Devices

### Screens

*Page: Screens (plugin `monitorManager`) — "Brightness, scale, and where each screen
sits."* Action **Arrange screens** opens the single Super+O panel
(`monitors toggle` IPC).

**Brightness section** — `BrightnessControl` for the built-in/laptop panel via
`brightnessctl -q set <n>%` (reads `brightnessctl -m -c backlight` every second while
visible). Shows the current percentage, a click/drag slider (minimum 1% so the screen can
never become fully dark), mouse-wheel steps of 5%, and quick-step buttons **10%**, **25%**,
**50%**, **75%**, **100%**. When no backlight is available: "No backlight found for this
screen."

**Your screen(s) section** — heading chooses "Your screen" or "Your screens" based on
monitor count. Hint:
- **H**: "Scale applies right away; positions, resolution, rotation and mirroring are set in the Arrange screens panel (Super + O)."
- **N** and **L**: same but without "and mirroring": "…positions, resolution and rotation are set in the Arrange screens panel (Super + O)."

Each monitor row shows `description || model || name` and sub `name · width × height ·
scale×`. Below it are nine scale buttons `[0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]`
(current scale highlighted); clicking applies via `MonitorService.apply(edits)` and
`MonitorService.persistToFile(edits)`, then refreshes. Positions/resolution/rotation (and
mirroring on H) are edited in the Arrange screens panel, not on this page.

### Sound

*Page: Sound — "How loud, and what it plays through."* Works against PipeWire live nodes
(no `settings.json` key for levels; only `showVolume` is stored). The equaliser and the noise
removal are done by `aequalyn-sound`, which keeps them in
`~/.local/state/aequalyn/sound/settings.json`.

| Section / control | Key / range | Default | Effect |
|---|---|---|---|
| **Volume** | PipeWire default sink volume, 0–150% step 5% | current node | Hint "Above 100% can distort."; uses `Pipewire.defaultAudioSink` |
| **Mute** | boolean (sink muted) | current | Mutes/unmutes default sink |
| **Play sound through** | choice of `isSink` nodes labelled `description || nickname || name`; empty note "Nothing to play through was found." | current sink | Sets `Pipewire.preferredDefaultAudioSink` |
| **Equaliser: Shape the sound** | `equalizer.on` boolean | `false` | Ten bands between every app and whatever it plays through; your outputs and volumes stay as they are |
| **Equaliser: preset** | `equalizer.preset`: `flat`, `bass`, `treble`, `voice`, `lively`, `soft`, `laptop`, `own` | `flat` | A ready-made curve; `own` brings back the last one you made |
| **Equaliser: bands** | `equalizer.bands`, 31 Hz to 16 kHz, −12 to 12 dB | all 0 | Drag a point, double click for 0. What is raised is taken off the whole, so nothing distorts |
| **Microphone** | choice of source nodes; empty note "No microphone was found." | current source | Sets `Pipewire.preferredDefaultAudioSource` |
| **Microphone level** | source volume 0–150% step 5% | current source audio | Shown when selected source has audio |
| **Remove background noise** | `microphone.on` boolean | `false` | RNNoise in front of the chosen microphone, for every app; needs `noise-suppression-for-voice`, which **Install noise removal** installs |
| **Strength** | `microphone.strength`: `light`, `normal`, `strong` | `normal` | `light` only cleans; the others are silent until somebody speaks |
| **Hear yourself** | button | | Records five seconds and plays them back; nothing is kept |
| **Volume on the bar** | `showVolume` boolean, default `true` | `true` | Sub "Scroll on it to change the volume, click it to mute." |

### Input

*Page: Input — title "Keyboard and mouse"; sub "The keyboard layout and the touchpad.
The keys themselves are on their own page."*

| Control | Key / options | Default | Effect |
|---|---|---|---|
| **Keyboard layout** | `kbLayout`: `us` English (US), `gb` English (UK), `ro` Romanian, `de` German, `fr` French, `es` Spanish, `pt` Portuguese, `pl` Polish, `se` Swedish, `no` Norwegian, `dk` Danish, `fi` Finnish | `us` | System keyboard layout |
| **Natural scrolling on the touchpad** | `naturalScroll` boolean | `true` | Sub "The page moves the way your fingers do, like on a phone." |
| **Tap to click on the touchpad** | `tapToClick` boolean | `true` | Sub "Tap with one finger to click, with two fingers to right-click." |
| **Two-finger click on the touchpad** | `clickfingerBehavior` boolean | `false` | Sub "Press with two fingers anywhere for a right-click, three for a middle-click." Off keeps the corner-button areas: press the bottom-right corner for a right-click. |

**H only:** extra row **Keyboard shortcuts** — sub "Every key Hyprland uses, changed by
pressing your own. Super + Alt + K.", action **Open** navigates to Keybinds. **N** and
**L** omit this row (their Keybinds page is still reachable from the sidebar).

### Keybinds

*Page: Keyboard shortcuts (plugin `keybinds`), titled differently per compositor in how it
loads and writes keys: **H** edits `keybinds.lua`, **N** shows read-only KDL keys, **L**
edits `rc.xml` entries.* Plugin on/off is controlled from the page header; when off a note
explains that existing keys stay as they are.

#### Keybinds on Hyprland (H)

Reads/writes `~/.config/hypr/keybinds.lua`; every change is written at once, Hyprland is
reloaded with `hyprctl reload`, and if Hyprland refuses the change the file is restored and
the error is shown. Status/check output is `~/.local/state/aequalyn/keybinds/binds-check.txt`.
Subtitle summarizes `moved` (changed + custom) and deleted counts: "Every key as Aequalyn
ships it" / "N keys of yours" / "…, one deleted", plus "live." or warnings from status
(error, Hyprland not using them, `skipped` binds).

- **Find a shortcut** field: filters binds by label, current chord, original chord, and
  custom binds by label/command/chord; shows "%1 match"/"%1 matches".
- **Your own keys** section (hint "Keys for commands of your choosing. Pick the key after
  you have said what it should do."):
  - Existing custom bind row: label or command; click row to rebind — "Press the keys for it. Esc cancels."; Backspace removes it. Shows a chord chip and a remove button with **Keep** / **Remove** confirmation ("Remove this key? The command is gone with it.").
  - Add form: command field (placeholder `The command it runs (nautilus, kitty --class ...)`), optional name field (placeholder `A name, if you want one`), **Add a keybind** button. Empty command error: "Say what the key should run."; otherwise the row changes to "Now press the keys for it. Esc cancels." / "Press the keys for your keybind. Esc cancels." and captures a chord.
  - Conflict rules: modifier-only ignored; unnamed key reports "That key has no name to bind. Try another."; a bare key without Super/Ctrl/Alt/Shift reports "Add Super, Ctrl, Alt or Shift: a key alone would be taken from every app."; a key held by another bind reports "That's <who>." and is refused.
- **Shipped binds** grouped into sections from the service (`groups`: title and hint).
  - Each editable row shows label, chord chip; when changed shows "Aequalyn's own: <chord>"; hardware keys show "A key on the keyboard itself; press it to change". Click row (or pencil button) to rebind: "Press the keys for it. Esc cancels; Backspace resets."; **Cancel** exits edit. A restore button appears for changed or deleted rows; delete button removes the bind. Deleted rows show "Deleted: the key does nothing. The button brings it back." with a chip "deleted".
  - **The workspace keys** (CcMore in the workspaces group): folds the twenty workspace keys (`Super 1..0` and `Super+Shift+1..0`).
- **Keys that live elsewhere** (CcMore): lists reserved chords and what owns them ("These are not changed here: each belongs to what uses it. A key one of them has is refused above, with its name.").
- **Start over** (CcMore, visible when `differences > 0`): note "Every key back to how Aequalyn ships it, and the keys you made here gone."; danger button **Take every key back** (`svc.resetAll()`).

#### Keybinds on niri (N)

Read-only list translated from `~/.config/niri/aequalyn/keys.kdl` and `user-keys.kdl`
into the same labelled groups (with "%1 keys from niri's KDL, shown with Aequalyn's
names."). Plugin off note: "Keyboard shortcuts is turned off. Turn it on above to see the
keys."; loading note: "Reading ~/.config/niri/aequalyn/keys.kdl and user-keys.kdl…".

- **Find a shortcut** field with match count (filters label, chord, action).
- Grouped `CcRow` entries: title = label, sub = `chord · action` plus `· yours` when from `user-keys.kdl`.
- **The KDL files** section (hint "Generated keys live in keys.kdl; aequalyn-niri-binds keeps your own in user-keys.kdl."):
  - **Open the niri config folder** — shows the config dir; action **Open** runs `gio open <dir>`.
  - **Apply the keys now** — sub "Reload niri after editing user-keys.kdl.", action **Reload** runs `svc.run(["reload"])`.

Editing is done by editing `user-keys.kdl` directly; the page has no inline rebind
trigger.

#### Keybinds on labwc (L)

Subtitle: "%1 keys from labwc's rc.xml. Click Edit to change one." (or off note when
plugin off). Plugin off note same as niri. Reads/edits `~/.config/labwc/rc.xml`; edits go
through the keybinds sync service, which writes keys back and reloads labwc. If the last
apply failed: "Could not apply the change: %1" note.

- **Find a shortcut** with match count.
- Grouped rows: label, sub `chord · action` plus `· yours` when `id !== keys`; **Edit** action opens the editor section.
- **Edit this shortcut** section (hint "Keys may be written labwc-style (W-A-k) or in words (Super + Alt + K)."):
  - Fields **Keys** (placeholder "Keys"), **Description** (placeholder "Description"), **Command** (placeholder "Command").
  - If the row is a native labwc action rather than an Execute command: note "This key runs a labwc action. Giving it a command turns it into an Execute keybind."
  - Buttons **Save** (shows "Saved. Labwc is reloading its keys." or an error note), **Reset to default** (`svc.resetBind`), **Cancel**.
- Loading note: "Reading ~/.config/labwc/rc.xml…".
- **Start over** (CcMore, when edited rows exist): note "Every key back to how Aequalyn ships it, and your descriptions and commands gone."; danger button **Take every key back** (`svc.resetAll()`).
- **The config file** section (hint "Your edits are written into rc.xml; reload after editing it by hand."):
  - **Open the labwc config folder** — sub config dir; **Open** runs `gio open`.
  - **Apply the keys now** — sub "Reload labwc after editing rc.xml by hand."; **Reload** runs `svc.run(["reload"])`.

#### Keybind details (H file model)

`keybinds.lua` is Aequalyn's shipped Lua keybind table with sections/groups. The helper
service maps shipped rows, hardware keys, custom binds (`state.custom`), changed keys
(`state.changed`), deleted rows (`state.removed`), reserved rows for the universal
clipboard, window layouts, switcher and web apps, and conflict detection across all of
them. Other plugins (Clipboard, Layouts, Altscape) hold their own keys and are described
with their pages.

### Bluetooth

*Page: Bluetooth — "Pair something new, or connect what it remembers."* Uses
`BluetoothService` (BlueZ); no page-specific shell settings. Page subtitle reflects:
"No Bluetooth adapter was found." / "Bluetooth is off." / "Connected to <name>." /
"Pair something new, or connect what it remembers." Action button when powered:
**Look for devices** / **Stop looking** (`setDiscovering`; a search started here stops
when leaving the page).

- **Bluetooth** toggle: sub "Others see this computer while you look for devices." (or
  "No adapter." when unavailable; toggle disabled). Calls `BluetoothService.togglePower()`.
- **Remembered** section (when powered and remembered devices exist): each row has an
  icon by device class (headset/headphones/audio/keyboard/mouse/gaming/phone/computer or
  generic), label, description:
  - `Pairing…` while pairing/pending; `Connecting…`; `Disconnecting…`;
  - connected: `Connected` plus `· battery <n>%` when battery is available;
  - not connected: `Not connected` if remembered, else `Ready to pair`.
  - Busy rows are disabled; action **Disconnect** / **Connect** (primary when not
    connected); secondary danger **Forget**.
- **Nearby** section (when powered; hint "Put your device in pairing mode. Once paired, it
  is remembered."): empty note "Looking for devices…" while discovering or "Press “Look for
  devices” to find something new."; rows show icon/label/description/busy and action
  **Pair** (calls `connectDevice`).
- **Headphones sound** section (shown when `aequalyn-bluetooth-audio status` reports
  PipeWire cards; refreshed every 6 seconds): hint "Best quality for music and videos. For
  calls also turns on the headset's microphone, at lower quality." Each card is listed by
  its `description` with a `CcChoice` of profiles labelled `description || name`, current
  `activeProfile`. Choosing a profile runs
  `aequalyn-bluetooth-audio set <card name> <profile>`. On failure: "That didn't work. Try
  again in a moment." (red).

### Wi-Fi

*Page: Wi-Fi — live from `WifiService`; only `wifiAllowRestricted` is a shell setting.*
Subtitle: "No Wi-Fi adapter was found." / "Wi-Fi is off." / "Connected to <name>." /
"Not connected." Header action **Look again** (or "Looking…" while scanning, disabled when
unavailable/off) calls `WifiService.scan()`; scanning auto-stops after 3 s and a scan runs
every 5 s while the page is open (plus on open).

- **Wi-Fi** toggle: sub "Turn it off to save battery, or on a plane."; calls
  `WifiService.toggleWifi()`; disabled when unavailable.
- **Allow restricted networks** (`wifiAllowRestricted`, default `false`): sub "Open captive
  portal logins and join enterprise networks like eduroam."; disabled when unavailable.
  Gates the **Network sign-in** section and enterprise joins.
- **Network sign-in** section (visible when `allowRestricted` and (`portalDetected` or
  `eapStatus !== ""`); hint "Only used while this switch is on."):
  - Portal note: "This network asks you to sign in a browser before it gives you internet access."
  - Buttons **Open login page** (`openCaptivePortal`) and **I've signed in — check again** (`recheckConnectivity`).
  - EAP note showing `eapStatus` when non-empty.

**Networks around you** (visible when Wi-Fi is enabled; section title also appears in the
sidebar index) — empty note while scanning: "Looking for networks…" or "No networks found.
Look again in a moment." Each network row shows signal glyph (signal strength thresholds
75/50/25%), title `name || "Hidden network"`, and sub: connection/security status
(`Connected` / `Joined before` / `Needs a sign-in` / `Needs a password` / `Open`) plus
`· strong|good|weak signal`. Action **Disconnect** / **Connect**; secondary danger
**Forget** when known. Clicking the row opens **Network details** (toggles closed if
already selected). Connect action logic:
- connected → disconnect;
- known network → connect directly;
- open network → connect directly;
- credential network → opens the credential form: enterprise sign-in if enterprise
  security, otherwise password form.

**Network details** section (shown when a row is selected; hint `<ssid> · Saved on this
machine` or `New network`):

- Header shows the SSID and **Close**.
- Status note: security label · signal (`strong signal` ≥66, `good signal` ≥33, else
  `weak signal`) · `connected` if connected.
- Fields:
  - **Username, e.g. user@example.edu** — only for enterprise networks.
  - **Password** (masked) — placeholder `Enter a new password to change it` when known,
    else `Password`.
  - **CA certificate file (optional)** — only for enterprise networks.
- Buttons:
  - **Connect** / **Disconnect** — same selection logic as row action (new known network
    connects; new secured network opens credential form if needed).
  - **Apply details** — only for known networks, enabled when password field is non-empty;
    calls `updateCredentials(ssid, identity, password, ca)` and clears the password field.
  - **Reveal password** — only known; calls `revealPassword(ssid)`; status note shows
    `Saved password: <value>` when revealed.
  - **Forget** — only known; danger; calls `forgetNetwork` and closes details.
- **Run speed test** / **Stop test** button and phase text (`Downloading…`, `Uploading…`,
  `Done`, or error string). Two `SpeedGauge`s labelled **DOWNLOAD** and **UPLOAD** plot
  `speedDownload` / `speedUpload` with a scale rounded up to at least 100. Link "Measured
  with fast.com" opens `https://fast.com`.
- If the selected network is saved, **Settings for this network** (`WifiNetworkSettings`)
  appears beneath its details (see below).

**Credential form** (appears when asking for a new secured network): frame with title
**The password for “<ssid>”** for PSK, or **Sign in to “<ssid>”** for enterprise.

- Common: masked password field (Enter submits, Esc cancels), **Show the password**
  checkbox, **Cancel**, and primary **Join** (PSK) / **Sign in** (enterprise).
- Enterprise only:
  - **Username, e.g. user@example.edu** field (Enter focuses password).
  - Switch **More settings: the method, an anonymous identity, the server's domain and certificates**.
  - When expanded, **EAP method** segments: `peap` PEAP, `ttls` TTLS, `tls` TLS (certificate), `pwd` PWD. Default `peap`.
  - **Phase 2** segments (shown for PEAP/TTLS): PEAP options `mschapv2` MSCHAPv2 (default), `gtc` GTC; TTLS options `pap` PAP, `mschapv2` MSCHAPv2, `mschap` MSCHAP, `chap` CHAP, `gtc` GTC. Changing method resets to first valid if needed.
  - **Anonymous identity** field (placeholder `Anonymous identity, e.g. anonymous@example.edu (if your network asks for one)`; hidden for PWD).
  - **Server domain** field (placeholder `Server domain, e.g. example.edu (checks you reach the real network)`).
  - **CA certificate file** field (placeholder `CA certificate file (optional; without one, the system's certificates are used)`).
  - For `tls` only: **Your certificate file** (placeholder `Your certificate file, e.g. /home/you/eduroam.pem`) and **Your private key file** field; the show checkbox says "Show the key's password (if it has one)".
  - Warning when restricted networks are off: "Turn on “Allow restricted networks” above to join enterprise networks."
  - **Sign in** is enabled only when `allowRestricted`, identity present, and for TLS both client cert and key present, otherwise password present.
- Joining calls `WifiService.connectWithPsk(net, password)` or
  `WifiService.connectWithEap(net, identity, password, ca, {eap, phase2,
  anonymousIdentity, domain, clientCert, privateKey})`; all fields reset after submission.

#### WifiNetworkSettings (saved-network settings)

Shown under **Network details** when the selected network is known. Section title
**Settings for this network**; hint: "Kept with the network on this machine. Addresses,
the band and the MAC address count from the next connection: it reconnects at once."
Reads and writes via `python3 ~/.config/quickshell/tools/wifi/aequalyn-wifi-profile
show|set <ssid> <key> ...` (`show` returns JSON; `set` changes one setting). Live info
refreshes every 8 s while visible.

- Loading/error note: "Reading…" or the helper's error ("Could not read it.").
- When connected, a live note: "Connected now · IPv4 <addr> · gateway <addr> · DNS <...> · IPv6 <addr> · <freq, channel> · <rate> · signal <n>% · <security> · access point <bssid> · this machine <hwaddr>" (only present fields joined with `·`).
- **Connect automatically** toggle (`autoconnect`): sub "Join it by itself whenever it is near."
- **Every account on this machine** toggle (`all-users`): sub "Off: only yours may use it."
- **It hides its name** toggle (`hidden`): sub "A network that does not announce itself; it is looked for by name."
- **Metered** choice: `unknown` Find out (default), `yes` Yes, `no` No.
- **Priority** field (placeholder `0: higher wins when several are near`) + **Set** button.
- **IPv4 address** choice: `auto` Automatic (DHCP) (default), `manual` Fixed. Choosing Fixed reveals (once applied or as a draft) a row with **Address** (placeholder `Address, like 192.168.1.20/24`), **Gateway** (placeholder `Gateway, like 192.168.1.1`) and **Apply**. Choosing Auto saves immediately.
- **DNS servers** field (placeholder `Automatic, or like 1.1.1.1, 9.9.9.9`) + **Apply** (empty sends `auto`).
- CcMore **Band, MAC address, IPv6 and MTU**:
  - **Band** choice: `any` Any (default), `2.4` 2.4 GHz, `5` 5 GHz.
  - **MAC address** choice: `default` System (default), `permanent` The card's own, `random` New each time, `stable` Its own for this network.
  - **IPv6** choice: `auto` Automatic (default), `off` Off.
  - **MTU** field (placeholder `Automatic, or 576 to 9000`) + **Set** (empty sends `auto`).
- Status line: "Saving…", "Saved.", "Not saved." or the helper error.

#### WifiHidden (join a hidden network)

Section **Join a hidden network**; hint "One that does not show in the list: its name,
and its password when it has one." Visible when Wi-Fi is enabled. Uses the same
`aequalyn-wifi-profile hidden <ssid> <security>` helper, with the password sent on stdin
(never on the command line).

- **Network name** field (placeholder `Network name`).
- Security choice: `wpa-psk` Password (default), `open` Open.
- **Password** field (masked, shown only for `wpa-psk`; Enter joins).
- **Join** button. Status messages: "Type the network's name first." / "Joining %1…" /
  "Joined." (clears the name field) / helper error or "Could not join it."

### VPN

*Page: VPN — the VPNs of this account, live from NetworkManager through `aequalyn-vpn`; nothing
is kept in `settings.json`.*

- **Your VPNs**: one row each with its kind, an on / off switch, a switch to turn a WireGuard VPN
  on by itself whenever you are online, and a button to forget it.
- **Add this VPN**: **Add from a file** takes a WireGuard `.conf` or an OpenVPN `.ovpn`, a name,
  and a user name and password when the file needs them. Commands in the file are never run, and
  the page names what it left out. OpenVPN needs `networkmanager-vpn-plugin-openvpn`, part of new
  installs; **Install OpenVPN support** adds it where it is missing.
- **How to get one**: where a provider, a router or work gives you such a file.
- The Wi-Fi quick panel has a tile for each VPN, and the network widget a lock while one is on.

### Printers

*Page: Printers — live from CUPS through `aequalyn-printing`; nothing is kept in `settings.json`.*

- **Printing**: on or off, off until you turn it on. Turning it on goes through the root gate
  (`printing-apply`): it installs what is missing (CUPS, cups-filters, Ghostscript, Avahi, nss-mdns,
  ipp-usb), lets printers be found by name (`/etc/nsswitch.conf`, the old one kept beside it as
  `nsswitch.conf.before-aequalyn`) and starts CUPS only when something is printed.
- **Your printers**: how each is doing (out of paper, a cover open, not reachable), a test page,
  and **Paper, sides and colours**: its paper, both sides, colours and quality, its ink or toner
  where it says, which one is used by default, and a pause.
- **Waiting to be printed**: what waits, with a button to cancel it.
- **Printers around you**: those on the network and on USB, one press to add. Most need no
  driver; for an older one the page offers the packages that may have it, or a general driver.
- **Add by address**: one that is not found, by its number or name on the network.
- **Print** in Aequalyn FM's right-click menu prints documents, pictures and text on the default
  printer; every app's own print window has the same printers.

---

## System

### niri (N)

*Niri only, first page under System: **niri**. Everything on it is read-only; edits happen
on the pages it links to.* Config dir is `$XDG_CONFIG_HOME/niri/aequalyn` or
`~/.config/niri/aequalyn`; socket from `$NIRI_SOCKET`.

| Row | Sub / details | Action |
|---|---|---|
| Wayland runner | `niri 26.04 · QuickShell shell variant · generated binds, look and colours.` | — |
| Screens | "External on the left, internal on the right." | **Open** → Screens |
| Keyboard shortcuts | "Super + Alt + K opens the shortcut editor." | **Open** → Keybinds |
| Wallpapers and themes | "Atelier follows niri workspaces; colours are written to colors.kdl." | **Wallpapers** → Wallpaper |
| Generated files | `<configDir>/keys.kdl · look.kdl · colors.kdl · user-keys.kdl` | **Open folder** (`gio open <configDir>`) |
| niri config | `~/.config/niri/config.kdl includes aequalyn.kdl at the end.` | **Open** (`gio open ~/.config/niri/config.kdl`) |
| IPC socket | `$NIRI_SOCKET` or "NIRI_SOCKET is not set" | — |

Note: the second section groups the filesystem rows; the IPC socket entry is read-only.

### labwc (L)

*Labwc only, first page under System: **labwc**. Read-only; links open the editing pages.*
Config dir is `$XDG_CONFIG_HOME/labwc` or `~/.config/labwc`.

| Row | Sub / details | Action |
|---|---|---|
| Wayland runner | `labwc · QuickShell shell variant · generated binds, look and colours.` | — |
| Screens | "Arrange outputs and resolution." | **Open** → Screens |
| Keyboard shortcuts | "Super + Alt + K opens the shortcut editor." | **Open** → Keybinds |
| Wallpapers and themes | "Atelier drives wallpapers; colours are written to the labwc theme." | **Wallpapers** → Wallpaper |
| Generated files | `<configDir>/rc.xml` | **Open folder** (`gio open <configDir>`) |
| labwc config | `~/.config/labwc/rc.xml (Aequalyn keybinds generated).` | **Open** (`gio open <configDir>/rc.xml`) |

### Start-up

*Page: Start-up — "Apps that open by themselves when you log in, each on the workspace and
screen you pick." Kept in `settings.json → startup` (`lists`, `same`, `main`); opened by
`aequalyn-startup`, once per login.*

- Tabs **Hyprland / niri / labwc**: whose apps are shown; the running session is open first.
- **Which list**: **Its own list**, or **Same as** another session. Any combination works: all
  three the same, two the same, or each its own. Going back to its own list brings back the one
  the session had, or starts from a copy of the shared one.
- **Apps**: one row per app with a switch. A click opens its choices: **Workspace** 1–10,
  **Screen** (**Main screen**, a connected one, or the one chosen before that is not plugged in
  now), **Remove**. **Add an app** lists the installed apps.
- **Starting by themselves**: what else opens at login in the running session, and how: an app's
  own service (Docker Desktop has one), its start-up entry (`~/.config/autostart`,
  `/etc/xdg/autostart`), or a line in your own session file, which is only shown. Services
  without an app are listed when you turned them on yourself; parts of the desktop never are.
  Off keeps the app: a service is disabled (masked when the system wants it, so until it is on
  again it does not start by hand either), an entry gets `Hidden=true` in `~/.config/autostart`.
  A click on an app offers **Move it to my list**, to pick its workspace and screen.
- **Main screen**: **Automatic** (the laptop's own screen, else the one at the top left) or a
  chosen one. An app whose screen is not plugged in opens here, on the same workspace.
- **Try it → Open them now**: opens the running session's apps as the next login will.

A screen is remembered by its connector and its model, so one that comes back on another port is
still found. The gaming session and the live ISO open none of these apps.

### Lock and sleep

*Page: Lock and sleep — "What happens when you step away. Moving the mouse or typing starts
the count again."* Controls are stored in `settings.json`; the timeline stage shows the
enabled stages sorted by minutes (Screen off `accentCyan`, Locked `accentPrimary`, Asleep
`accentOrange`), with "You step away" or "Kept awake: nothing happens".

- **Keep awake now** toggle (`CaffeineService`; `Super + Shift + C`): "Nothing locks, dims or
  sleeps until you turn this off." Its sub mentions the shortcut.

**Turn the screen off**

| Control | Key / range | Default | Effect |
|---|---|---|---|
| **Turn the screen off when I'm away** | `screenOffEnabled` | `true` | Only the screen; nothing locks or sleeps |
| **After** | `screenOffMinutes` 1–120 step 1 min | `6` | Shown when enabled |

**Lock**

| Control | Key / range | Default | Effect |
|---|---|---|---|
| **Lock the screen when I'm away** | `lockEnabled` | `true` | Off: never locks by itself, not even before sleeping |
| **After** | `lockMinutes` 1–60 step 1 min | `5` | Shown when enabled |

**How it looks when locked**

- Choice of the 30 designs from `settings/center/LockDesigns.js` (below), current
  `lockStyle`; hint shows the selected design's description plus:
  - in **H**: for `custom` "Drawn by Aequalyn's own lock."; for other designs "Drawn by hyprlock, in your theme's colours over your wallpaper; it follows when they change."
  - in **N** and **L** the same page text is shown, but `AequalynSettings.setLockStyle` only records `lockStyle` (hyprlock designs are not applied there — the shell lock plugin is used).
- Button **Lock now to see it** runs `~/.local/bin/aequalyn-lockscreen try <key>`.
- **H** applies a non-custom design with `aequalyn-lockscreen apply <name>` (writes
  hyprlock config under `~/.config/hypr/lockscreens`).

**Custom lock editor** (shown only when `lockStyle == "custom"`) — section **Lock screen
editor**, hint "Drag elements from the palette onto the wallpaper preview. Drag placed
elements to reposition. Save when ready." Layout is stored as JSON in `lockCustomLayout`:

```json
{ "refW": 1920, "refH": 1080,
  "elements": [ { "type": "field", "x": 0.5, "y": 0.72, "visible": true } ] }
```

- **Wallpaper** choice (`lockWallpaperSource`): `wallpaper` Current wallpaper (default), `theme` Theme wallpaper, `solid` Solid color. For non-solid, resolves the live/cached/Screen wallpaper path.
- Left palette **Elements** (first 6) and right palette **More** (remaining 6); clicking an
  unplaced element adds it at its type default position, clicking a placed one removes it.
  Available types:

| type | Label | Default x, y if added |
|---|---|---|
| `clock` | Clock | 0.5, 0.28 |
| `date` | Date | 0.5, 0.38 |
| `user` | User name | 0.5, 0.48 |
| `field` | Password | 0.5, 0.72 |
| `media` | Now playing | 0.5, 0.84 |
| `battery` | Battery | 0.5, 0.90 |
| `weather` | Weather | 0.5, 0.18 |
| `quote` | Quote | 0.5, 0.2 |
| `day` | Day progress | 0.5, 0.18 |
| `calendar` | Calendar | 0.5, 0.35 |
| `binary` | Binary clock | 0.5, 0.3 |
| `words` | Words time | 0.3, 0.4 |

- Center preview renders a 16:9-ish stage scaled to fit; placed elements are draggable, and
  on release their center is normalized and clamped to `0.03`–`0.97` into `x`/`y`. The
  field element has no × button; others do (sets `visible: false` internally, but reactivating
  restores/sets visible true).
- **Save as custom lock style** writes the layout if missing and calls `setLockStyle("custom")`;
  **Reset layout** restores the default single `field` element at 0.5, 0.72.

**Sleep**

| Control | Key / range | Default | Effect |
|---|---|---|---|
| **Go to sleep when I'm away** | `suspendEnabled` | `true` | Saves battery; off = only the screen turns off |
| **After** | `suspendMinutes` 1–240 step 1 min | `15` | Shown when enabled |

**Lock designs** (`LockDesigns.js`; `custom` is the shell's own layout, all others are
hyprlock designs drawn by `bin/aequalyn-lockscreen`):

| Key | Label | About |
|---|---|---|
| `classic` | Classic | The time, your name and the password over the blurred wallpaper. (default) |
| `clean` | Clean | A big clock and the date over a soft blur, a round password line under them. |
| `mono` | Mono | Only your theme's colour: a large clock, the date, the password line at the bottom. |
| `corner` | Corner | The wallpaper as it is; the time in the lower left, the password in the lower right. |
| `pill` | Pill | One pill in the middle holding the time and the password. |
| `split` | Split | A panel down the left with the time, the date and your name; the wallpaper beside it. |
| `stack` | Stack | Hours over minutes, large, the minutes in the accent colour. |
| `dot` | Dot | Nothing but a greeting and the dots you type, on your theme's colour. |
| `frame` | Frame | The wallpaper inside a thin accent frame, the time at the top. |
| `glass` | Glass | A see-through card on a deep blur, with the time, the date and the password. |
| `line` | Line | A single accent line to type on, and the time small at the top. |
| `terminal` | Terminal | A prompt in the corner: the seconds ticking, your name, and a password: line to type after. |
| `neon` | Neon | A glowing clock, date and password ring in your accent colours on the dark. |
| `poster` | Poster | Today's name across the whole screen, faint, with the time small over it. |
| `orbit` | Orbit | A ring in your two accents around the time and the date. |
| `dashboard` | Dashboard | The time, then the battery, how long it has been on, and what is playing. |
| `zen` | Zen | No clock to watch: a greeting for the time of day over a deep blur. |
| `vertical` | Vertical | The time turned on its side down a dark strip on the left. |
| `duo` | Duo | Hours and minutes side by side, the minutes in the accent colour, split by a line. |
| `card` | Card | Your picture (`~/.face`), your name and the password on one card at the bottom. |
| `nowplaying` | Now playing | The song's cover, large, with its title and artist, and whether it plays. |
| `binary` | Binary | The time in dots, hours over minutes, for those who read them. |
| `words` | Words | The time as you'd say it, "twenty past eleven", large on the left. |
| `day` | Day | The time, and a bar of how much of today has already gone. |
| `calendar` | Calendar | The time beside this month's calendar, on one card. |
| `weather` | Weather | The time and the sky where you are, looked up every half hour. |
| `quote` | Quote | A short line to read, a different one each day, over a deep blur. |
| `avatar` | Avatar | Your picture (`~/.face`) large in a ring of your two accents, your name under it. |
| `battery` | Battery | The time, the battery as a bar of blocks, and how long it has been on. |
| `custom` | Custom | Your own layout: place elements where you want them and save. |

### Clock

*Page: Clock — "Your time zone, and how the time shows on the bar."* Live preview card shows the current time
in the selected 24/12-hour + seconds format and the current date.

| Section / control | Key / options | Default | Effect |
|---|---|---|---|
| **Hours** | `use24h`: `true` "<HH:mm> (24 hours)", `false` "<h:mm AP> (12 hours)" | `true` | Clock hour format; labels show the current time in each format |
| **Show seconds** | `clockSeconds` boolean | `false` | Seconds on the bar clock |
| **Show the date on the bar** | `showBarDate` boolean | `true` | Date line beside/below time |
| **Date format** | `clockDateFormat`: `"ddd MMM d"` Tue Nov 16 — Short (default); `"dddd, d MMMM"` Tuesday, 16 November — Long; `"dd/MM/yyyy"` 16/11/2026 — Day first; `"MM/dd/yyyy"` 11/16/2026 — Month first; `"yyyy-MM-dd"` 2026-11-16 — ISO | `"ddd MMM d"` | Format string |
| **Clock clicks** → left | `clockLeftClick`: `calendar` Left click opens the calendar (default), `clock-settings` Left click opens clock settings, `nothing` Left click does nothing | `calendar` | Left-click action on bar clock |
| **Clock clicks** → right | `clockRightClick`: `clock-settings` Right click opens clock settings (default), `calendar` Right click opens the calendar, `nothing` Right click does nothing | `clock-settings` | Right-click action |
| **Clock on the bar** | `showClock` boolean | `true` | Show/hide bar clock widget |

The time zone and the clock itself belong to the system, not to `settings.json`: the page asks
`aequalyn-clock`, and a change goes through the root gate (`clock-apply`).

- **Time zone**: the main cities, a search over every zone ("No time zone by that name. Try a
  larger city near you." when nothing matches), or an offset of your own (UTC±N).
- **Setting the time** → **Set the time from the internet** toggle, and **Set it yourself**: a
  date and a time, which turns the internet's off.

Clock widget options on the bar are also reachable via **What it shows → Their quick
panels** for the click actions.

### Language

*Page: Language — "The language of the desktop: its bar, panels, menus and this Control
Center."*

- **Desktop language** (`language`, default `"auto"`): options `auto` Auto plus every
  language from `Tr.languages`. Section hint: "Auto speaks the system's language, the one
  picked when installing, or English when it is none of these." Auto follows the
  `LANG` environment variable.
- Note shows: "The system's language is %1, so Auto speaks %2." (with the `LANG` value and
  resolved language, defaulting to English).
- Note: apps (browser, Files, terminal) follow the system's language themselves; text
  without a translation yet shows in English.

### Updates

*Page: Updates — "New Aequalyn arrives here as soon as it is published."* Driven by
`Cc.updates` (`state`: `checking`, `running`, `behind`, `same`; fields `status`,
`systemCommit`, `shellCommit`, `systemDate`, `latest`). Calls `u.refresh()` on open.

- Status row shows status, sub `System <commit> · shell <commit> · from <date>`, busy while
  checking/running, highlighted when `behind`. Action is **Update now** (calls `u.update()`)
  when a newer version exists, otherwise **Check now** (`u.check()`); secondary action
  **Check again** when behind.
- When not `behind`: button **Update anyway** calls `u.update()`.
- **Channel** (`updateChannel`, default `stable`): `stable` Stable, `edge` Edge (every
  change). Hint: Stable gets the newest published version (shows `latest` when known);
  edge gets every change as soon as pushed. Before a first stable release they are the
  same. Changing channel triggers `u.check()`.
- The update runs in a terminal inside the page, the Store's own, with its tabs.
- **Packages** (`updateSources`, default all four: `arch`, `flatpak`, `snap`, `appimage`), through
  `aequalyn-pkg-updates`: what waits in Arch and the AUR (one source, together when yay, paru or
  another helper is installed), Flatpak, Snap and the AppImages in `~/Applications`. Each source has a
  switch (off: not checked, not updated), **See more** (names and versions) and **Update**; **Update
  all** runs those that have something. They run in the page's terminal, which asks for the
  password. A source that could not be asked says why, and is never shown as up to date. After a
  kernel update the page says to restart.
- **Notifications** (`updateNotify`, default off): looks in the background every
  `updateCheckMinutes` (15 to 1440, default 60) and tells you once about what is new; its **Open**
  button brings up this page. Off, nothing is looked for in the background.
- **Firmware** (`aequalyn-firmware`, through fwupd; no setting of its own): where fwupd is missing,
  **Set up** installs it through the approval window. **Check** fetches the makers' list and names
  the devices; opening the page asks none of them. A device with newer firmware has **See more**:
  what is new, what to mind, whether it finishes at a restart, a warning when a disk is encrypted,
  then **Install** or **Not now**. It installs one device at a time, only what its maker signed,
  only with the charger in and the battery at 20% or more, and the computer does not sleep or turn
  off meanwhile. An install goes on when the page closes or the shell restarts.
- **Memory for installs** (`tasks.memory`, default `"auto"`): how much memory an install or a
  build from the Store may use. One that needs more is stopped, so it can't slow the whole
  desktop down. The update itself has no limit, nor has the Arch one: stopped half way,
  it could leave the system unable to start.
- Note: "Updating opens a terminal that asks for your password, gets the newest Aequalyn
  and its shell, puts your settings back in place and restarts the shell. Your settings,
  themes and wallpapers stay as they are."

- **If an update goes wrong**: the version that is kept (`aequalyn-safe status`) and **Go back to it** (`aequalyn-update --back`; your settings stay). An update that fails, is cut off or doesn't come up returns to it by itself and says so here and in a notification. There is no setting for it: it is always on.

### Backup

*Page: Backup — "Keep your setup, or move it to another computer. Snapshots go back in
time."* Driven by `Cc.backup`.

**Your setup**

- **Save my setup** — sub "Settings, theme, bar, docks, layouts, pinned apps and the list of
  installed apps, in one file in your home folder."; action **Save** (shows "Working…"
  while busy); calls `b.save()`.
- **Bring a setup back** — sub "From a file you saved before."; action **Choose a file**;
  calls `b.restore()`.
- Status note (`b.status`, green) and "Last saved: <path>" note when a last file exists.

**Running from a snapshot** section (when `b.inSnapshot`): hint "This session boots a copy
of the system. Restore it to keep what you do here, then reboot."

- Row **Snapshot #N is running now** (or **Restore snapshot #N?** in confirm state) — sub:
  "Changes made in this session are temporary and are lost at reboot unless you restore."
  / preview "Your system is replaced with this snapshot's files; a backup entry is kept so
  you can undo it. Reboot afterwards." Action **Restore…** → **Restore now**
  (`b.restoreBooted()`); secondary **Cancel** while confirming.

**System snapshots** section — hint "Restore points of the whole system, kept after each
change. The ones in the Limine menu can be started from the boot menu."

- Summary row: title "<N> snapshots" (or "System snapshots" before load), sub summary:
  "Read the snapshots and their boot entries." when not loaded; otherwise "Keeps <number>
  by number", "<n>% of the boot partition", "<n> in the Limine menu" joined by `·`.
  Action **Show** initially / **Refresh** after load / "Working…" while busy; calls
  `b.refreshSnapshots()`.
- **Take a snapshot** row: sub "A restore point you can start from Limine, or restore from
  here."; description field placeholder `What changed? (optional)`; button **Take**
  (`b.createSnapshot(desc)`; Enter submits).
- Snapshot rows: clickable row toggles selection (unless it is the running snapshot);
  title `#<id> · <date up to minute>`, sub description or "No description", plus `· pre`/
  `· post` and `· post of #<pre>` for snapshot types, plus `· running now` or `· in the
  boot menu` when applicable. Tick rectangle on the right. Highlighted if `bootEntry`.
- Selection/delete row (visible when selected > 0): title `<n> selected` or **Delete 1
  snapshot?** / **Delete %1 snapshots?** when confirmed; sub "Click a snapshot above to
  pick it; a pre and its post go together." / "This cannot be undone. Their Limine boot
  entries go too."; action **Delete…** → **Delete now** (`b.deleteSelected()`); secondary
  **Clear** or **Cancel**.
- Notes: `snapshotsStatus` (red) and `snapshotsResult` (green).

### Firewall

*Page: Firewall — live status from `aequalyn-firewall status`; choices saved in
`settings.json → firewall` (`on`, `allow`, `ports`), applied via `aequalyn-firewall apply`
through the approval window.* Subtitle:
- loading: "Reading the firewall…";
- foreign nftables: "nftables is set up on this computer by hand: Aequalyn leaves it as it is.";
- on: "On: connections from outside are blocked, but for what you let in below.";
- off: "Off: any program can be reached from the network it is on."

Changing any switch first saves with `aequalyn-settings set .firewall <json>` then runs
`aequalyn-firewall apply`; result note shows "The firewall is on." / "The firewall is off."
/ error, and status refreshes.

- Section **Incoming connections**, hint "Outgoing connections are never blocked. Replies
  to what this computer started always come back."
  - Toggle **Block connections from outside** (`firewall.on`): sub "Asks for your
    password. Virtual machines, containers and Waydroid keep working." Disabled while
    busy or when foreign nftables is present.
- Section **Let in, from your own network only**, hint "Only from private addresses (your
  home or office network), never from the internet. Apps that are not installed are not
  shown." Visible when status is loaded and not foreign. One toggle per installed
  service from `status.services` where `installed` is true, titled `label`, checked
  `allowed`; toggling writes `firewall.allow[key]`. Disabled while busy.
- If foreign nftables is detected, the page is effectively read-only (status says Aequalyn
  leaves it; service section hidden, toggle disabled).

### Report a problem

*Page: Report a problem — the report from `aequalyn-report collect`; no setting of its own.*

- **What happened**: your own words. They stay while the page or the window is closed.
- **The report**: all of what would be sent, to read first: versions, the session, the computer's
  parts, the desktop's own crashes of the last 14 days and the warnings in its logs. Names, files,
  networks, addresses, links and passwords are taken out; settings, the clipboard and window
  titles are never read.
- **Send it**: **Open GitHub** copies the report and opens the form with your words in it; **Open
  Discord** saves the report in Downloads and opens the invite; **Save** and **Copy** keep it for
  later. Nothing is sent by itself.
- Without the desktop: `aequalyn-report save` in a text console.

### About

*Page: About — version, update channel, compositor, colours and settings location.*

- Centered Aequalyn wordmark (tinted with theme accent) and line:
  `<VERSION or 0.0> · <edge|stable> · Arch Linux, <compositor> and Quickshell`, where
  VERSION is read from `~/.local/share/aequalyn/VERSION` and compositor wording is:
  - **H**: `Arch Linux, Hyprland and Quickshell`
  - **N**: `Arch Linux, niri and Quickshell`
  - **L**: `Arch Linux, labwc and Quickshell`
- **Version** row: sub "System <commit> · shell <commit>"; action **Updates** opens Updates.
- **Colours** row: "Made from your wallpaper by matugen, or taken from a theme."
- **Your settings** row: sub `~/.config/aequalyn/settings.json`; action **Open the folder**
  runs `xdg-open ~/.config/aequalyn`.

---

## Appendix A — Style parts and options

The bar, docks and panels all share the same style engine in
`variants/<variant>/style/Style.js`, edited by the **Every part** style editor
(`StyleEditor.qml`). A style is one shape made of ends, surface, lines and ornaments,
then painted with fill, border and shadow. **Bar** stores its look in `settings.json →
barStyle` (`BarLooks.js`); each **dock** stores the same keys on its own entry in
`docks.json`; **panels** use `panelLookCfg` with per-family overrides (`all`, `quick`,
`widgets`, `launchers`, `notifications`, `osd`, `power`, `dialogs`, `cc`, `store`,
`keybinds`, `welcome`, `installer`).

### Editor parts (tabs)

| Tab label | Part key | Shows |
|---|---|---|
| **Ends** | `ends` | Ends shape tiles, plus **Pointing** and **Flat side** |
| **Surface** | `surface` | Surface/material tiles |
| **Lines** | `lines` | Edge line style tiles, plus **Line side** (`railSide`) |
| **Ornaments** | `ornaments` | Decoration tiles |
| **Fill** | `fill` | **Fill**, **Gradient to**, **Gradient across**, **Pattern**, **Depth** |
| **Border & shadow** | `edge` | **Border**, **Width**, **Border gradient**, **Border to**, **Shadow**, **Shadow colour** |
| **Live** | `live` | A moving picture card of each way the lines, the surface and the ornaments can move, then **Speed** and **Strength** |

Tiles show a live painted preview; the currently selected part's description appears
under the grid. Some controls disable or hide when the chosen part does not support them
(see notes in the table below).

### Style keys, defaults and choices

| Key | Editor label | Options / range | `Style.defaults()` (dock/panel style) | Bar default (`BarLooks.styleDefaults`) | Notes |
|---|---|---|---|---|---|
| `ends` | Ends | 32 options (below) | `rounded` | `rounded` | — |
| `pointing` | Pointing | `right` Right, `left` Left, `both` Both | `right` | `right` | Enabled only for pointing ends |
| `flatSide` | Flat side | `none` None, `edge` Screen edge, `windows` Windows | `none` | `none` | — |
| `surface` | Surface | 30 options (below) | `filled` | `filled` | Some surfaces disable gradient/texture/depth |
| `lines` | Lines | 22 options (below) | `solid` | `none` | — |
| `ornaments` | Ornaments | 18 options (below) | `none` | `none` | — |
| `fill` | Fill | `solid` Solid, `gradient` Gradient, `glass` Glass | `gradient` | `solid` | Disabled on surfaces with `noGradient` |
| `gradientTo` | Gradient to | `accent` Accent, `palette` Palette, `border` Border, `spectrum` Spectrum, `lighter` Lighter, `darker` Darker | `spectrum` | `accent` | Shown for fill = gradient on surfaces that support it |
| `gradientAcross` | Gradient across | boolean | `false` | `false` | Sub \"From the edge to the windows instead of end to end\" |
| `pattern` | Pattern | `none` None, `stripes` Stripes, `dots` Dots, `grid` Grid | `none` | `none` | Disabled on surfaces with `noTexture` |
| `depth` | Depth | `flat` Flat, `raised` Raised, `sunken` Sunken | `flat` | `flat` | Disabled on surfaces with `noDepth` |
| `border` | Border | `subtle` Subtle, `text` Text, `accent` Accent, `border` Window borders, `custom` Custom | `subtle` | `subtle` | Disabled for colourless lines |
| `borderColor` | Border color, Hex | `#rrggbb` | `#7fdbca` | `#7fdbca` | Shown when border = `custom`; panels can set it for all of them or one kind |
| `borderWidth` | Width | 1–4 px | `1` | `1` | — |
| `railSide` | Line side | `windows` Windows, `edge` Screen edge, `both` Both | `windows` | `windows` | — |
| `outlineGradient` | Border gradient | boolean | `true` | `true` | Panels default `false` |
| `outlineGradientTo` | Border to | `lighter` Lighter, `accent` Accent, `palette` Palette, `border` Border, `spectrum` Spectrum | `spectrum` | `spectrum` | Shown when border gradient is on |
| `shadow` | Shadow | `none` None, `soft` Soft, `strong` Strong | `soft` | `none` | — |
| `shadowColor` | Shadow colour | `dark` Dark, `accent` Accent glow | `dark` | `dark` | Enabled when shadow ≠ none |
| `liveLines` | Live: Lines | `none` Still, `run` Running light, `sparks` Sparks, `flow` Flowing colours, `breathe` Breathing, `flicker` Old tube | `none` | `none` | Needs lines |
| `liveSurface` | Live: Surface | `none` Still, `sheen` Sheen, `clouds` Clouds, `waves` Waves, `scan` Old screen, `breathe` Breathing | `none` | `none` | Not on `clear`; kept faint, so words on it stay readable |
| `liveOrnaments` | Live: Ornaments | `none` Still, `twinkle` Twinkle, `sheen` Sheen, `flow` Flowing colours, `breathe` Breathing | `none` | `none` | Needs ornaments |
| `liveSpeed` | Speed | `slow` Slow, `normal` Normal, `fast` Fast | `normal` | `normal` | For all three |
| `liveStrength` | Strength | `soft` Soft, `normal` Normal, `strong` Strong | `normal` | `normal` | For all three |

Movements go with every line, surface and ornament, a look's own ones too, and repeat
without a seam. The main switch and what happens on battery are on the [Panels](#panels) page.

Additional bar-only layout keys and values are listed in
[Bar → Ready-made and look](#ready-made-and-look-styleeditor--barlooksjs); panel-only
keys (`radius` 0–32 default 16, `opacity` 40–100 default 100, `surfaceOpacity`,
`linesOpacity`, `ornamentOpacity` 0–100 default 100) are on the [Panels](#panels) page.

### Ends options (32)

| Key | Label | Key | Label |
|---|---|---|---|
| `rounded` | Rounded | `capsule` | Capsule |
| `square` | Square | `chamfer` | Cut corners |
| `slant` | Slanted (pointing) | `arrow` | Arrows (pointing) |
| `ribbon` | Ribbon | `bite` | Scooped |
| `leaf` | Leaf (pointing) | `stepped` | Stepped (pointing) |
| `tab` | Tab (pointing) | `drop` | Drop (pointing) |
| `swoop` | Sail (pointing) | `bullet` | Bullet (pointing) |
| `folded` | Folded corner (pointing) | `zigzag` | Zigzag |
| `scallop` | Scalloped | `bulge` | Bulging |
| `wave` | Wave | `brace` | Braces |
| `castle` | Battlement | `teeth` | Teeth |
| `puzzle` | Puzzle | `needle` | Needle |
| `cloud` | Cloud | `cartouche` | Cartouche |
| `fleur` | Fleur | `plaque` | Plaque |
| `oval` | Oval | `stamp` | Stamp |
| `dome` | Onion dome | `corbel` | Corbel (pointing) |

### Surface options (30)

| Key | Label | Key | Label |
|---|---|---|---|
| `filled` | Solid | `faint` | Faint |
| `twotone` | Two-tone | `split` | Split |
| `frost` | Frost | `bevel` | Bevel |
| `keycap` | Keycap | `metal` | Metal |
| `carbon` | Carbon | `crt` | Old screen |
| `candy` | Candy | `halftone` | Halftone |
| `holo` | Hologram | `comet` | Comet |
| `damask` | Damask | `velvet` | Velvet |
| `marble` | Marble | `ledge` | Ledge |
| `band` | Band | `underglow` | Underglow |
| `spiderweb` | Spiderweb | `wood` | Wood |
| `terrazzo` | Terrazzo | `crackle` | Crackle |
| `topo` | Contours | `nebula` | Nebula |
| `leather` | Leather | `stained` | Stained glass |
| `shadow` | Only a shadow | `clear` | Clear |

### Lines options (22)

| Key | Label | Key | Label |
|---|---|---|---|
| `none` | None | `solid` | Solid |
| `double` | Double | `triple` | Triple |
| `glow` | Glow ring | `neon` | Neon tube |
| `dashed` | Dashed | `dotted` | Dotted |
| `dashdot` | Dash and dot | `stitched` | Stitched |
| `inset` | Inset line | `mat` | Mat |
| `rail` | Rail (colourless) | `wavy` | Wavy |
| `sawtooth` | Sawtooth | `rope` | Rope |
| `chain` | Chain | `beads` | Beads |
| `ladder` | Ladder | `sketch` | Sketched |
| `gilded` | Gilded frame (colourless) | `glitch` | Glitch (colourless) |

### Ornaments options (18)

| Key | Label | Key | Label |
|---|---|---|---|
| `none` | None | `studs` | Studs |
| `rivets` | Rivets | `pearls` | Pearls |
| `crosses` | Crosses | `stars` | Stars |
| `brackets` | Brackets | `rosettes` | Rosettes |
| `diamonds` | Diamonds | `fleurons` | Fleurons |
| `filigree` | Filigree | `flourish` | Flourish |
| `scrolls` | Scrolls | `chevrons` | Chevrons |
| `fans` | Fans | `deco` | Deco |
| `crown` | Crown | `laurels` | Laurels |

Community look/part packs can add further part keys at runtime through
`style/parts/Community.js`; the built-in lists above are what ships with the shell.

---

## Appendix B — Built-in bar, dock and ensemble looks

Defined in `variants/<variant>/style/AequalynLooks.js`. Every look names only the keys it
changes; all other style keys go back to their defaults, so no part of the previous look
lingers. Colours are never touched by a look — they stay with Atelier's palette (unless a
look itself sets a colour mode such as `monochrome`, `palette` or `borders`).

Families (chips on the Bar and Dock pages):

| Family key | Label | About |
|---|---|---|
| `calm` | Calm | Quiet and out of the way |
| `isles` | Isles | Groups of widgets as islands |
| `pebbles` | Pebbles | A shape for every widget |
| `glow` | Glow | Light, gradients and glass |
| `crafted` | Crafted | Materials and ornament |

### Bar looks (58)

**Calm (9)**

| Key | Label | About |
|---|---|---|
| `horizon` | Horizon | One plain band, the Aequalyn default |
| `veil` | Veil | No band at all, an accent line underneath |
| `strata` | Strata | A layered band with dividers between groups |
| `shoal` | Shoal | A floating pill, a hand's width off the edge |
| `hush` | Hush | A pill that is only as long as its widgets |
| `classic` | Classic | A plain band with a soft shadow |
| `floating` | Floating | A rounded pill held off the edge |
| `mono` | Mono | Squares and greys, no hue at all |
| `minimal` | Minimal | An accent line and nothing else |

**Isles (17)**

| Key | Label | About |
|---|---|---|
| `archipelago` | Archipelago | Three soft islands, left, middle and right |
| `atoll` | Atoll | Islands hanging from the edge, curving into it |
| `lagoon` | Lagoon | Frosted capsules you can see the wallpaper through |
| `cairn` | Cairn | Cut stone islands with a raised edge |
| `delta` | Delta | Islands that point away from the middle |
| `reef` | Reef | A wide middle island, matching sides |
| `islands` | Isles | One rounded island per group |
| `capsules` | Capsules | A little capsule for each widget |
| `tabs` | Tabs | Islands joined to the screen edge |
| `outline` | Outline | A bare shape and one bright line |
| `rail` | Rail | A square rail with a single line |
| `hex` | Hex | Arrows pointing both ways |
| `ribbon` | Ribbon | A folded band with room to breathe |
| `cut` | Cut | Chamfered corners, a bright cut edge |
| `leaf` | Leaf | Little leaves pointing outward |
| `tickets` | Tickets | Scalloped pieces in two tones |
| `tags` | Tags | Drops with an inset label line |

**Pebbles (5)**

| Key | Label | About |
|---|---|---|
| `pebbles` | Pebbles | Every widget in its own round stone |
| `seeds` | Seeds | Leaf shapes, leaning outward |
| `prism` | Prism | Every widget in the next color of the theme |
| `keys` | Keys | Keycaps you could press |
| `shards` | Shards | Slanted glass splinters |

**Glow (11)**

| Key | Label | About |
|---|---|---|
| `ember` | Ember | Islands lit from below, glowing in the accent |
| `borealis` | Borealis | The whole theme in one gradient |
| `tideline` | Tideline | A wave running along the band |
| `firefly` | Firefly | Small lights around every widget |
| `nocturne` | Nocturne | A night sky with a few stars |
| `neon` | Neon | A lit tube with an accent glow |
| `lantern` | Lantern | A soft underglow, nothing else |
| `aurora` | Aurora | Window-border colors fading along the edge |
| `glass` | Glass | See-through capsules |
| `comets` | Comets | Slanting shapes with a comet surface |
| `rainbow` | Rainbow | Widgets dressed in the theme's colors |

**Crafted (16)**

| Key | Label | About |
|---|---|---|
| `basalt` | Basalt | Dark stone held with rivets |
| `loom` | Loom | Leather, stitched by hand |
| `grove` | Grove | Warm wood with studs |
| `contour` | Contour | A map's height lines |
| `gallery` | Gallery | Framed in gold, for a salon |
| `brackets` | Brackets | Bare shapes held in brackets |
| `arrows` | Arrows | Pointing outward, with slashes between |
| `slanted` | Slanted | Slender pieces leaning one way |
| `paper` | Paper | A quiet band, gently tinted |
| `chrome` | Chrome | Brushed metal with a fine edge |
| `arcade` | Arcade | Pixels and battlements |
| `jigsaw` | Jigsaw | Puzzle pieces in candy colors |
| `ornate` | Ornate | Gilded scrollwork and rosettes |
| `rococo` | Rococo | Filigree on curled ends |
| `versailles` | Versailles | Scrolls on damask |
| `opera` | Opera | Velvet, diamonds and an accent line |

### Dock looks (32)

Dock looks set style keys only (`ends`, `surface`, `fill`, `lines`, `border`, `shadow`,
etc.); where a dock sits and how it hides are its own per-dock settings.

**Calm (6)**

| Key | Label | About |
|---|---|---|
| `horizon` | Horizon | Plain, rounded |
| `veil` | Veil | Barely there |
| `strata` | Strata | A shelf for your apps |
| `plain` | Plain | Nothing added |
| `glass` | Glass | Frosted and see-through |
| `outline` | Outline | Just an accent line |

**Isles (4)**

| Key | Label | About |
|---|---|---|
| `lagoon` | Lagoon | Frosted glass |
| `cairn` | Cairn | Cut stone |
| `delta` | Delta | Pointing both ways |
| `ribbon` | Ribbon | A folded band |

**Pebbles (2)**

| Key | Label | About |
|---|---|---|
| `pebbles` | Pebbles | One round stone |
| `keys` | Keys | A keyboard row |

**Glow (6)**

| Key | Label | About |
|---|---|---|
| `ember` | Ember | Lit from below |
| `borealis` | Borealis | The theme in one gradient |
| `tideline` | Tideline | A wave along the windows' side |
| `nocturne` | Nocturne | Night sky |
| `neon` | Neon | A lit tube |
| `nebula` | Nebula | Stars in deep space |

**Crafted (14)**

| Key | Label | About |
|---|---|---|
| `basalt` | Basalt | Stone and rivets |
| `loom` | Loom | Stitched leather |
| `grove` | Grove | Wood and studs |
| `gallery` | Gallery | A gilded frame |
| `metal` | Metal | Riveted sheet metal |
| `arcade` | Arcade | Pixels and battlements |
| `paper` | Paper | Ink on a page |
| `workshop` | Workshop | Wood and stitches |
| `saddle` | Saddle | Stitched leather |
| `arrows` | Arrows | Pointing both ways |
| `deco` | Deco | A framed plaque |
| `salon` | Salon | Velvet and rosettes |
| `palace` | Palace | A crowned facade |
| `chapel` | Chapel | Stained glass and filigree |

### Ensembles (8)

Applying an ensemble on the Bar page (tab 0, **Bar and docks together**) sets the bar look
and every dock's look in one click; `follow` means docks wear the bar's look.

| Key | Label | About | Bar look | Dock look |
|---|---|---|---|---|
| `still` | Still | Horizon bar, docks in the same plain cloth | `horizon` | `follow` |
| `tide` | Tide | Floating shoal above, frosted lagoon docks | `shoal` | `lagoon` |
| `islands` | Islands | Archipelago bar, docks as its fourth island | `archipelago` | `follow` |
| `harbour` | Harbour | Atoll hanging from the top, a strata shelf below | `atoll` | `strata` |
| `hearth` | Hearth | Ember glow everywhere | `ember` | `follow` |
| `aurora` | Aurora | Borealis bar and docks | `borealis` | `follow` |
| `midnight` | Midnight | Nocturne skies, veil docks | `nocturne` | `veil` |
| `workshop` | Workshop | Basalt bar, stitched leather docks | `basalt` | `loom` |

---

## Appendix C — Built-in window layouts (38)

The catalogue is read from `~/.config/aequalyn/layouts.json` (generated from the same
geometry Hyprland runs) and shown on **Arrange** → **Aequalyn presets** for **H**
(`LayoutsPane.qml`). It is grouped into **All**, **Focus**, **Panes**, **Grids**, **Flow**
and **Hyprland**. Scripted layouts have IDs prefixed `lua:aq-`; the five Hyprland layouts
use the compositor's own IDs. Every layout also carries an `art` box list for its preview
thumbnail.

**Focus (9)**

| ID | Name | Hint |
|---|---|---|
| `lua:aq-portrait` | Portrait | The main window in the middle, the others small at the sides |
| `lua:aq-landscape` | Landscape | A wide main window, the others small above and below |
| `lua:aq-centerpiece` | Centerpiece | The main window in the middle, the others all round it |
| `lua:aq-stage` | Stage | The others in a slim row on top, the main window below |
| `lua:aq-theatre` | Theatre | The main window on top, the others in a slim row below |
| `lua:aq-gallery_right` | Gallery Right | A large pane, the others in a grid on the right |
| `lua:aq-gallery_bottom` | Gallery Bottom | A large pane, the others in a grid below |
| `lua:aq-gallery_left` | Gallery Left | A large pane, the others in a grid on the left |
| `lua:aq-gallery_top` | Gallery Top | A large pane, the others in a grid above |

**Panes (10)**

| ID | Name | Hint |
|---|---|---|
| `lua:aq-diptych_left` | Diptych Left | A large pane on the left, the rest stacked on the right |
| `lua:aq-diptych_right` | Diptych Right | A large pane on the right, the rest stacked on the left |
| `lua:aq-diptych_top` | Diptych Top | A large pane on top, the rest side by side below |
| `lua:aq-diptych_bottom` | Diptych Bottom | A large pane below, the rest side by side above |
| `lua:aq-triptych` | Triptych | The main window in the middle, the rest stacked either side |
| `lua:aq-bento` | Bento | A large pane, one window beside it, the rest in a row under that one |
| `lua:aq-hero` | Hero | A wide pane on top, one half below, the rest sharing the other half |
| `lua:aq-corner` | Corner | The main window in a corner, the rest in an L around it |
| `lua:aq-panels` | Panels | Half the screen for the main window, tall panels for the rest |
| `lua:aq-ultrawide` | Ultrawide | Three columns: the main window in the middle, the rest at the sides |

**Grids (7)**

| ID | Name | Hint |
|---|---|---|
| `lua:aq-mosaic` | Mosaic | Equal tiles in the grid that suits the screen best |
| `lua:aq-spread` | Spread | A grid with room between the tiles |
| `lua:aq-ledger` | Ledger | Two columns, filled row by row |
| `lua:aq-shelves` | Shelves | Rows of three |
| `lua:aq-masonry` | Masonry | Columns of different heights, like a brick wall |
| `lua:aq-quadrant` | Quadrant | Four quarters; extra windows share the last one |
| `lua:aq-twin_columns` | Twin Columns | Two columns, windows taking turns left and right |

**Flow (7)**

| ID | Name | Hint |
|---|---|---|
| `lua:aq-strip` | Strip | Side by side in one row |
| `lua:aq-column` | Column | One above the other |
| `lua:aq-spiral` | Spiral | Each window halves what's left, turning as it goes |
| `lua:aq-fibonacci` | Fibonacci | Each window halves what's left, always toward the corner |
| `lua:aq-golden` | Golden | A spiral cut at the golden ratio |
| `lua:aq-pinwheel` | Pinwheel | The main window in the middle, four arms turning round it |
| `lua:aq-cascade` | Cascade | Overlapping like a stair, the main window in front |

**Hyprland (5)**

| ID | Name | Hint |
|---|---|---|
| `dwindle` | Dwindle | Every window splits the space it lands in |
| `master` | Master | A master area and a stack |
| `scrolling` | Scrolling | Columns on a strip that scrolls |
| `monocle` | Monocle | One window at a time, full size |
| `floating` | Floating | Windows float freely, with titlebars and snap zones |

On **niri** (N) and **labwc** (L) these presets are listed only in the Arrange page's
explanation of what is not available there; they are not applied by the shell.
