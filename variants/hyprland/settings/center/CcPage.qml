// One page of the control center: a plain title and a line saying what the page is
// for, an optional row of sub pages, then the page itself, which scrolls.
//
// The tabs are underlined (CcTabs), and the body is roomy: the pattern is in Cc.qml. A sub page set in `fills` holds one big piece that scrolls by itself
// (an Atelier pane); it then takes the whole height instead of scrolling with the
// page. Stages (live previews) keep their own size, and scroll away with the settings.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "root:/settings"
import "../../Plugins.js" as PluginRegistry
import "../../PluginInfo.js" as PluginInfo
import "root:/i18n"

Item {
    id: page
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(page)
    property string title: ""
    // a plugin's own page: its id (Plugins.js). The page then opens with the plugin's
    // strip: what it does, the key that calls it up, and its on/off switch (see PLUGINS.md)
    property string plugin: ""
    readonly property var pluginInfo: PluginInfo.of(plugin)
    readonly property var pluginEntry: plugin !== "" ? (PluginRegistry.list.find(p => p.id === plugin) || null) : null
    // older settings still carry the clipboard's former id; both names mean this plugin
    readonly property bool pluginOn: plugin !== "" && (AequalynSettings.enabledPlugins.indexOf(plugin) >= 0 ||
        (plugin === "clipscape" && AequalynSettings.enabledPlugins.indexOf("clipboard") >= 0))
    property string sub: ""
    property var tabs: []           // names of the sub pages, if any
    readonly property var tabOptions: page.tabs.map((title, i) => ({ key: i, label: title }))
    property int tab: 0
    property var fills: []          // the sub pages that fill the page
    default property alias content: body.data
    property alias actions: actionRow.data
    // A live picture on top of the page's settings: it changes as they do, and scrolls away
    // with them, so they get the whole page. `stageHeight` 0 means none; `stageTabs` limits
    // it to some sub pages (empty: all of them).
    property alias stage: stageHolder.data
    property int stageHeight: 0
    // the height the page's body can show without scrolling
    readonly property real bodyRoom: flick.height - body.y
    // false keeps the preview at stageHeight, for one that only holds a line of text
    property bool stageGrows: true
    property var stageTabs: []
    readonly property bool hasStage: stageHeight > 0 && (stageTabs.length === 0 || stageTabs.indexOf(tab) >= 0)

    readonly property bool fill: fills.indexOf(tab) >= 0
    // the sub pages opened so far: a heavy one can be made only once it is first opened
    // (a Loader with `active: page.opened(i)`), then kept
    property var seen: [0]
    // `settled` turns true a moment after the page is made: heavy parts wait for it, so the
    // live picture paints first instead of together with dozens of cards
    property bool settled: false
    Timer { interval: 60; running: true; onTriggered: page.settled = true }
    function opened(i) { return settled && seen.indexOf(i) >= 0; }

    // ---- a setting found by the search: scrolled to and lit up for a moment ----------
    // reveal("Lock the screen when I'm away"): the first control titled so is shown (its
    // folds opened), brought into view and outlined in the accent. Tries again for a
    // moment while a sub page is still being made. False when there is no such control.
    function findTitled(item, t) {
        if (!item) return null;
        for (let i = 0; i < item.children.length; i++) {
            const c = item.children[i];
            if (c.title === t || (c.text === t && c.primary !== undefined)) return c;
            const d = findTitled(c, t);
            if (d) return d;
        }
        return null;
    }
    property string revealing: ""
    property int revealTries: 0
    function reveal(t) {
        page.revealing = t;
        page.revealTries = 0;
        revealTimer.restart();
    }
    Timer {
        id: revealTimer
        interval: 120
        onTriggered: {
            const it = page.findTitled(body, page.revealing);
            if (!it) {
                if (++page.revealTries < 12) restart();
                return;
            }
            // open the folds around it
            for (let p = it.parent; p && p !== body; p = p.parent)
                if (p.ccMore === true && !p.open) p.open = true;
            Qt.callLater(() => {
                const pt = it.mapToItem(flick.contentItem, 0, 0);
                flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, pt.y - 24));
                flash.x = pt.x - 4; flash.y = pt.y - 4;
                flash.width = it.width + 8; flash.height = it.height + 8;
                flashAnim.restart();
            });
        }
    }
    onTabChanged: {
        flick.contentY = 0;
        if (seen.indexOf(tab) < 0) seen = seen.concat([tab]);
    }

    ColumnLayout {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 16

        RowLayout {
            readonly property bool ccBody: true
            Layout.fillWidth: true
            spacing: 24
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: Tr.maybeIf(page.translated, page.title)
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 26
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                Text {
                    visible: page.sub !== ""
                    text: Tr.maybeIf(page.translated, page.sub)
                    color: Cc.quiet
                    font.family: Cc.sans
                    font.pixelSize: 14
                    lineHeight: 1.2
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
            RowLayout {
                id: actionRow
                Layout.alignment: Qt.AlignTop
                spacing: 6
            }
        }

        // a plugin's own page: the plugin, on or off
        Rectangle {
            visible: page.plugin !== ""
            Layout.fillWidth: true
            implicitHeight: 64
            radius: 12
            color: Cc.alpha(Cc.theme.textPrimary, 0.04)
            border.width: 1
            border.color: page.pluginOn ? Cc.alpha(Cc.theme.accentPrimary, 0.5) : Cc.alpha(Cc.theme.textPrimary, 0.08)
            RowLayout {
                readonly property bool ccBody: true
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 14
                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    radius: 10
                    color: Cc.alpha(Cc.theme.textPrimary, 0.06)
                    Text {
                        anchors.centerIn: parent
                        text: page.pluginInfo.icon
                        color: Cc.theme.accentPrimary
                        font.family: Cc.mono
                        font.pixelSize: 18
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text {
                        Layout.fillWidth: true
                        text: Tr.maybeIf(page.translated, page.pluginEntry ? page.pluginEntry.label : page.title) + "  ·  " + (page.pluginOn ? Tr.t("on") : Tr.t("off"))
                        color: Cc.theme.textPrimary
                        font.family: Cc.sans
                        font.pixelSize: Cc.nameSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                    }
                    Text {
                        Layout.fillWidth: true
                        text: Tr.maybeIf(page.translated, page.pluginOn ? page.pluginInfo.about
                            : "Turned off: nothing of it runs, and the settings below wait until it is back on.")
                        color: Cc.quiet
                        font.family: Cc.sans
                        font.pixelSize: Cc.hintSize
                        elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                    }
                }
                Rectangle {
                    visible: page.pluginInfo.keys !== ""
                    implicitWidth: pluginKeys.implicitWidth + 18
                    implicitHeight: 28
                    radius: 7
                    color: Cc.alpha(Cc.theme.textPrimary, 0.06)
                    Text {
                        id: pluginKeys
                        anchors.centerIn: parent
                        text: page.pluginInfo.keys
                        color: Cc.theme.textSecondary
                        font.family: Cc.mono
                        font.pixelSize: 12
                    }
                }
                CcSwitch {
                    checked: page.pluginOn
                    onToggled: v => {
                        if (page.plugin === "clipscape" && v)
                            AequalynSettings.enabledPlugins = AequalynSettings.enabledPlugins.filter(x => x !== "clipboard")
                        AequalynSettings.togglePlugin(page.plugin, v)
                    }
                }
            }
        }

        // the sub pages
        CcTabs {
            translated: page.translated
            visible: page.tabs.length > 0
            options: page.tabOptions
            current: page.tab
            onChosen: i => { page.tab = i; }
        }
    }

    Flickable {
        id: flick
        anchors.top: header.bottom
        anchors.topMargin: page.hasStage ? 18 : page.fill ? 14 : 24
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        interactive: !page.fill
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: page.fill ? height : body.y + body.implicitHeight + 24
        ScrollBar.vertical: ScrollBar { policy: page.fill ? ScrollBar.AlwaysOff : ScrollBar.AsNeeded }

        Item {
            id: stageHolder
            width: flick.width - 14
            // the preview grows with the window (its height was set for a page about 600 tall),
            // and leaves at least half of the page to the settings below it
            height: !page.hasStage ? 0 : !page.stageGrows ? page.stageHeight : Math.round(Math.min(page.stageHeight * Math.max(1, page.height / 600), Math.max(page.stageHeight, page.height * 0.5)))
            visible: page.hasStage
        }

        ColumnLayout {
            id: body
            readonly property bool ccBody: true
            y: page.hasStage ? stageHolder.height + (page.fill ? 14 : 24) : 0
            width: flick.width - (page.fill ? 0 : 14)
            height: page.fill ? flick.height - y : implicitHeight
            spacing: page.fill ? 10 : 24
        }
        // the outline that lights up a setting the search found
        Rectangle {
            id: flash
            z: 5
            radius: 6
            color: "transparent"
            border.width: 2
            border.color: Cc.theme.accentPrimary
            opacity: 0
            SequentialAnimation {
                id: flashAnim
                NumberAnimation { target: flash; property: "opacity"; from: 0; to: 1; duration: 140 }
                NumberAnimation { target: flash; property: "opacity"; from: 1; to: 0.25; duration: 420 }
                NumberAnimation { target: flash; property: "opacity"; from: 0.25; to: 1; duration: 300 }
                PauseAnimation { duration: 700 }
                NumberAnimation { target: flash; property: "opacity"; from: 1; to: 0; duration: 600 }
            }
        }
    }
}
