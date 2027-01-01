.pragma library

// The daily tips and when one is due. Plain functions, so node can test them.
//   guide    a guide of "How do I...?" it can show    ipc  what it opens instead
//   used     a part of the shell that, once opened, makes the tip needless
var list = [
    { id: "apps", text: "Super + Space opens your apps. Type the first letters, then Enter." },
    { id: "keys", text: "Super + Alt + K shows every shortcut, whenever you forget one.", ipc: ["aequalyn", "page", "keybinds"] },
    { id: "search", text: "In the Control Center, Ctrl + K finds any setting by name.", ipc: ["aequalyn", "page", "home"] },
    { id: "clipboard", text: "Super + Ctrl + V shows everything you copied lately, pictures too.", ipc: ["clipscape", "picker"], used: "clipscape" },
    { id: "wallpaper", text: "The whole desktop takes its colours from your wallpaper. Try another.", guide: "wallpaper" },
    { id: "widgets", text: "Right-click a widget on the bar for its own panel." },
    { id: "undo", text: "Changed something by mistake? Super + Alt + Z takes it back.", used: "undo", needs: "undo" },
    { id: "quiet", text: "Need to focus? Messages can wait, now or every day at the same hours.", guide: "quiet" },
    { id: "today", text: "Super + Alt + Y shows what you copied, downloaded and captured today.", used: "today", needs: "today" },
    { id: "later", text: "Right-click a message and it comes back later: in an hour, tonight or tomorrow." },
    { id: "shots", text: "Print takes a picture of the screen, and you can draw on it right away." },
    { id: "snapshot", text: "Before a big change, take a snapshot: you can go back to it.", guide: "back" },
    { id: "free", text: "The bar can come apart: its three parts go anywhere on the screen.", ipc: ["aequalyn", "reveal", "bar", "Fixed or free"] },
    { id: "privacy", text: "Someone looking over? Super + Alt + P covers the screen and mutes you.", used: "privacy", needs: "privacy" },
    { id: "noise", text: "Calls sound better without the fan: take the noise out of your voice.", guide: "noise" },
    { id: "howto", text: "Super + Alt + G shows you how to do things, step by step.", ipc: ["howto", "toggle"], used: "howto", needs: "howto" },
    { id: "modes", text: "Modes set quiet, power and wallpaper in one go, and put it all back after.", used: "modes", needs: "modes" },
    { id: "backup", text: "Save your setup to a file, so a new computer feels like this one in minutes.", guide: "backup" },
    { id: "startup", text: "Apps you always use can open by themselves, each on its workspace.", guide: "startup" },
    { id: "looks", text: "The Store has looks, themes and plugins made by others.", ipc: ["store", "toggle"], used: "store" },
    { id: "dockFolder", text: "Hold an app over another on the dock and let go: they share a folder." },
    { id: "calendar", text: "Your calendar's events can show under the clock, with a reminder before each.", guide: "calendar" },
    { id: "pinView", text: "Super + Alt + W keeps a small live view of any window on top.", ipc: ["pinView", "toggle"], used: "pinView", needs: "pinView" }
];

function day(date) { return date.getFullYear() * 10000 + (date.getMonth() + 1) * 100 + date.getDate(); }
function daysSince(start, now) { return Math.floor((new Date(now.getFullYear(), now.getMonth(), now.getDate(), 12) - new Date(start)) / 86400000 + 0.5); }

// cfg: { period: "week" | "days" | "always", days, start (ms, 0: not begun), hour, last (a day()) }
function running(cfg, now) {
    if (cfg.period === "always" || !cfg.start) return true;
    return daysSince(cfg.start, now) < (cfg.period === "week" ? 7 : cfg.days);
}
function due(cfg, now) { return running(cfg, now) && cfg.last !== day(now) && now.getHours() >= cfg.hour; }

// the next tip: one not seen yet, whose plugin is on and that says something new. All seen:
// every day starts over with the oldest, a period with an end just ends
function next(cfg, seen, on, used) {
    var can = list.filter(function(t) { return !t.needs || on.indexOf(t.needs) >= 0; });
    var fresh = can.filter(function(t) { return seen.indexOf(t.id) < 0 && !(t.used && used.indexOf(t.used) >= 0); });
    if (fresh.length) return fresh[0];
    if (cfg.period !== "always") return null;
    return can.slice().sort(function(a, b) { return seen.lastIndexOf(a.id) - seen.lastIndexOf(b.id); })[0] || null;
}
