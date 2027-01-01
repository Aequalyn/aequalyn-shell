.pragma library

// What the control center says about each plugin (Plugins.js lists and loads them):
//   icon   a Nerd Font glyph
//   about  one line: what it does
//   group  "screen"      always on the desktop (the bar, docks, notifications...)
//          "key"         hidden until a key or a click calls it up
//          "background"  works out of sight
//   keys   the shortcuts that call it up, as shown on its card ("" for none)
//   page   its control center page (Pages.js), "" for none
//   pack   one of the built-in pack (plugins/kit), off until turned on
//   settings  a pack plugin's settings show in the Store's plugin section when it is opened
//          (settings/center/PluginSettings.qml)
// A plugin missing here still shows, with its label and a plain icon; adding a plugin
// is a line in Plugins.js and, for a proper card, one here. See PLUGINS.md.
var info = {
    bar:            { icon: "\u{F10AB}", group: "screen",     keys: "",                     page: "bar",
                      about: "The strip along the top: workspaces, clock, media and your widgets." },
    docks:          { icon: "\u{F10A9}", group: "screen",     keys: "",                     page: "dock",
                      about: "Your apps at the edges of the screen." },
    notifications:  { icon: "\u{F009A}", group: "screen",     keys: "Super + N",            page: "",
                      about: "Messages from apps, in the corner. Super + Shift + N: do not disturb. Super + Ctrl + N: re-read saved notifications. The bar's bell counts new ones and opens them in its quick panel." },
    osd:            { icon: "\u{F057E}", group: "screen",     keys: "",                     page: "",
                      about: "Shows the volume and brightness as they change." },
    snap:           { icon: "\u{F0B3B}", group: "screen",     keys: "Super + G",           page: "",
                      about: "Column widths and window arrangement on labwc, opened with Super + G." },
    media:          { icon: "\u{F075A}", group: "screen",     keys: "",                     page: "media",
                      about: "What is playing, on the bar: a live visualizer, the cover and the buttons." },
    appLauncher:    { icon: "\u{F003B}", group: "key",        keys: "Super + D",            page: "",
                      about: "Find and open apps." },
    lock:           { icon: "\u{F033E}", group: "background", keys: "",                     page: "", pack: true,
                      about: "Aequalyn's own lock screen (Quickshell session lock) with password and Glance PAM." },
    store:          { icon: "\u{F0110}", group: "key",        keys: "Super + Alt + S",      page: "",
                      about: "Plugins, themes, cursors, wallpapers and looks from git, checked before they are kept." },
    programsMenu:   { icon: "\u{F035C}", group: "key",        keys: "Super + Space",        page: "",
                      about: "Every program, desktop and command line, by category." },
    installMenu:    { icon: "\u{F067}", group: "key",        keys: "Super + I",            page: "",
                      about: "Curated install options by group: AI, Service, Development, Editor, Style, Gaming, Browser and Terminal." },
    defaultApps:    { icon: "\u{F0BE0}", group: "key",        keys: "Super + Alt + A",      page: "",
                      about: "Choose the apps that open your links, files and mail." },
    atelier:        { icon: "\u{F03D8}", group: "key",        keys: "Super + T · Super + W", page: "picker",
                      about: "The theme and wallpaper pickers, and the look pages here." },
    altscape:       { icon: "\u{F05B1}", group: "key",        keys: "Alt + Tab",            page: "switcher",
                      about: "Every window, in one of twelve layouts, opened with Alt + Tab." },
    fm:             { icon: "\u{F024B}", group: "key",        keys: "",                     page: "",
                      about: "Aequalyn FM: tabs, bookmarks, preview, network drives and every app's Open/Save dialog." },
    keybinds:       { icon: "\u{F030C}", group: "background", keys: "Super + Alt + K",      page: "keybinds",
                      about: "Change every shortcut: press your own keys for what Aequalyn does." },
    clipboard:      { icon: "\u{F014F}", group: "key",        keys: "Super + Ctrl + V",     page: "clipboard",
                       about: "Everything you copied, text and images." },
    // the registry loads this one as clipscape; its settings page is still "clipboard"
    clipscape:      { icon: "\u{F014F}", group: "key",        keys: "Super + Ctrl + V",     page: "clipboard",
                      about: "Everything you copied, text and images." },
    showcase:       { icon: "\u{F0E6B}", group: "screen",     keys: "",                     page: "showcase",
                      about: "Desktop widgets behind your windows: clocks, dates, system readings, media and notes." },
    powerMenu:      { icon: "\u{F0425}", group: "key",        keys: "Super + Shift + M",    page: "sleep",
                      about: "Lock, log out, restart, shut down." },
    monitorManager: { icon: "\u{F0379}", group: "key",        keys: "Super + O",            page: "screens",
                      about: "The screen map: arrange, scale and turn screens on and off." },
    idleInhibitor:  { icon: "\u{F0176}", group: "background", keys: "Super + Shift + C",    page: "sleep",
                      about: "Keeps the screen awake while it is on." },
    plume:          { icon: "\u{F01C0}", group: "background", keys: "",                     page: "cursor",
                      about: "Your XCursor theme and size (no pointer effects on labwc)." },
    screenshot:     { icon: "\u{F0100}", group: "key",        keys: "Print",                page: "screenshots",
                      about: "Draw on a screenshot, write, blur and crop it right after you take it, then copy or save it." },
    // ---- the built-in pack ----
    calculator:     { icon: "\u{F00EC}", group: "key",        keys: "Super + Alt + C",      page: "", pack: true,
                      about: "A graphing calculator with its keys: sums with the answer as you type, equations solved, graphs, tables and lists." },
    colorPicker:    { icon: "\u{F0266}", group: "key",        keys: "Super + Shift + P",    page: "", pack: true,
                      about: "Click any pixel on the screen; its colour is copied as #rrggbb." },
    emoji:          { icon: "\u{F0785}", group: "key",        keys: "Super + .",            page: "", pack: true,
                      about: "Find an emoji by name; Enter copies it." },
    notes:          { icon: "\u{F0219}", group: "key",        keys: "Super + Alt + N",      page: "", pack: true,
                      about: "One page to jot things down, saved as you type to ~/Documents/Notes.md." },
    keyHints:       { icon: "\u{F030C}", group: "key",        keys: "Super + /",            page: "", pack: true,
                      about: "Every key binding, searchable: what to press and what it does." },
    manual:         { icon: "\u{F02D}", group: "key",        keys: "Super + F1",           page: "", pack: true,
                      about: "A quick guide to Aequalyn, keybindings, labwc, Arch, Neovim, Bash, tmux, Herdr, and the community." },
    fonts:          { icon: "\u{F031C}", group: "key",        keys: "Super + Ctrl + .",     page: "", pack: true,
                      about: "Pick UI and mono fonts for the whole desktop." },
    quickLooks:     { icon: "\u{F03D8}", group: "key",        keys: "Super + Ctrl + K/D/L/G/C/W/M", page: "", pack: true,
                      about: "Switch the bar (B), docks (D), lock screen (K), login screen (G), cursor (C), Showcase (W) and all of them at once (M) with Super + Ctrl." },
    palette:        { icon: "\u{F0349}", group: "key",        keys: "Super + Shift + Space", page: "", pack: true,
                      about: "Every setting, plugin and action in one search." },
    sysmon:         { icon: "\u{F0EE0}", group: "key",        keys: "Super + Shift + Esc",  page: "", pack: true,
                      about: "How busy the computer is, and what uses the most." },
    screenText:     { icon: "\u{F0E40}", group: "key",        keys: "Super + Alt + X",      page: "", pack: true,
                      about: "Box any text on the screen and it is copied as text. Needs tesseract." },
    timer:          { icon: "\u{F051B}", group: "key",        keys: "Super + Alt + T",      page: "", pack: true,
                      about: "A countdown, a pomodoro or a stopwatch, shown on the bar while it runs." },
    focus:          { icon: "\u{F0F6E}", group: "key",        keys: "",                        page: "", pack: true,
                      about: "Do not disturb for a while, with a message when the time is up." },
    weather:        { icon: "\u{F0599}", group: "screen",     keys: "",                     page: "", pack: true, settings: true,
                      about: "The weather where you are, on the bar, and the next days." },
    island:         { icon: "\u{F10AC}", group: "screen",     keys: "Super + Alt + I",      page: "", pack: true, settings: true,
                      about: "Opens from the middle of the screen's top edge: what plays, the week, quick switches and a tray that keeps files close." },
    modes:          { icon: "\u{F062E}", group: "key",        keys: "Super + Alt + M",      page: "", pack: true, settings: true,
                      about: "Work, personal, gaming or sleep: do not disturb, keep awake, power and wallpaper in one go, for an hour or until you end it." },
    overlay:        { icon: "\u{F0328}", group: "key",        keys: "Super + Alt + O",      page: "", pack: true,
                      about: "Small windows over anything, a game too: sound mixer, resources, media, notes and a crosshair. Pin one and it stays." },
    screenTime:     { icon: "\u{F051F}", group: "background", keys: "Super + Alt + J",      page: "", pack: true,
                      about: "How long each app was in front of you: today, this week, this month. Kept on this computer only." },
    windowMemory:   { icon: "\u{F0A4C}", group: "background", keys: "",                     page: "startup", pack: true,
                      about: "After a restart, planned or not, the apps that were open come back where they were." },
    undo:           { icon: "\u{F054C}", group: "key",        keys: "Super + Alt + Z",      page: "", pack: true,
                      about: "Takes back the last thing you did: a setting, a closed window, a moved file, a wallpaper. With Shift, a list of them." },
    today:          { icon: "\u{F00F6}", group: "key",        keys: "Super + Alt + Y",      page: "", pack: true,
                      about: "What you copied, downloaded, captured and opened today, in one timeline." },
    privacy:        { icon: "\u{F06D1}", group: "key",        keys: "Super + Alt + P",      page: "", pack: true, settings: true,
                      about: "Someone walks up: one key covers the screens, mutes the microphone and holds messages back." },
    howto:          { icon: "\u{F02D7}", group: "key",        keys: "Super + Alt + G",      page: "", pack: true,
                      about: "Pick what you want to do, and it shows you the real settings, step by step." },
    tips:           { icon: "\u{F0335}", group: "background", keys: "",                     page: "", pack: true, settings: true,
                      about: "One small thing worth knowing a day: for the first week, for some days, or always." },
    netSpeed:       { icon: "\u{F06F3}", group: "screen",     keys: "",                     page: "", pack: true,
                      about: "How fast things come in and go out, on the bar." },
    nightLight:     { icon: "\u{F0594}", group: "background", keys: "",                     page: "", pack: true, settings: true,
                      about: "Warmer colours in the evening, on a schedule or by hand." },
    batteryGuard:   { icon: "\u{F0083}", group: "background", keys: "",                     page: "", pack: true, settings: true,
                      about: "A message when the battery runs low, nearly empty, or is full." },
    batteryHistory: { icon: "\u{F007A}", group: "background", keys: "",                     page: "", pack: true,
                      about: "The battery's level and charging, hour by hour for the last day, and the charge limit's one-time top-up." },
    breaks:         { icon: "\u{F0208}", group: "background", keys: "",                     page: "", pack: true, settings: true,
                      about: "Every 20 minutes, a reminder to rest your eyes." },
    diskWatch:      { icon: "\u{F02CA}", group: "background", keys: "",                     page: "", pack: true, settings: true,
                      about: "A message when a disk is nearly full." },
    watchdogTest:   { icon: "\u{F0318}", group: "background", keys: "",                    page: "", pack: true,
                      about: "A demo of the sandbox: turned on, it crashes, leaks and crashes again on purpose -- three failures -- while the shell stays up, until the watchdog turns it off. Turn it on again to watch once more." },
    rootTest:       { icon: "\u{F033E}", group: "background", keys: "",                    page: "", pack: true,
                      about: "A demo of the root gate: turned on, it asks for its one declared action right away -- the approval window names the plugin and the exact command, and the password goes to sudo on a pipe. Allow it and id -u answers 0; deny it or wait, and the command never runs. Turn it on again to watch once more." },
};

var groups = [
    { key: "screen",     title: "On screen",          hint: "Always on the desktop." },
    { key: "key",        title: "Opened with a key",  hint: "Hidden until you call them up." },
    { key: "background", title: "In the background",  hint: "Working out of sight." }
];

function of(id) {
    return Object.prototype.hasOwnProperty.call(info, id) ? info[id]
        : { icon: "\u{F0431}", group: "background", keys: "", page: "", about: "" };
}
