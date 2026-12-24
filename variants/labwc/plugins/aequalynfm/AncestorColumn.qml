import QtQuick
import "root:/plugins/aequalynfm/compat"

// One folder above the open one, as a narrow column beside it (the columns view): its names,
// with the way down marked. A folder opens in its place, a file is picked in its own.
Item {
    id: col

    required property var app
    required property var win
    property string path: ""
    // the folder in it that leads to the open one
    property string next: ""
    readonly property real rowH: Theme.dp(Wear.size.row)
    property var tab: null

    // it lists as a tab does, on its own, and is told by the window what the daemon says
    function load() {
        if (col.tab && col.path !== "" && col.tab.path !== col.path)
            col.tab.go(col.path, true);

    }

    // the way down, in sight
    function reveal() {
        if (!col.tab)
            return ;

        for (var i = 0; i < col.tab.model.count; i++) {
            if (col.tab.model.get(i).path === col.next) {
                view.positionViewAtIndex(i, ListView.Contain);
                return ;
            }
        }
    }

    onPathChanged: col.load()
    onNextChanged: Qt.callLater(col.reveal)
    Component.onCompleted: {
        col.tab = col.win.sideTab();
        col.load();
    }
    Component.onDestruction: {
        if (col.tab)
            col.win.dropSideTab(col.tab);

    }

    ListView {
        id: view

        anchors.fill: parent
        anchors.topMargin: Theme.dp(6)
        anchors.leftMargin: Theme.dp(6)
        anchors.rightMargin: Theme.dp(6)
        clip: true
        model: col.tab ? col.tab.model : null
        boundsBehavior: Flickable.StopAtBounds
        onCountChanged: Qt.callLater(col.reveal)

        delegate: Item {
            id: line

            required property string name
            required property string label
            required property string path
            required property string kind
            required property string slot
            required property string icon
            required property string thumb
            required property bool hidden
            readonly property bool leads: line.path !== "" && line.path === col.next

            width: ListView.view.width
            height: col.rowH
            opacity: line.hidden ? 0.62 : 1

            ItemMark {
                anchors.fill: parent
                anchors.margins: Theme.dp(1)
                radius: 6
                picked: line.leads
                area: lineArea
            }

            FileGlyph {
                id: lineGlyph

                x: Theme.dp(8)
                anchors.verticalCenter: parent.verticalCenter
                size: Theme.dp(Wear.size.icon - 4)
                slot: line.slot
                icon: line.icon
                thumb: line.thumb
                kind: line.kind
                name: line.name
            }

            LText {
                anchors.left: lineGlyph.right
                anchors.leftMargin: Theme.dp(9)
                anchors.right: parent.right
                anchors.rightMargin: Theme.dp(8)
                anchors.verticalCenter: parent.verticalCenter
                role: "bodyMedium"
                text: line.label
                color: line.leads ? Theme.fgAccentContainer : Theme.text
                elide: Text.ElideMiddle
            }

            MouseArea {
                id: lineArea

                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    if (line.kind === "dir") {
                        if (!line.leads || col.win.tab.path !== line.path)
                            col.win.go(line.path);

                    } else {
                        col.win.pendingSelect = line.name;
                        col.win.go(col.path);
                    }
                }
            }

        }

    }

    // a hairline to the next one
    Rectangle {
        anchors.right: parent.right
        width: 1
        height: parent.height
        color: Theme.alpha(Theme.text, 0.09)
    }

}
