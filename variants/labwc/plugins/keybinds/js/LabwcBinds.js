.pragma library

// LabwcBinds -- read the generated labwc binds from ~/.config/labwc/rc.xml
// and show them the way the other variants' keybinds pages do: plain-language
// labels, the same groups, and keys people can read. Pure string work, so it
// can be unit-tested in Node like plugins/keybinds/js/Binds.js.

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
    apps: "These come from rc.xml; Super is the Windows key.",
    windows: "Window actions come from labwc's built-in commands.",
    workspaces: "Workspace 0 is the first one.",
    other: "Keys held by the compositor or a plugin are shown as written in rc.xml."
};

var modMap = { W: "Super", S: "Shift", C: "Ctrl", A: "Alt" };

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

function unescapeXml(s) {
    return String(s || "")
        .replace(/&quot;/g, '"')
        .replace(/&apos;/g, "'")
        .replace(/&lt;/g, "<")
        .replace(/&gt;/g, ">")
        .replace(/&amp;/g, "&");
}

function attrsOf(s) {
    const out = {};
    const re = /(\w+)="([^"]*)"/g;
    let m;
    while ((m = re.exec(String(s || ""))) !== null) out[m[1]] = unescapeXml(m[2]);
    return out;
}

function chordText(key) {
    const parts = String(key || "").split("-");
    const mods = [];
    let i = 0;
    while (i < parts.length - 1) {
        const p = parts[i];
        if (p === "W" || p === "S" || p === "C" || p === "A") {
            mods.push(modMap[p]);
            i++;
        } else break;
    }
    const keyName = parts.slice(i).join("-");
    const readableKey = keyWords[keyName] || keyName;
    if (mods.length === 0) return readableKey;
    return mods.join(" + ") + " + " + readableKey;
}

// Accept either labwc's own syntax (W-A-k) or a readable chord
// (Super + Alt + k) and return the labwc form written into rc.xml.
function toLabwcKey(text) {
    const s = String(text || "").trim();
    if (s === "") return "";
    if (s.indexOf("+") < 0) return s;
    const rev = { super: "W", win: "W", windows: "W", shift: "S", ctrl: "C", control: "C", alt: "A" };
    const keyRev = {
        enter: "Return", return: "Return", esc: "Escape", escape: "Escape", space: "Space",
        tab: "Tab", comma: "Comma", period: "Period", slash: "Slash", minus: "Minus",
        equal: "Equal", grave: "Grave", backslash: "Backslash", semicolon: "Semicolon",
        apostrophe: "Apostrophe", "page up": "Page_Up", "page down": "Page_Down",
        "←": "Left", "→": "Right", "↑": "Up", "↓": "Down",
        "volume up": "XF86AudioRaiseVolume", "volume down": "XF86AudioLowerVolume",
        mute: "XF86AudioMute", "mic mute": "XF86AudioMicMute", play: "XF86AudioPlay",
        "next track": "XF86AudioNext", "previous track": "XF86AudioPrev", stop: "XF86AudioStop",
        brighter: "XF86MonBrightnessUp", darker: "XF86MonBrightnessDown"
    };
    const parts = s.split("+").map(function (p) { return p.trim(); }).filter(Boolean);
    const mods = [];
    const rest = [];
    for (let i = 0; i < parts.length; i++) {
        const low = parts[i].toLowerCase();
        if (rev[low]) mods.push(rev[low]);
        else rest.push(keyRev[low] || parts[i]);
    }
    return mods.concat(rest).join("-");
}

function callLabel(args) {
    const words = (args || []).slice(1).map(function (w) {
        return String(w).replace(/^["']|["']$/g, "");
    }).filter(function (w) { return w !== "--" && w !== ""; });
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
        brightnessctl: ["Brightness", "media"],
        grim: ["Screenshot", "shots"], slurp: ["Screenshot", "shots"],
        "aequalyn-screenshot": ["Screenshot", "shots"]
    };
    if (simple[name] || simple[name.replace(/ .*$/, "")])
        return (simple[name] || simple[name.replace(/ .*$/, "")])[0];
    return base.replace(/^aequalyn-/, "") || name || "Command";
}

function parseXml(text) {
    const out = [];
    // an edited bind carries a marker comment with its original id and the
    // label the person gave it, so the page can edit it after its key changed
    const re = /(<!--\s*aequalyn:\s*([^>]*?)-->\s*)?<keybind\b[^>]*?\skey="([^"]+)"[^>]*>([\s\S]*?)<\/keybind>/gi;
    let m;
    while ((m = re.exec(String(text || ""))) !== null) {
        const marker = attrsOf(m[2] || "");
        const key = m[3];
        const inner = m[4];
        const am = inner.match(/<action\b([^>]*?)(?:\/>|>)/i);
        const attrsStr = am ? am[1] : "";
        const nameMatch = attrsStr.match(/\bname="([^"]*)"/i);
        const commandMatch = attrsStr.match(/\bcommand="([^"]*)"/i);
        const actionName = nameMatch ? unescapeXml(nameMatch[1]) : "";
        const command = commandMatch ? unescapeXml(commandMatch[1]) : "";
        const attrs = attrsOf(attrsStr);
        out.push({
            id: marker.id || key,
            label: marker.label || "",
            keys: key, actionName: actionName, command: command,
            attrs: attrs, source: "Aequalyn"
        });
    }
    return out;
}

function parseLine(line, source) {
    // Accept a whole <keybind ...>...</keybind> chunk on one line too.
    const s = String(line || "").trim();
    if (s === "") return null;
    const m = s.match(/(<!--\s*aequalyn:\s*([^>]*?)-->\s*)?<keybind\b[^>]*?\skey="([^"]+)"[^>]*>([\s\S]*?)<\/keybind>/i);
    if (!m) return null;
    const marker = attrsOf(m[2] || "");
    const inner = m[4];
    const am = inner.match(/<action\b([^>]*?)(?:\/>|>)/i);
    const attrsStr = am ? am[1] : "";
    const nameMatch = attrsStr.match(/\bname="([^"]*)"/i);
    const commandMatch = attrsStr.match(/\bcommand="([^"]*)"/i);
    return {
        id: marker.id || m[3],
        label: marker.label || "",
        keys: m[3],
        actionName: nameMatch ? unescapeXml(nameMatch[1]) : "",
        command: commandMatch ? unescapeXml(commandMatch[1]) : "",
        attrs: attrsOf(attrsStr),
        source: source || "Aequalyn"
    };
}

function translate(bind) {
    const b = bind || {};
    const key = b.keys || b.key || "";
    const chord = chordText(key);
    const actionName = b.actionName || b.name || "";
    const command = b.command || "";
    const attrs = b.attrs || {};
    let label = "";
    let group = "other";
    let action = "";

    if (actionName === "Execute") {
        const parts = String(command || "").split(/\s+/);
        label = callLabel(["spawn"].concat(parts));
        action = command;
        const low = label.toLowerCase();
        if (command.indexOf("screenshot") >= 0 || command.indexOf("grim") >= 0 ||
            low.indexOf("recording") >= 0 || low.indexOf("screenshot") >= 0)
            group = "shots";
        else if (low.indexOf("volume") >= 0 || low.indexOf("media") >= 0 ||
                 low.indexOf("brightness") >= 0 || low.indexOf("track") >= 0 ||
                 command.indexOf("wpctl") >= 0 || command.indexOf("playerctl") >= 0 ||
                 command.indexOf("brightnessctl") >= 0)
            group = "media";
        else group = "apps";
    } else if (actionName === "Close") {
        label = "Close window"; action = "Close"; group = "windows";
    } else if (actionName === "ToggleMaximize") {
        label = "Maximize / restore"; action = "ToggleMaximize"; group = "windows";
    } else if (actionName === "ToggleFullscreen") {
        label = "Fullscreen"; action = "ToggleFullscreen"; group = "windows";
    } else if (actionName === "SnapToEdge") {
        const dir = attrs.direction || "";
        label = "Snap " + dir; action = "SnapToEdge " + dir; group = "windows";
    } else if (actionName === "GoToDesktop") {
        const to = attrs.to || "";
        if (to === "right") label = "Next workspace";
        else if (to === "left") label = "Previous workspace";
        else label = "Go to workspace " + to;
        action = "GoToDesktop " + to; group = "workspaces";
    } else if (actionName === "SendToDesktop") {
        const to = attrs.to || "";
        if (to === "right") label = "Move window to next workspace";
        else if (to === "left") label = "Move window to previous workspace";
        else label = "Move window to workspace " + to;
        action = "SendToDesktop " + to; group = "workspaces";
    } else if (actionName) {
        label = actionName; action = actionName; group = "other";
    } else {
        label = key; action = ""; group = "other";
    }

    if (b.label) label = b.label;

    return {
        id: b.id || key,
        keys: key,
        chord: chord,
        label: label,
        action: action,
        execute: actionName === "Execute",
        group: group,
        source: b.source || "Aequalyn"
    };
}

function catalog(text) {
    const raw = parseXml(text);
    const parsed = [];
    for (let i = 0; i < raw.length; i++) parsed.push(translate(raw[i]));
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

function parseBinds(text) {
    const c = catalog(text);
    return { binds: c.binds, groups: c.groups, warnings: [] };
}
