// An amount: the Control Center's own row (CcSlider), but the desktop follows the drag,
// so `stepped` comes at every step and not only when you let go.
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/settings/center"
import "root:/i18n"

CcSlider {
    id: slider
    property var theme
    property string font: AequalynSettings.monoFont
    property string label: ""
    property string suffix: ""
    signal stepped(real value)
    function step_(v) {
        v = Number(v.toFixed(2));
        if (v !== slider.value) slider.stepped(v);
    }

    title: label
    to: 23
    format: v => Number(v.toFixed(2)) + slider.suffix
    onMoved: v => slider.step_(v)
    onCommitted: v => slider.step_(v)
}
