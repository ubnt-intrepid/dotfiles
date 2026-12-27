// バインディングモード表示 (waybar sway/mode 相当)
//
// バインディングモードはセッション全体で 1 つの値のため全バーに出す
// (waybar と同じ)。default モードでは非表示。
import QtQuick
import "../services"

Rectangle {
    id: root

    visible: SwayInfo.bindingMode !== "default" && SwayInfo.bindingMode !== ""
    implicitWidth: modeText.width + Theme.pillHPadding
    implicitHeight: Theme.pillHeight
    radius: Theme.pillRadius
    color: Theme.accent

    Text {
        id: modeText
        anchors.centerIn: parent
        text: SwayInfo.bindingMode
        color: Theme.fgOnAccent
        font.family: Theme.fontMain
        font.pixelSize: Theme.fontSize
        font.italic: true
    }
}
