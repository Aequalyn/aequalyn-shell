// Window switcher on niri: a plain list of live windows, opened with Alt+Tab.
// The Hyprland layout/preview settings do not exist on this compositor.
import QtQuick
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Window switcher"
    plugin: "altscape"
    sub: "Alt + Tab opens the switcher over every window on this workspace."

    actions: [
        CcButton {
            text: "Open switcher"
            icon: "\u{F05B1}"
            primary: true
            onClicked: Cc.ipc(["altscape", "toggle"], true)
        }
    ]

    CcSection {
        title: "How it works"
        CcRow {
            icon: "\u{F05B1}"
            title: "Alt + Tab"
            sub: "Shows the open windows. Use the arrow keys or click one to focus it."
        }
        CcRow {
            icon: "\u{F0389}"
            title: "Layouts and live previews"
            sub: "Not available: niri has no focus-grab or window-geometry API for them."
            enabled: false
        }
    }
    CcNote {
        text: "The switcher and its bar button always use the same niri window list."
    }
}
