// "aequalyn" in the Aequalyn font, the way the wordmark reads.
import QtQuick
import "root:/i18n"

Text {
    property real size: 64
    text: Tr.maybe("aequalyn")
    font.family: "Aequalyn"
    font.pixelSize: size
    font.letterSpacing: size * 0.02
    color: "white"
    renderType: Text.QtRendering
}
