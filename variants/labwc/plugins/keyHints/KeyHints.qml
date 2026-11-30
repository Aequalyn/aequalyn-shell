// Key hints (Super + /): every niri key binding, in plain words. Reads the
// generated KDL files themselves so comments and commands become labels.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/plugins/kit"
import "root:/plugins/keybinds/js/NiriBinds.js" as NiriBinds

Scope {
    id: root
    property var theme: null
    property var binds: []

    function parse(text) {
        const out = [];
        const seen = {};
        for (const line of String(text || "").split("\n")) {
            const b = NiriBinds.parseLine(line, "niri");
            if (!b) continue;
            // KDL has config nodes with braces too (default-column-width,
            // preset-column-widths...). Only real key chords belong here.
            if (b.keys.indexOf("+") < 0 && !/^(F\d+|XF86\w+|Print|Escape|Esc|Tab|Space|Enter|Return|Backspace|Delete|Insert|Home|End|Left|Right|Up|Down|Menu|ScrollLock|CapsLock|NumLock|Pause)$/i.test(b.keys))
                continue;
            const t = NiriBinds.translate(b);
            if (t.chord === "") continue;
            // a later file (user-keys.kdl) wins, like niri's include order
            seen[t.keys] = { keys: t.chord, what: t.label };
        }
        for (const k in seen) out.push(seen[k]);
        return out.sort((a, b) => a.keys.localeCompare(b.keys));
    }
    function load() {
        // Read in niri's include order: the generated keys are included at the
        // end of config.kdl, so they win over stock bindings with the same key.
        reader.start(["sh", "-c", 'cat "$HOME/.config/labwc/config.kdl" "$HOME/.config/labwc/aequalyn/"*.kdl 2>/dev/null']);
    }

    KitRun {
        id: reader
        seconds: 5
        maxOut: 600000
        onDone: (code, out) => { root.binds = root.parse(out) }
    }

    KitPanel {
        id: panel
        theme: root.theme
        name: "key_hints"
        icon: "\u{F030C}"
        placeholder: "What to do, or a key"
        panelWidth: 760
        panelHeight: 560
        emptyText: "No key binding matches"
        items: {
            const q = panel.query.trim().toLowerCase();
            return root.binds.filter(b => q === "" || b.keys.toLowerCase().indexOf(q) >= 0 || b.what.toLowerCase().indexOf(q) >= 0)
                .map(b => ({ title: b.what, hint: b.keys }));
        }
        hints: [["↑ ↓", "move"], ["type", "search"], ["Esc", "close"]]
        onOpenChanged: if (open) root.load()
    }
    IpcHandler {
        target: "keyHints"
        function toggle(): void { panel.toggle() }
        function status(): string { return JSON.stringify({ active: true, compositor: "niri", count: root.binds.length }) }
        function list(): string { return JSON.stringify(root.binds) }
        function refresh(): void { root.load() }
    }
    Component.onCompleted: { KitHost.register("keyHints", root); root.load() }
    Component.onDestruction: KitHost.unregister("keyHints", root)
}
