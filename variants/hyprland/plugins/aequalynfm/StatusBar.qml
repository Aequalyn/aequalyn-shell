import QtQuick
import "root:/plugins/aequalynfm/compat"
import "root:/settings"
import "root:/i18n"

// the pane's foot: how many things, what is selected, room left on the drive,
// and every copy or move still running, each with a way to stop it
Item {
    id: foot

    required property var app
    required property var win
    readonly property var tab: foot.win.tab
    readonly property var running: {
        var out = [];
        var j = foot.app.jobs;
        if (foot.app.jobsRev < 0)
            return out;

        for (var k in j) out.push(j[k])
        return out;
    }
    readonly property string countText: {
        var t = foot.tab;
        if (!t || t.rev < 0)
            return "";

        var n = t.model.count;
        if (t.selCount > 0) {
            var bytes = 0, files = 0;
            for (var u in t.sel) {
                var i = t.index[u];
                if (i === undefined)
                    continue;

                // the index can still name a row that just went (moved out, say)
                var it = t.model.get(i);
                if (!it)
                    continue;

                if (it.kind !== "dir") {
                    bytes += it.size;
                    files++;
                }
            }
            return Tr.t("%1 of %2 selected", [t.selCount, n]) + (files > 0 ? " · " + foot.app.sizeText(bytes) : "");
        }
        if (t.searching)
            return Tr.t(n === 1 ? "%1 result" : "%1 results", [n]) + (t.searchDone ? (t.searchTruncated ? " " + Tr.t("(stopped at %1)", [n]) : "") : " " + Tr.t("so far…"));

        return (t.filter !== "" ? Tr.t(n === 1 ? "%1 item matches “%2”" : "%1 items match “%2”", [n, t.filter]) : Tr.t(n === 1 ? "%1 item" : "%1 items", [n])) + (t.asAdmin ? " · " + Tr.t("As administrator") : "");
    }

    // what is running is always told; the line itself can be turned off
    readonly property bool lined: Wear.cfg.footer && !Wear.cfg.focus

    implicitHeight: (foot.lined ? Theme.dp(36) : 0) + jobsCol.implicitHeight

    Column {
        id: jobsCol

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.dp(16)
        anchors.rightMargin: Theme.dp(12)
        spacing: Theme.dp(4)

        Repeater {
            model: foot.running

            delegate: Item {
                required property var modelData
                readonly property real frac: modelData.total > 0 ? modelData.done / modelData.total : (modelData.count > 0 ? modelData.files / modelData.count : 0)

                width: jobsCol.width
                height: Theme.dp(40)

                Icon {
                    id: jobIcon

                    anchors.verticalCenter: parent.verticalCenter
                    name: modelData.mode === "copy" ? "content_copy" : "content_cut"
                    size: Theme.dp(18)
                    color: Theme.accent
                }

                LText {
                    id: jobText

                    anchors.left: jobIcon.right
                    anchors.leftMargin: Theme.dp(10)
                    anchors.top: parent.top
                    anchors.topMargin: Theme.dp(3)
                    width: parent.width - Theme.dp(80)
                    role: "labelMedium"
                    text: (modelData.count === 1 && modelData.name ? Tr.t(modelData.mode === "copy" ? "Copying “%1” to %2" : "Moving “%1” to %2", [modelData.name, foot.app.titleFor(modelData.dest)]) : Tr.t(modelData.mode === "copy" ? "Copying %1 items to %2" : "Moving %1 items to %2", [modelData.count, foot.app.titleFor(modelData.dest)])) + (modelData.total > 0 ? " · " + Tr.t("%1 of %2", [foot.app.sizeText(modelData.done), foot.app.sizeText(modelData.total)]) : "")
                    color: Theme.text
                    elide: Text.ElideRight
                }

                LinearProgress {
                    anchors.left: jobText.left
                    anchors.right: stop.left
                    anchors.rightMargin: Theme.dp(10)
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.dp(6)
                    value: parent.frac
                }

                Rectangle {
                    id: stop

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.dp(28)
                    height: Theme.dp(28)
                    radius: 6
                    color: stopArea.containsMouse ? Theme.stateHover : "transparent"
                    border.width: 1
                    border.color: Theme.outline

                    Text {
                        anchors.centerIn: parent
                        text: Tr.maybe("\u{F0156}")
                        color: Theme.text
                        font.family: AequalynSettings.monoFont
                        font.pixelSize: Theme.dp(14)
                    }

                    MouseArea {
                        id: stopArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData && modelData.job !== undefined) {
                                foot.app.cancelJob(modelData.job);
                                foot.app.notice("Stopping…", "", null);
                            }
                        }
                    }

                    Tip {
                        text: "Stop"
                    }
                }

            }

        }

    }

    LText {
        anchors.left: parent.left
        anchors.leftMargin: Theme.dp(22)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.dp(10)
        role: "labelMedium"
        visible: foot.lined
        text: foot.countText
        color: Theme.subtext
    }

    LText {
        anchors.right: parent.right
        anchors.rightMargin: Theme.dp(22)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.dp(10)
        role: "labelMedium"
        visible: foot.lined && foot.tab !== null && !foot.tab.isSpecial && foot.tab.free.total > 0
        text: foot.tab ? Tr.t("%1 free", [foot.app.sizeText(foot.tab.free.free)]) : ""
        color: Theme.subtext
    }

}
