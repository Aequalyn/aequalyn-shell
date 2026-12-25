# Frequently asked questions

Answers about customising Aequalyn: where things are, what they do, and what differs
between the three variants — **Hyprland (H)**, **niri (N)** and **labwc (L)**. A page or
control with no variant tag is the same in all three.

Almost everything lives in the Control Center: press **`Super + ,`**, and **`Ctrl + K`**
inside it searches every control. Most changes apply immediately; where a compositor has
to be reloaded, the page says so.

## Getting started

### Where is everything, and how do I find a setting?

Open the Control Center with **`Super + ,`**. Its sidebar is grouped as **Look**,
**Desktop**, **Windows**, **Devices** and **System**, and the first page, **Home**, is a
clickable miniature of your desktop: the wallpaper, bar and dock areas open their pages,
and the status cards (Wi-Fi, Bluetooth, Theme, Screens, Updates, Lock and sleep) open
theirs.

If you do not know which page a setting is on, press **`Ctrl + K`** and type what you are
looking for — it searches every control, by its translated words too.

### What is different between Hyprland, niri and labwc?

Most of the Control Center is shared, but some pages are compositor-specific:

- **Arrange**, **Window look** and **Keybinds** work differently on each variant (see
  below).
- **Context menu** (the desktop right-click menu settings) exists only on Hyprland.
- **Window decorations** exists only on labwc.
- The **30 lock designs** are drawn by Hyprland's `hyprlock` and apply only there; on
  niri and labwc the shell's own lock plugin is used.
- The **Cursor** page hides its pointer-hiding controls on labwc, because labwc cannot
  hide the pointer by itself.
- **System** starts with a compositor page on niri and labwc; Hyprland has none. Those
  pages are read-only and link to the pages where the settings actually live.

### Can I install only one compositor? How do I add another later?

Yes — that is how the installer works. Its **Desktop** choice is mandatory: Hyprland, niri
and labwc are installed only when chosen (at least one must be), and the computer boots
into the first chosen one, in Hyprland, niri, labwc order. The
**Aequalyn Gaming** session is a separate, optional choice: it is only installed when
selected, and because it runs on Hyprland it brings the Hyprland packages with it when
another compositor is your daily one.

Nothing else needs picking again to add one later: its configs and shell are staged into
your home by the same command, so:

```sh
sudo aequalyn install compositor <hyprland|niri|labwc|gaming>
```

installs that runner's packages and login entry; for a daily compositor it also makes it
the session autologin boots into. It needs the internet (the packages come from the Arch
mirrors), and until they land nothing changes. Pick the new entry at the login screen to
try it. To undo it, `sudo aequalyn remove compositor <name>` removes the packages and
entry again — but never the session you boot into, never the last daily one left, and the
ISO-installed one only once another compositor is the boot session. A gaming-only system
is never reachable — a daily compositor always remains. Its files in your
home are backed up to `~/.local/state/aequalyn/` and removed too.

### I somehow removed everything. How do I get back to a working system?

From a text login (Ctrl+Alt+F2, log in as yourself), put every session's files back and
reboot:

```sh
AEQUALYN_COMPOSITORS="hyprland niri labwc" AEQUALYN_GAMING_SESSION=true /usr/share/aequalyn/install.sh
```

That restages the shell and compositor configs for Hyprland, niri, labwc and Gaming into
your home (your settings are kept). If the compositor programs themselves are gone too,
reinstall them from Arch (`sudo pacman -S hyprland niri labwc gamescope python-evdev wtype`)
or pull them one at a time with `sudo aequalyn install compositor <name>`, which also
restores the login entry. Then reboot and pick a session at the login screen.

Your settings before the last install.sh run are backed up in
`~/.local/state/aequalyn/backups/` (`before-update-<date>.tar.gz`, the last five kept):
restore one with `tar -xzf ~/.local/state/aequalyn/backups/before-update-<date>.tar.gz -C ~/`.
Sessions removed with `aequalyn remove compositor` left their own backups next to them,
`removed-<name>-<date>.tar.gz` in the same folder.

### Where are my settings stored? Can I edit or back them up by hand?

Yes. The main settings file is **`~/.config/aequalyn/settings.json`**, shared by all three
variants. You can edit it by hand, script it, or back it up. On login, each variant
filters the shared settings through its own contract: settings the compositor cannot
honour are dropped for that session, with a warning, instead of failing it. A read-only
view of the shared settings is written to `~/.config/aequalyn/user.json`.

Related files:

- Docks: `~/.config/aequalyn/docks.json`
- Saved window layouts: `~/.config/aequalyn/layouts.json`
- Your own themes: `~/.config/aequalyn/themes/<name>/theme.json` plus a `backgrounds/`
  folder
- Wallpapers: `~/Pictures/Wallpapers` by default (changeable on the Wallpaper page)
- Hyprland keybinds: `~/.config/hypr/keybinds.lua`
- niri generated config: `~/.config/niri/aequalyn/` (`keys.kdl`, `look.kdl`,
  `colors.kdl`, `user-keys.kdl`)
- labwc generated config: `~/.config/labwc/rc.xml`

Plugin state (Showcase, Media, Clipscape, Plume, Altscape and others) lives under
`~/.local/state/aequalyn/` instead of in `settings.json`.

### Do changes need a restart or a reload?

Most changes apply immediately. The exceptions say so on their page; the usual ones are:

- labwc window look and decorations are edited in `~/.config/labwc/rc.xml` and applied
  with the page's **Reload** button (`labwc --reconfigure`).
- On niri, keys you add by hand to `user-keys.kdl` are applied with the **Reload** button
  on the Keybinds page.
- On Hyprland, keybind changes reload Hyprland for you, and roll back if Hyprland refuses
  the new file.

### I changed something and don't like it. How do I reset?

Undo is built into most places: the bar and dock looks keep an **Undo**, and picking a
ready-made look never touches your colours. For a bigger reset:

- **Bar:** *Back to Horizon* on the Bar page restores the default look.
- **Keybinds:** *Take every key back* restores every key as Aequalyn ships it.
- **Plugins** (Plume cursor, Media, Clipscape, Altscape): each page has a *Start over*
  reset that restores its settings but keeps your saved looks and clips.
- **Everything:** save a backup first (System → Backup), then restore it any time to get
  the whole setup back.

### How do I get more themes, wallpapers, cursors, plugins or apps?

Press **`Super + Alt + S`** to open the Store, which covers plugins, themes, cursors,
wallpapers, looks and apps. **`Super + I`** installs what the selected item installs and
**`Super + R`** removes it.

## Look

### How do I change the wallpaper?

Press **`Super + W`** to open the wallpaper picker over your desktop, from anywhere, or
go to Control Center → Look → Wallpaper and choose **Browse wallpapers**. There you can
also step through the folder with **Previous**, **Next** and **Surprise me**, and open
the folder itself. The default folder is `~/Pictures/Wallpapers`, and it can be changed
on that page.

You can also paint a wallpaper from your current palette — chips for **Solid**,
**Gradient**, **Aurora** and **Dusk** generate one sized to your largest screen (this
needs ImageMagick).

### Can the wallpaper change by itself?

Yes — Look → Wallpaper → **Change it over time** has six modes:

- **Static** — one wallpaper until you pick another (the default).
- **Theme set** — cycles through the active theme's backgrounds; `Super + Ctrl + Space`
  steps through them.
- **Slideshow** — a new wallpaper from your folder on a timer (5 minutes to 24 hours,
  default 30), shuffled or in order.
- **Time of day** — dawn, day, dusk and night sets that follow the clock. Put images in
  `dawn/`, `day/`, `dusk/` and `night/` subfolders, or name files by phase; the phase
  start hours default to 6, 9, 18 and 21.
- **Workspaces** — every workspace keeps its own wallpaper.
- **Live** — looping videos (mp4, webm, mkv, mov) behind your windows. This needs
  `mpvpaper` and `ffmpeg`; colours are taken from a still frame of the video.

Every mode can also pick the change animation (fade, wipe, wave, grow, shrink, centre,
slide, cut, or a surprise each time) and its duration.

### Should my colours follow the wallpaper, or come from a theme?

Look → Theme → **Colours come from** chooses:

- **The wallpaper** — every new wallpaper repaints the shell, Hyprland, GTK, Qt and
  terminals to match it (colours are made by matugen). Good if you like the whole desktop
  to follow your pictures.
- **The theme** — the theme's colours stay whatever the wallpaper is. A theme can also
  bring its wallpapers with it (**A theme brings its wallpapers**, on by default); turn
  that off to change only the colours.

Fine-tuning is on the **How colours are made** tab: lock the palette (colours stay put
while wallpapers change), choose dark, light, or auto (light and dark hours, default 7
and 19), a colour scheme, and the contrast. Two toggles extend the colours beyond the
shell: **Apps use these colours too** themes GTK and Qt apps, terminals, editors,
Thunderbird, Obsidian, OBS, GIMP, Blender, Discord and more (**Which apps** under it leaves
single ones out and gives them their own colours back), and **Browsers use these colours
too** themes Firefox and its relatives, and Chromium-based browsers by their base colour —
a change to those asks for admin permission, which is expected.

### Why did an app close and open again when I changed the theme?

Some apps read their colours only when they start. With **Open apps again so they change
too** (Look → Theme, on by default) Aequalyn closes and opens such an app for you, on the
workspace it was on. It leaves an app alone when something could be lost or interrupted:
more than one window, a private window, a download, a call, sound that is playing, a
document that would not come back. Those change the next time you open them, and so does
every app when you turn the switch off. A wallpaper that changes by itself never does this.

### How do I make my own theme?

Create `~/.config/aequalyn/themes/<name>/` with a `theme.json` and a `backgrounds/`
folder. The Theme page has an *Add your own theme* hint and a button to open the themes
folder, and your folder appears in **Your themes** on that page and in the theme picker
(`Super + T`).

### Can lines, surfaces and ornaments move?

Yes. Open the style editor of the bar or a dock (Atelier), of the panels (Look → Panels),
of Aequalyn FM or of the gaming console, and pick **Live**: a light that runs round the
edge, flowing colours, drifting clouds, twinkling ornaments and more, with their speed and
strength. Nothing moves until you choose it. Look → Panels → **Live looks** turns all of it
off at once, and says what happens on battery. It rests by itself while an app fills the
screen.

### What is "One look everywhere"?

Look → Theme → **Everything matches** (toggle it anywhere with `Super + Ctrl + M`) makes
the bar, docks, Showcase widgets, cursor, panels and text share one shape, surface,
lines, ornaments and shadow. Colours stay separate unless **Their colours too** is on.

- **They take the look of** chooses which surface leads: the last one you changed, or the
  bar, a dock, Showcase or the cursor.
- **Each theme's look** can keep the same look for every theme, remember the look each
  theme wore, or pick a look automatically for new themes (**Forget the looks** resets
  this).
- Individual surfaces can opt out with their sub-toggles ("The bar joins", "The docks
  join", and so on). A panel family set on its own in Look → Panels keeps its own look.

### Can panels look different from the bar, or from each other?

Yes — Look → Panels sets the shared look for every panel (Control Center, quick panels,
pickers, menus, on-screen displays, notifications, and more), and then separately for
each family: quick panel, bar widget panels, launchers, notifications, on-screen display,
power menu, context menu, dialogs, Control Center, Store, keybinds, welcome and
installer. A family with its own look shows *It has a look of its own*, and **Use the
shared look** clears it back.

### What are all the theme and wallpaper picker layouts?

`Super + T` opens the theme picker and `Super + W` the wallpaper picker. Each collection
remembers its own layout, chosen on Look → Picker (Theme picker), out of eight: **Slices**
(the default), **Showcase**, **Carousel**, **Grid**, **Filmstrip**, **Radial**, **List**
and **Spotlight**. In the theme picker, `Ctrl + 1` to `8` switches layout while it is
open.

With **Preview themes on the whole desktop** on (the default), the bar, docks and panels
wear the hovered theme's colours until you pick one or close the picker. The Showcase
layout can additionally show the theme's colours, its wallpapers, neighbours, a live
mini-preview, badges and action buttons — each toggleable on the Picker page.

### How do I change fonts and text size?

Look → Text. Any installed font works (the list is searchable, with a curated few first);
pick the interface font and the monospace font separately, or turn on **Same font for UI
and mono** to use one everywhere. Changes apply at once across the shell, terminals and
supported apps; a non-monospace font used as the mono font is fitted to the terminal
grid.

The **Text** tab sets the size (8–20 pt, default 11) and rendering: antialiasing,
hinting, and the subpixel order (RGB, BGR, vertical forms, or none).

### Can I design my own cursor, with trails and halos?

Yes — Look → Cursor is the Plume plugin. It can draw the pointer itself (many arrow
shapes, surfaces, lines, ornaments, shadows and colours, or follow the theme, bar or a
dock), and add effects around it:

- **Trail:** comet, beads, ribbon, sparks, echoes or bubbles, with length, thickness and
  strength.
- **Halo:** glow, ring, pulse, spotlight, crosshair or target around the pointer.
- **Find:** shake the mouse left and right to send rings from the pointer when you lose
  it (sensitivity is adjustable), plus a **Find the pointer** button on the page.
- **Looks:** save whole cursor designs and apply them again; *Start over* resets the
  settings but keeps your saved looks.

On labwc the pointer-hiding controls (hide after resting, hide while typing) are absent,
because labwc cannot hide the pointer by itself. Everything else is the same.

### What about the screensaver and the Fastfetch logo?

**Screensaver** (Look → Screensaver) shows a moving scene after idle time (5 minutes by
default, 1–60). Any key press or mouse move brings the desktop back, and it waits while
something keeps the screen awake, such as a video. There are 30 built-in scenes; **Random**
picks a different one every few minutes (default 3). Scenes can use their designed
colours, the theme's, turning colours or greys, and can show a small clock. **Preview**
plays the chosen scene now.

**Fastfetch** (Look → Fastfetch) sets the logo shown beside your system details in a
terminal: pick from the `ae`, `aequalyn` or Arch Linux logo sets, choose its layout (auto
puts wide logos above the details), colour or gradient — including up to nine custom
hex colours — and direction. The page can run Fastfetch in a terminal so you can see it.

### How do I change the login screen (SDDM)?

Look → Login screen lists the SDDM themes installed in `/usr/share/sddm/themes`. Clicking
a tile previews it live for 10 seconds before you commit; **Apply selected** applies it
through the approval window. There are ten, all Aequalyn's own, and **Use my theme's colours**
(on by default) makes them take your theme's colours and follow changes to it.

**SDDM autologin** skips the greeter entirely and boots straight into your compositor;
the login screen is not shown in that case.

Up to 0.1.0.0 Aequalyn also came with some fifty login screens made by others. The update takes
them away (about 900 MB), except the one you were using. One of your own goes into
`/usr/share/sddm/themes`, where this page finds it, and updates leave it alone.

## Desktop

### How do I restyle the bar?

Desktop → Bar. There are **58 built-in bar looks** in five families (Calm, Isles,
Pebbles, Glow, Crafted) and **8 ensembles** (Still, Tide, Islands, Harbour, Hearth,
Aurora, Midnight, Workshop) that dress the bar and every dock in one click. A look never
changes your colours. The bar can also be shaped as one band, one floating shape,
separate islands per group, or one shape per widget, positioned on any screen edge
(default top, 32 px high), and fine-tuned endlessly in the **Every part** style editor
(ends, surface, lines, ornaments, fill, border and shadow). Twenty slots save your own
looks, with undo; *Back to Horizon* restores the default.

Widgets are arranged on the **What it shows** tab: move them with the arrows, hide them
with their switch, and choose which click opens each widget's quick panel. When a part of
the bar is full, its widgets scroll instead of overflowing.

### What about docks? How many can I have, and where do running apps go?

Desktop → Dock. You can have up to **16 docks on each screen** — 4 on each edge.
Right-click any dock to come back to its settings page. Each dock chooses its screen,
edge, alignment, size and icon scale, can stretch along the edge, auto-hide (slide,
fade, glide, zoom, fold, bounce, pop or wave), and either follow the bar's look or wear
one of 32 dock looks of its own.

With more than one screen, a dock can also show the same on other screens: **Also on**
one of them, or **On every screen**, including ones you plug in later. **All docks** does
it for every dock at once. A dock shows only where it fits: its edge there has fewer than 4
docks, and the screen is long enough for its icons at its size. If not, a notice says why
and how many icons that screen holds.

Apps that are open but not pinned appear on the primary dock (Dock 1) after its pinned
apps, unless you set **Open apps that aren't pinned** to *Nowhere*, in which case docks
show only pinned apps.

### Can I change looks without opening the Control Center?

Yes — the quick looks change one thing from a list:

- `Super + Ctrl + B` — bar
- `Super + Ctrl + D` — docks
- `Super + Ctrl + C` — cursor
- `Super + Ctrl + W` — Showcase widgets
- `Super + Ctrl + K` — lock screen
- `Super + Ctrl + G` — login screen
- `Super + Ctrl + M` — one look everywhere (see above)

### Where do notifications pop up?

Desktop → Notifications offers eight positions: the four corners and the middle of each
edge. They appear on every screen and never cover the bar or a dock. **Send one** sends a
test notification so you can see where it lands before deciding.

### The music widget: can I change its visualizer and cover?

Desktop → Media controls the Now playing widget on the bar. It follows whichever player
is active (**Auto**) or one you pick, optionally pausing the previous player when a new
one starts. The visualizer has over thirty styles (bars, mirror, wave, ring, vinyl,
sonar, tunnel, and more), an engine that uses `cava` if it is installed and a built-in
one otherwise, and colour schemes from the theme to the album cover. The cover art can
sit on the bar and even spin like a record while playing. The widget hides by default
when nothing is playing, long titles scroll, and the mouse wheel over it can be set to
change track, volume or style.

### Is my clipboard history private? What happens to passwords I copy?

Desktop → Clipboard (Clipscape, `Super + Ctrl + V`) keeps text and image history, with
limits you control: how many clips (default 500), how long unused clips live, the largest
picture (default 20 MB) and text (default 256 KB) kept. Pinned clips are exempt from both
limits.

Passwords are handled specially:

- Copies from password managers are never kept by default: `keepassxc`, `bitwarden`,
  `1password` and `proton pass` are on the skip list (edit it to add your own), and
  secret-marked copies are always skipped.
- Text that looks like a secret (password, token, key, card) is, by default, masked:
  shown as dots, hidden from search, and forgotten after 10 minutes unless pinned.
- You can also have the clipboard cleared a few seconds after you paste a secret from
  Clipscape.

### What are the widgets behind my windows (Showcase)?

Desktop → Showcase places widgets on the desktop itself, behind your windows: clocks
(many faces, 12/24-hour, seconds, time zones), dates, system readings (CPU, memory,
disk, battery, heat, network, load, uptime, swap), now playing, and text notes, quotes,
greetings and countdowns. **Arrange** lets you drag and resize them on the desktop;
holding `Shift` places freely instead of snapping to the grid.

Widgets can be set to always show, only on empty workspaces, or hidden under fullscreen
windows. Turning Showcase off clears the desktop but keeps every widget and setting.
Ready-made looks and 20 saved slots restyle the whole desktop at once.

### Can I change the bass, or take the noise out of my microphone?

Yes, in Devices → Sound. The equaliser has ready-made curves and ten bands to drag, and works
for every app and for headphones you plug in later. *Remove background noise* takes fans, keys
and the street out of the microphone in every app; it asks to install one small package the
first time. Both are also in the bar's Sound panel.

If an app shows *Aequalyn equaliser* or *Aequalyn microphone* in its own list, you do not need
to choose it: keep your usual speakers and microphone.

### How do I draw on a screenshot, or blur something in it?

Press `Print` and choose a part: the picture opens in the editor, with arrows, text, blur,
crop and more. `Enter` saves and copies it. To go straight on without the editor, choose
*Only a message* in Desktop → Screenshots.

### Can I get a right-click menu on the desktop?

On Hyprland, yes: Desktop → Context menu turns it on (it is off by default, so the
desktop takes no click). The menu's items are fully editable — add your own commands,
separators, and reorder or remove the defaults (Terminal, Files, Browser, launcher,
Control Center, themes, wallpapers, screenshot, arrange screens, keyboard shortcuts,
Reload Hyprland, Log out). The menu wears the panel look from Look → Panels → Context
menu.

On niri and labwc there is no such page; the desktop menu comes from the compositor and
shell, without Hyprland's *Reload Hyprland* item.

## Windows

### How do windows arrange themselves? (Layouts differ per compositor)

- **Hyprland:** Control Center → Windows → Arrange offers **38 built-in layouts** (Focus,
  Panes, Grids, Flow and Hyprland's own), each workspace keeping its own choice.
  `Super + L` cycles through the layouts marked with a dot, `Super + Shift + L` goes
  back, and `Super + Ctrl + L` then a number picks one directly. `Super + -` / `Super + =`
  resize by one step. Workspaces with no layout use Hyprland's own arrangement:
  dwindle, master or scrolling.
- **niri:** niri uses scrolling columns — windows open side by side in columns you scroll
  through. The Aequalyn presets and per-workspace layout cycling are not available,
  because niri does not expose the window geometry they need. You can set the column
  width (25% to 100%), gaps, border width, corner radius and inactive opacity; changes
  are written to `~/.config/niri/aequalyn/look.kdl` and reload at once.
- **labwc:** tiling and floating are handled natively by labwc and its keybinds in
  `~/.config/labwc/rc.xml`; the shell does not override the layout or cycle presets.

### How do I change gaps, corners, borders, blur and shadows?

Windows → Window look:

- **Hyprland:** inner and outer gaps, corner radius, border width, blur strength,
  animations, the opacity of the focused and other windows, and a **Lighter desktop**
  performance mode (no blur, shadows or pointer effects — auto enables it on weak
  hardware). The **Behind panels** tab chooses how the desktop looks behind the Control
  Center, pickers, clipboard, power menu, launcher and Screens: smooth blur, zoom, frost,
  iris, mosaic, maelstrom, instant, or dim only, with strength and darkness controls.
- **niri:** gaps, corner radius, focus ring, borders (with active, inactive and urgent
  colours — or **Use the current theme's colours**), opacity, background blur (passes,
  offset, noise, saturation) and window shadows, applied as you change them.
- **labwc:** borders, corners, opacity, blur and shadows live in `rc.xml`. The page
  opens it for you and has a **Reload** button to apply your edits.

### How does the Alt+Tab window switcher work?

Windows → Window switcher (Altscape) shows every window with live previews in one of
**twelve layouts** (grid, strip, carousel, ring, list, overview, stack, dock, compact,
spread, columns, fan), selectable with a preview of your actual windows. You choose
which windows to show (all workspaces, other workspaces, this monitor or this workspace),
their order, preview type (live, a still snapshot, or icons only) and size, and the
shortcut: `Alt + Tab` by default, `Super + Tab`, or off — off hands the shortcut back to
the compositor. Letting go of the modifier jumps to the selection by default; turn
**Switch on release** off to confirm with Enter or a click instead.

### What are window decorations, and why is that page only on labwc?

labwc draws its own titlebars, so Windows → Window decorations (labwc only) controls
them: the titlebar button layout (you edit the layout string, e.g.
`icon:iconify,max,close` — dragging buttons is not available in this environment), button
size and spacing, titlebar padding, corner radius, border width, and colours for the
titlebar, borders, labels and buttons. Empty colour fields inherit the theme; a screen
eyedropper and a colour popup (hex or `rgb()`) help pick values. **Apply** regenerates
the labwc config and reloads it; **Reset** clears the decorations back to the theme's.

## Devices

### How do I arrange screens, scaling and brightness?

Devices → Screens: scale applies right away (0.5× to 3×), while positions, resolution
and rotation are set in the **Arrange screens** panel (`Super + O`) — on Hyprland that
panel also handles mirroring. The brightness slider controls the built-in panel and
never goes below 1%, so the screen cannot become fully dark by accident; wheel steps of
5% and quick buttons (10/25/50/75/100%) are there too.

### How do I choose my sound output and microphone?

Devices → Sound works directly against PipeWire: volume (0–150%; above 100% can
distort), mute, the playback device and the microphone are picked from the live device
list, with a microphone level slider. **Volume on the bar** (on by default) means scroll
on the bar volume widget to change the level and click it to mute.

### How do I change keyboard layout and touchpad scrolling?

Devices → Input offers the keyboard layouts Aequalyn ships with — English (US), English
(UK), Romanian, German, French, Spanish, Portuguese, Polish, Swedish, Norwegian, Danish and
Finnish — and natural scrolling on the touchpad (on by
default): the page moves the way your fingers do. The keys themselves are on the
Keybinds page; on Hyprland, Input has a row linking straight to it.

### How do I change keyboard shortcuts? (It depends on the compositor)

Press **`Super + /`** to see every shortcut, and **`Super + Alt + K`** to open the
editor.

- **Hyprland:** every key can be rebound by pressing your own, and you can add custom
  keys for any command. A bare key with no `Super`/`Ctrl`/`Alt`/`Shift` is refused,
  because it would be taken from every app; so is a key another bind already has. Changes
  are written to `~/.config/hypr/keybinds.lua` and reloaded at once — if Hyprland refuses
  a change, the file is restored and the error shown. *Take every key back* resets all of
  them.
- **niri:** the page is read-only, translated from `~/.config/niri/aequalyn/keys.kdl`;
  add your own keys to `user-keys.kdl` and press **Reload** on the page.
- **labwc:** click **Edit** on a key to change it in `~/.config/labwc/rc.xml` (labwc-style
  `W-A-k` or words like `Super + Alt + K`); saving reloads labwc's keys.

### Can I use Bluetooth headphones for music, or also for calls?

Devices → Bluetooth pairs, connects and forgets devices (with battery percentage where
the device reports it). When Bluetooth audio devices are present, the page lists each
device's sound profiles: the high-quality profile is best for music and video, while the
call profile (which also enables the headset's microphone) is lower quality. Switching
profile is one choice per device.

### How do I join captive-portal or enterprise (eduroam) Wi-Fi, and hidden networks?

Devices → Wi-Fi scans while the page is open. Turn on **Allow restricted networks** first
(it is off by default): that gates captive-portal sign-ins (hotel, café and similar
"sign in to get internet" pages) and enterprise networks such as eduroam, which support
PEAP, TTLS, TLS certificates and PWD, with anonymous identity and server-domain checks. If your
school gives out a setup file (`.eap-config`, from cat.eduroam.org), choose that: it fills in the
rest. When joining fails, the page says why.

Hidden networks that do not broadcast their name can be joined from **Join a hidden
network** at the bottom of the page; the password is passed privately, never on the
command line. Saved networks keep per-network settings — autoconnect, hidden, metered,
priority, fixed IPv4 address and gateway, DNS servers, band, MAC address handling, IPv6
and MTU — applied when the network reconnects. **Speed test** opens in the middle of the screen
with the download and upload gauges.

## System

### What happens when I step away? Can I stop the screen sleeping?

System → Lock and sleep sets three timers, shown on a timeline: turn the screen off
(default 6 minutes), lock (default 5), and sleep (default 15). Typing or moving the mouse
restarts the count, and the screensaver waits while something (a video, for instance)
keeps the screen awake.

**Keep awake now** stops everything — nothing locks, dims or sleeps — until you turn it
off; `Super + Shift + C` toggles it from anywhere. This is the one to use while watching
something, presenting, or downloading.

### How do I change the lock screen design, or make my own?

System → Lock and sleep offers **30 designs** (Classic, Clean, Mono, Glass, Terminal,
Now playing, Custom, and more). On Hyprland they are drawn by `hyprlock` in your theme's
colours over your wallpaper and follow changes to either; on niri and labwc the chosen
design is recorded but the shell's own lock plugin draws the screen, so the Hyprland
hyprlock designs are not applied there. **Lock now to see it** previews the design
immediately.

Choosing **Custom** opens a lock screen editor: drag elements (clock, date, user name,
password field, now playing, battery, weather, quote, day progress, calendar, binary
clock, words time) onto a wallpaper preview, drag them into place, and save. The
wallpaper can be your current one, your theme's, or a solid colour.

### How do I change the clock format and the desktop language?

System → Clock sets 24-hour (default) or 12-hour time, optional seconds, whether the
date shows on the bar, and the date format (short, long, day-first, month-first or ISO),
with what left and right clicks on the bar clock do. **Time zone**, on the same page, has the
main cities, a search over every zone and a plain UTC offset; **Setting the time** takes it from
the internet, or lets you set it yourself.

System → Language picks the desktop's language — English, Romanian, Dutch, French,
Spanish, German, Portuguese, Polish, Swedish, Norwegian, Danish or Finnish — or **Auto**, which follows the system's `LANG` (the language chosen when
installing). Apps follow the system's language themselves, and any text without a
translation yet shows in English.

### Stable or Edge updates — which should I pick?

System → Updates checks for new versions. The **Channel** decides what an update gets:

- **Stable** (the default) — the newest release. The first one is 0.1.0.0.
- **Edge** — every change as soon as it is pushed, bugs included.

You can go back from edge to stable at any time: your settings return to how they were when you
left stable. Updating opens a terminal in the page that asks for your password, installs the newest Aequalyn and shell, puts your settings back in
place and restarts the shell; your settings, themes and wallpapers stay as they are.

### How do I back up my setup, and what are system snapshots?

System → Backup → **Save my setup** writes settings, theme, bar, docks, layouts, pinned
apps and the installed-apps list into one file in your home folder; **Bring a setup back**
restores from such a file on any machine. This is the file to keep when moving computers.

**System snapshots** are whole-system restore points, kept after each change; the ones in
the Limine boot menu can be started from there. You can take a snapshot (with an optional
note of what changed), select several, and delete them — a pre-snapshot and its post go
together, and their Limine entries go too. If the current session itself booted from a
snapshot, the page warns that changes are temporary and offers to restore that snapshot
(reboot afterwards; a backup entry is kept so you can undo it).

### How do I open apps when I log in?

System → Start-up. Add an app, then click it to pick its workspace and its screen. Hyprland,
niri and labwc can each have their own apps or share a list, in any combination. When an app's
screen is not plugged in, it opens on the same workspace of the main screen. **Open them now**
tries it without logging out.

### How do I get a glowing cursor in my terminal?

Look → Terminal cursor, then **Light up the text cursor**. kitty and Ghostty show everything: the
light on the letters, embers, a trail and a halo. Rio has a trail of its own; Alacritty, foot and
WezTerm can only change the cursor's shape, blinking and colour. kitty needs one more package for
the light, and the page has a button that installs it. **Same as the mouse cursor** makes the
terminals wear what your mouse cursor wears. Open windows follow every change; only a kitty or
Ghostty window opened before the switch was first turned on keeps its cursor's shape until it is
opened again.

### What does the firewall page do?

System → Firewall controls nftables through the approval window (changes ask for your
password). **Block connections from outside** blocks incoming connections from the
network; outgoing connections are never blocked, and replies to connections this computer
started always come back. Virtual machines, containers and Waydroid keep working.

Below that, individual installed services can be allowed in — from your own (private)
network only, never from the internet. If nftables is set up by hand on this computer
(Aequalyn detects a foreign setup), the page turns read-only and leaves it alone.

### What do the niri and labwc System pages do, and what is in About?

On niri and labwc, System begins with a read-only compositor page summarising the runner,
the generated files (`keys.kdl`, `look.kdl`, `colors.kdl` and `user-keys.kdl` on niri —
`~/.config/niri/config.kdl` includes `aequalyn.kdl`; `rc.xml` on labwc), the IPC socket,
and links to Screens, Keybinds and Wallpaper. Hyprland has no such page. All edits happen
on the linked pages.

System → About shows the installed version and update channel, the compositor, where your
colours come from, and where your settings live (with a button to open the folder).

### How do I use a VPN?

Devices → VPN → **Add from a file**. Your provider's site, your router or your work gives you a
WireGuard (`.conf`) or OpenVPN (`.ovpn`) file for Linux; choose it, and type the user name and
password if it asks for them. After that it is a switch, there and in the Wi-Fi quick panel,
and the bar shows a lock while it is on. A WireGuard VPN can also turn itself on whenever you
are online. Commands inside such a file are never run; the page names what it left out.

### How do I print?

Devices → Printers → turn **Printing** on (the first time it may install a few packages), then
press **Add** beside your printer: on USB, or on the same network. Print from any app, or with a
right click in Aequalyn FM → **Print**. If it is not found, check that it is on and on the same
network, that the firewall lets **Printers and screens on your network** in (System → Firewall),
or add it by its address. An older printer may need a driver; the page says which ones to try.

### Starting takes long. Can it be faster?

`aequalyn-boot status` shows the last starts, phase by phase, against their targets, and
`aequalyn-boot tune --dry-run` what could be done about it on your computer. `sudo aequalyn-boot
tune` does it and `sudo aequalyn-boot undo` takes it back. The firmware's part is your
computer's own: look in its setup for a fast boot option.

### sudo refuses my password, though it is right

After ten wrong tries the account is locked out of sudo for two minutes; a script that asks
for the password with nobody there to type it counts too. Wait, or clear it with
`faillock --user $USER --reset`, and try again in a new terminal.

### An install from the Store stopped halfway

A package built on your computer (most of the AUR) can need more memory than there is to spare.
It is then stopped, so the desktop keeps running. System → Updates → **Memory for installs**
gives it more; closing a browser or a game helps as well.

## Shortcuts mentioned above

- `Super + ,` — Control Center (`Ctrl + K` inside searches it)
- `Super + /` — show keyboard shortcuts · `Super + Alt + K` — shortcut editor
- `Super + T` — theme picker · `Super + W` — wallpaper picker ·
  `Super + Ctrl + Space` — next theme wallpaper
- `Super + Ctrl + V` — clipboard history
- `Super + Ctrl + B/D/C/W/K/G` — quick looks: bar, docks, cursor, Showcase, lock screen,
  login screen · `Super + Ctrl + M` — one look everywhere
- `Super + L` / `Super + Shift + L` — cycle window layouts (Hyprland) · `Super + -` /
  `Super + =` — resize by one step
- `Super + O` — arrange screens panel
- `Super + Shift + C` — keep awake now (caffeine)
- `Super + Alt + S` — Store · `Super + I` / `Super + R` — install / remove
