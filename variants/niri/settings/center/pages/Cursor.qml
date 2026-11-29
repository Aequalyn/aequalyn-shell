// Cursor on niri: no pointer-position effects (no trails, halos or shake).
// The XCursor theme and size live in an included cursor.kdl, applied by
// aequalyn-niri-cursor and usable by every X11 and Wayland app.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Cursor"
    plugin: "plume"
    sub: "niri has no cursor-position protocol: the theme and size apply to every app."

    readonly property string cfgDir: Quickshell.env("XDG_CONFIG_HOME")
        ? Quickshell.env("XDG_CONFIG_HOME") + "/niri/aequalyn"
        : Quickshell.env("HOME") + "/.config/niri/aequalyn"
    property string theme: "Bibata-Modern-Ice"
    property int size: 24

    FileView {
        path: page.cfgDir + "/cursor.kdl"
        printErrors: false
        onLoaded: {
            const m = /xcursor-theme\s+"([^"]+)"/.exec(text());
            if (m) page.theme = m[1];
            const s = /xcursor-size\s+(\d+)/.exec(text());
            if (s) page.size = parseInt(s[1], 10);
        }
    }
    Process { id: applyProc; command: [] }

    function apply(): void {
        applyProc.command = ["aequalyn-niri-cursor", "apply", page.theme, String(page.size)];
        applyProc.running = true;
    }

    CcNote {
        text: "Trails, halos and pointer finding need a cursor-position protocol niri does not expose."
    }
    CcSection {
        title: "XCursor"
        hint: "Written to ~/.config/niri/aequalyn/cursor.kdl; niri reloads it on change."
        CcRow {
            icon: "\u{F01C0}"
            title: "Theme"
            sub: page.theme
            CcField {
                Layout.fillWidth: true
                placeholder: "Cursor theme"
                text: page.theme
                onTextChanged: page.theme = text
            }
        }
        CcRow {
            icon: "\u{F0B35}"
            title: "Size"
            sub: String(page.size)
            CcField {
                Layout.preferredWidth: 100
                placeholder: "24"
                text: String(page.size)
                onTextChanged: { const n = parseInt(text, 10); if (n > 0) page.size = n }
            }
        }
    }
    actions: [
        CcButton {
            text: "Apply cursor"
            icon: "\u{F0E09}"
            primary: true
            onClicked: page.apply()
        }
    ]
}
