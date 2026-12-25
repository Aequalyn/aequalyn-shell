// Sound: how loud, what it plays through, the equaliser, and the microphone with its noise removal.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import ".."
import "root:/plugins/sound"
import "root:/plugins/sound/js/Equalizer.js" as Equalizer

CcPage {
    id: page
    title: "Sound"
    sub: "How loud, and what it plays through."

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && !SoundTune.ours(n))
    PwObjectTracker { objects: [page.sink, page.source] }

    Component.onCompleted: SoundTune.refresh()

    function name(n) { return n.description || n.nickname || n.name; }
    function setVolume(node, v) { if (node && node.audio) node.audio.volume = v / 100; }

    CcSection {
        CcSlider {
            title: "Volume"
            enabled: !!(page.sink && page.sink.audio)
            value: page.sink && page.sink.audio ? Math.round(page.sink.audio.volume * 100) : 0
            from: 0; to: 150; step: 5; unit: "%"
            sub: "Above 100% can distort."
            onMoved: v => page.setVolume(page.sink, v)
            onCommitted: v => page.setVolume(page.sink, v)
        }
        CcToggle {
            title: "Mute"
            enabled: !!(page.sink && page.sink.audio)
            checked: !!(page.sink && page.sink.audio && page.sink.audio.muted)
            onToggled: v => { if (page.sink && page.sink.audio) page.sink.audio.muted = v; }
        }
    }
    CcSection {
        title: "Play sound through"
        CcNote { visible: speakers.options.length === 0; text: "Nothing to play through was found." }
        CcChoice {
            id: speakers
            options: page.nodes.filter(n => n.isSink).map(n => ({ key: n.id, label: page.name(n) }))
            current: page.sink ? page.sink.id : -1
            onChosen: key => { const n = page.nodes.find(x => x.id === key); if (n) Pipewire.preferredDefaultAudioSink = n; }
        }
    }
    CcSection {
        title: "Equaliser"
        hint: "For music, films and games, on whatever plays them."
        CcToggle {
            title: "Shape the sound"
            sub: "Raise or lower the bass, the voices and the treble."
            checked: SoundTune.equalizer.on
            onToggled: v => SoundTune.change("equalizer", { on: v })
        }
        CcSegments {
            visible: SoundTune.equalizer.on
            options: Equalizer.presets.map(p => ({ key: p.key, label: p.label })).concat([{ key: "own", label: "Your own" }])
            current: SoundTune.equalizer.preset
            onChosen: key => SoundTune.choose(key)
        }
        EqGraph {
            visible: SoundTune.equalizer.on
            bands: SoundTune.equalizer.bands
            onMoved: (band, value) => SoundTune.move(band, value)
        }
        CcNote {
            visible: SoundTune.equalizer.on
            text: "Drag a point up or down; a double click puts it back to 0. When something is raised, the whole gets a little quieter, so loud music does not distort."
        }
    }
    CcSection {
        title: "Microphone"
        CcNote { visible: mics.options.length === 0; text: "No microphone was found." }
        CcChoice {
            id: mics
            options: page.nodes.filter(n => !n.isSink).map(n => ({ key: n.id, label: page.name(n) }))
            current: page.source ? page.source.id : -1
            onChosen: key => { const n = page.nodes.find(x => x.id === key); if (n) Pipewire.preferredDefaultAudioSource = n; }
        }
        CcSlider {
            visible: !!(page.source && page.source.audio)
            title: "Microphone level"
            value: page.source && page.source.audio ? Math.round(page.source.audio.volume * 100) : 0
            from: 0; to: 150; step: 5; unit: "%"
            onMoved: v => page.setVolume(page.source, v)
            onCommitted: v => page.setVolume(page.source, v)
        }
        CcToggle {
            visible: SoundTune.cleaner
            title: "Remove background noise"
            sub: "Fans, keys and the street are taken out, in every app that records or calls."
            checked: SoundTune.microphone.on
            onToggled: v => SoundTune.change("microphone", { on: v })
        }
        CcSegments {
            visible: SoundTune.cleaner && SoundTune.microphone.on
            options: [{ key: "light", label: "Light" }, { key: "normal", label: "Normal" }, { key: "strong", label: "Strong" }]
            current: SoundTune.microphone.strength
            onChosen: key => SoundTune.change("microphone", { strength: key })
        }
        CcNote {
            visible: SoundTune.cleaner && SoundTune.microphone.on
            text: "Light only cleans your voice. Strong is silent until you speak; if it cuts your words, choose Normal."
        }
        CcNote {
            visible: SoundTune.known && !SoundTune.cleaner
            text: "Aequalyn can take fans, keys and the street out of your microphone, in every app. It needs one small package."
        }
        CcButton {
            visible: SoundTune.known && !SoundTune.cleaner
            text: SoundTune.installing ? "Installing…" : "Install noise removal"
            icon: "\u{F01DA}"
            primary: true
            enabled: !SoundTune.installing
            onClicked: SoundTune.install()
        }
        CcButton {
            visible: !!page.source
            text: SoundTune.listening === "recording" ? "Speak now…" : SoundTune.listening === "playing" ? "Playing it back…" : "Hear yourself"
            icon: "\u{F036C}"
            enabled: SoundTune.listening === ""
            onClicked: SoundTune.listen()
        }
        CcNote { visible: !!page.source; text: "Records five seconds and plays them back. Nothing is kept." }
    }
    CcNote { visible: SoundTune.message !== ""; translated: false; text: SoundTune.message }
    CcToggle {
        setting: "showVolume"
        title: "Volume on the bar"
        sub: "Scroll on it to change the volume, click it to mute."
    }
}
