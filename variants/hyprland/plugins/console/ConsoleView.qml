// What the console shows (Console.qml puts it on the screen and does what it asks). Plain
// QtQuick: the games, the launchers, the two slots and the settings, in tabs, for the keys aequalyn-pad
// types (arrows, Enter, Escape, x, Page Up / Down) and for a mouse.
import QtQuick
import QtQuick.Layouts
import QtMultimedia

FocusScope {
    id: view

    property int tab: 0               // 0 games, 1 launchers, 2 playing, 3 settings
    property var games: []            // { id, name, source, art, icon }
    // the games apart from the launchers (Sober, Minecraft's, Lutris, ...): each has its tab
    readonly property var gamesOnly: view.games.filter(g => g.source !== "Launcher")
    readonly property var launchers: view.games.filter(g => g.source === "Launcher")
    readonly property var covers: view.tab === 1 ? view.launchers : view.gamesOnly   // what the grid shows
    property var slots: ({})          // "1" / "2" -> { name, ... }
    property var settings: []         // { icon, name, about }
    property string message: ""
    property string clock: ""
    property url wallpaper: ""
    property url video: ""            // a live wallpaper: played behind the console, muted
    property bool live: false         // the console is on screen: play it (paused otherwise)
    property url mark: Qt.resolvedUrl("../../assets/ae-mark.svg")
    property var iconFor: function (name) { return "" }

    property color c_bg: "#0e1718"
    property color c_surface: "#141f22"
    property color c_text: "#e0e1e5"
    property color c_muted: "#6c7274"
    property color c_accent: "#4fc1b0"
    property string font: "Inter"

    readonly property int playing: Object.keys(view.slots).length
    property bool pad: true           // the controller is in use (else a keyboard and a mouse)
    property string joystick: "pc"   // the controller in use, as the pad names it: ps, xbox, pc

    // a key pressed here (the host works out whether it came from the controller), the mouse moved
    signal keyed()
    signal pointed()

    signal play(var game)
    signal showSlot(string slot)
    signal closeSlot(string slot)
    signal openSetting(var setting)
    signal back()

    // the list of the tab shown, its item at `index` chosen
    function choose(index) {
        const list = [grid, grid, slotList, settingsList][view.tab]
        list.forceActiveFocus()
        list.currentIndex = index
    }

    focus: true
    Keys.onPressed: (e) => {
        view.keyed()
        if (e.key === Qt.Key_PageDown || e.key === Qt.Key_Tab) { view.tab = (view.tab + 1) % 4; e.accepted = true }
        else if (e.key === Qt.Key_PageUp || e.key === Qt.Key_Backtab) { view.tab = (view.tab + 3) % 4; e.accepted = true }
        else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Backspace) { view.back(); e.accepted = true }
    }

    Rectangle { anchors.fill: parent; color: view.c_bg }
    MouseArea {   // a mouse that moves: its user has one (clicks go through to what is under it)
        anchors.fill: parent
        z: 10
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        // Qt Quick also sends a hover while things move under a mouse at rest: only a mouse
        // that has really moved counts
        property real lastX: -1
        property real lastY: -1
        onPositionChanged: (m) => {
            const moved = lastX >= 0 && (Math.abs(m.x - lastX) > 3 || Math.abs(m.y - lastY) > 3)
            lastX = m.x; lastY = m.y
            if (moved) view.pointed()
        }
    }
    // the wallpaper, dimmed: a live one moves, with its still frame until (or if never) it plays
    readonly property bool videoUp: view.video != "" && wallVideo.hasVideo
                                    && wallVideo.playbackState !== MediaPlayer.StoppedState
    Image {
        anchors.fill: parent
        source: view.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        opacity: 0.4
        visible: !view.videoUp
    }
    MediaPlayer {
        id: wallVideo
        source: view.video
        loops: MediaPlayer.Infinite
        videoOutput: wallOut
        // no audioOutput: a wallpaper makes no sound
        function follow() {
            if (view.video == "") stop()
            else if (view.live) play()
            else if (playbackState === MediaPlayer.PlayingState) pause()   // a game has the screen
        }
        onSourceChanged: follow()
        onErrorOccurred: (error, errorString) => console.warn("gaming console: live wallpaper:", errorString)
    }
    Connections { target: view; function onLiveChanged() { wallVideo.follow() } }
    Component.onCompleted: wallVideo.follow()
    VideoOutput {
        id: wallOut
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        opacity: 0.4
        visible: view.videoUp
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(view.c_bg.r, view.c_bg.g, view.c_bg.b, 0.5) }
            GradientStop { position: 1; color: Qt.rgba(view.c_bg.r, view.c_bg.g, view.c_bg.b, 0.93) }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.max(32, view.width * 0.04)
        spacing: 28

        // the mark, the tabs and the time
        RowLayout {
            Layout.fillWidth: true
            spacing: 30
            Image {
                source: view.mark
                sourceSize.height: 44
                Layout.preferredHeight: 44
                Layout.preferredWidth: 44 * 1.6
                fillMode: Image.PreserveAspectFit
            }
            Repeater {
                model: ["Games", "Launchers", "Playing", "Settings"]
                delegate: Item {
                    id: tabItem
                    required property int index
                    required property string modelData
                    implicitWidth: tabCol.implicitWidth
                    implicitHeight: tabCol.implicitHeight
                    Column {
                        id: tabCol
                        spacing: 6
                        Text {
                            text: tabItem.modelData + (tabItem.index === 2 && view.playing ? "  " + view.playing : "")
                            color: view.tab === tabItem.index ? view.c_text : view.c_muted
                            font.family: view.font
                            font.pixelSize: 24
                            font.weight: view.tab === tabItem.index ? Font.DemiBold : Font.Normal
                        }
                        Rectangle {
                            width: parent.width; height: 3; radius: 2
                            color: view.c_accent
                            opacity: view.tab === tabItem.index ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: view.tab = tabItem.index }
                }
            }
            Item { Layout.fillWidth: true }
            Text { text: view.clock; color: view.c_text; font.family: view.font; font.pixelSize: 24 }
        }

        // the page of the tab
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // games, or launchers: a grid of covers
            GridView {
                id: grid
                anchors.fill: parent
                visible: view.tab <= 1
                focus: view.tab <= 1
                clip: true
                model: view.covers
                cellWidth: Math.floor(width / Math.max(3, Math.floor(width / 230)))
                cellHeight: Math.floor((cellWidth - 24) * 1.5) + 52
                highlightMoveDuration: 120
                Keys.onPressed: (e) => { view.keyed(); e.accepted = false }
                Keys.onReturnPressed: view.play(view.covers[currentIndex])
                Keys.onEnterPressed: view.play(view.covers[currentIndex])
                delegate: Item {
                    id: tile
                    required property int index
                    required property var modelData
                    readonly property bool current: GridView.isCurrentItem && grid.activeFocus
                    width: grid.cellWidth
                    height: grid.cellHeight
                    Rectangle {
                        id: cover
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                        height: Math.floor((grid.cellWidth - 24) * 1.5)
                        radius: 12
                        color: view.c_surface
                        clip: true
                        scale: tile.current ? 1.05 : 1
                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Image {
                            anchors.fill: parent
                            visible: !!tile.modelData.art
                            source: tile.modelData.art ? "file://" + tile.modelData.art : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        Image {
                            anchors.centerIn: parent
                            visible: !tile.modelData.art
                            width: parent.width * 0.45; height: width
                            source: tile.modelData.icon ? view.iconFor(tile.modelData.icon) : ""
                            sourceSize.width: 256; sourceSize.height: 256
                            fillMode: Image.PreserveAspectFit
                        }
                        Text {   // no cover and no icon: the name, large
                            anchors.fill: parent
                            anchors.margins: 14
                            visible: !tile.modelData.art && !tile.modelData.icon
                            text: tile.modelData.name
                            color: view.c_muted
                            font.family: view.font
                            font.pixelSize: 20
                            wrapMode: Text.Wrap
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        Rectangle {   // the ring of the one chosen
                            anchors.fill: parent
                            radius: parent.radius
                            color: "transparent"
                            border.width: tile.current ? 3 : 0
                            border.color: view.c_accent
                        }
                    }
                    Text {
                        anchors { left: cover.left; right: cover.right; top: cover.bottom; topMargin: 10 }
                        text: tile.modelData.name
                        color: tile.current ? view.c_text : view.c_muted
                        font.family: view.font
                        font.pixelSize: 15
                        font.weight: tile.current ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { grid.currentIndex = tile.index; view.play(tile.modelData) }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: grid.count === 0
                    width: parent.width * 0.6
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: view.tab === 1
                          ? "No launchers yet. Launchers like Sober (Roblox), Minecraft's, Lutris and Heroic show here: install one from the Store (Settings, then Store)."
                          : "No games yet. The games of Steam, Lutris, Heroic and Prism Launcher, Minecraft's instances, and every app filed as a game show here: install one, or games from the Store (Settings, then Store). Launchers have their own tab."
                    color: view.c_muted
                    font.family: view.font
                    font.pixelSize: 18
                }
            }

            // playing: the two slots
            ListView {
                id: slotList
                anchors.fill: parent
                visible: view.tab === 2
                focus: view.tab === 2
                spacing: 14
                model: ["1", "2"]
                Keys.onReturnPressed: if (view.slots[model[currentIndex]]) view.showSlot(model[currentIndex])
                Keys.onPressed: (e) => {
                    view.keyed()
                    if (e.key === Qt.Key_X && view.slots[model[currentIndex]]) { view.closeSlot(model[currentIndex]); e.accepted = true }
                }
                delegate: Rectangle {
                    id: row
                    required property int index
                    required property string modelData
                    readonly property var game: view.slots[modelData] || null
                    readonly property bool current: ListView.isCurrentItem && slotList.activeFocus
                    width: Math.min(slotList.width, 900)
                    height: 104
                    radius: 14
                    color: Qt.rgba(view.c_surface.r, view.c_surface.g, view.c_surface.b, 0.88)
                    border.width: current ? 3 : 0
                    border.color: view.c_accent
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 24
                        spacing: 24
                        Text { text: row.modelData; color: view.c_accent; font.family: view.font; font.pixelSize: 36; font.weight: Font.DemiBold }
                        Column {
                            Layout.fillWidth: true
                            spacing: 4
                            Text { text: row.game ? row.game.name : "Free"; color: row.game ? view.c_text : view.c_muted
                                   font.family: view.font; font.pixelSize: 22 }
                            Text { text: row.game ? "A  show it      X  close it" : "Start a game from Games or Launchers: it plays here"
                                   color: view.c_muted; font.family: view.font; font.pixelSize: 14 }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { slotList.currentIndex = row.index; if (row.game) view.showSlot(row.modelData) } }
                }
            }

            // settings
            ListView {
                id: settingsList
                anchors.fill: parent
                visible: view.tab === 3
                focus: view.tab === 3
                clip: true
                spacing: 10
                model: view.settings
                Keys.onPressed: (e) => { view.keyed(); e.accepted = false }
                Keys.onReturnPressed: view.openSetting(view.settings[currentIndex])
                delegate: Rectangle {
                    id: srow
                    required property int index
                    required property var modelData
                    readonly property bool current: ListView.isCurrentItem && settingsList.activeFocus
                    width: Math.min(settingsList.width, 760)
                    height: 72
                    radius: 12
                    color: current ? Qt.rgba(view.c_accent.r, view.c_accent.g, view.c_accent.b, 0.18)
                                   : Qt.rgba(view.c_surface.r, view.c_surface.g, view.c_surface.b, 0.88)
                    border.width: current ? 2 : 0
                    border.color: view.c_accent
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 22; anchors.rightMargin: 22
                        spacing: 18
                        Text { text: srow.modelData.icon; color: view.c_accent; font.pixelSize: 26; font.family: "Symbols Nerd Font"
                               Layout.preferredWidth: 32; horizontalAlignment: Text.AlignHCenter }
                        Column {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: srow.modelData.name; color: view.c_text; font.family: view.font; font.pixelSize: 19 }
                            Text { visible: !!srow.modelData.about; text: srow.modelData.about || ""; color: view.c_muted
                                   font.family: view.font; font.pixelSize: 13 }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { settingsList.currentIndex = srow.index; view.openSetting(srow.modelData) } }
                }
            }
        }

        // what the buttons do here, and a word when something could not be done. The hints sit
        // in a plain Row: they change with what is in use, and a layout rebuilt mid-pass crashes Qt
        RowLayout {
            Layout.fillWidth: true
            spacing: 26
            Row {
            spacing: 26
            Repeater {
                model: view.pad
                    ? (view.joystick === "ps"
                        ? [["✕", "Select"], ["○", view.playing ? "Back to the game" : "Back"], ["▚", "Close a game"],
                           ["L1  R1", "Tabs"], ["△", "Keyboard"], ["PS", "Console"]]
                        : [["A", "Select"], ["B", view.playing ? "Back to the game" : "Back"], ["X", "Close a game"],
                           ["LB  RB", "Tabs"], ["Y", "Keyboard"], ["Guide", "Console"]])
                    : [["Enter", "Select"], ["Esc", view.playing ? "Back to the game" : "Back"], ["X", "Close a game"],
                       ["Tab", "Tabs"], ["Super + Tab", "Console"]]
                delegate: Row {
                    required property var modelData
                    spacing: 8
                    Rectangle {
                        width: Math.max(30, hint.implicitWidth + 16); height: 30; radius: 15
                        color: Qt.rgba(view.c_text.r, view.c_text.g, view.c_text.b, 0.12)
                        Text { id: hint; anchors.centerIn: parent; text: modelData[0]; color: view.c_text
                               font.family: view.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                    }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: view.c_muted
                           font.family: view.font; font.pixelSize: 15 }
                }
            }
            }
            Item { Layout.fillWidth: true }
            Text { text: view.message; color: view.c_accent; font.family: view.font; font.pixelSize: 15 }
        }
    }
}
