// Manual (Super + F1): a quick, searchable guide for Aequalyn on labwc.
// Self-contained: the labwc documentation lives in `content` below, so this file
// replaces both the shared Manual.qml and its Hyprland-oriented Content.js.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "root:/plugins/kit"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    property string section: "keybindings"

    QtObject {
        id: content
        readonly property var sections: [
            {
                id: "keybindings",
                icon: "\u{F030C}",
                title: "Keybindings",
                body: [
                    ["Apps and shell", [
                        "Super + Return — Open terminal",
                        "Super + E — Open files",
                        "Super + Alt + F — Open Aequalyn file manager",
                        "Super + B — Open browser",
                        "Super + Space — Programs menu",
                        "Super + D — App launcher",
                        "Super + Alt + A — Default apps launcher",
                        "Super + Alt + S — Store",
                        "Super + , — Aequalyn settings (Control Center)",
                        "Super + Alt + K — Keyboard shortcuts (change any key)",
                        "Super + T — Themes picker",
                        "Super + W — Wallpapers picker",
                        "Super + Shift + W — Wallpaper rotation settings",
                        "Super + Ctrl + Space — Next wallpaper",
                        "Super + Shift + C — Idle inhibitor",
                        "Super + Ctrl + Shift + L — Lock screen",
                        "Super + I — Install chooser",
                        "Super + R — Remove chooser",
                        "Super + O / Shift + O — Screens / refresh screens",
                        "Super + Ctrl + B / D / K / G / C / W / M — Quick looks: bar, docks, lock screen, login screen, cursor, widgets, everything",
                        "Super + N — Dismiss notifications",
                        "Super + Shift + N — Do Not Disturb",
                        "Super + Ctrl + N — Notification history",
                        "Super + Ctrl + R — Start/stop recording"
                    ]],
                    ["Windows and scrolling columns", [
                        "Super + Left / Right — Focus previous/next column",
                        "Super + Up / Down — Focus window above/below in the column",
                        "Super + Home / End — First/last column",
                        "Super + Shift + arrows (or Ctrl + Left / Right) — Move the column or window",
                        "Super + [ / ] — Consume or expel a window into the neighbouring column",
                        "Super + - / = — Make the column narrower/wider",
                        "Super + F — Maximize column (press again to restore its tiled width)",
                        "Super + Shift + F — Fullscreen window",
                        "Super + Shift + V — Float / tile window",
                        "Super + Q — Close window",
                        "Super + Ctrl + O — Toggle overview",
                        "Alt + Tab — Window switcher"
                    ]],
                    ["Workspaces", [
                        "Super + 1..9 / 0 — Focus workspace 1..9 / 10",
                        "Super + Shift + 1..9 / 0 — Move the column to that workspace",
                        "Super + Page Up / Down — Previous/next workspace",
                        "Super + mouse wheel up/down — Previous/next workspace",
                        "Super + Shift + Page Up / Down — Move the column to the workspace above/below"
                    ]],
                    ["Screenshots and recording", [
                        "Print — Region screenshot, saved and copied",
                        "Shift + Print — Full screenshot, saved and copied",
                        "Alt + Print — Window screenshot",
                        "Super + Ctrl + S — Region screenshot",
                        "Super + Ctrl + Shift + S — Full screenshot",
                        "Super + Ctrl + R — Toggle screen recording"
                    ]],
                    ["Built-in pack", [
                        "Super + / — Key hints",
                        "Super + Shift + Space — Command palette",
                        "Super + Alt + C — Calculator",
                        "Super + . — Emoji picker",
                        "Super + Alt + N — Quick notes",
                        "Super + Shift + Escape — System monitor",
                        "Super + Alt + T — Timer",
                        "Super + F1 — This manual"
                    ]]
                ]
            },
            {
                id: "aequalyn",
                icon: "\u{F031B}",
                title: "Aequalyn",
                body: [
                    ["What it is", [
                        "Aequalyn is an Arch Linux desktop built around labwc and a QuickShell shell.",
                        "Wallpaper/theme colors, bar, docks, launcher, control center, notifications, lock screen, and system tools are designed to work together."
                    ]],
                    ["Everyday commands", [
                        "aequalyn-update — Update Aequalyn and the shell",
                        "aequalyn-shell-restart — Restart the shell",
                        "aequalyn-theme <image> — Apply wallpaper/theme colors",
                        "aequalyn-wallpaper next — Next wallpaper",
                        "aequalyn-labwc-keys — Regenerate labwc keybinds",
                        "aequalyn-labwc-binds — Edit or restore your own keybinds",
                        "aequalyn-screenshot region-clip — Region screenshot",
                        "aequalyn-record toggle — Start/stop recording",
                        "aequalyn-lock lock — Lock screen"
                    ]],
                    ["Important paths", [
                        "~/.config/quickshell-labwc/ — Live shell config",
                        "~/.config/aequalyn/settings.json — Desktop settings",
                        "~/.config/labwc/rc.xml — labwc config (keybinds, mouse, theme)",
                        "~/.config/labwc/themerc-override — Generated menu/OSD colours",
                        "~/.local/bin/ — User Aequalyn commands",
                        "~/.local/state/aequalyn/ — Per-plugin state and logs",
                        "~/Pictures/Screenshots/ — Screenshots",
                        "~/Videos/ — Screen recordings"
                    ]],
                    ["Control Center", [
                        "Open with Super + , or the settings button.",
                        "Use it for Appearance, Top bar, Docks, Displays, Power, Bluetooth, Plugins, and desktop behavior.",
                        "Plugins can be enabled/disabled from Store > Get > Plugins."
                    ]]
                ]
            },
            {
                id: "labwc",
                icon: "\u{F0722}",
                title: "labwc",
                body: [
                    ["Workspaces and keybinds", [
                        "labwc workspaces are global across all outputs: scroll on the desktop switches the shared workspace.",
                        "Super + 1..9 / 0 — Focus workspace 1..9 / 10",
                        "Super + Page Up / Down — Previous/next workspace",
                        "Super + mouse wheel up/down — Previous/next workspace",
                        "Keybinds live in ~/.config/labwc/rc.xml; regenerate with aequalyn-labwc-apply."
                    ]],
                    ["Windows", [
                        "Super + Q — Close window",
                        "Super + Shift + V — Float / tile window",
                        "Super + Shift + F — Fullscreen window",
                        "Super + Ctrl + O — Toggle overview",
                        "Alt + Tab — Window switcher"
                    ]],
                    ["Config files", [
                        "~/.config/labwc/rc.xml — Main configuration (keybinds, mouse, theme)",
                        "~/.config/labwc/themerc-override — Generated menu/OSD colours",
                        "~/.config/labwc/aequalyn/ — Aequalyn generated files"
                    ]],
                    ["Useful commands", [
                        "wlr-randr — Connected displays",
                        "LabwcService — Workspace list",
                        "ToplevelManager — Open windows",
                        "labwc --reconfigure — Reload config",
                        "aequalyn-labwc-apply — Regenerate Aequalyn binds"
                    ]]
                ]
            },
            {
                id: "quickshell",
                icon: "\u{F0169}",
                title: "Quickshell",
                body: [
                    ["What it is", [
                        "Quickshell draws the whole Aequalyn desktop: the bar, docks, launchers, control center, notifications, lock screen and these panels.",
                        "It is one long-running process (qs), started by the labwc session; each part is a plugin you can turn on or off in Store > Get > Plugins."
                    ]],
                    ["Useful commands", [
                        "aequalyn-shell-restart — Restart the shell after a change",
                        "qs ipc show — Every panel and what it can be asked to do",
                        "qs ipc call manual toggle — Open or close a panel from a key or a script",
                        "qs ipc call aequalyn page keybinds — Open a control center page",
                        "qs log — The shell's log, to see why something did not load"
                    ]],
                    ["Where it lives", [
                        "~/.config/quickshell-labwc/ — The live shell (replaced on every update)",
                        "~/.config/quickshell/plugins/ — One folder per plugin",
                        "~/.config/aequalyn/settings.json — What you chose in the control center",
                        "~/.config/labwc/rc.xml — The keys that call the panels"
                    ]]
                ]
            },
            {
                id: "arch",
                icon: "\u{F303}",
                title: "Arch",
                body: [
                    ["Package management", [
                        "sudo pacman -Syu — Full system upgrade",
                        "sudo pacman -S <pkg> — Install package",
                        "sudo pacman -Rns <pkg> — Remove package and unused deps",
                        "pacman -Ss <term> — Search packages",
                        "pacman -Qi <pkg> — Package info"
                    ]],
                    ["Services and logs", [
                        "systemctl status <service> — Service status",
                        "sudo systemctl enable --now <service> — Enable and start",
                        "journalctl -b — Current boot logs",
                        "journalctl --user -u <unit> — User unit logs",
                        "systemctl --failed — Failed units"
                    ]],
                    ["Maintenance", [
                        "Update regularly and read pacman output carefully.",
                        "Check .pacnew files after updates.",
                        "Keep snapshots/backups before major changes.",
                        "Use aequalyn-update for Aequalyn-managed components."
                    ]]
                ]
            },
            {
                id: "neovim",
                icon: "\u{E6AE}",
                title: "Neovim",
                body: [
                    ["Getting started", [
                        "Install: sudo pacman -S neovim",
                        "Open: nvim . or nvim file.txt",
                        "Config: ~/.config/nvim/"
                    ]],
                    ["Essentials", [
                        "i — Insert mode",
                        "Esc — Normal mode",
                        "v / V — Visual / visual line",
                        ":w — Save",
                        ":q — Quit",
                        ":wq — Save and quit",
                        "/text — Search",
                        "n / N — Next/previous match",
                        "u / Ctrl+r — Undo/redo"
                    ]],
                    ["Movement and editing", [
                        "h j k l — Move",
                        "gg / G — File start/end",
                        "0 / $ — Line start/end",
                        "w / b — Word forward/back",
                        "dd / yy / p — Delete/yank/paste line"
                    ]]
                ]
            },
            {
                id: "bash",
                icon: "\u{F489}",
                title: "Bash",
                body: [
                    ["Common files", [
                        "~/.bashrc — Interactive shell config",
                        "~/.bash_profile — Login shell config",
                        "~/.bash_logout — Logout behavior"
                    ]],
                    ["Everyday commands", [
                        "pwd — Current directory",
                        "ls -la — List files",
                        "cd <dir> — Change directory",
                        "cp -a src dst — Copy preserving attributes",
                        "mv src dst — Move/rename",
                        "rm -i file — Remove with prompt",
                        "grep -R \"text\" . — Recursive search",
                        "find . -name '*.qml' — Find files"
                    ]],
                    ["Good habits", [
                        "Quote paths with spaces.",
                        "Use Ctrl+R for history search.",
                        "Check scripts with bash -n script.sh before running.",
                        "Keep shell customizations small and backed up."
                    ]]
                ]
            },
            {
                id: "tmux",
                icon: "\u{F489}",
                title: "tmux",
                body: [
                    ["Basics", [
                        "Install: sudo pacman -S tmux",
                        "tmux new -s work — New named session",
                        "tmux ls — List sessions",
                        "tmux attach -t work — Attach",
                        "Prefix key: Ctrl+b"
                    ]],
                    ["Common keys", [
                        "Ctrl+b, d — Detach",
                        "Ctrl+b, c — New window",
                        "Ctrl+b, n / p — Next/previous window",
                        "Ctrl+b, % — Split vertically",
                        "Ctrl+b, \" — Split horizontally",
                        "Ctrl+b, arrows — Move between panes",
                        "Ctrl+b, x — Close pane",
                        "Ctrl+b, [ — Scroll/copy mode"
                    ]],
                    ["Config", [
                        "User config: ~/.tmux.conf",
                        "Reload: tmux source-file ~/.tmux.conf"
                    ]]
                ]
            },
            {
                id: "herdr",
                icon: "\u{F0B1B}",
                title: "Herdr",
                body: [
                    ["What it is", [
                        "Herdr is a terminal workspace/runtime for running multiple coding agents in real terminal panes.",
                        "It keeps agent sessions alive in a background service, tracks agent state, and can work across local and SSH machines."
                    ]],
                    ["Core concepts", [
                        "Workspace — Project/task container",
                        "Tab — Layout inside a workspace",
                        "Pane — Real terminal",
                        "Agent — Recognized agent process in a pane",
                        "States — working, blocked, done, idle, unknown"
                    ]],
                    ["Practical use", [
                        "Install using the official Herdr install method for your system.",
                        "Use it when you need persistent agent workspaces alongside your Aequalyn desktop.",
                        "Closing a client usually leaves the underlying service running; closing panes/tabs or stopping the server ends that work."
                    ]]
                ]
            },
            {
                id: "community",
                icon: "\u{F0C0}",
                title: "Community",
                body: [
                    ["Participate", [
                        "Report issues with clear reproduction steps, logs, and expected/actual behavior.",
                        "Contribute focused fixes and test before sharing.",
                        "Share themes, plugins, looks, and workflows through Aequalyn repositories.",
                        "Improve docs when you find gaps or unclear steps."
                    ]],
                    ["Good habits", [
                        "Keep changes minimal and reviewable.",
                        "Protect user settings and data.",
                        "Document migrations or behavior changes.",
                        "Be specific and helpful when answering questions."
                    ]],
                    ["Where to look", [
                        "Aequalyn organization repositories on GitHub",
                        "Issue trackers for bugs and requests",
                        "docs/ for architecture and behavior details",
                        "PLUGINS.md, THEMES.md, and SKILL.md for extension workflows"
                    ]]
                ]
            }
        ]

        function find(id) {
            for (let i = 0; i < sections.length; i++) if (sections[i].id === id) return sections[i]
            return sections[0]
        }
    }

    readonly property var current: content.find(root.section)
    readonly property var sectionItems: content.sections.map(s => ({
        icon: s.icon, title: s.title, sub: "Section", section: s.id
    }))

    function searchItems(q) {
        const needle = String(q || "").trim().toLowerCase()
        const out = []
        for (const s of content.sections) {
            for (const group of s.body) {
                const groupTitle = group[0]
                for (const line of group[1]) {
                    const hay = (s.title + " " + groupTitle + " " + line).toLowerCase()
                    if (needle !== "" && hay.indexOf(needle) < 0) continue
                    out.push({
                        icon: s.icon,
                        title: line,
                        sub: s.title + " › " + groupTitle,
                        section: s.id,
                        line: line
                    })
                }
            }
        }
        return out.slice(0, 80)
    }

    KitPanel {
        id: panel
        theme: root.theme
        name: "manual"
        icon: "\u{F02D}"
        title: "Manual"
        placeholder: "Search keybindings, Aequalyn, labwc, Quickshell, Arch, Neovim..."
        panelWidth: 980
        panelHeight: 680
        emptyText: "No manual entry matches"
        chips: content.sections.map(s => ({ key: s.id, label: s.title }))
        chip: root.section
        countText: panel.query.trim() === "" ? root.current.title : panel.items.length + (panel.items.length === 1 ? " match" : " matches")
        hints: [["↑ ↓", "move"], ["Enter", "open"], ["Tab", "section"], ["Esc", "close"]]
        items: panel.query.trim() === "" ? [] : root.searchItems(panel.query)
        body: panel.query.trim() === "" ? sectionBody : null
        onChipChosen: (key) => { root.section = key; panel.current = 0 }
        onActivated: (item) => {
            if (!item) return
            if (item.section) root.section = item.section
            if (panel.query.trim() !== "") panel.query = ""
        }
        onOpenChanged: if (open) panel.current = 0
    }

    Component {
        id: sectionBody
        RowLayout {
            spacing: 12
            Rectangle {
                Layout.preferredWidth: 230
                Layout.fillHeight: true
                radius: 12
                color: panel.c_surface
                border.width: 1
                border.color: panel.c_border
                ListView {
                    id: sectionList
                    anchors.fill: parent
                    anchors.margins: 8
                    clip: true
                    spacing: 4
                    model: content.sections
                    currentIndex: Math.max(0, content.sections.findIndex(s => s.id === root.section))
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: 40
                        radius: 8
                        color: root.section === modelData.id ? panel.c_selected : (area.containsMouse ? panel.c_hover : "transparent")
                        border.width: root.section === modelData.id ? 1 : 0
                        border.color: panel.c_accent
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10
                            Text { text: Tr.maybe(modelData.icon); color: panel.c_accent; font.family: panel.font; font.pixelSize: 14 }
                            Text { Layout.fillWidth: true; text: Tr.maybe(modelData.title); color: root.section === modelData.id ? panel.c_text : panel.c_text2; font.family: panel.font; font.pixelSize: 12; font.bold: root.section === modelData.id; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8) }
                        }
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.section = modelData.id }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: panel.c_surface
                border.width: 1
                border.color: panel.c_border
                Flickable {
                    id: flick
                    anchors.fill: parent
                    anchors.margins: 16
                    clip: true
                    contentWidth: width
                    contentHeight: contentCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { }
                    ColumnLayout {
                        id: contentCol
                        width: flick.width
                        spacing: 14
                        Text {
                            text: Tr.maybe((root.current.icon || "") + "  " + root.current.title)
                            color: panel.c_accent
                            font.family: panel.font
                            font.pixelSize: 20
                            font.bold: true
                        }
                        Repeater {
                            model: root.current.body || []
                            delegate: ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 6
                                Text {
                                    text: Tr.maybe(modelData[0])
                                    color: panel.c_text
                                    font.family: panel.font
                                    font.pixelSize: 14
                                    font.bold: true
                                }
                                Repeater {
                                    model: modelData[1] || []
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        implicitHeight: lineText.implicitHeight + 14
                                        radius: 8
                                        color: panel.tint(panel.c_bg, 0.45)
                                        border.width: 1
                                        border.color: panel.c_border
                                        Text {
                                            id: lineText
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            text: Tr.maybe(modelData)
                                            textFormat: Text.PlainText
                                            wrapMode: Text.Wrap
                                            color: panel.c_text2
                                            font.family: panel.font
                                            font.pixelSize: 12
                                        }
                                    }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "manual"
        function toggle(): void { panel.toggle() }
        function open(section: string): void { if (section) root.section = section; panel.open = true }
    }

    Component.onCompleted: KitHost.register("manual", root)
    Component.onDestruction: KitHost.unregister("manual", root)
}
