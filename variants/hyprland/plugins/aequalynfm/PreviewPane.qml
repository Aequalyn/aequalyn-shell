import QtMultimedia
import QtQuick
import "root:/plugins/aequalynfm/compat"
import "root:/settings"
import "root:/i18n"

// the preview pane, right of the folder: what is picked out, big, and what there
// is to know about it. nothing picked shows the folder itself, several a stack.
// pictures, gifs, pdfs and text show what is in them; videos and sound play here
Item {
    id: prev

    required property var app
    required property var win
    // the pane's own width: it slides out at it rather than being squeezed
    // over the window (QuickLook.qml): as wide as it is given, the picture filling it
    property bool large: false
    readonly property real fullW: prev.large ? prev.width : Theme.dp(Wear.cfg.previewWidth)
    readonly property var tab: prev.win.tab
    readonly property var items: {
        var t = prev.tab;
        if (!t || t.rev < 0 || t.selCount <= 0)
            return [];

        return t.selectedItems();
    }
    readonly property var one: prev.items.length === 1 ? prev.items[0] : null
    // nothing picked in a real folder: the folder is what is shown
    readonly property bool folderSelf: prev.items.length === 0 && prev.tab !== null && !prev.tab.isSpecial && !prev.tab.searching && prev.tab.path !== ""
    readonly property string subject: prev.one ? prev.one.uri : prev.folderSelf ? prev.app.uriOf(prev.tab.path) : ""
    // what the daemon said about the subject (peek), once it has
    property var info: null
    readonly property bool infoFits: prev.info !== null && prev.info.forUri === prev.subject
    readonly property string mime: prev.one ? prev.one.mime : ""
    // what the views load: someone else's file, through admin://, from the copy the daemon fetched
    readonly property string media: !prev.one ? "" : prev.one.uri.indexOf("admin:") !== 0 ? prev.one.uri : prev.infoFits && prev.info.local ? prev.info.local : ""
    readonly property string kind: {
        if (prev.items.length > 1)
            return "many";

        if (prev.folderSelf || (prev.one && prev.one.kind === "dir"))
            return "folder";

        if (!prev.one)
            return "none";

        var m = prev.mime;
        if (m === "image/gif")
            return "gif";

        if (m.indexOf("image/") === 0)
            return "image";

        if (m.indexOf("video/") === 0)
            return "video";

        if (m.indexOf("audio/") === 0)
            return "audio";

        if (m === "application/pdf")
            return "pdf";

        if (prev.infoFits && prev.info.text !== undefined)
            return "text";

        return "file";
    }
    // filled in by whichever view is showing
    property int pages: 0
    property real duration: 0

    function when(t) {
        return t > 0 ? new Date(t * 1000).toLocaleString(Qt.locale(), "d MMMM yyyy, hh:mm") : "";
    }

    function num(n) {
        return Number(n).toLocaleString(Tr.locale, "f", 0);
    }

    function many(files, dirs) {
        var out = [];
        if (dirs > 0)
            out.push(dirs === 1 ? Tr.t("1 folder") : Tr.t("%1 folders", [prev.num(dirs)]));

        if (files > 0)
            out.push(files === 1 ? Tr.t("1 file") : Tr.t("%1 files", [prev.num(files)]));

        return out.length > 0 ? out.join(", ") : Tr.t("Nothing");
    }

    function clock(seconds) {
        var s = Math.round(seconds);
        return (s >= 3600 ? Math.floor(s / 3600) + ":" + ("0" + Math.floor(s % 3600 / 60)).slice(-2) : Math.floor(s / 60)) + ":" + ("0" + s % 60).slice(-2);
    }

    function short(path) {
        var home = prev.app.home;
        return path === home ? "~" : path.indexOf(home + "/") === 0 ? "~" + path.slice(home.length) : path;
    }

    // a file found deeper: go to where it is, and pick it out there
    function reveal(path) {
        var name = path.slice(path.lastIndexOf("/") + 1);
        var folder = path.slice(0, path.lastIndexOf("/")) || "/";
        if (prev.tab && prev.tab.path === folder) {
            prev.tab.selectByName(name);
            return ;
        }
        prev.win.pendingSelect = name;
        prev.win.go(folder);
    }

    // [{title, rows: [[label, value, path to go to]], kinds}], in the order they are shown
    function parts() {
        var i = prev.infoFits ? prev.info : null;
        var m = Wear.cfg.details ? prev.more : null;
        var t = m && m.tree ? m.tree : null;
        var d = m && m.inside ? m.inside : ({});
        var first = [], inside = [], file = [], out = [], dirs = 0;
        function add(list, label, value, path) {
            if (value !== undefined && value !== null && value !== "" && value !== 0)
                list.push([label, String(value), path || ""]);

        }

        if (prev.kind === "many") {
            var bytes = 0, files = 0;
            for (var k = 0; k < prev.items.length; k++) {
                if (prev.items[k].kind === "dir") {
                    dirs++;
                } else {
                    files++;
                    bytes += prev.items[k].size;
                }
            }
            add(first, "Items", prev.many(files, dirs));
            if (!t && files > 0)
                add(first, "Size", prev.app.sizeText(bytes));

        } else if (prev.kind === "folder") {
            if (i && i.files !== undefined)
                add(first, "Contains", prev.many(i.files, i.dirs) + (i.more ? "+" : ""));

            if (t)
                add(first, "Hidden items", t.hidden > 0 ? prev.num(t.hidden) : "");

            if (i) {
                add(first, "Modified", prev.when(i.mtime));
                add(first, "Created", Wear.cfg.details && i.ctime !== i.mtime ? prev.when(i.ctime) : "");
            }
        } else if (prev.one) {
            add(first, "Kind", (i && i.desc) || prev.one.desc || prev.one.mime);
            add(first, "Size", prev.app.sizeText(prev.one.size) + (m && prev.one.size >= 1000 ? " (" + Tr.t("%1 bytes", [prev.num(prev.one.size)]) + ")" : ""));
            add(first, "Modified", prev.when(prev.one.mtime));
            add(first, "Created", i && i.ctime !== prev.one.mtime ? prev.when(i.ctime) : "");
            add(first, "Opened", m && m.atime ? prev.when(m.atime) : "");
            var w = (i && i.width) || d.width, h = (i && i.height) || d.height;
            add(inside, "Title", d.title);
            add(inside, "Artist", d.artist);
            add(inside, "Album", d.album);
            add(inside, "Track", d.track);
            add(inside, "Genre", d.genre);
            add(inside, "Year", d.year);
            add(inside, "Author", d.author);
            add(inside, "Dimensions", w ? w + " × " + h + (m && w * h >= 1e+06 ? " · " + (w * h / 1e+06).toFixed(1) + " MP" : "") : "");
            add(inside, "Pages", prev.pages || d.pages);
            add(inside, "Slides", d.slides);
            add(inside, "Paper", d.paper ? d.paper[0] + " × " + d.paper[1] + " mm" : "");
            var secs = prev.duration > 0 ? prev.duration / 1000 : d.seconds || 0;
            add(inside, "Duration", (prev.kind === "video" || prev.kind === "audio") && secs > 0 ? prev.clock(secs) : "");
            add(inside, "Video", d.video ? d.video.toUpperCase() + (d.fps ? " · " + d.fps + " fps" : "") + (d.hdr ? " · HDR" : "") : "");
            add(inside, "Sound", d.audio ? d.audio.toUpperCase() + (d.rate ? " · " + d.rate / 1000 + " kHz" : "") + (d.channels ? " · " + (d.channels === 1 ? Tr.t("mono") : d.channels === 2 ? Tr.t("stereo") : Tr.t("%1 channels", [d.channels])) : "") : "");
            add(inside, "Subtitles", d.subtitles);
            add(inside, "Bitrate", d.bitrate ? (d.bitrate >= 1e+06 ? (d.bitrate / 1e+06).toFixed(1) + " Mbit/s" : Math.round(d.bitrate / 1000) + " kbit/s") : "");
            add(inside, "Taken", d.taken ? prev.taken(d.taken) : "");
            add(inside, "Camera", d.camera);
            add(inside, "Lens", d.lens);
            var shot = [];
            if (d.exposure)
                shot.push(d.exposure < 0.4 ? "1/" + Math.round(1 / d.exposure) + " s" : Math.round(d.exposure * 10) / 10 + " s");

            if (d.aperture)
                shot.push("f/" + Math.round(d.aperture * 10) / 10);

            if (d.iso)
                shot.push("ISO " + d.iso);

            if (d.focal)
                shot.push(Math.round(d.focal) + " mm");

            add(inside, "Exposure", shot.join(" · "));
            add(inside, "Taken at", d.place ? d.place[0] + ", " + d.place[1] : "");
            add(inside, "Made with", d.software);
            add(inside, "Lines of text", d.lines ? prev.num(d.lines) : "");
            add(inside, "Words", d.words ? prev.num(d.words) : "");
            add(inside, "Characters", d.chars ? prev.num(d.chars) : "");
            add(inside, "Encoding", d.encoding === "other" ? Tr.t("Not UTF-8") : d.encoding);
            add(inside, "Contains", d.packed !== undefined ? prev.many(d.packed, 0) + (d.more ? "+" : "") : "");
            add(inside, "Unpacked", d.unpacked ? prev.app.sizeText(d.unpacked) + (d.more ? "+" : "") : "");
            add(inside, "Font", d.family ? d.family + (d.style ? " · " + d.style : "") : "");
            add(inside, "Protection", d.locked ? Tr.t("Needs a password") : "");
        }
        out.push({
            "title": "",
            "rows": first,
            "kinds": []
        });
        if (inside.length > 0)
            out.push({
            "title": prev.kind === "image" || prev.kind === "gif" ? "Picture" : prev.kind === "video" ? "Video" : prev.kind === "audio" ? "Sound" : d.packed !== undefined ? "Archive" : d.family ? "Font" : prev.kind === "text" ? "Text" : "Document",
            "rows": inside,
            "kinds": []
        });

        if (t) {
            var all = [];
            add(all, "Size", prev.app.sizeText(t.size) + (t.done ? "" : "…"));
            add(all, "Items", prev.many(t.files, t.dirs + (prev.kind === "many" ? dirs : 0)) + (t.done ? "" : "…"));
            if (t.largest)
                add(all, "Largest file", prev.tail(t.largest.path) + " · " + prev.app.sizeText(t.largest.size), t.largest.path);

            if (t.newest)
                add(all, "Last changed", prev.tail(t.newest.path) + " · " + prev.when(t.newest.mtime), t.newest.path);

            add(all, "Not readable", t.denied > 0 ? prev.many(0, t.denied) : "");
            var kinds = Object.keys(t.kinds).map(function(key) {
                return {
                    "key": key,
                    "count": t.kinds[key][0],
                    "size": t.kinds[key][1]
                };
            }).sort(function(a, b) {
                return b.size - a.size || b.count - a.count;
            });
            out.push({
                "title": prev.kind === "many" ? "All together" : "Everything inside",
                "rows": all,
                "kinds": kinds
            });
        }
        if (prev.kind !== "many" && i && (Wear.cfg.details || (prev.tab && (prev.tab.searching || prev.tab.isRecent)))) {
            add(file, "Where", i.where ? prev.short(i.where) : "");
            if (m) {
                add(file, "Links to", m.target);
                add(file, "Opens with", prev.kind !== "folder" ? m.opens : "");
                add(file, "Git branch", m.git);
                add(file, "Owner", m.owner ? m.owner + (m.group && m.group !== m.owner ? " · " + m.group : "") : "");
                add(file, "Permissions", m.mode ? m.mode + (m.octal ? " (" + m.octal + ")" : "") : "");
                add(file, "Free space", m.total > 0 ? Tr.t("%1 of %2", [prev.app.sizeText(m.free), prev.app.sizeText(m.total)]) : "");
            }
            if (file.length > 0)
                out.push({
                "title": Wear.cfg.details ? "On the disk" : "",
                "rows": file,
                "kinds": []
            });

        }
        return out;
    }

    function tail(path) {
        return path.slice(path.lastIndexOf("/") + 1);
    }

    // a camera's "2026:11:09 21:51:00"
    function taken(text) {
        var p = /^(\d{4})[:-](\d\d)[:-](\d\d)[ T](\d\d):(\d\d)/.exec(text);
        return p ? prev.when(new Date(+p[1], +p[2] - 1, +p[3], +p[4], +p[5]).getTime() / 1000) : text;
    }

    readonly property var kindLooks: ({
        "pictures": ["Pictures", Theme.accent],
        "videos": ["Videos", Wear.palette[4]],
        "music": ["Music", Wear.palette[2]],
        "documents": ["Documents", Wear.palette[1]],
        "archives": ["Archives", Wear.palette[3]],
        "code": ["Code", Qt.tint(Theme.accent, Theme.alpha(Theme.text, 0.55))],
        "other": ["Other", Theme.alpha(Theme.text, 0.35)]
    })
    // what the daemon found out since (details), for what was asked last
    property var more: null
    property int token: 0
    property string pane: ""
    readonly property bool full: Wear.cfg.details
    readonly property bool live: prev.visible && (prev.large || prev.width > 0)
    // what is asked about: the subject, or all that is picked
    readonly property string asked: prev.items.length > 1 ? prev.items.map(function(it) {
        return it.uri;
    }).join("\n") : prev.subject

    function study() {
        prev.token++;
        prev.app.call("details", {
            "pane": prev.pane,
            "token": prev.token,
            "uris": prev.live && Wear.cfg.details && prev.asked !== "" ? prev.asked.split("\n") : []
        });
    }

    onAskedChanged: {
        prev.more = null;
        // the look at what was picked before is over
        prev.token++;
        ask.restart();
    }
    onLiveChanged: {
        if (prev.live)
            ask.restart();
        else
            prev.study();
    }
    Component.onDestruction: prev.app.call("details", {
        "pane": prev.pane,
        "uris": []
    })

    Connections {
        function onDetailsEvent(ev) {
            if (ev.pane === prev.pane && ev.token === prev.token)
                prev.more = ev;

        }

        target: prev.app
    }

    onFullChanged: ask.restart()

    // something came to the open folder, or left it: what is said about it is old
    Connections {
        function onCountChanged() {
            if (prev.folderSelf && prev.live)
                again.restart();

        }

        target: prev.tab ? prev.tab.model : null
        ignoreUnknownSignals: true
    }

    Timer {
        id: again

        interval: 900
        onTriggered: {
            if (prev.folderSelf)
                ask.restart();

        }
    }

    onSubjectChanged: {
        prev.pages = 0;
        prev.duration = 0;
        ask.restart();
    }
    Component.onCompleted: {
        prev.pane = "pane" + prev.app.nextPane();
        ask.restart();
    }

    // a moment's wait, so running through a folder with the keys asks once
    Timer {
        id: ask

        interval: 110
        onTriggered: {
            var want = prev.subject;
            if (!prev.live)
                return ;

            prev.study();
            if (want === "")
                return ;

            prev.app.call("peek", {
                "uri": want
            }, function(r) {
                if (r && r.ok && want === prev.subject) {
                    r.forUri = want;
                    prev.info = r;
                }
            });
        }
    }

    // the pane, at its own width, tied to its left edge: as the room for it
    // closes it slides out to the right instead of being cut
    Rectangle {
        id: sheet

        width: prev.fullW
        height: parent.height
        color: shape.on ? "transparent" : Theme.withBlur(Theme.bgSunken)
        radius: Wear.look ? Wear.corner : Theme.shapeXl
        opacity: Math.max(0, Math.min(1, prev.width / prev.fullW * 1.3 - 0.3))

        FmBody {
            id: shape

            anchors.fill: parent
            look: Wear.on(prev.large ? "onMenus" : "onPreview")
        }

        Flickable {
            id: scroll

            anchors.fill: parent
            anchors.margins: Theme.dp(14)
            anchors.leftMargin: Theme.dp(14) + shape.insetX
            anchors.rightMargin: Theme.dp(14) + shape.insetX
            contentHeight: body.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            Column {
                id: body

                width: scroll.width
                spacing: Theme.dp(14)

                // the thing itself
                Rectangle {
                    id: hero

                    width: parent.width
                    height: prev.large ? Math.max(Theme.dp(160), sheet.height - 2 * shape.insetY - Theme.dp(230)) : prev.kind === "text" ? Math.round(width * 1.15) : Math.round(width * 0.78)
                    radius: Theme.shapeLg
                    color: Theme.bg
                    clip: true
                    visible: prev.kind !== "none" || prev.tab !== null

                    Behavior on height {
                        NumberAnimation {
                            duration: Theme.durMedium
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.curveStandard
                        }

                    }

                    Loader {
                        id: view

                        anchors.fill: parent
                        // a new subject eases in rather than snapping over the last
                        opacity: 0
                        sourceComponent: {
                            switch (prev.kind) {
                            case "image":
                                return imageView;
                            case "gif":
                                return gifView;
                            case "video":
                                return videoView;
                            case "audio":
                                return audioView;
                            case "pdf":
                                return pdfView;
                            case "text":
                                return textView;
                            case "many":
                                return manyView;
                            case "none":
                                return emptyView;
                            default:
                                return glyphView;
                            }
                        }
                        onLoaded: {
                            view.opacity = 0;
                            fadeIn.restart();
                        }

                        NumberAnimation {
                            id: fadeIn

                            target: view
                            property: "opacity"
                            to: 1
                            duration: Theme.durShort
                            easing.type: Easing.OutCubic
                        }

                    }

                    // the same view for another subject (one picture after another)
                    // still eases in
                    Connections {
                        function onSubjectChanged() {
                            view.opacity = 0.35;
                            fadeIn.restart();
                        }

                        target: prev
                    }

                }

                // its name, and what it is
                Column {
                    width: parent.width
                    spacing: Theme.dp(2)

                    LText {
                        width: parent.width
                        role: "titleMedium"
                        text: prev.kind === "many" ? Tr.t("%1 items", [prev.items.length]) : prev.one ? prev.one.label : prev.folderSelf ? prev.tab.title : Tr.t("Nothing to preview")
                        color: Theme.text
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }

                    LText {
                        width: parent.width
                        visible: text !== ""
                        role: "bodyMedium"
                        text: Tr.maybe(prev.kind === "none" ? "Pick something to see it here" : prev.kind === "many" ? "Selected" : prev.folderSelf ? "This folder" : "")
                        color: Theme.subtext
                    }

                }

                // what to do with it
                Row {
                    visible: prev.one !== null || prev.kind === "many"
                    spacing: Theme.dp(6)

                    Button {
                        variant: "tonal"
                        text: "Open"
                        icon: ""
                        onClicked: prev.win.openSelection(false)
                    }

                    IconButton {
                        visible: prev.one !== null && prev.one.kind !== "dir"
                        icon: "apps"
                        tooltip: "Open with…"
                        onClicked: prev.win.runItem("openWith", prev.one, prev.items)

                        Tip {
                        }

                    }

                    IconButton {
                        icon: "info"
                        tooltip: "Properties"
                        onClicked: prev.win.runItem("properties", prev.one, prev.items)

                        Tip {
                        }

                    }

                }

                // what there is to know, part by part
                Repeater {
                    model: prev.infoFits || prev.kind === "many" || prev.one ? prev.parts() : []

                    delegate: Column {
                        id: part

                        required property var modelData

                        width: body.width
                        spacing: Theme.dp(8)

                        Rectangle {
                            visible: part.modelData.title !== ""
                            width: parent.width
                            height: 1
                            color: Theme.alpha(Theme.text, 0.1)
                        }

                        LText {
                            visible: part.modelData.title !== ""
                            width: parent.width
                            topPadding: Theme.dp(4)
                            role: "labelLarge"
                            text: Tr.maybe(part.modelData.title)
                            color: Theme.accent
                            elide: Text.ElideRight
                        }

                        // what fills it, kind by kind
                        Row {
                            id: bar

                            readonly property real whole: part.modelData.kinds.reduce(function(sum, k) {
                                return sum + k.size;
                            }, 0)
                            // too little to see is only in the list below
                            readonly property var seen: part.modelData.kinds.filter(function(k) {
                                return k.size > bar.whole * 0.015;
                            })
                            readonly property real all: bar.seen.reduce(function(sum, k) {
                                return sum + k.size;
                            }, 0)

                            visible: bar.all > 0
                            width: parent.width
                            height: Theme.dp(8)
                            spacing: 2

                            Repeater {
                                model: bar.all > 0 ? bar.seen : []

                                delegate: Rectangle {
                                    required property var modelData

                                    width: (bar.width - 2 * (bar.seen.length - 1)) * modelData.size / bar.all
                                    height: bar.height
                                    radius: 3
                                    color: prev.kindLooks[modelData.key][1]
                                }

                            }

                        }

                        Column {
                            width: parent.width
                            spacing: Theme.dp(4)
                            visible: part.modelData.kinds.length > 0

                            Repeater {
                                model: part.modelData.kinds

                                delegate: Item {
                                    id: kindRow

                                    required property var modelData

                                    width: parent.width
                                    height: kindName.implicitHeight

                                    Rectangle {
                                        id: dot

                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Theme.dp(8)
                                        height: width
                                        radius: width / 2
                                        color: prev.kindLooks[kindRow.modelData.key][1]
                                    }

                                    LText {
                                        id: kindName

                                        anchors.left: dot.right
                                        anchors.leftMargin: Theme.dp(8)
                                        anchors.right: kindSize.left
                                        anchors.rightMargin: Theme.dp(6)
                                        role: "bodyMedium"
                                        text: Tr.maybe(prev.kindLooks[kindRow.modelData.key][0]) + " · " + prev.num(kindRow.modelData.count)
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }

                                    LText {
                                        id: kindSize

                                        anchors.right: parent.right
                                        role: "bodyMedium"
                                        text: prev.app.sizeText(kindRow.modelData.size)
                                        color: Theme.subtext
                                    }

                                }

                            }

                        }

                        Repeater {
                            model: part.modelData.rows

                            delegate: Column {
                                id: row

                                required property var modelData
                                readonly property bool leads: row.modelData[2] !== ""

                                width: parent.width
                                spacing: Theme.dp(1)

                                LText {
                                    role: "labelMedium"
                                    text: Tr.maybe(row.modelData[0])
                                    color: Theme.subtext
                                }

                                LText {
                                    width: parent.width
                                    role: "bodyMedium"
                                    text: row.modelData[1]
                                    textFormat: Text.PlainText
                                    color: row.leads && rowArea.containsMouse ? Theme.accent : Theme.text
                                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                    maximumLineCount: 5
                                    elide: Text.ElideRight

                                    // the largest file and the like: a click goes to it
                                    MouseArea {
                                        id: rowArea

                                        anchors.fill: parent
                                        enabled: row.leads
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: prev.reveal(row.modelData[2])
                                    }

                                }

                            }

                        }

                    }

                }

            }

        }

    }

    // ---- the views

    Component {
        id: glyphView

        Item {
            FileGlyph {
                anchors.centerIn: parent
                size: Math.round(parent.height * 0.62)
                slot: prev.one ? prev.one.slot : prev.app.slotForPath(prev.tab ? prev.tab.path : "")
                icon: prev.one ? prev.one.icon : ""
                thumb: prev.one ? prev.one.thumb : ""
                kind: prev.one ? prev.one.kind : "dir"
                legacy: prev.app.legacyIcons
            }

        }

    }

    Component {
        id: emptyView

        Item {
            Icon {
                anchors.centerIn: parent
                name: "preview"
                size: Theme.dp(40)
                color: Theme.subtext
            }

        }

    }

    // a picture: its small copy at once, the full one over it when decoded
    Component {
        id: imageView

        Item {
            Image {
                id: low

                anchors.fill: parent
                anchors.margins: Theme.dp(8)
                source: prev.one && prev.one.thumb !== "" ? "file://" + prev.one.thumb : ""
                fillMode: Image.PreserveAspectFit
                visible: full.status !== Image.Ready
                smooth: true
            }

            Image {
                id: full

                anchors.fill: parent
                anchors.margins: Theme.dp(8)
                // only once it has a size: before that a decode would be the original's
                source: prev.one && width > 0 ? prev.media : ""
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                smooth: true
                mipmap: true
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.durShort
                    }

                }

            }

        }

    }

    Component {
        id: gifView

        AnimatedImage {
            anchors.fill: parent
            anchors.margins: Theme.dp(8)
            source: prev.media
            fillMode: Image.PreserveAspectFit
            playing: prev.visible && prev.width > 0
            asynchronous: true
            // kept, every frame of it stays in memory unpacked: 8 seconds took over a gigabyte
            cache: false
        }

    }

    // a pdf's first page (PdfView.qml): loaded by its path, so a system without
    // QtQuick.Pdf (Arch: qt6-webengine) only goes without pdf previews
    Component {
        id: pdfView

        Item {
            Loader {
                id: pdfLoader

                anchors.fill: parent
                Component.onCompleted: setSource(Qt.resolvedUrl("PdfView.qml"), { prev: prev })
            }

            Text {
                anchors.centerIn: parent
                width: parent.width - Theme.dp(24)
                visible: pdfLoader.status === Loader.Error
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: Tr.maybe("No PDF preview here: it needs qt6-webengine")
                color: Theme.subtext
            }

        }

    }

    // the start of a text file, as it is
    Component {
        id: textView

        Flickable {
            id: tf

            anchors.fill: parent
            anchors.margins: Theme.dp(10)
            contentHeight: lines.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Text {
                id: lines

                width: tf.width
                text: Tr.maybe(prev.infoFits && prev.info.text !== undefined ? prev.info.text + (prev.info.cut ? "\n…" : "") : "")
                textFormat: Text.PlainText
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                font.family: AequalynSettings.monoFont
                font.pixelSize: Theme.dp(11)
                color: Theme.text
                opacity: 0.9
            }

        }

    }

    // several picked: the first few, fanned
    Component {
        id: manyView

        Item {
            Repeater {
                model: Math.min(3, prev.items.length)

                delegate: FileGlyph {
                    required property int index
                    readonly property var it: prev.items[Math.min(2, prev.items.length - 1) - index]

                    x: (parent.width - width) / 2 + (index - 1) * Theme.dp(26)
                    y: (parent.height - height) / 2 + Math.abs(index - 1) * Theme.dp(6)
                    rotation: (index - 1) * 9
                    size: Math.round(parent.height * 0.5)
                    slot: it ? it.slot : "file"
                    icon: it ? it.icon : ""
                    thumb: it ? it.thumb : ""
                    kind: it ? it.kind : "file"
                    legacy: prev.app.legacyIcons
                }

            }

        }

    }

    // a video: its frame until asked to play, then playing here, muted to start
    Component {
        id: videoView

        Item {
            id: vv

            property bool playing: false

            Image {
                anchors.fill: parent
                source: prev.one && prev.one.thumb !== "" ? "file://" + prev.one.thumb : ""
                fillMode: Image.PreserveAspectCrop
                visible: !vv.playing
            }

            Loader {
                anchors.fill: parent
                active: vv.playing

                sourceComponent: Item {
                    MediaPlayer {
                        id: player

                        source: prev.media
                        videoOutput: out
                        loops: MediaPlayer.Infinite
                        onDurationChanged: prev.duration = player.duration
                        Component.onCompleted: player.play()

                        audioOutput: AudioOutput {
                            muted: muteBtn.checked
                        }

                    }

                    VideoOutput {
                        id: out

                        anchors.fill: parent
                        fillMode: VideoOutput.PreserveAspectFit
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: player.playbackState === MediaPlayer.PlayingState ? player.pause() : player.play()
                    }

                }

            }

            IconButton {
                anchors.centerIn: parent
                visible: !vv.playing
                variant: "filled"
                size: "m"
                icon: "play_arrow"
                tooltip: "Play"
                onClicked: vv.playing = true
            }

            IconButton {
                id: muteBtn

                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: Theme.dp(8)
                visible: vv.playing
                variant: "tonal"
                size: "xs"
                checkable: true
                checked: false
                icon: checked ? "volume_off" : "volume_up"
                tooltip: checked ? "Unmute" : "Mute"
                onClicked: checked = !checked
            }

        }

    }

    // sound: its glyph, and a button that plays it here
    Component {
        id: audioView

        Item {
            id: av

            property bool started: false

            FileGlyph {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Theme.dp(14)
                size: Math.round(parent.height * 0.5)
                slot: prev.one ? prev.one.slot : "file"
                kind: "file"
                legacy: prev.app.legacyIcons
            }

            Loader {
                id: sound

                active: av.started

                sourceComponent: MediaPlayer {
                    source: prev.media
                    onDurationChanged: prev.duration = duration
                    Component.onCompleted: play()

                    audioOutput: AudioOutput {
                    }

                }

            }

            IconButton {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Theme.dp(12)
                variant: "filled"
                icon: sound.item && sound.item.playbackState === MediaPlayer.PlayingState ? "pause" : "play_arrow"
                tooltip: sound.item && sound.item.playbackState === MediaPlayer.PlayingState ? "Pause" : "Play"
                onClicked: {
                    if (!av.started)
                        av.started = true;
                    else if (sound.item.playbackState === MediaPlayer.PlayingState)
                        sound.item.pause();
                    else
                        sound.item.play();
                }
            }

        }

    }

}
