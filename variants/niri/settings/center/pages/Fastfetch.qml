// Fastfetch: the logo the terminal shows beside the system details, picked from a gallery.
// The logos and the choice belong to aequalyn-fastfetch (core): this page lists them,
// shows a preview of each and asks it to apply the one clicked.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Fastfetch"
    sub: "The logo shown beside your system details when Fastfetch runs in a terminal."
    tabs: ["Aequalyn", "Pictures", "Arch Linux"]

    readonly property var groups: ["aequalyn", "picture", "builtin"]
    property var logos: []
    property string color: "blue"
    property var colors: []
    property string status: ""
    property bool busy: false
    readonly property var shown: logos.filter(l => l.group === groups[page.tab])
    readonly property var current: logos.find(l => l.current) || null

    // the terminal's colour names, as the theme paints them
    function ink(name) {
        const t = Cc.theme
        return ({ blue: t.accentPrimary, cyan: t.accentCyan, green: t.accentGreen, red: t.accentRed,
                  yellow: t.accentOrange, magenta: t.accentRed, white: t.textPrimary })[name] || t.textPrimary
    }
    function refresh() { listProc.running = true }
    function run(args, done) {
        page.busy = true
        runProc._done = done
        runProc.command = ["aequalyn-fastfetch"].concat(args)
        runProc.running = true
    }
    Component.onCompleted: refresh()

    Process {
        id: listProc
        command: ["aequalyn-fastfetch", "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    page.logos = d.logos || []
                    page.color = d.color || "blue"
                    page.colors = d.colors || []
                } catch (e) {
                    page.status = "The logos could not be read (is aequalyn-fastfetch installed?)."
                }
            }
        }
    }
    Process {
        id: runProc
        property string _done: ""
        stderr: StdioCollector { id: runErr }
        onExited: code => {
            page.busy = false
            page.status = code === 0 ? runProc._done : ("Not changed: " + String(runErr.text || "").trim().slice(0, 200))
            page.refresh()
        }
    }

    CcSection {
        visible: page.tab === 0
        title: "Colour"
        hint: "The Aequalyn text logos take one of the terminal's colours, so they change with the theme."
        CcSegments {
            options: page.colors.map(c => ({ key: c, label: c === "default" ? "Text colour" : c.charAt(0).toUpperCase() + c.slice(1) }))
            current: page.color
            onChosen: key => page.run(["color", key], "The logo is now " + (key === "default" ? "in the text colour" : key) + ".")
        }
    }

    CcSection {
        title: page.tab === 0 ? "Aequalyn logos" : page.tab === 1 ? "Pictures" : "Arch Linux"
        hint: page.tab === 1 ? "The logo as a picture. Pictures show in kitty; other terminals show no logo."
            : page.tab === 2 ? "Fastfetch's own Arch Linux logos, in their own colours."
            : "The mark, the wordmark and the lockup in different styles. Click one to use it."
        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor(width / 190))
            columnSpacing: 10
            rowSpacing: 10
            Repeater {
                model: page.shown
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    readonly property bool on: modelData.current
                    Layout.fillWidth: true
                    implicitHeight: 150
                    radius: 6
                    color: on ? Cc.alpha(Cc.theme.accentPrimary, 0.12)
                         : (area.containsMouse ? Cc.alpha(Cc.theme.textPrimary, 0.08) : Cc.alpha(Cc.theme.textPrimary, 0.04))
                    border.width: on ? 2 : 1
                    border.color: on ? Cc.theme.accentPrimary : Cc.alpha(Cc.theme.textPrimary, 0.08)
                    Behavior on color { ColorAnimation { duration: 90 } }
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name + ", " + modelData.style
                    Accessible.checked: on

                    // the preview: the logo's own text, scaled down to the tile, or its picture
                    Item {
                        id: box
                        x: 8; y: 8
                        width: parent.width - 16
                        height: 100
                        clip: true
                        Rectangle { anchors.fill: parent; radius: 4; color: Cc.theme.bgBase; opacity: 0.6 }
                        Text {
                            id: art
                            visible: tile.modelData.kind !== "picture"
                            anchors.centerIn: parent
                            text: tile.modelData.preview || ""
                            textFormat: Text.PlainText
                            font.family: Cc.mono
                            font.pixelSize: 10
                            lineHeight: 0.92
                            color: tile.modelData.kind === "builtin" ? Cc.theme.accentCyan : page.ink(page.color)
                            scale: Math.min(1, (box.width - 8) / Math.max(1, implicitWidth), (box.height - 8) / Math.max(1, implicitHeight))
                        }
                        Image {
                            visible: tile.modelData.kind === "picture"
                            anchors.fill: parent
                            anchors.margins: 6
                            source: visible ? "file://" + tile.modelData.path : ""
                            sourceSize: Qt.size(360, 200)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }
                    }
                    ColumnLayout {
                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                        anchors.margins: 8
                        spacing: 0
                        Text {
                            text: tile.modelData.name
                            color: Cc.theme.textPrimary
                            font.family: Cc.sans; font.pixelSize: 11; font.weight: Font.DemiBold
                            elide: Text.ElideRight; Layout.fillWidth: true
                        }
                        Text {
                            text: tile.on ? "In use" : tile.modelData.style
                            color: tile.on ? Cc.theme.accentPrimary : Cc.theme.textMuted
                            font.family: Cc.sans; font.pixelSize: 9
                            elide: Text.ElideRight; Layout.fillWidth: true
                        }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: !page.busy && !tile.on
                        onClicked: page.run(["set", tile.modelData.id], tile.modelData.name + " (" + tile.modelData.style + ") is now Fastfetch's logo.")
                    }
                }
            }
        }
    }

    CcSection {
        title: "Try it"
        hint: page.current ? "In use: " + page.current.name + " (" + page.current.style + ")." : ""
        CcButton {
            text: "Show Fastfetch in a terminal"
            icon: "\u{F018D}"
            onClicked: Quickshell.execDetached(["sh", "-c",
                "cmd='fastfetch; printf \"\\nPress Enter to close \"; read _'; " +
                "if command -v xdg-terminal-exec >/dev/null 2>&1; then exec xdg-terminal-exec sh -c \"$cmd\"; " +
                "elif command -v kitty >/dev/null 2>&1; then exec kitty sh -c \"$cmd\"; " +
                "elif command -v foot >/dev/null 2>&1; then exec foot sh -c \"$cmd\"; fi"])
        }
    }

    CcNote {
        visible: page.status !== ""
        text: page.status
    }
}
