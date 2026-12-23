// Layouts: every window layout as a picture to click, for any workspace.
// The dot in a tile's corner keeps it in (or leaves it out of) Super + L.
import QtQuick
import QtQuick.Layouts
import "controls"
import "root:/settings"
import "root:/i18n"

Item {
    id: pane
    property var theme
    property string font: AequalynSettings.monoFont
    property string searchText: ""

    property string group: "all"
    property string workspace: LayoutService.focusedWorkspace
    property int currentIndex: 0

    // the Store's 5x3 pages: fifteen layouts at a time, five across and three down
    property int page: 0
    readonly property int perPage: 15
    readonly property int columns: 5
    readonly property int count: pane.items.length
    readonly property int at: Math.max(0, Math.min(page,
        Math.max(0, Math.ceil(count / perPage) - 1))) * perPage

    readonly property string activeId: LayoutService.layoutOf(workspace)
    readonly property var items: {
        const q = searchText.toLowerCase();
        return LayoutService.catalogue.filter(l =>
            (group === "all" || l.group === group)
            && (q === "" || (l.name + " " + l.group + " " + l.hint).toLowerCase().indexOf(q) >= 0));
    }
    readonly property var current: items[currentIndex] || null

    // exactly fifteen cells, with explicit ghosts so a short page keeps its shape
    readonly property var pageItems: {
        const out = items.slice(at, at + perPage).map(it => ({ item: it, ghost: false }));
        while (out.length < perPage) out.push({ item: null, ghost: true });
        return out;
    }

    onItemsChanged: {
        if (currentIndex >= items.length) currentIndex = Math.max(0, items.length - 1);
        const last = Math.max(0, Math.ceil(items.length / perPage) - 1);
        if (page > last) page = last;
        if (page < 0) page = 0;
        show(currentIndex);
    }
    // paging keeps the same column selected, so the hint and keyboard stay on track
    onPageChanged: if (count > 0) show(Math.min(at + currentIndex % perPage, count - 1))
    onSearchTextChanged: { pane.page = 0; pane.currentIndex = 0; }
    onGroupChanged: { pane.page = 0; pane.currentIndex = 0; }

    // moving the selection also turns the page that holds it
    function show(i) {
        if (i < 0 || i >= items.length) return;
        currentIndex = i;
        const wanted = Math.floor(i / perPage);
        if (wanted !== Math.floor(at / perPage)) page = wanted;
    }
    function selectActive() {
        for (let i = 0; i < items.length; i++) {
            if (items[i].id !== activeId) continue;
            // keep the page being viewed: All opens on its first full page instead
            // of jumping to the active layout's page, which may be nearly empty
            currentIndex = (i >= at && i < at + perPage) ? i : at;
            return;
        }
    }
    function apply(i) {
        const it = items[i];
        if (!it) return;
        // always name the workspace, even before Hyprland reports a focused one
        if (!workspace) workspace = LayoutService.focusedWorkspace || "1";
        show(i);
        LayoutService.set(it.id, workspace);
    }

    // Arrows, Enter, Space (cycle dot); Atelier forwards keys here.
    function handleKey(event) {
        const n = items.length;
        if (n === 0) return false;
        const k = event.key;
        if (k === Qt.Key_Left) show(currentIndex - 1);
        else if (k === Qt.Key_Right) show(currentIndex + 1);
        else if (k === Qt.Key_Up) show(currentIndex - columns);
        else if (k === Qt.Key_Down) show(currentIndex + columns);
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) apply(currentIndex);
        else if (k === Qt.Key_Space && (event.modifiers & Qt.ControlModifier)) LayoutService.toggleCycle(items[currentIndex].id);
        else return false;
        return true;
    }

    component PagerBtn: Rectangle {
        id: btn
        property string glyph: ""
        signal clicked()
        Layout.preferredWidth: 26
        Layout.preferredHeight: 26
        radius: 7
        color: area.containsMouse ? pane.theme.bgHover : pane.theme.bgSurface
        border.width: 1
        border.color: pane.theme.bgBorder
        Accessible.role: Accessible.Button
        Text {
            anchors.centerIn: parent
            text: Tr.maybe(btn.glyph)
            color: pane.theme.textSecondary
            font.family: pane.font
            font.pixelSize: 14
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        spacing: 10

        // Workspace picker
        RowLayout {
            id: wsRow
            Layout.fillWidth: true
            spacing: 6
            Text {
                text: Tr.maybe("WORKSPACE")
                color: pane.theme.textMuted
                font.family: AequalynSettings.uiFont
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 1.4
                Layout.rightMargin: 6
            }
            Repeater {
                model: 10
                delegate: Rectangle {
                    id: wsChip
                    required property int index
                    readonly property string ws: String(index + 1)
                    readonly property bool on: pane.workspace === ws
                    readonly property var lay: LayoutService.find(LayoutService.layoutOf(ws))
                    implicitWidth: 58
                    implicitHeight: 40
                    // narrower together when the row is tight, never under 44
                    Layout.fillWidth: true
                    Layout.preferredWidth: 58
                    Layout.maximumWidth: 58
                    Layout.minimumWidth: 44
                    radius: 8
                    color: on ? pane.theme.bgSelected : (wsArea.containsMouse ? pane.theme.bgHover : pane.theme.bgSurface)
                    border.width: on ? 2 : 1
                    border.color: on ? pane.theme.accentPrimary : pane.theme.bgBorder
                    LayoutArt {
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26; height: 16
                        theme: pane.theme
                        boxes: wsChip.lay ? wsChip.lay.art : []
                        on: wsChip.on
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 7
                        anchors.verticalCenter: parent.verticalCenter
                        text: Tr.maybe(wsChip.ws)
                        color: wsChip.on ? pane.theme.textPrimary : pane.theme.textSecondary
                        font.family: AequalynSettings.uiFont
                        font.pixelSize: 13
                        font.bold: true
                    }
                    Rectangle {
                        visible: wsChip.ws === LayoutService.focusedWorkspace
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottomMargin: 3
                        width: 12; height: 2; radius: 1
                        color: pane.theme.accentGreen
                    }
                    MouseArea {
                        id: wsArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { pane.workspace = wsChip.ws; pane.selectActive(); }
                    }
                }
            }
            // the room left: the name and count, shortened before they push the row wider
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                text: (pane.current ? Tr.maybe(pane.current.name) : "") + "  ·  " + Tr.t("%1 layouts", [pane.items.length])
                color: pane.theme.textMuted
                font.family: AequalynSettings.uiFont
                font.pixelSize: 12
            }
        }

        // Groups
        Flow {
            id: groupRow
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: [["all", "All"]].concat(LayoutService.groups.map(g => [g, g === "Hyprland" ? "niri / extras" : g]))
                Chip {
                    required property var modelData
                    theme: pane.theme; font: pane.font; compact: true
                    text: Tr.maybe(modelData[1]) + "  " + (modelData[0] === "all"
                        ? LayoutService.catalogue.length
                        : LayoutService.catalogue.filter(l => l.group === modelData[0]).length)
                    selected: pane.group === modelData[0]
                    onClicked: { pane.group = modelData[0]; pane.currentIndex = 0; }
                }
            }
        }

        // Tiles: one page of fifteen, always five across and three down
        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            cellWidth: Math.floor(width / pane.columns)
            // size from the grid's own height: CcPage clips the body, so the three
            // rows must fit exactly what the layout actually gives us here
            cellHeight: Math.max(70, Math.min(Math.floor(cellWidth * 0.56) + 46,
                Math.floor(height / 3)))
            model: pane.pageItems
            // GridView takes its column count from cellWidth; width / 5 gives five across
            clip: true
            interactive: false
            boundsBehavior: Flickable.StopAtBounds
            currentIndex: pane.count > 0 && pane.currentIndex >= pane.at && pane.currentIndex < pane.at + pane.perPage
                ? pane.currentIndex - pane.at : -1

            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool ghost: cell.modelData.ghost === true
                readonly property var entry: cell.modelData.item
                readonly property int itemIndex: pane.at + index
                readonly property bool active: !cell.ghost && cell.entry.id === pane.activeId
                readonly property bool selected: !cell.ghost && cell.itemIndex === pane.currentIndex
                readonly property bool cycled: !cell.ghost && LayoutService.inCycle(cell.entry.id)
                width: grid.cellWidth
                height: grid.cellHeight

                // empty slots still hold the fifth column and third row open
                Rectangle {
                    visible: cell.ghost
                    anchors.fill: parent
                    anchors.margins: 5
                    radius: 12
                    color: pane.theme.bgSurface
                    opacity: 0.35
                    border.width: 1
                    border.color: pane.theme.bgBorder
                }

                Rectangle {
                    visible: !cell.ghost
                    anchors.fill: parent
                    anchors.margins: 5
                    radius: 12
                    color: cell.active ? pane.theme.bgSelected : (tileArea.containsMouse || cell.selected ? pane.theme.bgHover : pane.theme.bgSurface)
                    border.width: cell.selected || cell.active ? 2 : 1
                    border.color: cell.active ? pane.theme.accentPrimary : (cell.selected ? pane.theme.textMuted : pane.theme.bgBorder)
                    Behavior on color { ColorAnimation { duration: 110 } }

                    LayoutArt {
                        id: tileArt
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 10
                        height: Math.min(width * 0.5625, Math.max(24, cell.height - 58))
                        theme: pane.theme
                        boxes: cell.ghost ? [] : cell.entry.art
                        on: cell.active || cell.selected
                    }
                    Column {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: tileArt.bottom
                        anchors.leftMargin: 11
                        // leave room for the cycle dot at the bottom right
                        anchors.rightMargin: 30
                        anchors.topMargin: 6
                        spacing: 1
                        Text {
                            width: parent.width
                            text: Tr.maybe(cell.ghost ? "" : cell.entry.name)
                            color: pane.theme.textPrimary
                            font.family: AequalynSettings.uiFont
                            font.pixelSize: 12
                            font.bold: cell.active
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                        Text {
                            width: parent.width
                            text: Tr.maybe(cell.ghost ? "" : cell.entry.group)
                            color: pane.theme.textMuted
                            font.family: AequalynSettings.uiFont
                            font.pixelSize: 10
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }

                    // In Super + L?
                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 10
                        width: 12; height: 12; radius: 6
                        color: cell.cycled ? pane.theme.accentPrimary : "transparent"
                        border.color: cell.cycled ? pane.theme.accentPrimary : pane.theme.textMuted
                        border.width: 1.5
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (!cell.ghost) LayoutService.toggleCycle(cell.entry.id)
                        }
                    }
                    Rectangle {
                        visible: cell.active
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 6
                        width: 18; height: 18; radius: 9
                        color: pane.theme.accentGreen
                        Text {
                            anchors.centerIn: parent
                            text: Tr.maybe("󰄬")
                            color: pane.theme.bgBase
                            font.family: pane.font
                            font.pixelSize: 11
                        }
                    }
                    MouseArea {
                        id: tileArea
                        // the whole card applies the layout; the cycle dot sits
                        // above it so its own click still toggles membership
                        z: -1
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: if (!cell.ghost) pane.show(cell.itemIndex)
                        onClicked: if (!cell.ghost) pane.apply(cell.itemIndex)
                    }
                }
            }
        }

        // fifteen at a time: ‹ › walk the pages, with the same range label as the Store
        RowLayout {
            visible: pane.count > pane.perPage
            Layout.fillWidth: true
            spacing: 6
            Item { Layout.fillWidth: true }
            Text {
                text: Tr.t("%1 layouts", [pane.count])
                color: pane.theme.textMuted
                font.family: pane.font
                font.pixelSize: 11
            }
            PagerBtn {
                glyph: "‹"
                enabled: pane.at > 0
                onClicked: pane.page = Math.max(0, Math.floor(pane.at / pane.perPage) - 1)
            }
            Text {
                text: Tr.t("%1–%2 of %3", [pane.at + 1, Math.min(pane.at + pane.perPage, pane.count), pane.count])
                color: pane.theme.textMuted
                font.family: pane.font
                font.pixelSize: 11
            }
            PagerBtn {
                glyph: "›"
                enabled: pane.at + pane.perPage < pane.count
                onClicked: pane.page = Math.floor(pane.at / pane.perPage) + 1
            }
        }

        // Hint + sizes
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            radius: 10
            color: pane.theme.bgSurface
            border.color: pane.theme.bgBorder
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 18
                Text {
                    Layout.fillWidth: true
                    text: Tr.maybe(pane.current ? pane.current.hint : "")
                    color: pane.theme.textSecondary
                    font.family: AequalynSettings.uiFont
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                Stepper {
                    theme: pane.theme; font: pane.font
                    label: "Main pane"; suffix: "%"
                    from: 30; to: 85; step: 2
                    value: Math.round((LayoutService.status.pane || 0.62) * 100)
                    onStepped: v => LayoutService.option("pane", (v / 100).toFixed(2))
                }
                Stepper {
                    theme: pane.theme; font: pane.font
                    label: "Gap"; suffix: " px"
                    from: 0; to: 120; step: 4
                    value: LayoutService.status.gap === undefined ? 24 : LayoutService.status.gap
                    onStepped: v => LayoutService.option("gap", v)
                }
            }
        }

        // Keys and windows: how the layout keys behave, and how the windows look
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: keysRow.implicitHeight + 20
            radius: 10
            color: pane.theme.bgSurface
            border.color: pane.theme.bgBorder
            Flow {
                id: keysRow
                anchors.fill: parent
                anchors.margins: 10
                anchors.leftMargin: 14
                spacing: 18
                // one press of Super + - / =, as a share of the screen (Alt: a quarter, Ctrl: four times)
                Stepper {
                    theme: pane.theme; font: pane.font
                    label: "Resize step"; suffix: "%"
                    from: 0.25; to: 5; step: 0.25
                    value: Math.round((LayoutService.status.step || 0.01) * 400) / 4
                    onStepped: v => LayoutService.option("step", (v / 100).toFixed(4))
                }
                Toggle {
                    theme: pane.theme; font: pane.font
                    label: "Show the layout's name when it changes"
                    checked: LayoutService.status.notify !== false
                    onToggled: v => LayoutService.option("notify", v ? "true" : "false")
                }
                // the border of windows on Aequalyn's layouts ("As set": Settings -> Hyprland's)
                ChoiceRow {
                    theme: pane.theme; font: pane.font
                    label: "Outline"
                    options: ["theme", "0", "1", "2", "3", "4", "6", "8", "10"]
                    labels: ({ theme: "As set", "0": "None" })
                    value: String(LayoutService.status.outline === undefined ? "theme" : LayoutService.status.outline)
                    onPicked: v => LayoutService.option("outline", v)
                }
                ChoiceRow {
                    theme: pane.theme; font: pane.font
                    label: "Other windows"
                    options: ["theme", "same", "hidden"]
                    labels: ({ theme: "Theme's inactive", same: "Same as focused", hidden: "No outline" })
                    value: LayoutService.status.others || "theme"
                    onPicked: v => LayoutService.option("others", v)
                }
                Toggle {
                    theme: pane.theme; font: pane.font
                    label: "Light up both windows of a swap"
                    checked: LayoutService.status.flash !== false
                    onToggled: v => LayoutService.option("flash", v ? "true" : "false")
                }
            }
        }
    }
}
