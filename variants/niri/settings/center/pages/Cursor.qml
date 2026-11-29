// Cursor on niri: no pointer-position effects (no trails, halos or shake).
// The XCursor theme and size live in an included cursor.kdl, applied by
// aequalyn-niri-cursor and usable by every X11 and Wayland app.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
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
    property var themes: []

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

    Process {
        id: scanProc
        running: false
        command: ["sh", "-c", "find \"$HOME/.local/share/icons\" \"$HOME/.icons\" /usr/local/share/icons /usr/share/icons -mindepth 2 -maxdepth 2 \\( -name cursors -o -name manifest.hl -o -name manifest.toml \\) -printf '%h\\n' 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}
                const out = []
                for (const raw of text.split("\n")) {
                    const line = raw.trim().replace(/\/+$/, "")
                    if (line === "") continue
                    const name = line.split("/").pop()
                    if (name === "" || name === "default") continue
                    if (/^plume-[a-z]$/.test(name)) continue
                    if (!/^[A-Za-z0-9][A-Za-z0-9._+ -]{0,63}$/.test(name)) continue
                    if (seen[name]) continue
                    seen[name] = true
                    out.push(name)
                }
                out.sort((a, b) => a.toLowerCase() < b.toLowerCase() ? -1 : 1)
                page.themes = out
            }
        }
    }

    Component.onCompleted: scanProc.running = true

    function apply(): void {
        applyProc.command = ["aequalyn-niri-cursor", "apply", page.theme, String(page.size)];
        applyProc.running = true;
    }

    CcNote {
        text: "Trails, halos and pointer finding need a cursor-position protocol niri does not expose."
    }
    property bool themeOpen: false
    function filterThemes(q) {
        const query = String(q || "").trim().toLowerCase()
        const out = []
        for (const t of page.themes) {
            if (query === "" || String(t).toLowerCase().indexOf(query) >= 0) out.push(t)
        }
        return out
    }

    CcSection {
        title: "XCursor"
        hint: "Written to ~/.config/niri/aequalyn/cursor.kdl; niri reloads it on change."
        // dropdown theme selector
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 34
                radius: 6
                color: Cc.alpha(Cc.theme.textPrimary, 0.05)
                border.width: 1
                border.color: Cc.alpha(Cc.theme.textPrimary, page.themeOpen ? 0.28 : 0.08)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8
                    Text {
                        Layout.fillWidth: true
                        text: page.theme
                        color: Cc.theme.textPrimary
                        font.family: Cc.sans
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                    Text {
                        text: page.themeOpen ? "\u25B2" : "\u25BC"
                        color: Cc.theme.textSecondary
                        font.family: Cc.sans
                        font.pixelSize: 10
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.themeOpen = !page.themeOpen
                }
            }
            Rectangle {
                visible: page.themeOpen
                Layout.fillWidth: true
                implicitHeight: Math.min(260, themeList.contentHeight + themeFilter.implicitHeight + 16)
                radius: 8
                color: Cc.alpha(Cc.theme.textPrimary, 0.03)
                border.width: 1
                border.color: Cc.alpha(Cc.theme.textPrimary, 0.08)
                clip: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 6
                    CcField {
                        id: themeFilter
                        Layout.fillWidth: true
                        placeholder: "Search installed cursor themes..."
                    }
                    ListView {
                        id: themeList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: page.filterThemes(themeFilter.text)
                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 30
                            radius: 4
                            color: String(modelData) === page.theme
                                ? Cc.alpha(Cc.theme.accentPrimary, 0.16)
                                : (ma.containsMouse ? Cc.theme.bgHover : "transparent")
                            border.width: String(modelData) === page.theme ? 1 : 0
                            border.color: Cc.theme.accentPrimary
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData
                                color: String(modelData) === page.theme ? Cc.theme.textPrimary : Cc.theme.textSecondary
                                font.family: Cc.sans
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    page.theme = modelData
                                    page.themeOpen = false
                                }
                            }
                        }
                        ScrollBar.vertical: ScrollBar { }
                    }
                }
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
        CcRow {
            icon: "\u{F01C0}"
            title: "Custom theme name"
            sub: page.theme
            CcField {
                Layout.fillWidth: true
                placeholder: "Cursor theme"
                text: page.theme
                onTextChanged: page.theme = text
            }
        }
    }
    actions: [
        CcButton {
            text: "Apply cursor"
            icon: "\u{F0E09}"
            primary: true
            onClicked: page.apply()
        },
        CcButton {
            text: "Rescan themes"
            icon: "\u{F02E6}"
            onClicked: scanProc.running = true
        }
    ]
}