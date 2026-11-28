// Screens on niri: brightness and the outputs there are. Arranging happens in
// the single Super+O panel, opened from the button below.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import "../../../plugins/monitorManager"
import ".."

CcPage {
    id: page
    title: "Screens"
    plugin: "monitorManager"
    sub: "Brightness, and where each screen sits."

    actions: [
        CcButton { text: "Arrange screens"; icon: "\u{F0379}"; primary: true; onClicked: Cc.ipc(["monitors", "toggle"], true) }
    ]

    CcSection {
        title: "Brightness"
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: bright.implicitHeight + 28
            radius: 12
            color: Cc.theme.bgSurface
            BrightnessControl {
                id: bright
                x: 16; y: 14
                width: parent.width - 32
                theme: Cc.theme
                font: Cc.mono
            }
        }
    }
    CcSection {
        title: Quickshell.screens.length === 1 ? "Your screen" : "Your screens"
        hint: "Positions are set in the Arrange screens panel (Super + Shift + O)."
        Repeater {
            model: Quickshell.screens
            delegate: CcRow {
                required property var modelData
                icon: "\u{F0379}"
                title: modelData.model || modelData.name
                sub: modelData.name + "  ·  " + modelData.width + " × " + modelData.height
                    + (Math.abs(modelData.devicePixelRatio - 1) > 0.01 ? "  ·  scaled " + Math.round(modelData.devicePixelRatio * 100) + "%" : "")
            }
        }
    }
}
