// What every control center page shares: the colours, the two fonts, and a way to
// open another page or run a command. Set up by ControlCenter.qml.
pragma Singleton

import QtQuick
import Quickshell
import "root:/settings"

Singleton {
    id: cc
    // the shell's live palette (ControlCenter binds it); a fallback until then
    property var theme: fallback
    readonly property QtObject fallback: AequalynDefaultTheme {}

    // words in a plain sans, numbers, keys and icons in the shell's mono
    readonly property string sans: (AequalynSettings.uiFont && AequalynSettings.uiFont.length) ? AequalynSettings.uiFont : "sans-serif"
    readonly property string mono: (AequalynSettings.monoFont && AequalynSettings.monoFont.length) ? AequalynSettings.monoFont : "JetBrainsMono Nerd Font"

    // the picture on the desktop right now (empty while unknown)
    property string wallpaper: ""

    // non visual helpers that outlive a page: default apps, updates, backup
    property var apps: null
    property var updates: null
    property var backup: null
    property var webapps: null
    // what was written on Report a problem, kept while the page or the window is closed
    property string problem: ""

    // the sub page a page opens on (set by the window before it makes the page)
    property int startTab: 0

    // pages ask the window for these
    signal goRequested(string page)
    signal closeRequested()
    function go(page) { goRequested(page); }
    function close() { closeRequested(); }

    // a colour, see-through
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    // ---- the one pattern every setting follows ---------------------------------------
    // A section (CcSection) puts its topic on the left and its settings beside it, a row
    // each (CcToggle, CcSlider, CcRow): name and explanation, then the control on the right.
    // No boxes: room between the rows, and a hairline between topics. Where there is no room
    // for two columns the topic goes above its settings, and a control under its words.
    readonly property int nameSize: 15      // a setting's name
    readonly property int hintSize: 13      // its explanation
    readonly property int topicSize: 18     // a section's title
    // explanations: quiet, and readable on every theme (the muted color of some is too faint)
    readonly property color quiet: alpha(theme.textPrimary, 0.66)
    readonly property int columnGap: 36
    // how wide the topic's column is on a page this wide; 0: no room beside, it goes above
    function topicWidth(w) { return w < 760 ? 0 : Math.round(Math.max(180, Math.min(300, w * 0.2))); }
    // how wide a row's control is; 0: no room beside, it goes under the words
    function controlWidth(w) { return w < 520 ? 0 : Math.round(Math.max(240, Math.min(380, w * 0.45))); }

    // Inside something a page drew itself (a card, a tile, a preview): controls there keep
    // the small size those were made for.
    function plainBox(item) { return /^QQuick(Row|Column|Grid)Layout|^QQuick(Row|Column|Grid|Flow|Loader)[(_]/.test(String(item)); }
    function inCard(item) {
        for (let p = item ? item.parent : null; p; p = p.parent) {
            if (p.ccBody === true || p.ccSection === true) return false;
            if (p.ccPart !== true && !plainBox(p)) return true;
        }
        return true;
    }
    // only settings in here (rows, choices, fields, notes), no gallery or preview. `boxes`
    // gets the layouts it looked into: what is made in them later can change the answer
    function onlySettings(item, boxes) {
        const c = item ? item.children : [];
        for (let i = 0; i < c.length; i++) {
            const k = c[i], name = String(k);
            if (k.ccPart === true || /^QQuick(Repeater|Text)[(_]/.test(name)) continue;
            if (!plainBox(k)) return false;
            boxes.push(k);
            if (!onlySettings(k, boxes)) return false;
        }
        return true;
    }

    // the section a row sits in, or null
    function sectionOf(item) {
        for (let p = item ? item.parent : null; p; p = p.parent) if (p.ccSection === true) return p;
        return null;
    }
    // the first shown item among `item`'s siblings: the one that gets no line above it
    function firstShown(parentItem) {
        if (!parentItem) return null;
        const c = parentItem.children;
        for (let i = 0; i < c.length; i++) if (c[i].visible && c[i].height > 0) return c[i];
        return null;
    }

    // a plugin's rows as sections: a new one at each row that has a heading (`head`)
    function parts(rows, title) {
        const out = [];
        for (const r of rows) {
            if (out.length === 0 || r.head) out.push({ title: r.head || title, rows: [] });
            out[out.length - 1].rows.push(r);
        }
        return out;
    }

    // nothing is shown before it on its page (its own size is not asked, so what it draws
    // above itself can depend on this)
    function leads(item) {
        for (let k = item; k && k.parent; k = k.parent) {
            const c = k.parent.children;
            for (let i = 0; i < c.length && c[i] !== k; i++) if (c[i].visible && c[i].height > 0) return false;
            if (k.parent.ccBody === true || k.parent.ccSection === true) return true;
        }
        return true;
    }

    function run(args) { Quickshell.execDetached(args); }
    // another part of the shell, through its IPC; the control center closes first
    // when that part opens over the screen
    function ipc(args, closeFirst) {
        if (closeFirst) close();
        Quickshell.execDetached(["qs", "ipc", "call"].concat(args));
    }
}
