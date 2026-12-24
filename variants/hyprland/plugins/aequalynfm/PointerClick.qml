import QtQuick
import "root:/plugins/aequalynfm/compat"

// what a press leaves where it fell: a ring going out, a pulse, or sparks
Item {
    id: click

    property real t: 1
    property point at: Qt.point(0, 0)
    readonly property string how: Wear.cfg.click

    function press(p) {
        if (click.how === "none" || Theme.motionScale <= 0)
            return ;

        click.at = p;
        run.restart();
    }

    visible: run.running

    NumberAnimation {
        id: run

        target: click
        property: "t"
        from: 0
        to: 1
        duration: Theme.ms(420)
        easing.type: Easing.OutCubic
    }

    Rectangle {
        visible: click.how === "ring" || click.how === "pulse"
        width: Theme.dp(12) + click.t * Theme.dp(52)
        height: width
        x: click.at.x - width / 2
        y: click.at.y - height / 2
        radius: width / 2
        color: click.how === "pulse" ? Theme.alpha(Theme.accent, 0.3) : "transparent"
        border.width: click.how === "ring" ? Theme.dp(2) : 0
        border.color: Theme.accent
        opacity: 1 - click.t
    }

    Repeater {
        model: click.how === "sparks" && run.running ? 10 : 0

        delegate: Rectangle {
            required property int index
            readonly property real way: index / 10 * 2 * Math.PI
            readonly property real far: Theme.dp(8) + click.t * Theme.dp(index % 2 ? 34 : 24)

            width: Theme.dp(4) * (1 - click.t * 0.6)
            height: width
            radius: width / 2
            x: click.at.x + Math.cos(way) * far - width / 2
            y: click.at.y + Math.sin(way) * far - height / 2
            color: Theme.accent
            opacity: 1 - click.t
        }

    }

}
