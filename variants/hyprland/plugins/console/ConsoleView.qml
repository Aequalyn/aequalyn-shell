// What the console shows (Console.qml puts it on the screen and does what it asks). Plain
// QtQuick: the games, the launchers, the apps, the five slots and the apps open, and the settings, in tabs, for the keys aequalyn-pad
// types (arrows, Enter, Escape, x, Page Up / Down) and for a mouse.
import QtQuick
import QtQuick.Layouts
import QtMultimedia
import QtQuick.Effects
import "root:/i18n"
import "root:/style"
import "root:/style/ConsoleLook.js" as ConsoleLook

FocusScope {
    id: view

    property int tab: 0               // 0 games, 1 launchers, 2 applications, 3 playing, 4 settings
    readonly property int tabs: 5
    property var games: []            // { id, name, source, art, icon }
    // the games apart from the launchers (Sober, Minecraft's, Lutris, ...): each has its tab
    readonly property var gamesOnly: view.games.filter(g => g.source !== "Launcher")
    readonly property var launchers: view.games.filter(g => g.source === "Launcher")
    readonly property var covers: view.tab === 1 ? view.launchers : view.gamesOnly   // what the grid shows
    property var slots: ({})          // "1" to "5" -> { name, ... }
    property var openApps: []         // the apps open: { address, class, name, workspace }
    // the Playing tab: the five slots, then the apps open
    readonly property var playRows: ["1", "2", "3", "4", "5"].map(n => ({ slot: n }))
                                    .concat(view.openApps.slice(0, 5).map(a => ({ app: a })))
    property var settings: []         // { icon, name, about, action? }
    property var apps: []             // the apps picked for the Applications tab: { id, name, icon }
    property var allApps: []          // every app, to pick from
    property var appIds: []
    property int maxApps: 30
    // what the Applications tab shows: the apps, then the tile that adds one (while there is room)
    readonly property var appTiles: view.apps.concat(view.apps.length < view.maxApps ? [{ add: true, id: "", name: "Add an app", icon: "" }] : [])
    property string screenName: ""    // the screen the console is on
    property bool mirror: false       // every screen shows it
    property bool split: false        // the apps on another screen
    property bool besideWindow: false // the terminal is up, in the right part of the Settings tab
    property int batteryLevel: -1     // -1: no battery
    property bool batteryCharging: false
    property string message: ""
    property string clock: ""
    property url wallpaper: ""
    property url video: ""            // a live wallpaper: played behind the console, muted
    property bool live: false         // the console is on screen: play it (paused otherwise)
    property url mark: Qt.resolvedUrl("../../assets/ae-mark.svg")
    property var iconFor: function (name) { return "" }
    // an app's or a game's own icon: the file aequalyn-game found for it, else the theme's
    function iconOf(item) {
        if (!item || item.add) return ""
        if (item.iconPath) return "file://" + item.iconPath
        return item.icon ? view.iconFor(item.icon) : ""
    }

    property color c_bg: "#0e1718"
    property color c_surface: "#141f22"
    property color c_text: "#e0e1e5"
    property color c_muted: "#6c7274"
    property color c_accent: "#4fc1b0"
    property string font: "Inter"

    // ---- the look its cards wear (ConsoleWear.qml: the panels', the bar's, the dock's or its
    // own), in those colors; the wallpaper, the size of the text and what is on show
    property var look: ({ ends: "rounded", surface: "filled", fill: "solid", lines: "none", border: "subtle",
                          borderWidth: 1, ornaments: "none", shadow: "none", radius: 12, opacity: 88 })
    property string follows: "panels"     // whose look and whose colors, as the settings say it
    property string colorsFrom: "theme"
    readonly property var lookNames: ({ panels: "Like the panels", bar: "Like the bar", dock: "Like the first dock", own: "Its own" })
    readonly property var colorNames: ({ theme: "The theme's", bar: "The bar's", dock: "The first dock's", custom: "Your own" })
    function nextHint(name) { return Tr.t("%1  ·  left and right to change it", [Tr.maybe(name)]) }
    property var panelTheme: null       // the theme with the console's colors in it, for PanelBody
    property int wallpaperShown: 40     // 0 to 100
    property int textSize: 100
    property string coverSize: "medium"
    property bool showLogo: true
    property bool showBattery: true
    property bool showHints: true
    readonly property var chosenLook: ConsoleLook.chosen(view.look)
    readonly property int corner: ConsoleLook.corner(view.look)
    readonly property int coverWidth: ConsoleLook.widths[view.coverSize] || 230
    function px(n) { return Math.round(n * view.textSize / 100) }
    // a card in that look; what it holds keeps `room` from its sides (its ends and its shadow)
    component Card: Item {
        id: card
        property bool current: false
        readonly property int room: body.reach + body.glow
        PanelBody {
            id: body
            anchors.fill: parent
            anchors.margins: -body.glow
            floating: true
            look: card.current ? view.chosenLook : view.look
            theme: view.panelTheme
        }
    }
    // The games', the launchers' and the apps' tiles are all one size, so what they wear is
    // painted once, here, out of sight, and shown by each of them: a big library costs no more.
    readonly property int cellW: Math.floor(grid.width / Math.max(3, Math.floor(grid.width / view.coverWidth)))
    readonly property int tileW: Math.max(1, view.cellW - 24)
    // framed: the picture lies inside the card, and its name under it, on the card
    property bool framed: true
    readonly property int inset: view.framed ? Math.max(8, Math.round(view.tileW * 0.06)) : 0
    readonly property int picH: Math.floor((view.tileW - 2 * view.inset) * 1.5)
    readonly property int tileH: view.framed ? view.inset + view.picH + view.px(42) : view.picH
    readonly property int cellH: view.tileH + (view.framed ? 24 : 12 + view.px(40))
    component Painted: Item {
        id: painted
        property alias look: paint.look
        readonly property int reach: paint.reach
        property int inset: 0
        readonly property int glow: 12
        width: view.tileW + 2 * glow
        height: view.tileH + 2 * glow
        PanelBody {
            id: paint
            anchors.fill: parent
            anchors.margins: painted.glow - paint.glow + painted.inset
            floating: true
            theme: view.panelTheme
            endCap: Math.round(view.tileW * 0.16)
        }
    }
    Item {
        x: -20000
        Painted { id: tileBody; look: view.look }
        Painted { id: tileBodyOn; look: view.chosenLook }
        Painted { id: tileFrame; look: ConsoleLook.frame(view.look) }
        Painted { id: tileFrameOn; look: ConsoleLook.frame(view.chosenLook) }
        Painted { id: tileShape; look: ConsoleLook.shape(view.look); inset: view.inset; layer.enabled: true }
    }
    // a tile in the look: what it holds is between its body and its lines, and `art` is cut to
    // its shape
    component Tile: Item {
        id: tileRoot
        property bool current: false
        property string art: ""
        property string name: ""
        default property alias content: inner.data
        width: view.tileW
        height: view.tileH
        scale: tileRoot.current ? 1.05 : 1
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        ShaderEffectSource { anchors.fill: parent; anchors.margins: -12; sourceItem: tileRoot.current ? tileBodyOn : tileBody }
        Item {
            anchors.fill: parent
            anchors.margins: -12
            visible: tileRoot.art !== ""
            layer.enabled: visible
            layer.effect: MultiEffect { maskEnabled: true; maskSource: tileShape; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            Image {
                x: 12 + view.inset; y: 12 + view.inset
                width: view.tileW - 2 * view.inset; height: view.picH
                source: tileRoot.art
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
        Item { id: inner; x: view.inset; y: view.inset; width: view.tileW - 2 * view.inset; height: view.picH }
        ShaderEffectSource { anchors.fill: parent; anchors.margins: -12; sourceItem: tileRoot.current ? tileFrameOn : tileFrame }
        Text {   // on the card, between its ends; under it when the picture has all of it
            x: view.framed ? Math.max(10, tileBody.reach) : 0
            y: view.framed ? view.inset + view.picH : view.tileH + 8
            width: parent.width - 2 * x
            height: view.px(view.framed ? 42 : 24)
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            text: Tr.maybe(tileRoot.name)
            color: tileRoot.current || view.framed ? view.c_text : view.c_muted
            font.family: view.font
            font.pixelSize: view.px(15)
            font.weight: tileRoot.current ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
        }
    }

    readonly property int playing: Object.keys(view.slots).length
    property bool pad: true           // the controller is in use (else a keyboard and a mouse)
    property string joystick: "pc"   // the controller in use, as the pad names it: ps, xbox, pc

    // the button that does it, as printed on the controller in use: a PlayStation's shapes, an
    // Xbox's letters, and on any other the letters by where they are (as most PC pads print them)
    function btn(what) {
        const ps = { select: "\u2715", back: "\u25CB", close: "\u25A1", keyboard: "\u25B3", tabs: "L1  R1", console: "PS" }
        const xbox = { select: "A", back: "B", close: "X", keyboard: "Y", tabs: "LB  RB", console: "Xbox" }
        const pc = { select: "A", back: "B", close: "X", keyboard: "Y", tabs: "L  R", console: "Home" }
        return (view.joystick === "ps" ? ps : (view.joystick === "xbox" ? xbox : pc))[what]
    }

    // a key pressed here (the host works out whether it came from the controller), the mouse moved
    signal keyed()
    signal pointed()

    signal play(var game)
    signal showSlot(string slot)
    signal closeSlot(string slot)
    signal showOpenApp(var app)
    signal closeOpenApp(var app)
    signal openSetting(var setting)
    signal stepSetting(var setting, bool back)   // left and right on one with choices
    signal openApp(var app)
    signal toggleApp(string id)
    signal removeApp(string id)
    signal wantApps()                 // the picker opens: the apps there are now
    signal back()

    // the list of the tab shown, its item at `index` chosen
    // The tab shown's list has the keys. Given here on every tab change and whenever the
    // console comes up, not by `focus:` bindings: a click (choose) sets focus by hand, which
    // undoes those, and Enter then went to a list of another tab, hidden.
    function focusTab() {
        if (picker.visible) { pickList.forceActiveFocus(); return }
        const list = [grid, grid, appGrid, slotList, settingsList][view.tab]
        if (list) list.forceActiveFocus()
    }
    // where the terminal goes, in the window's coordinates: the panel drawn for it
    function terminalArea() {
        if (!termPanel.visible) return null
        const p = termPanel.mapToItem(null, 0, 0)
        return { x: p.x, y: p.y, w: termPanel.width, h: termPanel.height }
    }
    function choose(index) {
        const list = [grid, grid, appGrid, slotList, settingsList][view.tab]
        list.forceActiveFocus()
        list.currentIndex = index
    }

    focus: true
    Keys.onPressed: (e) => {
        view.keyed()
        if (picker.visible) return
        if (e.key === Qt.Key_PageDown || e.key === Qt.Key_Tab) { view.tab = (view.tab + 1) % view.tabs; e.accepted = true }
        else if (e.key === Qt.Key_PageUp || e.key === Qt.Key_Backtab) { view.tab = (view.tab + view.tabs - 1) % view.tabs; e.accepted = true }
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
        opacity: view.wallpaperShown / 100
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
    onTabChanged: { if (picker.visible) picker.visible = false; view.focusTab() }
    VideoOutput {
        id: wallOut
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        opacity: view.wallpaperShown / 100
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
                visible: view.showLogo
                source: view.mark
                sourceSize.height: 44
                Layout.preferredHeight: 44
                Layout.preferredWidth: 44 * 1.6
                fillMode: Image.PreserveAspectFit
                // the mark is white: in the text's color it shows on a light theme too
                layer.enabled: true
                layer.effect: MultiEffect { colorization: 1; colorizationColor: view.c_text }
            }
            Repeater {
                model: ["Games", "Launchers", "Applications", "Playing", "Settings"]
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
                            text: Tr.maybe(tabItem.modelData + (tabItem.index === 3 && view.playing + view.openApps.length ? "  " + (view.playing + view.openApps.length) : ""))
                            color: view.tab === tabItem.index ? view.c_text : view.c_muted
                            font.family: view.font
                            font.pixelSize: view.px(24)
                            font.weight: view.tab === tabItem.index ? Font.DemiBold : Font.Normal
                        }
                        Rectangle {
                            width: parent.width; height: 3; radius: 2
                            color: view.c_accent
                            opacity: view.tab === tabItem.index ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                        }
                    }
                    // (not while the terminal is up: it sits on the Settings tab)
                    MouseArea { anchors.fill: parent; onClicked: if (!view.besideWindow) view.tab = tabItem.index }
                }
            }
            Item { Layout.fillWidth: true }
            // the battery, on a laptop: its icon by level (a bolt while it charges) and its level
            Row {
                visible: view.showBattery && view.batteryLevel >= 0
                spacing: 8
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property var steps: ["\u{F008E}", "\u{F007A}", "\u{F007B}", "\u{F007C}", "\u{F007D}", "\u{F007E}",
                                                  "\u{F007F}", "\u{F0080}", "\u{F0081}", "\u{F0082}", "\u{F0079}"]
                    text: Tr.maybe(view.batteryCharging ? "\u{F0084}" : steps[Math.max(0, Math.min(10, Math.round(view.batteryLevel / 10)))])
                    color: !view.batteryCharging && view.batteryLevel <= 15 ? "#e06c75" : view.c_text
                    font.family: "Symbols Nerd Font"
                    font.pixelSize: view.px(26)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Tr.maybe(view.batteryLevel + "%")
                    color: view.c_text
                    font.family: view.font
                    font.pixelSize: view.px(22)
                }
            }
            Text { text: Tr.maybe(view.clock); color: view.c_text; font.family: view.font; font.pixelSize: view.px(24) }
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
                cellWidth: view.cellW
                cellHeight: view.cellH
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
                    Tile {
                        id: cover
                        x: 12; y: 12
                        current: tile.current
                        name: tile.modelData.name || ""
                        art: tile.modelData.art ? "file://" + tile.modelData.art : ""
                        Image {
                            id: coverIcon
                            anchors.centerIn: parent
                            visible: !tile.modelData.art
                            width: parent.width * 0.45; height: width
                            source: view.iconOf(tile.modelData)
                            sourceSize.width: 256; sourceSize.height: 256
                            fillMode: Image.PreserveAspectFit
                        }
                        Text {   // no cover and no icon: the name, large
                            anchors.fill: parent
                            anchors.margins: 14
                            visible: !tile.modelData.art && coverIcon.status !== Image.Ready
                            text: Tr.maybe(tile.modelData.name)
                            color: view.c_muted
                            font.family: view.font
                            font.pixelSize: view.px(20)
                            wrapMode: Text.Wrap
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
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
                    font.pixelSize: view.px(18)
                }
            }

            // applications: the apps picked (up to 30), then the tile that adds one
            GridView {
                id: appGrid
                anchors.fill: parent
                // (the picker's ends and surface may let what is behind it through)
                visible: view.tab === 2 && !picker.visible
                focus: view.tab === 2 && !picker.visible
                clip: true
                model: view.appTiles
                // the same cards as the games' and the launchers'
                cellWidth: view.cellW
                cellHeight: view.cellH
                highlightMoveDuration: 120
                function activate(i) {
                    const a = view.appTiles[i]
                    if (!a) return
                    if (a.add) picker.open()
                    else view.openApp(a)
                }
                Keys.onReturnPressed: activate(currentIndex)
                Keys.onEnterPressed: activate(currentIndex)
                Keys.onPressed: (e) => {
                    view.keyed()
                    const a = view.appTiles[currentIndex]
                    if (e.key === Qt.Key_X && a && !a.add) { view.removeApp(a.id); e.accepted = true }
                    else e.accepted = false
                }
                delegate: Item {
                    id: atile
                    required property int index
                    required property var modelData
                    readonly property bool current: GridView.isCurrentItem && appGrid.activeFocus
                    width: appGrid.cellWidth
                    height: appGrid.cellHeight
                    Tile {
                        id: abox
                        x: 12; y: 12
                        current: atile.current
                        name: atile.modelData.name || ""
                        Image {
                            id: appIcon
                            anchors.centerIn: parent
                            visible: !atile.modelData.add
                            width: parent.width * 0.45; height: width
                            source: view.iconOf(atile.modelData)
                            sourceSize.width: 256; sourceSize.height: 256
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !!atile.modelData.add || appIcon.status !== Image.Ready
                            text: Tr.maybe(atile.modelData.add ? "+" : (atile.modelData.name || "?").charAt(0).toUpperCase())
                            color: atile.modelData.add ? view.c_accent : view.c_muted
                            font.family: view.font
                            font.pixelSize: abox.width * 0.35
                            font.weight: Font.Light
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (m) => {
                            appGrid.currentIndex = atile.index
                            if (m.button === Qt.RightButton) { if (!atile.modelData.add) view.removeApp(atile.modelData.id) }
                            else appGrid.activate(atile.index)
                        }
                    }
                }
            }

            // the apps to pick from: A (Enter) adds or takes away the one chosen, B (Esc) is done
            Card {
                id: picker
                anchors.fill: parent
                visible: false
                z: 5
                function open() { view.wantApps(); visible = true; pickList.currentIndex = 0; pickList.forceActiveFocus() }
                function close() { visible = false; appGrid.forceActiveFocus() }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 28
                    anchors.leftMargin: 28 + picker.room
                    anchors.rightMargin: 28 + picker.room
                    spacing: 16
                    Text {
                        text: Tr.t("Pick apps for the Applications tab  ·  %1 / %2", [view.appIds.length, view.maxApps])
                        color: view.c_text; font.family: view.font; font.pixelSize: view.px(22)
                    }
                    ListView {
                        id: pickList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: view.allApps
                        highlightMoveDuration: 80
                        Keys.onReturnPressed: { if (view.allApps[currentIndex]) view.toggleApp(view.allApps[currentIndex].id) }
                        Keys.onEnterPressed: { if (view.allApps[currentIndex]) view.toggleApp(view.allApps[currentIndex].id) }
                        Keys.onPressed: (e) => {
                            view.keyed()
                            if (e.key === Qt.Key_Escape || e.key === Qt.Key_Backspace) { picker.close(); e.accepted = true }
                            else if (e.key === Qt.Key_PageDown) { currentIndex = Math.min(count - 1, currentIndex + 10); e.accepted = true }
                            else if (e.key === Qt.Key_PageUp) { currentIndex = Math.max(0, currentIndex - 10); e.accepted = true }
                            else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) e.accepted = true
                        }
                        topMargin: 12; bottomMargin: 12
                        delegate: Card {
                            id: prow
                            required property int index
                            required property var modelData
                            readonly property bool picked: view.appIds.indexOf(modelData.id) >= 0
                            current: ListView.isCurrentItem
                            x: 12
                            width: Math.min(pickList.width - 24, 760)
                            height: view.px(56)
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16 + prow.room; anchors.rightMargin: 16 + prow.room
                                spacing: 14
                                Image {
                                    Layout.preferredWidth: 32; Layout.preferredHeight: 32
                                    source: view.iconOf(prow.modelData)
                                    sourceSize.width: 64; sourceSize.height: 64
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                }
                                Text { Layout.fillWidth: true; text: Tr.maybe(prow.modelData.name); color: view.c_text
                                       font.family: view.font; font.pixelSize: view.px(17); elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8) }
                                Text { text: Tr.maybe(prow.picked ? "\u{F012C}" : ""); color: view.c_accent
                                       font.family: "Symbols Nerd Font"; font.pixelSize: view.px(22) }
                            }
                            MouseArea { anchors.fill: parent; onClicked: { pickList.currentIndex = prow.index; view.toggleApp(prow.modelData.id) } }
                        }
                    }
                }
            }

            // playing: the five slots, then the apps open (five at most)
            ListView {
                id: slotList
                // room around the cards for their shadow, inside the clip
                anchors.fill: parent
                anchors.margins: -12
                topMargin: 12; bottomMargin: 12
                visible: view.tab === 3
                focus: view.tab === 3
                clip: true                    // scrolls inside the page, never over the tabs
                spacing: 14
                model: view.playRows
                function pick(r) {
                    if (!r) return
                    if (r.app) view.showOpenApp(r.app)
                    else if (view.slots[r.slot]) view.showSlot(r.slot)
                }
                Keys.onReturnPressed: pick(model[currentIndex])
                Keys.onEnterPressed: pick(model[currentIndex])
                Keys.onPressed: (e) => {
                    view.keyed()
                    const r = model[currentIndex]
                    if (e.key !== Qt.Key_X || !r) return
                    if (r.app) { view.closeOpenApp(r.app); e.accepted = true }
                    else if (view.slots[r.slot]) { view.closeSlot(r.slot); e.accepted = true }
                }
                delegate: Card {
                    id: row
                    required property int index
                    required property var modelData
                    readonly property var app: modelData.app || null
                    readonly property var game: row.app ? null : (view.slots[modelData.slot] || null)
                    current: ListView.isCurrentItem && slotList.activeFocus
                    x: 12
                    width: Math.min(slotList.width - 24, 900)
                    height: view.px(104)
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 24 + row.room; anchors.rightMargin: 24 + row.room
                        spacing: 24
                        Text { text: Tr.maybe(row.app ? "\u{F0614}" : row.modelData.slot); color: view.c_accent
                               font.family: row.app ? "Symbols Nerd Font" : view.font; font.pixelSize: view.px(36); font.weight: Font.DemiBold
                               Layout.preferredWidth: 40; horizontalAlignment: Text.AlignHCenter }
                        Column {
                            Layout.fillWidth: true
                            spacing: 4
                            Text { text: Tr.maybe(row.app ? (row.app.name || row.app.class) : row.game ? row.game.name : "Free")
                                   color: row.app || row.game ? view.c_text : view.c_muted
                                   font.family: view.font; font.pixelSize: view.px(22) }
                            Text { text: row.app || row.game ? Tr.t("%1  show it      %2  close it", [view.btn("select"), view.btn("close")])
                                                  : Tr.maybe("Start a game from Games or Launchers: it plays here")
                                   color: view.c_muted; font.family: view.font; font.pixelSize: view.px(14) }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { slotList.currentIndex = row.index; slotList.pick(row.modelData) } }
                }
            }

            // the terminal's place, right of the settings: the terminal (a window) is put exactly
            // over it, so it shows inside the tab; the frame around it is the console's own
            Card {
                id: termFrame
                visible: view.tab === 4 && view.besideWindow
                x: Math.min(parent.width, 760) + 30
                width: Math.max(0, parent.width - x)
                height: parent.height
                current: true
                Text {
                    id: termTitle
                    x: 18 + termFrame.room; y: 12
                    text: Tr.t("Terminal  ·  exit, or %1, to close it", [view.pad ? view.btn("console") : "Super + Tab"])
                    color: view.c_muted; font.family: view.font; font.pixelSize: view.px(14)
                }
                Item {
                    id: termPanel
                    visible: termFrame.visible
                    anchors.fill: parent
                    anchors.topMargin: termTitle.y + termTitle.height + 10
                    anchors.leftMargin: 6 + termFrame.room; anchors.rightMargin: 6 + termFrame.room; anchors.bottomMargin: 6
                }
            }

            // settings
            ListView {
                id: settingsList
                // room around the cards for their shadow, inside the clip
                anchors.fill: parent
                anchors.margins: -12
                topMargin: 12; bottomMargin: 12
                visible: view.tab === 4
                focus: view.tab === 4
                clip: true
                spacing: 10
                model: view.settings
                Keys.onPressed: (e) => { view.keyed(); e.accepted = false }
                Keys.onReturnPressed: view.openSetting(view.settings[currentIndex])
                Keys.onEnterPressed: view.openSetting(view.settings[currentIndex])
                Keys.onLeftPressed: view.stepSetting(view.settings[currentIndex], true)
                Keys.onRightPressed: view.stepSetting(view.settings[currentIndex], false)
                delegate: Card {
                    id: srow
                    required property int index
                    required property var modelData
                    current: ListView.isCurrentItem && settingsList.activeFocus
                    x: 12
                    width: Math.min(settingsList.width - 24, 760)
                    height: view.px(72)
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 22 + srow.room; anchors.rightMargin: 22 + srow.room
                        spacing: 18
                        Text { text: Tr.maybe(srow.modelData.icon); color: view.c_accent; font.pixelSize: view.px(26); font.family: "Symbols Nerd Font"
                               Layout.preferredWidth: 32; horizontalAlignment: Text.AlignHCenter }
                        Column {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: Tr.maybe(srow.modelData.name); color: view.c_text; font.family: view.font; font.pixelSize: view.px(19) }
                            Text { readonly property string about: srow.modelData.action === "screen"
                                       ? (view.screenName ? Tr.t("Now on %1: A for the next one", [view.screenName]) : "The first screen")
                                       : srow.modelData.action === "mirror" ? (view.mirror ? "On: A turns it off" : "Off: A turns it on")
                                       : srow.modelData.action === "split" ? (view.split ? "On: the games here, the apps on the other screen (two screens)"
                                                                                         : "Off: the apps show where the games do")
                                       : srow.modelData.action === "look" ? view.nextHint(view.lookNames[view.follows] || "")
                                       : srow.modelData.action === "part" ? view.nextHint(ConsoleLook.partName(srow.modelData.part, view.look[srow.modelData.part]))
                                       : srow.modelData.action === "colors" ? view.nextHint(view.colorNames[view.colorsFrom] || "")
                                       : (srow.modelData.about || "")
                                   visible: about !== ""; text: Tr.maybe(about); color: view.c_muted
                                   font.family: view.font; font.pixelSize: view.px(13) }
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
                model: {
                    const close = view.tab === 2 ? "Remove an app" : view.tab === 3 ? "Close it" : "Close a game"
                    const back = view.playing ? "Back to the game" : "Back"
                    if (!view.pad)
                        return [["Enter", "Select"], ["Esc", back], ["X", close], ["Tab", "Tabs"], ["Super + Tab", "Console"]]
                    return [[view.btn("select"), "Select"], [view.btn("back"), back], [view.btn("close"), close],
                            [view.btn("tabs"), "Tabs"], [view.btn("keyboard"), "Keyboard"], [view.btn("console"), "Console"]]
                }
                delegate: Row {
                    required property var modelData
                    spacing: 8
                    Rectangle {
                        width: Math.max(height, hint.implicitWidth + 16); height: view.px(30); radius: Math.min(height / 2, view.corner + 3)
                        color: Qt.rgba(view.c_text.r, view.c_text.g, view.c_text.b, 0.12)
                        Text { id: hint; anchors.centerIn: parent; text: modelData[0]; color: view.c_text
                               // a PlayStation's shapes read at the size of a letter only when larger
                               font.family: view.font; font.pixelSize: /^[\u2715\u25CB\u25A1\u25B3]$/.test(modelData[0]) ? view.px(17) : view.px(13)
                               font.weight: Font.DemiBold }
                    }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: Tr.maybe(modelData[1]); color: view.c_muted
                           font.family: view.font; font.pixelSize: view.px(15) }
                }
            }
            visible: view.showHints
            }
            Item { Layout.fillWidth: true }
            Text { text: Tr.maybe(view.message); color: view.c_accent; font.family: view.font; font.pixelSize: view.px(15) }
        }
    }
}
