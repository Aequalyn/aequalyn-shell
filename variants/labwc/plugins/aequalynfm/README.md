# Aequalyn FM

Aequalyn FM — rebuilt as an Aequalyn shell plugin. It runs in
the existing shell process (no second Quickshell), uses default system and
Material icons, and follows Aequalyn's live theme palette.

## What is in here

- `daemon/details.py` — what the preview pane says beyond the first look: what a
  folder holds in all, kind by kind, and what is written in a photo, a song, a
  video, a document, an archive, a text or a font. It reads in the background,
  stops as soon as something else is picked, and leaves remote folders alone.
  Settings → Files → "Every detail in the preview" turns it off.
- `Steps.js` — how a folder's rows get to a new order: only the rows out of place
  move, and the list starts anew when most of them are. It has to stay quick for
  tens of thousands of files, since the whole shell waits for it and the watchdog
  starts a shell that doesn't answer again.
- `*.qml` — the file-manager windows, tabs, sidebar, preview pane, path bar,
  dialogs and menus.
- `compat/` — the shims: an Aequalyn-backed `Theme` singleton, the stock
  Material symbol set, and the small UI primitives the ported QML expects.
  File and app icons come from the system icon theme via `Quickshell.iconPath`.
- `daemon/` — `fmd.py`, the JSON-lines file daemon (also the
  `org.freedesktop.impl.portal.FileChooser` backend), and its shared Gio
  helpers from the shared gio module.
- `bin/aequalyn-fm` — the launcher/installer.

## Install

```sh
bin/aequalyn-fm --install   # desktop entry: Aequalyn FM in the app launcher
bin/aequalyn-fm --default   # also open folders with it (Super+E follows the default)
bin/aequalyn-fm --portal    # also serve every app's Open/Save dialog
```

`--portal` registers `org.freedesktop.impl.portal.desktop.aequalyn` with
xdg-desktop-portal, points the running desktop's FileChooser preference at it
(`niri-portals.conf` under niri, `hyprland-portals.conf` under Hyprland), and
asks Qt apps to use the portal. Without the niri file, niri falls back to gtk's
chooser, whose window cannot be parented to an Xwayland app such as VLC. The
shell config sets `GTK_USE_PORTAL=1` and floats dialog windows by their
` — Aequalyn FM` title suffix.

Register the plugin in `Plugins.js` and restart the shell; it can be toggled
under Store → Get → Plugins.

## Make it yours

Control Center → Desktop → Files, live in every open window:

- **Look**: plain, or the shape, surface, lines, ornaments and shadow of the panels, the bar, the
  first dock or the cursor, or a look of its own; which parts wear it; the theme's colors, the
  bar's, the dock's or three of your own; the window's opacity.
- **Layout**: density, text size, the space between the parts, the widths, tabs, the foot, and
  the folder alone (`F11`).
- **Items**: folders in the theme or from the icon theme, one color or each its own, rounded or
  square pictures, cards, lines of a name, the list's columns and stripes.
- **Effects**: what is picked, what is under the pointer, how folders open and items arrive, a
  light around the pointer, a click, and the length of every animation (0 for none).
- **Your actions**: commands of your own in the right-click menu; the files picked are `"$@"`.

`style/FilesLook.js` holds every setting with its default; `compat/Wear.qml` is where the window
reads them.

## The sidebar's order

Drag a row up or down to put it elsewhere in its section, and a heading to move its whole
section; Home, Recent and Trash stay on top, in the order you give them. A folder dropped on the
Bookmarks heading is bookmarked and stays where it is. The bookmarks' order is written to GTK's
own list, so other file managers show it too; the rest is in `aequalyn-fm.json`, and a drive not
plugged in keeps its place.

## Keys

`F1` in the window lists them all. New here: `Ctrl+3` shows the folders above as columns
(← and → walk through them), `Space` is a quick look at the file, `F11` leaves the folder alone.

## Use

- `SUPER+E` — open Aequalyn FM (uses the XDG default, set with `--default`).
- `aequalyn-fm ~/Pictures` — open that folder; more paths open as tabs.
- `aequalyn-fm --windows` — close all file-manager windows.
- Every app's *Open*/*Save* dialog is an Aequalyn FM window when `--portal` is
  installed.

MIT, matching the sources it is derived from.
