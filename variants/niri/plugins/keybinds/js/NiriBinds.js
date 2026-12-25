.pragma library

// NiriBinds -- read the generated niri binds and show them the way the
// Hyprland keybinds page does: plain-language labels, the same groups, and
// keys people can read. It is pure string work, like plugins/keybinds/Binds.js.

var groupOrder = ["apps", "windows", "workspaces", "shots", "media", "other"];
var groupTitles = {
    apps: "Apps and the shell",
    windows: "Windows",
    workspaces: "Workspaces",
    shots: "Screenshots and recording",
    media: "Media and brightness",
    other: "Other keys"
};
var groupHints = {
    apps: "These come from aequalyn-niri-keys; Super is niri's Mod on a TTY.",
    windows: "A second press of Maximize restores the tiled width.",
    workspaces: "Workspace 0 is the first one.",
    other: "Keys held by the compositor or a plugin are shown as written in the KDL."
};

var keyWords = {
    Mod: "Super", Shift: "Shift", Ctrl: "Ctrl", Alt: "Alt",
    Return: "Enter", Escape: "Esc", Space: "Space", Tab: "Tab",
    Backspace: "Backspace", Delete: "Delete", Insert: "Insert", Home: "Home", End: "End",
    Comma: ",", Period: ".", Slash: "/", Minus: "-", Equal: "=", Grave: "`",
    Bracketleft: "[", Bracketright: "]", BracketLeft: "[", BracketRight: "]",
    Page_Up: "Page Up", Page_Down: "Page Down", Backslash: "\\", Semicolon: ";", Apostrophe: "'",
    Left: "\u2190", Right: "\u2192", Up: "\u2191", Down: "\u2193",
    WheelScrollDown: "wheel down", WheelScrollUp: "wheel up",
    XF86AudioRaiseVolume: "volume up", XF86AudioLowerVolume: "volume down",
    XF86AudioMute: "mute", XF86AudioMicMute: "mic mute", XF86AudioStop: "stop",
    XF86AudioPlay: "play", XF86AudioNext: "next track",
    XF86AudioPrev: "previous track", XF86MonBrightnessUp: "brighter",
    XF86MonBrightnessDown: "darker", XF86SelectiveScreenshot: "selective screenshot",
    Print: "Print"
};

function chordText(chord) {
    const parts = String(chord || "").split("+");
    const out = [];
    for (let i = 0; i < parts.length; i++) {
        const p = parts[i].trim();
        if (p === "") continue;
        out.push(keyWords[p] || p);
    }
    return out.join(" + ");
}

// One line of KDL -> { keys, action, source } or null when it is not a bind.
function parseLine(line, source) {
    const s = String(line || "").trim();
    if (s === "" || s.indexOf("//") === 0 || s.indexOf("binds {") === 0) return null;
    const open = s.indexOf("{");
    const close = s.lastIndexOf("}");
    if (open < 0 || close <= open) return null;
    const head = [];
    for (const token of s.slice(0, open).split(/\s+/)) {
        // KDL properties such as hotkey-overlay-title="..." end the chord;
        // filtering them token by token leaves words from their value behind.
        if (token.indexOf("=") >= 0) break;
        if (token !== "binds" && token !== "") head.push(token);
    }
    const keys = head.join(" ").trim();
    const action = s.slice(open + 1, close).trim().replace(/;$/, "").trim();
    return keys === "" || action === "" ? null : { keys: keys, action: action, source: source };
}

// Which helper/plugin call this is, with the words the Hyprland page uses.
function callLabel(args) {
    // spawn passes quoted arguments; spawn-sh passes one shell command, so
    // "aequalyn-qs-ipc call -- launcher toggle" arrives as plain words.
    const words = args.slice(1).map(function (w) { return String(w).replace(/^["']|["']$/g, ""); })
        .filter(function (w) { return w !== "--" && w !== ""; });
    const name = words[0] || "";
    const at = words.indexOf("call");
    const target = at >= 0 ? (words[at + 1] || "") : (words[1] || "");
    const fn = at >= 0 ? (words[at + 2] || "") : (words[2] || "");
    const base = name.split("/").pop();
    if (name === "wpctl" && words.indexOf("@DEFAULT_AUDIO_SOURCE@") >= 0)
        return "Microphone mute";
    if (name === "aequalyn-universal")
        return ({ c: "Copy", v: "Paste", x: "Cut", a: "Select all" })[words[1]] || "Clipboard";
    if (target === "quickLooks") return "Quick looks: " + (fn || "menu");
    if (base === "aequalyn-qs-ipc" || base === "qs") {
        const pages = {
            programs: "Programs menu", launcher: "App launcher", defaults: "Default apps",
            store: "Store", installMenu: "Install apps", removeMenu: "Remove apps", notifications: "Notifications",
            palette: "Palette", calculator: "Calculator", emoji: "Emoji picker",
            notes: "Notes", sysmon: "System monitor", timer: "Timer", keyHints: "Key hints",
            manual: "Manual", welcome: "Welcome", power: "Power menu", idle: "Idle inhibitor",
            quickLooks: "Quick looks", atelier: "Themes and wallpapers",
            altscape: "Window switcher", snap: "Snap layouts", monitors: "Screens",
            clipscape: "Clipboard history",
            colorPicker: "Colour picker", screenText: "Screen text",
            fonts: "Font sizes", plugins: "Plugins", watchdog: "Watchdog"
        };
        if (target === "aequalyn" && fn === "page") return "Settings: " + (words[at + 3] || "");
        if (target === "aequalyn" && fn === "settings") return "Settings";
        if (target === "aequalyn" && fn === "openSettings") return "Settings";
        if (target === "aequalyn-fm" || target === "fm" || fn === "fm") return "Aequalyn FM";
        if (pages[target]) return pages[target];
        if (pages[fn]) return pages[fn];
        return target || fn || "Aequalyn helper";
    }
    const simple = {
        nautilus: ["Files", "apps"], "nautilus --new-window": ["Files", "apps"],
        kitty: ["Terminal", "apps"], chromium: ["Browser", "apps"],
        "aequalyn-wallpaper": ["Next wallpaper", "apps"],
        "aequalyn-record": ["Start / stop recording", "shots"],
        "aequalyn-lock": ["Lock screen", "apps"],
        "aequalyn-shell-restart": ["Restart the shell", "apps"],
        wpctl: ["Volume", "media"], playerctl: ["Media", "media"],
        brightnessctl: ["Brightness", "media"]
    };
    if (simple[name] || simple[name.replace(/ .*$/, "")])
        return (simple[name] || simple[name.replace(/ .*$/, "")])[0];
    return base.replace(/^aequalyn-/, "") || name || "Command";
}

function translate(bind) {
    const parts = bind.action.split(/\s+/);
    const first = parts[0];
    let label = bind.action, group = "other";
    const shot = /aequalyn-screenshot\W+(region|full|window)-(clip|file)/.exec(bind.action);
    if (shot) {
        label = shot[1] === "region" ? "Screenshot" : shot[1] === "full" ? "Screenshot screen" : "Screenshot window";
        group = "shots";
    } else if (first === "spawn" || first === "spawn-sh") {
        label = callLabel(parts);
        const low = label.toLowerCase();
        if (low.indexOf("wallpaper") >= 0 || low.indexOf("terminal") >= 0 ||
            low.indexOf("files") >= 0 || low.indexOf("browser") >= 0 ||
            low.indexOf("menu") >= 0 || low.indexOf("store") >= 0 ||
            low.indexOf("settings") >= 0 || low.indexOf("calculator") >= 0 ||
            low.indexOf("emoji") >= 0 || low.indexOf("notes") >= 0 ||
            low.indexOf("timer") >= 0 || low.indexOf("lock") >= 0 ||
            low.indexOf("helper") >= 0 || low.indexOf("shell") >= 0 ||
            low.indexOf("notifications") >= 0 || low.indexOf("looks") >= 0 ||
            low.indexOf("inhibitor") >= 0 || low.indexOf("fonts") >= 0 ||
            low.indexOf("launcher") >= 0 || low.indexOf("fm") >= 0 ||
            low.indexOf("hints") >= 0 || low.indexOf("manual") >= 0 ||
            low.indexOf("apps") >= 0 || low.indexOf("screens") >= 0)
            group = "apps";
        else if (low.indexOf("recording") >= 0) group = "shots";
        else if (low.indexOf("volume") >= 0 || low.indexOf("media") >= 0 ||
                 low.indexOf("brightness") >= 0 || low.indexOf("track") >= 0)
            group = "media";
    } else if (first === "screenshot" || first === "screenshot-screen" || first === "screenshot-window") {
        label = first === "screenshot" ? "Screenshot" : first === "screenshot-screen" ? "Screenshot screen" : "Screenshot window";
        group = "shots";
    } else if (first === "focus-workspace") {
        label = "Workspace " + parts[1]; group = "workspaces";
    } else if (first === "move-column-to-workspace") {
        label = "Move to workspace " + parts[1]; group = "workspaces";
    } else if (first === "focus-workspace-down" || first === "focus-workspace-up") {
        label = first === "focus-workspace-down" ? "Next workspace" : "Previous workspace"; group = "workspaces";
    } else if (first === "maximize-column") {
        label = "Maximize / restore"; group = "windows";
    } else if (first === "maximize-window-to-edges") {
        label = "Maximize to edges"; group = "windows";
    } else if (first === "fullscreen-window" || first === "toggle-windowed-fullscreen") {
        label = "Fullscreen"; group = "windows";
    } else if (first === "close-window") {
        label = "Close window"; group = "windows";
    } else if (first === "toggle-overview") {
        label = "Overview"; group = "windows";
    } else if (first === "toggle-window-floating") {
        label = "Float / tile window"; group = "windows";
    } else if (first === "focus-column-left" || first === "focus-column-right" ||
               first === "focus-window-down" || first === "focus-window-up") {
        label = first.replace(/^(focus-|column-|window-)/g, "").replace(/-/g, " "); group = "windows";
    } else if (first === "set-column-width") {
        const arg = (parts[1] || "").replace(/"/g, "");
        label = arg.charAt(0) === "-" ? "Narrower column" : arg.charAt(0) === "+" ? "Wider column" : "Column width " + arg;
        group = "windows";
    } else if (/column|window/.test(first)) {
        // move-column-left, consume-or-expel-window-right, set-column-width "+10%", ...
        const arg = parts.slice(1).join(" ").replace(/"/g, "");
        label = (first + (arg ? " " + arg : "")).replace(/-/g, " ");
        label = label.charAt(0).toUpperCase() + label.slice(1);
        group = first.indexOf("workspace") >= 0 ? "workspaces" : "windows";
    }
    return {
        keys: bind.keys, chord: chordText(bind.keys), label: label,
        action: bind.action, group: group, source: bind.source || ""
    };
}

// Generated binds first; a user-keys.kdl bind with the same chord wins because
// niri includes that file last.
function catalog(generated, user) {
    const parsed = [];
    const gl = String(generated || "").split("\n");
    for (let i = 0; i < gl.length; i++) {
        const b = parseLine(gl[i], "Aequalyn");
        if (b) parsed.push(translate(b));
    }
    const ul = String(user || "").split("\n");
    for (let i = 0; i < ul.length; i++) {
        const b = parseLine(ul[i], "Yours");
        if (!b) continue;
        const t = translate(b);
        let replaced = false;
        for (let j = 0; j < parsed.length; j++) {
            if (parsed[j].keys === t.keys) { parsed[j] = t; replaced = true; break; }
        }
        if (!replaced) parsed.push(t);
    }
    const groups = [];
    for (let g = 0; g < groupOrder.length; g++) {
        const items = [];
        for (let i = 0; i < parsed.length; i++) if (parsed[i].group === groupOrder[g]) items.push(parsed[i]);
        if (items.length > 0)
            groups.push({ key: groupOrder[g], title: groupTitles[groupOrder[g]],
                          hint: groupHints[groupOrder[g]] || "", binds: items });
    }
    return { binds: parsed, groups: groups };
}
