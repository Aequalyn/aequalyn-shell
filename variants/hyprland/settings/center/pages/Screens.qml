// Screens on Hyprland: brightness, scale and the outputs there are. Arranging
// happens in the single Super+O panel, opened from the button below.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import "../../../plugins/monitorManager"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Screens"
    plugin: "monitorManager"
    sub: "Brightness, scale, and where each screen sits."

    Component.onCompleted: MonitorService.refresh()

    function applyScale(name, scale) {
        const edits = (MonitorService.monitors || []).map(m => Object.assign({}, m, {
            scale: (m.name === name) ? Number(scale) : (Number(m.scale) || 1)
        }));
        MonitorService.apply(edits);
        MonitorService.persistToFile(edits);
        refreshTimer.restart();
    }

    Timer {
        id: refreshTimer
        interval: 400
        onTriggered: MonitorService.refresh()
    }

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
        title: (MonitorService.monitors.length === 1 ? "Your screen" : "Your screens")
        hint: "Scale applies right away; positions, resolution, rotation and mirroring are set in the Arrange screens panel (Super + O)."
        Repeater {
            model: MonitorService.monitors
            delegate: ColumnLayout {
                id: monCol
                required property var modelData
                property var monitor: modelData
                Layout.fillWidth: true
                spacing: 4

                CcRow {
                    Layout.fillWidth: true
                    icon: "\u{F0379}"
                    title: (monCol.monitor.description || monCol.monitor.model || monCol.monitor.name)
                    sub: monCol.monitor.name + "  ·  " + monCol.monitor.width + " × " + monCol.monitor.height
                        + "  ·  " + Number(monCol.monitor.scale).toFixed(2).replace(/\.00$/, "") + "×"
                }

                Flow {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.bottomMargin: 8
                    spacing: 4
                    Repeater {
                        model: [0.25, 0.5, 0.75, 1.0, 1.2, 1.25, 1.33, 1.5, 1.6, 1.66, 1.8, 2.0, 2.25, 2.5, 3.0, 4.0]
                        delegate: Rectangle {
                            id: scaleBtn
                            required property real modelData
                            readonly property var mon: monCol.monitor
                            width: 40; height: 24; radius: 6
                            color: Math.abs(Number(mon.scale) - modelData) < 0.01 ? Cc.theme.accentPrimary : Cc.theme.bgSurface
                            border.color: Cc.theme.bgBorder
                            border.width: 1
                            Text {
                                anchors.centerIn: parent
                                text: Tr.maybe(modelData + "×")
                                color: Math.abs(Number(scaleBtn.mon.scale) - scaleBtn.modelData) < 0.01 ? Cc.theme.bgBase : Cc.theme.textPrimary
                                font { pixelSize: 10; family: Cc.mono }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.applyScale(scaleBtn.mon.name, scaleBtn.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}