// labwc runner: the compositor page of the control center.
// Everything shown here is read-only; edits happen in the pages linked below.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "labwc"
    readonly property string configDir: Quickshell.env("XDG_CONFIG_HOME")
        ? Quickshell.env("XDG_CONFIG_HOME") + "/labwc"
        : Quickshell.env("HOME") + "/.config/labwc"

    CcSection {
        CcRow {
            icon: "\u{F05AF}"
            title: "Wayland runner"
            sub: "labwc · QuickShell shell variant · generated binds, look and colours."
        }
        CcRow {
            icon: "\u{F0379}"
            title: "Screens"
            sub: "Arrange outputs and resolution."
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
            sub: "Atelier drives wallpapers; colours are written to the labwc theme."
            action: "Wallpapers"
            onActivated: Cc.go("wallpaper")
        }
        CcRow {
            icon: "\u{F02DC}"
            title: "Generated files"
            sub: page.configDir + "/rc.xml"
            action: "Open folder"
            onActivated: Cc.run(["gio", "open", page.configDir])
        }
        CcRow {
            icon: "\u{F15C}"
            title: "labwc config"
            sub: "~/.config/labwc/rc.xml (Aequalyn keybinds generated)."
            action: "Open"
            onActivated: Cc.run(["gio", "open", page.configDir + "/rc.xml"])
        }
    }
}
