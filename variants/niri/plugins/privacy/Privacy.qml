// Privacy (Super + Alt + P): someone walks up. One key covers every screen with your wallpaper,
// turns the microphone off, pauses what plays and holds back messages; the same key, or Esc,
// puts it all back. It is a curtain, not a lock: lock the screen when you leave.
// While your screen is shared, messages can be held back by themselves.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import "root:/plugins/kit"
import "root:/plugins/notifications"
import "root:/settings"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    KitStore { id: store; pluginId: "privacy"; defaults: ({ cover: true, mic: true, pause: true, sharing: true }) }
    readonly property var settingsStore: store
    property bool on: false
    property var was: ({})
    readonly property var mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: root.mic ? [root.mic] : [] }

    function start() {
        if (root.on) return
        const playing = store.get("pause") === true ? Mpris.players.values.filter(p => p.isPlaying && p.canPause) : []
        root.was = { dnd: NotificationService.doNotDisturb, micOn: !!root.mic && !!root.mic.audio && !root.mic.audio.muted, playing: playing }
        NotificationService.doNotDisturb = true
        NotificationService.dismissAll()
        if (store.get("mic") === true && root.was.micOn) root.mic.audio.muted = true
        for (const p of playing) p.pause()
        root.on = true
    }
    function end() {
        if (!root.on) return
        root.on = false
        // a screen still shared goes on holding messages back
        NotificationService.doNotDisturb = root.was.dnd === true || root.held
        if (store.get("mic") === true && root.was.micOn && root.mic && root.mic.audio) root.mic.audio.muted = false
        for (const p of root.was.playing || []) if (Mpris.players.values.indexOf(p) >= 0) p.play()
    }
    function toggle() { if (root.on) root.end(); else root.start() }

    // the picture on the desktop now; a moving one leaves the plain colour
    property string wall: ""
    FileView {
        path: Quickshell.env("HOME") + "/.cache/aequalyn/current-wallpaper"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { const f = text().trim(); root.wall = /\.(mp4|webm|mkv|mov|gif)$/i.test(f) ? "" : f }
    }

    // ---- a shared screen: the portals make a video stream for it, under their own name
    readonly property bool shared: Pipewire.nodes.values.some(n => /^(xdph|xdg-desktop-portal|niri|gnome-shell|wlroots|screencast)/i.test(n.name) && !n.audio)
    property bool held: false        // held back because of that, by us
    readonly property bool holding: store.loaded && store.get("sharing") === true && root.shared
    onHoldingChanged: {
        if (root.holding && !NotificationService.doNotDisturb) {
            root.held = true
            NotificationService.doNotDisturb = true
        } else if (!root.holding && root.held) {
            root.held = false
            if (!root.on) NotificationService.doNotDisturb = false
        }
    }

    Variants {
        model: root.on && store.get("cover") === true ? Quickshell.screens : []
        PanelWindow {
            id: curtain
            required property var modelData
            screen: modelData
            color: root.theme ? root.theme.bgBase : "black"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aequalyn_panel_privacy"
            WlrLayershell.keyboardFocus: AequalynSettings.askingRoot ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            anchors { top: true; bottom: true; left: true; right: true }
            Image {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                source: root.wall !== "" ? "file://" + encodeURI(root.wall).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
                sourceSize.width: curtain.width
            }
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Text {
                anchors.centerIn: parent
                text: Tr.date(clock.date, "HH:mm")
                color: root.theme ? root.theme.textPrimary : "white"
                style: Text.Raised; styleColor: "#80000000"
                font.family: AequalynSettings.uiFont; font.pixelSize: 96; font.weight: Font.Light
            }
            // Esc, or a click: nothing on it says what it is, to someone beside you
            Shortcut { sequence: "Escape"; onActivated: root.end() }
            MouseArea { anchors.fill: parent; onDoubleClicked: root.end() }
        }
    }
    IpcHandler {
        target: "privacy"
        function toggle(): void { root.toggle() }
        function now(): string { return root.on ? "on" : root.held ? "sharing" : "off" }
    }
    Component.onCompleted: KitHost.register("privacy", root)
    Component.onDestruction: { root.end(); if (root.held) NotificationService.doNotDisturb = false; KitHost.unregister("privacy", root) }
}
