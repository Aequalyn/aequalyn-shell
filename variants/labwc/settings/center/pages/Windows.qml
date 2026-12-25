// Window look on labwc: its rc.xml, and the live window border. labwc has no opacity
// or blur for windows.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Window look"
    sub: "The borders, corners and shadows of labwc's windows."

    CcSection {
        title: "Configure in rc.xml"
        hint: "Edit ~/.config/labwc/rc.xml, then run labwc --reconfigure to apply."
        CcRow {
            icon: "\u{F033E}"
            title: "Open rc.xml"
            sub: "~/.config/labwc/rc.xml (corners, shadows)"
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
