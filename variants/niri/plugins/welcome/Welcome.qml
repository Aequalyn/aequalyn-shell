// Welcome: the first thing a new user sees, laid out like the installer (its header, its
// steps along the foot, Back and Next): what Aequalyn is and how to get at home in it fast,
// a page at a time, each with buttons that open what it is about.
//
// It opens at the first login, and at every login while "Show at login" is ticked (kept in
// ~/.local/state/aequalyn/welcome: "always", or "done"); any time with `qs ipc call welcome
// open` (Super + Alt + H). Escape or the cross closes it.
import "root:/style"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/settings"
import "root:/style/backdrop"
import "root:/plugins/compositor"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    property bool open: false
    property int step: 0

    readonly property color c_bg: theme ? theme.bgBase : "#121515"
    readonly property color c_card: theme ? theme.bgSurface : "#1a1f1f"
    readonly property color c_hover: theme ? theme.bgHover : "#202727"
    readonly property color c_selected: theme ? theme.bgSelected : "#26383a"
    readonly property color c_border: theme ? theme.bgBorder : "#2f3a3a"
    readonly property color c_text: theme ? theme.textPrimary : "#dde5e3"
    readonly property color c_sub: theme ? theme.textSecondary : "#b2bfbc"
    readonly property color c_muted: theme ? theme.textMuted : "#6c7a78"
    readonly property color c_accent: theme ? theme.accentPrimary : "#4fc1b0"
    readonly property string mono: AequalynSettings.monoFont || "JetBrainsMono Nerd Font"
    readonly property string stateFile: Quickshell.env("HOME") + "/.local/state/aequalyn/welcome"
    property bool showAtLogin: false

    // [title, what it is about (the step strip), the sections: [heading, hint, rows of [keys, what]],
    //  the buttons: [label, command]]
    readonly property var pages: [
        { title: "Welcome", about: "What Aequalyn is",
          sections: [
            ["This is Aequalyn", "Arch Linux with niri and a desktop of its own, coloured from your wallpaper.", [
                ["Super", "is the key for nearly everything: hold it and press a letter"],
                ["Super + Space", "opens the apps"],
                ["Super + Return", "opens a terminal"],
                ["Super + ,", "opens the Control Center, where every setting is"]]],
            ["A few minutes here", "Each page shows one part of the desktop, with buttons that open it. Next and Back, or the steps below, move between them.", []]],
          buttons: [["Open the apps", ["qs", "ipc", "call", "programs", "toggle"]],
                    ["Open the Control Center", ["qs", "ipc", "call", "aequalyn", "settings"]]] },
        { title: "Windows", about: "Keys, layouts, workspaces",
          sections: [
            ["Windows", "Windows open in columns on a strip that scrolls sideways; niri places them for you.", [
                ["Super + Q", "closes the window"],
                ["Super + F  /  Shift + F", "fills the screen's width, or full screen"],
                ["Super + Shift + V", "floats it, or tiles it again"],
                ["Super + ←  /  →", "the column to the left or the right"],
                ["Super + -  /  =", "narrows or widens the column"]]],
            ["Workspaces", "Stacked up and down on each screen, numbered in the bar.", [
                ["Super + 1 … 0", "goes to a workspace"],
                ["Super + Shift + 1 … 0", "moves the column there"],
                ["Super + Page Up  /  Down", "the workspace above or below"],
                ["Super + /", "shows every key"]]]],
          buttons: [["Every key", ["qs", "ipc", "call", "keyHints", "toggle"]],
                    ["Keyboard shortcuts", ["qs", "ipc", "call", "aequalyn", "page", "keybinds"]]] },
        { title: "Your look", about: "Themes, wallpapers, bar",
          sections: [
            ["Themes and wallpapers", "A wallpaper colours everything after it, or a theme keeps its own colours.", [
                ["Super + W", "the wallpapers: stills and live ones"],
                ["Super + T", "the themes"],
                ["Super + Ctrl + Space", "the next wallpaper"],
                ["Super + Shift + W", "changes the wallpaper over time"]]],
            ["The bar, the docks, the rest", "Each has looks to pick from, seen live as you go.", [
                ["Super + Ctrl + B", "the bar's looks"],
                ["Super + Ctrl + D", "the docks"],
                ["Super + Ctrl + K", "the lock screen"],
                ["Super + Ctrl + M", "all of them at once"]]]],
          buttons: [["Wallpapers", ["qs", "ipc", "call", "atelier", "open", "wallpapers"]],
                    ["Themes", ["qs", "ipc", "call", "atelier", "open", "themes"]],
                    ["Bar looks", ["qs", "ipc", "call", "quickLooks", "bar"]]] },
        { title: "Apps", about: "Find, install, set defaults",
          sections: [
            ["Finding and opening", "", [
                ["Super + Space", "the apps, by name"],
                ["Super + D", "the launcher"],
                ["Super + E", "files"],
                ["Super + B", "the browser"]]],
            ["Installing", "Apps, plugins and themes come from the Store; packages from Arch and the AUR from the install menu.", [
                ["Super + Alt + S", "the Store"],
                ["Super + I", "install a package"],
                ["Super + R", "remove one"],
                ["Super + Alt + A", "the default apps (browser, files, player …)"]]]],
          buttons: [["Store", ["qs", "ipc", "call", "store", "open"]],
                    ["Install a package", ["qs", "ipc", "call", "installMenu", "toggle"]],
                    ["Default apps", ["qs", "ipc", "call", "defaults", "toggle"]]] },
        { title: "Tools", about: "Screenshots, clipboard, more",
          sections: [
            ["Every day", "", [
                ["Print", "a screenshot with niri's own picker, saved and copied"],
                ["Shift + Print", "the whole screen"],
                ["Super + Shift + R", "records the screen; again to stop"],
                ["Super + C  /  Super + V", "copy and paste, in any app (a terminal too)"],
                ["Super + Ctrl + V", "the clipboard's history"]]],
            ["At hand", "", [
                ["Super + .", "emoji"],
                ["Super + Alt + C", "a calculator"],
                ["Super + Shift + P", "picks a colour off the screen"],
                ["Super + Alt + N", "notes"],
                ["Super + Shift + Escape", "what runs, and what it uses"]]]],
          buttons: [["Clipboard", ["qs", "ipc", "call", "clipscape", "picker"]],
                    ["Emoji", ["qs", "ipc", "call", "emoji", "toggle"]],
                    ["Calculator", ["qs", "ipc", "call", "calculator", "toggle"]]] },
        { title: "Gaming", about: "A console at the login screen",
          sections: [
            ["Aequalyn Gaming", "Pick it at the login screen: a full-screen console for a controller, in place of the desktop.", [
                ["Games", "Steam's, Lutris's, Heroic's, Minecraft's instances, and the apps filed as games"],
                ["Launchers", "Steam, Lutris, Heroic, Sober, the Minecraft launchers and the emulators"],
                ["Applications", "up to 30 apps of your own: music, a password manager, a browser"],
                ["Guide / PS / Xbox", "brings the console back over a game"]]],
            ["Emulators", "A ROM in a folder named after its system plays in the emulator installed for it.", [
                ["~/Games/ROMs/psp", "PPSSPP"],
                ["~/Games/ROMs/ps2", "PCSX2"],
                ["~/Games/ROMs/ps1", "DuckStation"],
                ["~/Games/ROMs/gc, wii", "Dolphin"]]]],
          buttons: [["Get games from the Store", ["qs", "ipc", "call", "store", "open"]]] },
        { title: "Help", about: "Updates, the manual, people",
          sections: [
            ["Keeping it up to date", "Updates bring the newest Aequalyn and Arch packages; your settings stay as they are.", [
                ["Control Center → Updates", "what is new, and the button to update"],
                ["aequalyn-update", "the same, in a terminal"]]],
            ["When you are stuck", "", [
                ["Super + F1", "the manual: searchable, for Aequalyn, niri and Arch"],
                ["Super + /", "every key"],
                ["Super + Alt + H", "this welcome, again"]]]],
          buttons: [["Manual", ["qs", "ipc", "call", "manual", "toggle"]],
                    ["Updates", ["qs", "ipc", "call", "aequalyn", "page", "updates"]],
                    ["Community", ["xdg-open", "https://discord.gg/VwfceB5JbZ"]]] }
    ]

    function show() { root.step = 0; root.open = true }
    function close() {
        root.open = false
        // once seen, it does not come back at login unless asked to
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s\n" "$2" > "$1"',
                                 "sh", root.stateFile, root.showAtLogin ? "always" : "done"])
    }
    function run(cmd) {
        // what it opens comes over the desktop: this steps aside for it
        root.open = false
        Quickshell.execDetached(cmd)
    }

    // at login: the first one (no word kept yet), or every one when asked to
    Process {
        running: true
        command: ["sh", "-c", 'cat "$1" 2>/dev/null || echo first', "sh", root.stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                const w = String(text || "").trim()
                root.showAtLogin = w === "always"
                if (w === "first" || w === "always") firstShow.start()
            }
        }
    }
    Timer { id: firstShow; interval: 2500; onTriggered: root.show() }

    IpcHandler {
        target: "welcome"
        function open(): void { root.show() }
        function toggle(): void { if (root.open) root.close(); else root.show() }
        function close(): void { root.close() }
    }

    PanelWindow {
        id: win
        visible: veil.shown
        screen: Quickshell.screens.find(s => s.name === NiriService.focusedMonitor) || Quickshell.screens[0] || null
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: veil.layerName("welcome")
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: veil.open && !AequalynSettings.askingRoot ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        onVisibleChanged: if (visible) frame.forceActiveFocus()

        // the desktop behind it as every central panel has it (Control Center → Backdrop)
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
            Backdrop {
                id: veil
                open: root.open
                screen: win.screen
                theme: root.theme
                tintAlpha: root.theme ? root.theme.bgOverlay.a : 0.55
            }
        }

        // the frame's body, painted as the bar and the docks are (ends, surface, lines,
        // ornaments, shadow), beside it so the frame's clip never cuts its shadow
        PanelBody {
            anchors.fill: frame
            anchors.topMargin: -glow
            anchors.bottomMargin: -glow
            anchors.leftMargin: -glow - reach
            anchors.rightMargin: -glow - reach
            look: frame.panelLook
            theme: root.theme
            visible: frame.visible
            opacity: frame.opacity
            scale: frame.scale
        }
        Rectangle {
            id: frame
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 1336)
            height: Math.min(parent.height - 48, 752)
            // its look (Atelier -> Panels): the "welcome" family, or what all panels share
            readonly property var panelLook: AequalynSettings.panelStyle("welcome")
            radius: panelLook.radius
            color: "transparent"
            border.width: 0
            clip: true
            focus: true
            opacity: veil.progress
            scale: 0.97 + 0.03 * veil.progress
            readonly property bool short: height < 740
            MouseArea { anchors.fill: parent }   // a click inside does not close it
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Escape) { root.close(); e.accepted = true }
                else if (e.key === Qt.Key_Right || e.key === Qt.Key_PageDown) { root.step = Math.min(root.pages.length - 1, root.step + 1); e.accepted = true }
                else if (e.key === Qt.Key_Left || e.key === Qt.Key_PageUp) { root.step = Math.max(0, root.step - 1); e.accepted = true }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // the header: the word mark, "Welcome", the page's title, n / 7, the cross
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 64
                    Layout.leftMargin: 24
                    Layout.rightMargin: 20
                    spacing: 16
                    Image {
                        source: Qt.resolvedUrl("../../assets/aequalyn-wordmark.svg")
                        sourceSize.height: 26
                        Layout.preferredHeight: 26
                        Layout.preferredWidth: 26 * 4.6
                        fillMode: Image.PreserveAspectFit
                    }
                    Text { text: Tr.maybe("Welcome"); color: root.c_accent; font.family: root.mono; font.pixelSize: 18 }
                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 34; color: root.c_border }
                    Column {
                        Layout.fillWidth: true
                        Text { text: Tr.maybe(root.pages[root.step].title); color: root.c_text; font.family: root.mono; font.pixelSize: 20 }
                        Text { text: Tr.maybe(root.pages[root.step].about); color: root.c_muted; font.family: root.mono; font.pixelSize: 12 }
                    }
                    Text { text: Tr.maybe((root.step + 1) + " / " + root.pages.length); color: root.c_muted; font.family: root.mono; font.pixelSize: 14 }
                    Text {
                        text: Tr.maybe("✕"); color: closeArea.containsMouse ? root.c_text : root.c_muted
                        font.pixelSize: 16; Layout.leftMargin: 16
                        MouseArea { id: closeArea; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; onClicked: root.close() }
                    }
                }
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: root.c_border }

                // the page: its sections side by side, its buttons under them
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 22
                    spacing: 18
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 22
                        Repeater {
                            model: root.pages[root.step].sections
                            delegate: ColumnLayout {
                                id: sec
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 1
                                spacing: 8
                                Text { text: Tr.maybe(sec.modelData[0]); color: root.c_text; font.family: root.mono; font.pixelSize: 15 }
                                Text {
                                    visible: sec.modelData[1] !== ""
                                    Layout.fillWidth: true
                                    text: Tr.maybe(sec.modelData[1]); color: root.c_muted; wrapMode: Text.Wrap
                                    font.family: root.mono; font.pixelSize: 12
                                }
                                Rectangle {
                                    visible: sec.modelData[2].length > 0
                                    Layout.fillWidth: true
                                    Layout.topMargin: 4
                                    implicitHeight: rows.implicitHeight + 2
                                    radius: 12
                                    color: root.c_card
                                    border.width: 1
                                    border.color: root.c_border
                                    Column {
                                        id: rows
                                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
                                        Repeater {
                                            model: sec.modelData[2]
                                            delegate: Item {
                                                id: kv
                                                required property var modelData
                                                required property int index
                                                width: rows.width
                                                height: Math.max(46, what.implicitHeight + 22)
                                                Rectangle {
                                                    visible: kv.index > 0
                                                    anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 14 }
                                                    height: 1; color: root.c_border
                                                }
                                                Rectangle {
                                                    id: keyBox
                                                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                                                    width: Math.min(keyText.implicitWidth + 20, parent.width * 0.45)
                                                    height: 28; radius: 7
                                                    color: root.c_selected
                                                    Text {
                                                        id: keyText
                                                        anchors.centerIn: parent
                                                        width: Math.min(implicitWidth, parent.width - 12)
                                                        elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                                                        text: Tr.maybe(kv.modelData[0]); color: root.c_text
                                                        font.family: root.mono; font.pixelSize: 12
                                                    }
                                                }
                                                Text {
                                                    id: what
                                                    anchors { left: keyBox.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                                    text: Tr.maybe(kv.modelData[1]); color: root.c_sub; wrapMode: Text.Wrap
                                                    font.family: root.mono; font.pixelSize: 13
                                                }
                                            }
                                        }
                                    }
                                }
                                Item { Layout.fillHeight: true }
                            }
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 10
                        Repeater {
                            model: root.pages[root.step].buttons
                            delegate: Rectangle {
                                id: tryBtn
                                required property var modelData
                                width: tryText.implicitWidth + 32; height: 38; radius: 9
                                color: tryArea.containsMouse ? root.c_hover : "transparent"
                                border.width: 1; border.color: root.c_border
                                Text { id: tryText; anchors.centerIn: parent; text: Tr.maybe(tryBtn.modelData[0]); color: root.c_text
                                       font.family: root.mono; font.pixelSize: 13 }
                                MouseArea { id: tryArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: root.run(tryBtn.modelData[1]) }
                            }
                        }
                    }
                }

                // the steps, as the installer has them
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: root.c_border }
                Rectangle {
                    Layout.fillWidth: true
                    // a short screen (768 high) keeps the steps to their names, so Back and Next fit
                    Layout.preferredHeight: frame.short ? 62 : 116
                    color: Qt.rgba(root.c_card.r, root.c_card.g, root.c_card.b, 0.5)
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: frame.short ? 10 : 18
                        spacing: 8
                        Repeater {
                            model: root.pages
                            delegate: Rectangle {
                                id: stepItem
                                required property var modelData
                                required property int index
                                readonly property bool on: root.step === index
                                readonly property bool done: index < root.step
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 10
                                color: on ? root.c_selected : (stepArea.containsMouse ? root.c_hover : "transparent")
                                border.width: on ? 1 : 0
                                border.color: root.c_accent
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 10
                                    Rectangle {
                                        Layout.preferredWidth: 22; Layout.preferredHeight: 22; radius: 11
                                        color: stepItem.done || stepItem.on ? root.c_accent : "transparent"
                                        border.width: stepItem.done || stepItem.on ? 0 : 1
                                        border.color: root.c_muted
                                        Text { anchors.centerIn: parent; text: Tr.maybe(stepItem.done ? "✓" : (stepItem.index + 1))
                                               color: stepItem.done || stepItem.on ? root.c_bg : root.c_muted
                                               font.family: root.mono; font.pixelSize: 11; font.weight: Font.DemiBold }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        Text { Layout.fillWidth: true; text: Tr.maybe(stepItem.modelData.title); elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                                               color: stepItem.on ? root.c_text : root.c_sub; font.family: root.mono; font.pixelSize: 13 }
                                        Text { Layout.fillWidth: true; visible: !frame.short
                                               text: Tr.maybe(stepItem.modelData.about); wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                                               color: root.c_muted; font.family: root.mono; font.pixelSize: 10 }
                                    }
                                }
                                MouseArea { id: stepArea; anchors.fill: parent; hoverEnabled: true; onClicked: root.step = stepItem.index }
                            }
                        }
                    }
                }
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: root.c_border }

                // Back, Show at login, Next (Start on the last page)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 72
                    Layout.leftMargin: 20
                    Layout.rightMargin: 20
                    spacing: 16
                    Rectangle {
                        Layout.preferredWidth: 88; Layout.preferredHeight: 50; radius: 10
                        opacity: root.step > 0 ? 1 : 0.4
                        color: backArea.containsMouse && root.step > 0 ? root.c_hover : "transparent"
                        border.width: 1; border.color: root.c_border
                        Text { anchors.centerIn: parent; text: Tr.maybe("Back"); color: root.c_text; font.family: root.mono; font.pixelSize: 16 }
                        MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; onClicked: root.step = Math.max(0, root.step - 1) }
                    }
                    Item { Layout.fillWidth: true }
                    // the box and its words, one click target (beside the Row, not in it: a
                    // child of a Row sized to the Row grows it without end)
                    Item {
                        implicitWidth: loginRow.implicitWidth
                        implicitHeight: loginRow.implicitHeight
                        Row {
                            id: loginRow
                            spacing: 10
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20; height: 20; radius: 5
                                color: root.showAtLogin ? root.c_accent : "transparent"
                                border.width: root.showAtLogin ? 0 : 1; border.color: root.c_muted
                                Text { anchors.centerIn: parent; visible: root.showAtLogin; text: Tr.maybe("\u2713"); color: root.c_bg; font.pixelSize: 12 }
                            }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: Tr.maybe("Show at login"); color: root.c_sub
                                   font.family: root.mono; font.pixelSize: 13 }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.showAtLogin = !root.showAtLogin }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        Layout.preferredWidth: 170; Layout.preferredHeight: 50; radius: 10
                        color: nextArea.containsMouse ? Qt.lighter(root.c_accent, 1.1) : root.c_accent
                        Text { anchors.centerIn: parent; text: Tr.maybe(root.step < root.pages.length - 1 ? "Next" : "Start")
                               color: root.c_bg; font.family: root.mono; font.pixelSize: 17; font.weight: Font.DemiBold }
                        MouseArea { id: nextArea; anchors.fill: parent; hoverEnabled: true
                                    onClicked: root.step < root.pages.length - 1 ? root.step++ : root.close() }
                    }
                }
            }
        }
    }
}
