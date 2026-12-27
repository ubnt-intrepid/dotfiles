// 音量表示 (waybar pulseaudio 互換: {icon} {volume}% / クリックで pavucontrol)
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../services"

Rectangle {
    id: root

    readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
    readonly property real vol: audio && !isNaN(audio.volume) ? audio.volume : 0
    readonly property bool muted: audio ? audio.muted : false

    // Pipewire ノードのプロパティは tracker に登録しないと同期されない
    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    implicitWidth: volRow.implicitWidth + Theme.pillHPadding
    implicitHeight: Theme.pillHeight
    radius: Theme.pillRadius
    color: volMouse.containsMouse ? Theme.bgPillHover : "transparent"

    Row {
        id: volRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: root.muted ? "\uf026" : root.vol > 0.5 ? "\uf028" : "\uf027"
            color: Theme.fg
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontSize
        }

        Text {
            text: Math.round(root.vol * 100) + "%"
            color: root.muted ? Theme.fgDim : Theme.fg
            font.family: Theme.fontMain
            font.pixelSize: Theme.fontSize
        }
    }

    MouseArea {
        id: volMouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Quickshell.execDetached(["pavucontrol"])
    }
}
