// Screens on labwc: brightness, scale and the outputs there are. Arranging happens
// in the Arrange screens panel, opened from the button below.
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
    sub: "Brightness, scale, and where each screen sits."

    Component.onCompleted: MonitorServiceLabwc.refresh()

    function applyScale(name, scale) {
        const out = [];
        for (const m of (MonitorServiceLabwc.monitors || [])) {
            out.push({ name: m.name,
                       x: Number(m.x) || 0,
                       y: Number(m.y) || 0,
                       scale: (m.name === name) ? Number(scale) : (Number(m.scale) || 1),
                       transform: Number(m.transform) || 0 });
        }
        MonitorServiceLabwc.apply(out);
        refreshTimer.restart();
    }

    function applyTransform(name, transform) {
        const out = [];
        for (const m of (MonitorServiceLabwc.monitors || [])) {
            out.push({ name: m.name,
                       x: Number(m.x) || 0,
                       y: Number(m.y) || 0,
                       scale: Number(m.scale) || 1,
                       transform: (m.name === name) ? Number(transform) : (Number(m.transform) || 0) });
        }
        MonitorServiceLabwc.apply(out);
        refreshTimer.restart();
    }

    Timer {
        id: refreshTimer
        interval: 400
        onTriggered: MonitorServiceLabwc.refresh()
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
        title: (MonitorServiceLabwc.monitors.length === 1 ? "Your screen" : "Your screens")
        hint: "Scale and rotation apply right away; positions and mirroring are set in the Arrange screens panel (Super + Shift + O)."
        Repeater {
            model: MonitorServiceLabwc.monitors
            delegate: ColumnLayout {
                id: monCol
                required property var modelData
                property var monitor: modelData
                Layout.fillWidth: true
                spacing: 4

                CcRow {
                    Layout.fillWidth: true
                    icon: "\u{F0379}"
                    title: (monCol.monitor.model || monCol.monitor.description || monCol.monitor.name)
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
                        model: [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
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
                                text: modelData + "×"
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

                Flow {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.bottomMargin: 8
                    spacing: 4
                    Repeater {
                        model: [
                            { t: 0, label: "0°" },
                            { t: 1, label: "90°" },
                            { t: 2, label: "180°" },
                            { t: 3, label: "270°" }
                        ]
                        delegate: Rectangle {
                            id: rotBtn
                            required property var modelData
                            readonly property var mon: monCol.monitor
                            width: 46; height: 24; radius: 6
                            color: Number(mon.transform) === modelData.t ? Cc.theme.accentPrimary : Cc.theme.bgSurface
                            border.color: Cc.theme.bgBorder
                            border.width: 1
                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: Number(rotBtn.mon.transform) === rotBtn.modelData.t ? Cc.theme.bgBase : Cc.theme.textPrimary
                                font { pixelSize: 10; family: Cc.mono }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.applyTransform(rotBtn.mon.name, rotBtn.modelData.t)
                            }
                        }
                    }
                }
            }
        }
    }
}