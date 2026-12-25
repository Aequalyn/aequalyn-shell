// Window look on labwc: borders, rounding, opacity, blur and shadows are set
// in ~/.config/labwc/rc.xml and applied with labwc --reconfigure.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Window look"
    sub: "labwc handles borders, corners, opacity, blur and shadows in rc.xml."

    CcSection {
        title: "Configure in rc.xml"
        hint: "Edit ~/.config/labwc/rc.xml, then run labwc --reconfigure to apply."
        CcRow {
            icon: "\u{F033E}"
            title: "Open rc.xml"
            sub: "~/.config/labwc/rc.xml (border, rounding, opacity, blur, shadows)"
            action: "Open"
            onActivated: Cc.run(["kitty", "vim", "~/.config/labwc/rc.xml"])
        }
        CcRow {
            icon: "\u{F0459}"
            title: "Apply changes"
            sub: "Reload labwc's configuration after editing rc.xml."
            action: "Reload"
            onActivated: Quickshell.execDetached(["labwc", "--reconfigure"])
        }
    }

    WindowBorderSection {}

    CcNote {
        text: "Window layout (tiling/floating) is controlled by labwc keybinds in rc.xml, not by the shell."
    }
}
