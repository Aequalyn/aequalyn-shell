// niri runner: the compositor page of the control center.
// Everything shown here is read-only; edits happen in the pages linked below.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "niri"
    readonly property string configDir: Quickshell.env("XDG_CONFIG_HOME")
        ? Quickshell.env("XDG_CONFIG_HOME") + "/niri/aequalyn"
        : Quickshell.env("HOME") + "/.config/niri/aequalyn"
    readonly property string socket: Quickshell.env("NIRI_SOCKET") || ""

    CcSection {
        CcRow {
            icon: "\u{F05AF}"
            title: "Wayland runner"
            sub: "niri 26.04 · QuickShell shell variant · generated binds, look and colours."
        }
        CcRow {
            icon: "\u{F0379}"
            title: "Screens"
            sub: "External on the left, internal on the right."
            action: "Open"
            onActivated: Cc.go("screens")
        }
        CcRow {
            icon: "\u{F030C}"
            title: "Keyboard shortcuts"
            sub: "Super + Alt + K opens the shortcut editor."
            action: "Open"
            onActivated: Cc.go("keybinds")
        }
    }

    CcSection {
        CcRow {
            icon: "\u{F0E09}"
            title: "Wallpapers and themes"
            sub: "Atelier follows niri workspaces; colours are written to colors.kdl."
            action: "Wallpapers"
            onActivated: Cc.go("wallpaper")
        }
        CcRow {
            icon: "\u{F02DC}"
            title: "Generated files"
            sub: page.configDir + "/keys.kdl · look.kdl · colors.kdl · user-keys.kdl"
            action: "Open folder"
            onActivated: Cc.run(["gio", "open", page.configDir])
        }
        CcRow {
            icon: "\u{F15C}"
            title: "niri config"
            sub: "~/.config/niri/config.kdl includes aequalyn.kdl at the end."
            action: "Open"
            onActivated: Cc.run(["gio", "open", (Quickshell.env("XDG_CONFIG_HOME")
                ? Quickshell.env("XDG_CONFIG_HOME") : Quickshell.env("HOME") + "/.config")
                + "/niri/config.kdl"])
        }
        CcRow {
            icon: "\u{F048A}"
            title: "IPC socket"
            sub: page.socket || "NIRI_SOCKET is not set"
        }
    }
}
